# Live demo runbook

Start with Maya, who works in IAM. She can read the approved `iam-runbook`. The same document is outside the Operations employee's access. When `research-assistant` requests it on Maya's behalf, the policy checks Maya's access and the delegation bound to this user, agent, action, and document.

## Start the local demo

Run both commands from the repo root in separate terminals. Verify `.tools/bin/opa-1.23.3 version` reports `1.23.3` for the rehearsed setup. See the [repo README](../README.md) for the project-local binary setup.

```sh
# Terminal 1: OPA evaluates the policy (PDP).
.tools/bin/opa-1.23.3 run --server --addr=127.0.0.1:8181 policy data
```

```sh
# Terminal 2: the gateway enforces the decision (PEP).
python3 -B demo/gateway.py
```

The gateway reads the client-selected scenario ID and resolves the rest of the request from the server-side fixtures. In this demo the routes deliberately expose four preselected fictional scenarios. In a production flow the enforcement point would verify identities, obtain trusted delegation context, and mediate access to the backing document store. OPA's official agent example shows another place to enforce policy, in the harness before it executes a tool call. [OPA agent tool calling guide](https://www.openpolicyagent.org/docs/agent-tool-calling)

## Run the four requests

In a third terminal, run these individually and ask the team to predict each result before pressing Enter.

```sh
curl -i http://127.0.0.1:8080/scenarios/direct-allow
curl -i http://127.0.0.1:8080/scenarios/direct-deny
curl -i http://127.0.0.1:8080/scenarios/agent-allow
curl -i http://127.0.0.1:8080/scenarios/agent-deny
```

| Request | What the gateway sends to OPA | HTTP status |
| --- | --- | --- |
| `direct-allow` | Maya reads an approved IAM document | `200`, with the document |
| `direct-deny` | Devon from Operations requests the same document | `403`, policy denied the request |
| `agent-allow` | Maya's agent has delegation to read `iam-runbook` | `200`, with the document |
| `agent-deny` | Same user, agent, action, and document. The grant covers `operations-handbook` | `403`, policy denied the request |

Open [the policy](../policy/documents.rego) and [the scenarios](../fixtures/scenarios.json) side by side. Point to `can_read` for the employee decision, then `delegated_read` for the extra agent checks. Compare the two agent inputs and circle the only changed field, `delegation.document`.

If time permits, stop OPA with Ctrl+C in terminal 1 and rerun `agent-allow`. The gateway returns `503` and withholds the document. This distinguishes a policy denial from a missing decision. Stop the gateway with Ctrl+C when finished.

## CLI fallback

Run this from the repo root if the gateway or its ports are unavailable. It uses the same decisions and fixtures, with no running servers.

```sh
for scenario in direct-allow direct-deny agent-allow agent-deny; do
  printf '%s ' "$scenario"
  .tools/bin/opa-1.23.3 eval -d policy -d data -d fixtures -f raw \
    "data.iam.documents.allow with input as data.scenarios[\"$scenario\"]"
done
```

The CLI prints these decisions.

```text
direct-allow true
direct-deny false
agent-allow true
agent-deny false
```

Here is the gateway response body from the corresponding rehearsal cases. The allowed responses contain the fictional document. The two failure responses leave it out.

```text
agent-allow 200 {"document": {"id": "iam-runbook", "title": "IAM Access Review Runbook", "body": "Fictional example: the IAM team reviews application access every quarter."}}
agent-deny 403 {"error": "policy denied the request"}
OPA stopped 503 {"error": "policy decision unavailable"}
```
