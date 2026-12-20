# Speaker notes for Open Policy Agent for IAM teams

60-minute beginner workshop for cybersecurity IAM staff. The salary directory, documents, people and simulated agent are fictional. All exercises run locally without model credentials or cloud infrastructure.

## Before the session

- Open [the slides](opa-for-iam-teams.pptx), the [salary walkthrough](../iam-examples/slide-contract.md), and the [gateway runbook](../demo/README.md).
- Follow the root README to install the project-local OPA 1.23.3 binary. From the repo root run `.tools/bin/opa-1.23.3 version`. All commands below use that binary. OPA 1.x uses Rego v1 syntax.
- Rehearse the tests and HTTP flows using the commands below. Open three large-font terminals and keep saved HTTP outputs nearby as a fallback.
- Open the salary policy and directory, the document policy, fixtures and gateway implementation in an editor.
- Time handoffs: foundations 0–8, APIs and operations 8–19, salary 19–32, local demo 32–46, integrations 46–53, ownership and Q&A 53–60.

## 01. Open Policy Agent for IAM teams (0–1 min)

- Ask what a successful login tells us about access to a salary or runbook. The fictional lab uses local fixtures.

Sources

- Open Policy Agent.pdf, p. 1

## 02. Where authorization becomes difficult (1–3 min)

- Ask why Alice might see Bob’s salary but Carol should not. Collect a concrete IAM example.

Sources

- Open Policy Agent.pdf, pp. 5–7, 28

## 03. OPA evaluates policy as a separate component (3–4 min)

- OPA is a policy decision point. It can support authorization, admission checks and other policy decisions.

Sources

- Open Policy Agent.pdf, pp. 3–5
- https://www.cncf.io/projects/open-policy-agent/
- https://www.openpolicyagent.org/docs/

## 04. The service asks OPA before the read (4–6 min)

- Trace Alice’s request. Introduce PEP (policy enforcement point) and PDP (policy decision point) using the diagram.

Sources

- Open Policy Agent.pdf, pp. 6–8
- https://www.openpolicyagent.org/docs/integration

## 05. Policy, data and input determine the answer (6–8 min)

- This is the finished policy. Later we will remove manager access temporarily to see why Alice needs a second rule.

- Walk the request, query and answer. Alice’s manager relationship is reference data. A service can ask a different decision question.

Sources

- Open Policy Agent.pdf, pp. 7–13
- https://www.openpolicyagent.org/docs/policy-language

## 06. A decision is a JSON REST exchange (8–10 min)

- The service asks OPA a question using POST. The GET inside the JSON describes what Alice wants to do. Ask which value lets the service release the salary.

- Explain HTTP method versus resource operation. OPA returns an envelope; the service reads result. Use the salary endpoint after starting the complete stage.

If demonstrating the REST exchange start the salary server in its own terminal, then query from another. Stop it before the document gateway demonstration so port 8181 is free.

```sh
.tools/bin/opa-1.23.3 run --server --addr=127.0.0.1:8181 iam-examples/policy iam-examples/data
curl -sS -H 'Content-Type: application/json' \
  -d '{"input":{"method":"GET","path":["salary","bob"],"user":"alice"}}' \
  http://127.0.0.1:8181/v1/data/iam/salary/allow
```

Expect `{"result":true}` (formatting may differ). OPA's result envelope is separate from the salary service's HTTP status. An undefined decision produces HTTP 200 without a result, whereas errors may produce non-200 responses.

Sources

- Rego Deep Dive.pdf, pp. 6–13
- https://www.openpolicyagent.org/docs/rest-api

## 07. HTTP 200 can carry different decisions (10–12 min)

- Cover the answers and ask whether HTTP 200 alone is enough. In this example the service needs an explicit Boolean true. An empty object has no result.

- Read true, false and absent result. A structured object is hypothetical. A transport error is distinct from a deny; the caller chooses failure behavior. The repository also has a working structured decision in the separate Rego deep dive. Run `.tools/bin/opa-1.23.3 eval -d deep-dive/policy -d deep-dive/data -i deep-dive/input/checkout.json -f raw data.iam.lesson.decision` if attendees want to see an object result. It returns allow, permissions and team.

Sources

- Rego Deep Dive.pdf, pp. 8–9, 68
- https://www.openpolicyagent.org/docs/rest-api
- https://www.openpolicyagent.org/docs/operations

## 08. Where the decision engine runs (12–14 min)

- Sidecar offers local network calls; central service adds a network dependency and shared scaling. Go SDK embedding integrates evaluation into the process. Each deployment still needs policy updates and telemetry.

Sources

- OPA APIs and Use Case Survey.pdf, pp. 7–8, 39
- https://www.openpolicyagent.org/docs/integration
- https://www.openpolicyagent.org/docs/deploy/k8s

## 09. Distribute policy and observe its use (14–16 min)

- Bundles contain policy and data. OPA pulls and activates bundles when configured. Status reports activation state; decision logs help investigations. Discuss retention and masking sensitive fields.

Sources

- OPA APIs and Use Case Survey.pdf, pp. 7–9
- https://www.openpolicyagent.org/docs/management-bundles
- https://www.openpolicyagent.org/docs/management-status
- https://www.openpolicyagent.org/docs/management-decision-logs

## 10. Trust begins before the OPA call (16–19 min)

- Show where user-controlled claims could bypass policy if trusted blindly. Authentication, freshness, revocation and input validation belong to the surrounding design. Demonstrate CLI workflow in notes.

From the repo root, show the available operations. Use the exact binary from setup.

```sh
.tools/bin/opa-1.23.3 version
.tools/bin/opa-1.23.3 check iam-examples/policy
.tools/bin/opa-1.23.3 fmt iam-examples/policy/salary.rego
```

`check` validates policy, `fmt` prints standardized formatting, `eval` queries, `test` executes tests, and `run --server` serves decisions.

Sources

- https://www.openpolicyagent.org/docs/integration
- https://www.openpolicyagent.org/docs/policy-testing
- https://www.openpolicyagent.org/docs/cli

## 11. Start with an access rule in plain language (19–21 min)

- Ask for two predictions. Who should have access under the business rule? Who would pass if the only check were ownership?

- Introduce the fictional directory. Ask for predicted results before opening code. Bob and Alice are employees, Carol has no manager relationship to Bob.

Sources

- Open Policy Agent.pdf, pp. 28–30
- iam-examples/slide-contract.md

## 12. Represent an authenticated request as JSON (21–23 min)

- Read input.user as “who is asking?” and input.path as “whose salary?” Both answers are Bob. Ask which field would change if Alice made the request.

- Open self.json. Teach lookup and equality comparison. Demonstrate the exact two-segment salary path.

Sources

- Rego Deep Dive.pdf, pp. 16–19
- iam-examples/input/self.json
- https://www.openpolicyagent.org/docs/policy-language

## 13. Build a self-service rule (23–25 min)

- Start with default allow := false. Read “if” as “when”. For Bob, valid_request(input.user) checks the path against ["salary", "bob"]. The helper also requires GET and both IDs in the directory. Open iam-examples/stages/self-only.rego for its full definition.

- Read the exact self-only stage. valid_request is a rule with an argument. All expressions must succeed, and default false gives a defined fallback.

Sources

- Open Policy Agent.pdf, pp. 31–35
- Rego Deep Dive.pdf, pp. 20–34
- iam-examples/stages/self-only.rego

## 14. With the self-only rule, Alice is denied (25–27 min)

- Alice is authenticated. Her own path would end in alice, but the request ends in bob. The self check fails and the default gives false. Ask what extra fact would justify access.

- Run the self-only examples from the notes. Bob targets himself; Alice targets Bob. Without the manager branch Alice is denied.

Run the self-only stage twice. Have attendees identify the changed field first.

```sh
.tools/bin/opa-1.23.3 eval -d iam-examples/stages/self-only.rego -d iam-examples/data \
  -i iam-examples/input/self.json -f raw data.iam.salary.allow
# true
.tools/bin/opa-1.23.3 eval -d iam-examples/stages/self-only.rego -d iam-examples/data \
  -i iam-examples/input/manager/manager.json -f raw data.iam.salary.allow
# false
```

Sources

- Open Policy Agent.pdf, pp. 32–35
- iam-examples/slide-contract.md

## 15. Add manager access using directory data (27–30 min)

- Keep the request unchanged. The path selects Bob. His managers are Alice and Fred. The expression input.user in data.salary_directory[employee].managers now succeeds. Either allow rule can grant access. Show the complete rule in iam-examples/policy/salary.rego.

- Open directory.json and salary.rego. some introduces candidate employees. valid_request selects the target. Membership checks that Alice is one of Bob’s managers. Two independent allow bodies are alternatives.

Sources

- Open Policy Agent.pdf, pp. 36–39
- Rego Deep Dive.pdf, pp. 27–28, 42–44
- iam-examples/policy/salary.rego

## 16. Test all three outcomes (30–32 min)

- Have the audience explain each result before running it. Bob qualifies as owner, Alice as manager, and Carol as neither. Ask whether a POST would pass either rule.

- Run complete-stage evaluations and opa test. Ask for one extra negative case: an unknown user, a non-GET operation or malformed path.

Run the complete stage and show why Alice's manager branch makes a difference. These commands were verified with OPA 1.23.3.

```sh
.tools/bin/opa-1.23.3 eval -d iam-examples/policy -d iam-examples/data \
  -i iam-examples/input/self.json -f raw data.iam.salary.allow
# true
.tools/bin/opa-1.23.3 eval -d iam-examples/policy -d iam-examples/data \
  -i iam-examples/input/manager/manager.json -f raw data.iam.salary.allow
# true
.tools/bin/opa-1.23.3 eval -d iam-examples/policy -d iam-examples/data \
  -i iam-examples/input/manager/manager.json -f raw data.iam.salary.self_read
# false
.tools/bin/opa-1.23.3 eval -d iam-examples/policy -d iam-examples/data \
  -i iam-examples/input/denied/denied.json -f raw data.iam.salary.allow
# false
.tools/bin/opa-1.23.3 test --fail-on-empty -v iam-examples/policy iam-examples/data
# PASS: 11/11
```

Sources

- iam-examples/slide-contract.md
- https://www.openpolicyagent.org/docs/policy-testing

## 17. Reuse the same model for IAM documents (32–34 min)

- Both users ask to read iam-runbook. It is approved and belongs to IAM. Maya matches that team. Devon belongs to Operations. Ask whether Maya can read iam-draft. It fails the approval check.

- Show policy/documents.rego and directory.json. Maya is IAM and Devon is Operations. The same request can produce different outcomes.

If time permits, compare the direct outcomes on the CLI before the HTTP demo.

```sh
.tools/bin/opa-1.23.3 eval -d policy -d data -d fixtures -f raw \
  'data.iam.documents.allow with input as data.scenarios["direct-allow"]'
.tools/bin/opa-1.23.3 eval -d policy -d data -d fixtures -f raw \
  'data.iam.documents.allow with input as data.scenarios["direct-deny"]'
.tools/bin/opa-1.23.3 test --fail-on-empty -v policy data fixtures
```

Expect true, false, and 13/13 passing document tests. The directory is keyed by the fictional employee and document IDs.

Sources

- policy/documents.rego
- data/directory.json

## 18. An agent adds a delegation check (34–36 min)

- The agent is a fixture in this lab. In production the harness or gateway verifies caller/agent identities and obtains a verified grant before policy evaluation.

Sources

- https://www.openpolicyagent.org/docs/agent-tool-calling
- demo/README.md
- policy/documents.rego

## 19. How Rego checks the agent’s grant (36–38 min)

- Read the left rule as AND. The user needs ordinary access and the agent needs matching delegation.
- Compare research-assistant, maya, read and iam-runbook with the grant. Only the final comparison fails for agent-deny. The default is false.
- The gateway must verify the source and validity of the grant. These fixtures only demonstrate field matching.

- The research-assistant agent requests iam-runbook for Maya. Read the conditions together as AND. Maya must have access and the grant must match the user, agent, action and document. A grant for operations-handbook fails the last comparison.

- Trace both allow branches. Show user, agent, action and document grant equality conditions. Gateway or trusted delegation service performs expiration and revocation checks.

The stored grant intentionally has no signature, expiry, or revocation metadata. The policy checks equality of fields and relies on the gateway or trusted delegation system to supply a currently valid grant. The simulated request cannot assert an arbitrary grant because the route looks up a known server-side scenario ID. In production protect the decision endpoint, verify grant and credential provenance, and evaluate freshness according to the application contract.

Sources

- policy/documents.rego
- fixtures/scenarios.json

## 20. How the gateway enforces OPA’s decision (38–42 min)

- The URL selects a trusted server-side fixture. ask_opa posts it under input to /v1/data/iam/documents/allow.
- ask_opa returns None on a timeout, an HTTP error or a missing or non-Boolean result. Follow the else branch.
- Run OPA and the gateway in separate terminals. Use a third terminal for curl.

- Start local OPA then gateway in separate terminals. Run the direct scenarios first. Ask for a prediction for the agent cases before curl.

Run each command from the repository root in the indicated terminal. See [gateway runbook](../demo/README.md).

```sh
# Terminal 1
.tools/bin/opa-1.23.3 run --server --addr=127.0.0.1:8181 policy data
# Terminal 2
python3 -B demo/gateway.py
# Terminal 3
curl -i http://127.0.0.1:8080/scenarios/direct-allow
curl -i http://127.0.0.1:8080/scenarios/direct-deny
curl -i http://127.0.0.1:8080/scenarios/agent-allow
curl -i http://127.0.0.1:8080/scenarios/agent-deny
```

Expected HTTP statuses are 200, 403, 200, and 403. The two successful responses contain the fictional runbook. The denied responses contain only the error. Ask what happens if Devon presents a matching grant. His ordinary team check still fails.

Sources

- demo/README.md
- demo/gateway.py
- fixtures/scenarios.json

## 21. One grant field changes the result (42–46 min)

- Ask whether changing the grant changes what Maya herself may read. It only changes what the agent may do for her. A 503 means the gateway could not obtain a decision.

- Show 200 with document and 403 without it. Stop OPA, retry agent-allow, and show 503 with no content. Restart OPA for questions if needed.

Stop only OPA using Ctrl+C in terminal 1. In terminal 3 repeat `curl -i http://127.0.0.1:8080/scenarios/agent-allow`. Expect HTTP 503 and no document. Restart OPA if needed for questions. Stop both processes when finished.

If ports or setup fail, show the CLI fallback with the same fixtures and use the saved HTTP rehearsal outputs:

```sh
for scenario in direct-allow direct-deny agent-allow agent-deny; do
  printf '%s ' "$scenario"
  .tools/bin/opa-1.23.3 eval -d policy -d data -d fixtures -f raw \
    "data.iam.documents.allow with input as data.scenarios[\"$scenario\"]"
done
```

Expected values are true, false, true, false. The real enforcement step remains the gateway.

Sources

- demo/README.md
- demo/gateway.py
- fixtures/scenarios.json

## 22. Kubernetes admission with Gatekeeper (46–48 min)

- Show Kubernetes API server calling validating admission webhook. Gatekeeper evaluates required owner label constraint. API server rejects the Namespace create.

Open [integration walkthrough](../docs/integrations.md). Point to the `K8sRequiredLabels` ConstraintTemplate and the constraint selecting Namespaces, setting required label `owner` and enforcement action `deny`. These are illustrative integration examples. The workshop performs no live cluster deployment.

Sources

- Open Policy Agent.pdf, pp. 42–44
- OPA APIs and Use Case Survey.pdf, pp. 14–18
- https://www.openpolicyagent.org/docs/kubernetes
- docs/integrations.md

## 23. API authorization with Envoy (48–50 min)

- OPA-Envoy implements the gRPC external authorization API. Envoy forwards on allow or responds with rejection. Explain trusted JWT validation and mapping.

Open [integration walkthrough](../docs/integrations.md) and point to the separately configured `opa_authz` cluster referenced by Envoy's `ext_authz` filter. The plugin serves the gRPC external authorization API. A verified JWT or other trusted identity source needs an explicit mapping into policy context. The workshop performs no live Envoy deployment.

Sources

- Open Policy Agent.pdf, pp. 47–51
- https://www.openpolicyagent.org/docs/envoy
- docs/integrations.md

## 24. The decision pattern transfers to CI (50–51 min)

- Explain Terraform plan JSON as input. An organization can decide whether a change meets constraints or requires approval. Do not imply a specific deployed customer.

Sources

- OPA APIs and Use Case Survey.pdf, pp. 24–27
- https://www.openpolicyagent.org/docs/

## 25. Tools for writing and distributing policy (51–53 min)

- Try a synthetic input in the Playground. Keep sensitive IAM data local.
- Regal checks Rego source. Conftest checks configuration against policy. OCP builds and publishes bundles that OPA instances can load.

Sources

- https://play.openpolicyagent.org/
- https://www.openpolicyagent.org/projects/regal
- https://www.conftest.dev/
- https://github.com/open-policy-agent/opa-control-plane

## 26. Where does a Java application evaluate policy? (53–54 min)

- Ask where a new policy version must arrive. In the first case OPA loads the policy. In the second, the application must load the updated module.
- Gatekeeper handles Kubernetes admission and Envoy can call OPA through external authorization. These Java options apply when the application itself makes the check.

Sources

- https://github.com/open-policy-agent/opa-java
- https://github.com/open-policy-agent/opa-java-wasm
- https://www.openpolicyagent.org/docs/wasm

## 27. Define the policy responsibilities first (54–56 min)

- Ask the audience to nominate a real request. Record policy owner, PEP owner, trusted identity/resource source, decision contract and failure behavior. Discuss data freshness and log redaction.

Sources

- https://www.openpolicyagent.org/docs/operations
- https://www.openpolicyagent.org/docs/management-decision-logs

## 28. Questions and next steps (56–60 min)

- Ask the team to predict one new denied request. Close by sharing the repository study guide, salary examples and official docs.

Likely questions:

- How does the identity provider fit? Authenticate the subject upstream, validate identity in the integration, derive trusted policy context, evaluate with OPA, then enforce in the application.
- Who owns the rule? Agree on owners for the access policy and the integration contract. Review both and test positive and negative cases.
- Can an agent grant itself access? No. The grant comes from a verified authority and must match the ordinary user access check.
- What happens on timeout? The local gateway returns 503 and withholds content. Set failure behavior per enforcement point.
- How do stale groups and revoked grants change access? Define update and revocation propagation to the policy data or trusted sender.
- What should we log? Decision/request ID, policy revision and outcome when available. Define retention and redact sensitive input.

Sources

- docs/study-guide.md
- iam-examples/slide-contract.md
- https://www.openpolicyagent.org/docs/
