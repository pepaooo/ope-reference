# OPA in Envoy and Kubernetes admission

The workshop gateway asks OPA for a decision before serving a document. Envoy can make a similar check before forwarding an HTTP request. Gatekeeper applies policy to Kubernetes objects submitted for admission. These configuration excerpts are for the workshop walkthrough. The [local demo](../demo/README.md) runs independently of both integrations. [OPA overview](https://www.openpolicyagent.org/docs)

## Envoy · Authorize an HTTP request

For `GET /documents/iam-runbook`, Envoy sends a v3 gRPC `CheckRequest` to the OPA–Envoy plugin before routing the request to the document service. The check includes the HTTP method and path. This example also sends verified JWT claims in dynamic metadata. Assume the JWT authentication filter runs first, requires a verified token from the expected issuer and audience on this route, and sets `payload_in_metadata: verified_jwt`. [Envoy's JWT authentication API](https://www.envoyproxy.io/docs/envoy/v1.40.0/api-v3/extensions/filters/http/jwt_authn/v3/config.proto#extensions-filters-http-jwt-authn-v3-jwtprovider), [external authorization filter API](https://www.envoyproxy.io/docs/envoy/v1.40.0/api-v3/extensions/filters/http/ext_authz/v3/ext_authz.proto)

In the HTTP connection manager, put the external authorization filter after JWT authentication and before routing. The `opa_authz` name refers to an Envoy cluster configured for HTTP/2 and pointing to the plugin at `127.0.0.1:9191`. The listener, cluster, routes, and JWT configuration are outside this excerpt. [Envoy filter configuration](https://www.envoyproxy.io/docs/envoy/v1.40.0/configuration/http/http_filters/ext_authz_filter)

```yaml
http_filters:
  # The JWT authentication filter is configured before these entries.
  - name: envoy.filters.http.ext_authz
    typed_config:
      "@type": type.googleapis.com/envoy.extensions.filters.http.ext_authz.v3.ExtAuthz
      transport_api_version: V3
      grpc_service:
        envoy_grpc:
          cluster_name: opa_authz
        timeout: 0.2s
      metadata_context_namespaces:
        - envoy.filters.http.jwt_authn
      failure_mode_allow: false
  - name: envoy.filters.http.router
    typed_config:
      "@type": type.googleapis.com/envoy.extensions.filters.http.router.v3.Router
```

Configure an OPA build with the Envoy plugin to listen for the gRPC check and evaluate `data.envoy.authz.allow`. The plugin translates the boolean into an external authorization response. [OPA–Envoy plugin configuration](https://www.openpolicyagent.org/docs/envoy#configuration)

```yaml
plugins:
  envoy_ext_authz_grpc:
    addr: 127.0.0.1:9191
    path: envoy/authz/allow
```

This adapter handles the single workshop route. It converts the plugin's v3 input into the [workshop policy](../policy/documents.rego) input. Here, the verified subject is already a key in the fictional user directory. [OPA–Envoy input mapping](https://www.openpolicyagent.org/docs/envoy/primer#input-document)

```rego
package envoy.authz

import rego.v1

default allow := false

allow if {
    http := input.attributes.request.http
    http.method == "GET"
    http.path == "/documents/iam-runbook"
    claims := input.attributes.metadataContext.filterMetadata["envoy.filters.http.jwt_authn"].verified_jwt
    request := {
        "user": claims.sub,
        "mode": "direct",
        "action": "read",
        "document": "iam-runbook",
    }
    data.iam.documents.allow with input as request
}
```

Maya's verified subject (`maya`) leads to an allow, so Envoy forwards the request. Devon's (`devon`) leads to a deny, so Envoy returns `403`. With `failure_mode_allow: false`, Envoy also blocks forwarding if the authorization service cannot answer. The filter's default error status is `403` and can be configured separately with `status_on_error`. [Envoy error handling](https://www.envoyproxy.io/docs/envoy/v1.40.0/api-v3/extensions/filters/http/ext_authz/v3/ext_authz.proto)

## Gatekeeper · Validate a resource before admission

After the Kubernetes API server authenticates Maya and authorizes her request to create a Namespace, it sends an `AdmissionReview` to its validating webhooks. In this example, Gatekeeper evaluates the proposed Namespace against a Constraint that requires an `owner` label. The reduced request below highlights the fields for the walkthrough. [OPA for Kubernetes admission control](https://www.openpolicyagent.org/docs/kubernetes), [Kubernetes admission webhook requests](https://kubernetes.io/docs/reference/access-authn-authz/extensible-admission-controllers/#request)

```json
{
  "apiVersion": "admission.k8s.io/v1",
  "kind": "AdmissionReview",
  "request": {
    "uid": "ab5d2a9e-27df-49c8-9c6e-3d9295e18bee",
    "kind": {"group": "", "version": "v1", "kind": "Namespace"},
    "resource": {"group": "", "version": "v1", "resource": "namespaces"},
    "name": "iam-workshop",
    "operation": "CREATE",
    "userInfo": {"username": "maya"},
    "object": {
      "apiVersion": "v1",
      "kind": "Namespace",
      "metadata": {"name": "iam-workshop", "labels": {"environment": "training"}}
    }
  }
}
```

The `ConstraintTemplate` defines reusable Rego and a schema for its parameters. Gatekeeper exposes the admission object at `input.review.object` and the configured label names at `input.parameters.labels`. The Rego v1 syntax here uses Gatekeeper's `version: "v1"` opt-in, available since Gatekeeper v3.19. [Gatekeeper ConstraintTemplates](https://open-policy-agent.github.io/gatekeeper/website/docs/constrainttemplates/#enable-opa-rego-v1-syntax-in-constrainttemplates)

```yaml
apiVersion: templates.gatekeeper.sh/v1
kind: ConstraintTemplate
metadata:
  name: k8srequiredlabels
spec:
  crd:
    spec:
      names:
        kind: K8sRequiredLabels
      validation:
        openAPIV3Schema:
          type: object
          required: [labels]
          properties:
            labels:
              type: array
              items:
                type: string
  targets:
    - target: admission.k8s.gatekeeper.sh
      code:
        - engine: Rego
          source:
            version: "v1"
            rego: |
              package k8srequiredlabels

              violation contains {"msg": message} if {
                labels := object.get(input.review.object.metadata, "labels", {})
                some label in input.parameters.labels
                not label in object.keys(labels)
                message := sprintf("Missing required label %q", [label])
              }
```

The `K8sRequiredLabels` Constraint sets the match criteria, supplies `owner` as the required label, and sets explicit enforcement to `deny`. [Gatekeeper Constraints](https://open-policy-agent.github.io/gatekeeper/website/docs/howto/#constraints)

```yaml
apiVersion: constraints.gatekeeper.sh/v1beta1
kind: K8sRequiredLabels
metadata:
  name: namespace-requires-owner
spec:
  enforcementAction: deny
  match:
    kinds:
      - apiGroups: [""]
        kinds: ["Namespace"]
  parameters:
    labels: [owner]
```

The sample Namespace produces a violation for the missing label. Gatekeeper returns `allowed: false` in the webhook response and the Kubernetes API server rejects the request. Adding `owner: iam` satisfies this Constraint. Kubernetes handles webhook call failures separately under the webhook's `failurePolicy`. [Kubernetes webhook responses](https://kubernetes.io/docs/reference/access-authn-authz/extensible-admission-controllers/#response), [webhook failure policy](https://kubernetes.io/docs/reference/access-authn-authz/extensible-admission-controllers/#failure-policy)
