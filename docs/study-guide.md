# One week to prepare the OPA IAM workshop

Work from the repository root with OPA 1.23.3, Python 3, and `curl`. Use the [README](../README.md) for setup. Set aside about 30 minutes each day through Day 5, a full hour on Day 6, and 30 minutes for the final checks. The [editable deck](../presentation/opa-for-iam-teams.pptx), [speaker notes](../presentation/speaker-notes.md), and [demo runbook](../demo/README.md) are the presentation materials.

## Day 1 · Trace an authorization decision

Run the direct allow fixture and read the request and policy side by side.

```sh
.tools/bin/opa-1.23.3 version
.tools/bin/opa-1.23.3 eval -d policy -d data -d fixtures -f raw \
  'data.iam.documents.allow with input as data.scenarios["direct-allow"]'
```

Expect OPA version `1.23.3` and the decision `true`. Open [the scenarios](../fixtures/scenarios.json), [the directory](../data/directory.json), and [the policy](../policy/documents.rego). Find Maya (`maya`), her IAM team assignment, and `iam-runbook`. On paper, draw a flow with three boxes and annotate each box with what it owns.

**Checkpoint.** In 30 seconds, explain that an identity system authenticates Maya, the application or gateway supplies request context, OPA combines that input with policy and directory data, and the application or gateway acts on the boolean decision.

## Day 2 · Predict default deny

Copy the direct allow input to a temporary file and remove its `action` field. Predict what happens before evaluating the edited fixture.

```sh
exercise_dir=$(mktemp -d)
python3 - "$exercise_dir/input.json" <<'PY'
import json
import sys
from pathlib import Path

scenarios = json.loads(Path("fixtures/scenarios.json").read_text())["scenarios"]
request = scenarios["direct-allow"]
del request["action"]
Path(sys.argv[1]).write_text(json.dumps(request))
PY
.tools/bin/opa-1.23.3 eval -d policy -d data -i "$exercise_dir/input.json" -f raw \
  'data.iam.documents.allow'
.tools/bin/opa-1.23.3 test --fail-on-empty -v policy data fixtures
```

Expect `false` for the edited request and a passing Rego test suite. The missing action prevents the request from satisfying an allow rule, so `default allow := false` supplies the decision. A test that expects `false` passes when the policy denies as expected.

**Checkpoint.** Explain how the test for a denied request can pass. Point to the default in the policy and say which required input you removed.

## Day 3 · Explain a direct allow and deny

Compare the two direct fixtures and the corresponding directory records. Predict the result of switching Maya to Devon (`devon`) while keeping the document and action fixed.

```sh
.tools/bin/opa-1.23.3 eval -d fixtures -f pretty \
  '[data.scenarios["direct-allow"], data.scenarios["direct-deny"]]'
.tools/bin/opa-1.23.3 eval -d data -f pretty \
  '[data.directory.users.maya, data.directory.users.devon, data.directory.documents["iam-runbook"]]'
.tools/bin/opa-1.23.3 eval -d policy -d data -d fixtures -f raw \
  'data.iam.documents.allow with input as data.scenarios["direct-deny"]'
.tools/bin/opa-1.23.3 eval -d policy -d data -d fixtures -f raw \
  'data.iam.documents.allow with input as object.union(data.scenarios["direct-allow"], {"document": "iam-draft"})'
```

Both evaluations return `false`. Devon is in Operations, so the first request fails the team check for `iam-runbook`. The second request puts Maya back in the caller role and requests IAM's `iam-draft`. It passes the team check and fails the document approval check.

**Checkpoint.** Point to the policy lines and the directory entries that explain the two denials. Practice making the caller change on screen using the two fixtures. Then run the [salary authorization walkthrough](../iam-examples/README.md) and predict the result for self, manager, and unrelated employee before evaluating.

## Day 4 · Run the delegated agent through the gateway

Start OPA and the demo gateway in separate terminals. Use a third terminal for the two requests. Each command starts from the repository root.

```sh
# Terminal 1
.tools/bin/opa-1.23.3 run --server --addr=127.0.0.1:8181 policy data
```

```sh
# Terminal 2
python3 -B demo/gateway.py
```

```sh
# Terminal 3
curl -i http://127.0.0.1:8080/scenarios/agent-allow
curl -i http://127.0.0.1:8080/scenarios/agent-deny
.tools/bin/opa-1.23.3 eval -d fixtures -f pretty \
  '[data.scenarios["agent-allow"], data.scenarios["agent-deny"]]'
```

Expect HTTP `200` with the sample document, then HTTP `403` with the document withheld. The actor is `research-assistant`, acting for Maya. Both requests try to read `iam-runbook`. Change only `delegation.document` from `iam-runbook` to `operations-handbook` and the policy denies the same tool call. The gateway uses the scenario label to look up the complete synthetic request on the server side.

Stop OPA with `Ctrl-C` in Terminal 1 and repeat the first `curl` with the gateway still running. Expect HTTP `503` with the document withheld. Stop the gateway in Terminal 2 when you're finished, then run its automated tests.

```sh
python3 -B -m unittest discover -s tests -v
```

**Checkpoint.** Reproduce `200`, `403`, and `503`. Explain where the gateway would obtain the authenticated user and agent identities and verified delegation in a real service. The simulated agent uses a deterministic tool request and needs no model credentials.

## Day 5 · Place OPA in an existing stack

Read the [integration walkthroughs](integrations.md). Follow `GET /documents/iam-runbook` through Envoy for Maya and then Devon. Follow a Kubernetes `CREATE` for a Namespace without an `owner` label through Gatekeeper, then predict what changes when the label is present.

**Checkpoint.** For each integration, name the evaluated input, the component that makes the decision, and the component that enforces it. Envoy sends a gRPC authorization check to the OPA–Envoy plugin and enforces its response. Gatekeeper evaluates the admission request against a Constraint and returns a webhook response that the Kubernetes API server enforces.

Practice answering these questions in one or two sentences each.

| Likely IAM question | Practice answer |
| --- | --- |
| Where do SSO and group membership fit? | The identity system authenticates the requester. The application can obtain group membership from a verified token or an authoritative directory and supply it to policy evaluation. |
| Who owns the policy? | Agree on ownership for each rule and input. For example, the document owner defines who may read the document, IAM maintains identity and group semantics, and the application team owns the enforcement point and maintains its contract with the policy. |
| Can an agent use its own identity to read a document? | In this demo, both user access and delegation must allow the action. The grant binds the specific user, agent, action, and document. A grant for another document or a user without direct access still yields a denial. |
| What happens if OPA is unavailable? | The demo gateway withholds the document and returns `503`. It returns `403` when an evaluated policy explicitly denies. For a real service, the policy and application owners agree on how to handle unavailable decisions and record that outcome separately from policy denials. |
| How could we investigate a decision later? | Correlate the application request and the policy decision using a request or decision ID. Record the policy version and approved decision context. Apply redaction to tokens, document contents, and other sensitive fields. |

## Day 6 · Rehearse with the timer and practice the fallback

Run the full presentation using the [speaker notes](../presentation/speaker-notes.md). Start the gateway and OPA as on Day 4. Capture both HTTP responses from a successful rehearsal so you can show the audience the result even if the live gateway is unavailable.

```sh
capture_dir=$(mktemp -d)
curl -isS http://127.0.0.1:8080/scenarios/agent-allow > "$capture_dir/agent-allow.txt"
curl -isS http://127.0.0.1:8080/scenarios/agent-deny > "$capture_dir/agent-deny.txt"
head -n 1 "$capture_dir/agent-allow.txt" "$capture_dir/agent-deny.txt"
```

Expect `200` and `403` on the two status lines. Open both capture files and keep them available for the presentation. Rehearse the CLI fallback even if the gateway succeeds.

```sh
.tools/bin/opa-1.23.3 eval -d policy -d data -d fixtures -f raw \
  'data.iam.documents.allow with input as data.scenarios["agent-allow"]'
.tools/bin/opa-1.23.3 eval -d policy -d data -d fixtures -f raw \
  'data.iam.documents.allow with input as data.scenarios["agent-deny"]'
```

Expect `true` and `false`. Show the captured HTTP responses to connect the two booleans to what the gateway does.

**Checkpoint.** Start the salary walkthrough by minute 19 and the document and delegated agent demo by minute 32. Finish the demo by minute 46, finish the integration walkthroughs by minute 53, and leave the final seven minutes for ownership and Q&A.

## Day 7 · Verify from a fresh checkout

Clone the committed workshop revision into a separate directory. Start from the original checkout with the workshop branch checked out. The symbolic link reuses its project-local OPA binary, since the binary is omitted from Git.

```sh
workshop_source=$PWD
rehearsal_dir=$(mktemp -d)
git clone "$workshop_source" "$rehearsal_dir/workshop"
cd "$rehearsal_dir/workshop"
mkdir -p .tools/bin
ln -s "$workshop_source/.tools/bin/opa-1.23.3" .tools/bin/opa-1.23.3
.tools/bin/opa-1.23.3 version
.tools/bin/opa-1.23.3 test --fail-on-empty -v policy data fixtures iam-examples/policy iam-examples/data
python3 -B -m unittest discover -s tests -v
```

Expect OPA `1.23.3` and two passing suites. Run `direct-allow` from Day 1, `direct-deny` from Day 3, and the two agent fixtures from Day 6. Expect `true`, `false`, `true`, and `false` in that order. Re-run both gateway requests from Day 4 and confirm `200` with the document and `403` with the document withheld. Open the deck and speaker notes in your presentation setup and confirm you can access the saved HTTP responses offline.

**Checkpoint.** Start with an empty terminal and reproduce the allow and deny without editing any files. Close the gateway and OPA after the final check so the demo ports are ready for the session.
