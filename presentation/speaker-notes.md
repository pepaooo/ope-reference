# Speaker notes for OPA for IAM teams

A 60-minute introduction for an internal cybersecurity team. You run the commands while attendees follow on screen. The document, accounts, and agent are fictional. The agent request comes from a fixture, so the demo runs without model credentials or a cloud account.

## Before the session

- Open the [PowerPoint](opa-for-iam-teams.pptx) and the [gateway runbook](../demo/README.md). Rehearse from a clean checkout with OPA 1.23.2 and Python 3. Run `opa version` and `opa test --fail-on-empty -v policy data fixtures` from the repo root.
- Use a large terminal font. Leave one terminal for commands and one each for the OPA server and the gateway. Complete a successful run and keep its output nearby for the fallback.
- Open `policy/documents.rego`, `data/directory.json`, and `fixtures/scenarios.json` in your editor. Watch for the minute 8, 20, 30, 45, and 53 handoffs.

## 0–8 min | Where OPA fits in IAM (slides 1–3)

**Open.** Ask, “When someone signs in successfully, what else do we need to know before the application gives them a document?” Introduce Maya, an IAM team member, and her team's runbook. At the end, ask the team to name a request they already authorize at an application or gateway.

**Explain.** An identity system authenticates the caller. The application or gateway assembles authorization context from trusted systems, including validated identity and resource information. OPA evaluates that context against policy and reference data. The caller of OPA enforces the result. Introduce “policy decision point” and “policy enforcement point” after the flow is familiar. In this workshop the decision is a boolean. Other OPA policies can return structured decisions. See the [OPA overview](https://www.openpolicyagent.org/docs).

**Transition.** “Let's follow the information our document service would send.”

## 8–20 min | Read and run a Rego policy (slides 4–6)

**Trace the request.** Open `fixtures/scenarios.json` at `direct-allow`. Find Maya, the action `read`, and the document ID `iam-runbook`. Then open `data/directory.json` and follow the IDs to the caller and document attributes. In Rego, `input` is the request value for this evaluation and `data` is available reference data and the policy namespace. `data.scenarios` is how the lab stores named test inputs. When the gateway runs, it sends one scenario as `input`.

**Read the rule.** Open `policy/documents.rego`. Point to `package iam.documents`, which places `allow` at `data.iam.documents.allow`. Start with `default allow := false`. Conditions in a rule body all have to succeed. Show the direct branch first, then follow its shared access check into the directory. Leave the agent branch for minute 30. See the [Rego policy language guide](https://www.openpolicyagent.org/docs/policy-language).

**Run it.** From the repo root:

```sh
opa eval -d policy -d data -d fixtures -f raw \
  'data.iam.documents.allow with input as data.scenarios["direct-allow"]'
opa test --fail-on-empty -v policy data fixtures
```

Expect `true` from the evaluation and a passing test suite. Open `policy/documents_test.rego` and point to a positive and a negative test. Give people a moment to say why testing an allowed request alone would miss an over-permissive rule. See the [OPA policy testing guide](https://www.openpolicyagent.org/docs/policy-testing).

**Transition.** “The request worked for Maya. What should happen if Devon asks for exactly the same document?”

## 20–30 min | Walk through a direct document request (slides 7–8)

**Predict.** The document belongs to IAM and the operation stays `read`. Maya belongs to IAM. Devon belongs to Operations. Ask the audience which policy condition should change the decision when we swap the requester.

**Change one field and evaluate.** Evaluate `direct-allow` again if needed. Show the `direct-deny` fixture beside it, then run the edited input below. This copies the allow fixture in memory, changes `user` to `devon`, and sends the resulting JSON as input without editing the checkout.

```sh
python3 -c 'import json; from pathlib import Path; r = json.loads(Path("fixtures/scenarios.json").read_text())["scenarios"]["direct-allow"]; r["user"] = "devon"; print(json.dumps(r))' \
  | opa eval --stdin-input -d policy -d data -f raw 'data.iam.documents.allow'
```

Expect `false`. Point to the team match in Rego. The stored `direct-deny` fixture reproduces the same result with the named-scenario command:

```sh
opa eval -d policy -d data -d fixtures -f raw \
  'data.iam.documents.allow with input as data.scenarios["direct-deny"]'
```

**Transition.** “Now Maya asks an agent to make the same read. What extra evidence should the document service require?”

## 30–45 min | Demo a delegated AI agent request (slides 9–11)

**30–35 min.** An agent can propose a tool call. The gateway treats it as a request and supplies authorization context. In this lab it resolves the entire context from a server-side fixture. In a real system the application would derive caller and agent identity from validated credentials, resolve the resource and action, and use a verified grant from the delegation flow. Walk through the policy branch that requires the ordinary access checks plus a grant matching the user, agent, action, and document. See [OPA’s agent tool calling guide](https://www.openpolicyagent.org/docs/agent-tool-calling).

**35–42 min.** Follow the [gateway runbook](../demo/README.md) to start both processes. Show the two agent fixtures next to each other. Maya, `research-assistant`, `read`, and `iam-runbook` stay fixed. Only the delegation's document changes from `iam-runbook` to `operations-handbook`. Ask for a prediction before running the second command.

```sh
curl -i http://127.0.0.1:8080/scenarios/agent-allow
curl -i http://127.0.0.1:8080/scenarios/agent-deny
```

Point to the response line and body. The matching grant produces HTTP `200` and the sample document. The mismatched scope produces HTTP `403` and the document stays behind the gateway. As a check on privilege, ask whether matching delegation would give Devon access to the IAM runbook. His underlying access check still fails.

**42–45 min.** Show how the gateway treats a missing or invalid decision differently from a policy denial. If time permits, stop OPA in its own terminal, re-run `agent-allow`, and point to HTTP `503`. Restart OPA afterward if you will take demo questions. The gateway withholds the document for either `403` or `503`.

**Fallback.** If setup stalls, use the same fixtures with the CLI. Expect `true` then `false`. Use the saved HTTP output from rehearsal to show the separate enforcement step, then finish the demo by minute 45.

```sh
opa eval -d policy -d data -d fixtures -f raw \
  'data.iam.documents.allow with input as data.scenarios["agent-allow"]'
opa eval -d policy -d data -d fixtures -f raw \
  'data.iam.documents.allow with input as data.scenarios["agent-deny"]'
```

**Transition.** “Our gateway called OPA directly. Here are two existing integrations where the same responsibilities show up.”

## 45–53 min | Show where teams already use OPA (slides 12–13)

**45–49 min, Envoy.** Follow an HTTP request for `GET /documents/iam-runbook`. Envoy's HTTP `ext_authz` filter sends request context over gRPC to the OPA-Envoy plugin. Point to `cluster_name: opa_authz` in the excerpt. It names the separately configured authorization service cluster. The plugin evaluates its configured policy. Envoy forwards an authorized request to the service or blocks a denied one. To evaluate caller or team information, the integration needs a verified identity source and the corresponding policy input mapping. See the [OPA-Envoy plugin overview](https://www.openpolicyagent.org/docs/envoy), [Envoy external authorization filter](https://www.envoyproxy.io/docs/envoy/latest/configuration/http/http_filters/ext_authz_filter), and [repo walkthrough](../docs/integrations.md).

**49–53 min, Gatekeeper.** Follow a Namespace create for `iam-workshop` with no `owner` label. The Kubernetes API server invokes Gatekeeper's validating admission webhook. The existing `K8sRequiredLabels` template defines the rule. The constraint selects Namespace resources, supplies `owner` as the required label, and sets the enforcement action to `deny`. Gatekeeper reports a denial and the API server rejects the create. Explain that Kubernetes authenticates and authorizes the API operation before admission evaluates the proposed object. See [OPA for Kubernetes admission](https://www.openpolicyagent.org/docs/kubernetes), [How to use Gatekeeper](https://open-policy-agent.github.io/gatekeeper/website/docs/howto/), and the [repo walkthrough](../docs/integrations.md).

**Transition.** “Pick a request your team handles today. Where would you put the decision and what facts would it depend on?”

## 53–60 min | Q&A (slide 14)

Spend the first four minutes mapping one request from the team. Write down the caller, action, resource, trusted issuer or source for each policy input, policy owner, and component that enforces the answer. Take three minutes for remaining questions. Close by pointing people to the [seven-day practice guide](../docs/study-guide.md).

| Likely question | Suggested answer |
| --- | --- |
| Where does OPA fit with our identity provider? | Keep authentication with the identity system. Have the trusted integration validate identity and assemble policy input. OPA evaluates authorization policy and the integration enforces the outcome. |
| Who should own the policy? | Ask which team owns the access rule and which team owns the application that enforces it. Agree on a review path for policy, input contract changes, and allow and deny test cases. |
| Can an agent grant itself access? | The gateway derives the agent identity and delegation from trusted sources. In this example the grant must match the user, agent, action, and document, and the user's ordinary access checks must still pass. |
| What happens when OPA times out? | This demo withholds the document and returns `503`. Agree on failure behavior and ownership for each enforcement point. Treat a policy deny and an unavailable decision as distinct operational signals. |
| What about stale groups or a revoked grant? | The trusted delegation source or gateway checks expiration and revocation before sending a grant to OPA. Agree how the gateway learns about changes to grants and group membership. The sample Rego checks grant fields and denies when a matching grant is absent. |
| What should we log? | Start with a decision or request ID, policy revision, and outcome. Agree which identity and resource fields are needed for review and which data the service must redact. |
