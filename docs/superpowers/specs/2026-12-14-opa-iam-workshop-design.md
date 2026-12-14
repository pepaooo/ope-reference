# OPA for IAM teams: From API access to AI agent delegation

## Goal and constraints

Prepare a one-hour presentation for an internal cybersecurity team that works mainly in IAM and is new to Open Policy Agent. The presenter has read about Rego and has one week to practice. The session should leave the team able to identify where OPA could sit in their architecture and explain the inputs, the decision, and who enforces it. The presenter should be able to demonstrate an allow and a deny, explain the difference, and rerun both from a fresh checkout.

Keep the session at an introductory level. The presenter runs the commands during the talk. Attendees can follow on screen and use the repo afterward for practice. Cover the tradeoffs of policy ownership, trusted input, and unavailable decisions in the Q&A. Leave production SSO, policy distribution, and deployment architecture for later evaluation. Use fictional identities and documents throughout.

## Approaches

- **IAM-first with an AI demo, selected.** Begin with the team's existing model of application authorization. Add a delegated AI agent to the same flow to show which additional checks the agent introduces. The AI use case gets a dedicated demo while the opening stays accessible to a team new to OPA.
- **AI-first with IAM underneath.** Start with the agent's tool request and work backward through user identity, agent identity, and resource access. This gives AI more time in the opening and requires introducing those concepts together.

## The 60-minute session

| Time | Topic | What the team should take away |
| --- | --- | --- |
| 0–8 min | Where OPA fits in IAM | The identity system authenticates. The application or gateway supplies trusted context and enforces the outcome. OPA evaluates policy and returns a decision. |
| 8–20 min | Read and run a Rego policy | Follow one JSON `input` through the policy and its reference `data`. See a default deny, an allow rule, and tests for both. |
| 20–30 min | Walk through a direct document request | See how the caller's team and the document's attributes determine access. Change one fixture and rerun the policy to explain the new decision. |
| 30–45 min | Demo a delegated AI agent request | Use the same authorization model at a document tool gateway. Keep the requester, agent, action, and document fixed. Change the delegated scope and observe the gateway change from allow to deny. |
| 45–53 min | Show where teams already use OPA | Explain how Envoy enforces request authorization with its external authorization filter and how Gatekeeper integrates with Kubernetes resource admission. Walk through one concrete request or configuration excerpt for each. |
| 53–60 min | Q&A | Discuss a possible IAM use case, who would own the policy and its inputs, and what happens when the policy engine is unavailable. |

## Demo and labs

Use a fictional internal document service across the examples. A team member can read an approved document. A request through an agent must also meet a delegation check for the identified user, agent, action, and document. Show a direct allow, a direct deny after a team or document change, an agent allow with matching delegation, and an agent deny with scope changed. Keep the displayed decision tied to the facts visible on screen.

Start with standalone Rego v1 policies, JSON inputs and data, and `opa eval` and `opa test`. Then use a small loopback HTTP gateway that passes the decision input to a local OPA server. Resolve caller and delegation context from synthetic fixtures on the gateway side. The gateway returns the sample document only when OPA returns an explicit allow. Show a policy denial as HTTP `403` and an unavailable or invalid decision as a service error with the document withheld. Explain how a production caller would obtain trusted context from its authentication and delegation flow. Use a deterministic tool request to simulate the AI agent so the demo can run without model credentials or a cloud account.

The live demo uses the local gateway and the CLI. Keep Envoy and Gatekeeper as short walkthroughs with official references and a small relevant excerpt for each. If the gateway fails during the session, use the same inputs with `opa eval` and show captured gateway output from a successful rehearsal.

## Repository deliverables

- A README with prerequisites, a first runnable command, the practice sequence, and links to the presentation and demo.
- Rego v1 policies, named JSON fixtures, and tests for direct access, delegation, missing context, and denied access. Test the gateway's handling of an unavailable policy decision.
- The local gateway, commands to reproduce the requests, expected results, and a short presenter runbook with the CLI fallback.
- An editable slide deck stored in the repo and Markdown speaker notes with the timed agenda, transitions, and likely IAM questions. Use PowerPoint as the proposed deck format so the presenter can edit it and present offline.
- Integration notes linking to the official [OPA overview](https://www.openpolicyagent.org/docs), [OPA–Envoy plugin](https://www.openpolicyagent.org/docs/envoy), and [OPA for Kubernetes admission control](https://www.openpolicyagent.org/docs/kubernetes).

## One-week practice sequence

| Day | Practice | Checkpoint |
| --- | --- | --- |
| 1 | Run the first policy and trace a request. | Explain what OPA receives, what it returns, and who acts on the result. |
| 2 | Edit a fixture and test a default-deny rule. | Predict which requests pass before running the tests. |
| 3 | Work through team membership and document attributes. | Explain one allow and one deny at the policy line that matters. |
| 4 | Add the delegated agent and run the gateway cases. | Reproduce both HTTP outcomes and explain what the gateway trusts. |
| 5 | Review Envoy and Gatekeeper and practice likely questions. | Explain what each integration evaluates and who enforces the decision. |
| 6 | Rehearse the full session with a timer. | Finish the demo by minute 45 and try the CLI fallback once. |
| 7 | Do a final run from a fresh checkout. | Verify commands, expected output, and deck access before presenting. |

The implementation can choose the exact file layout, language for the minimal gateway, and slide styling. Use the latest stable OPA release available when the examples are built and record the tested version. Choose a gateway runtime already available locally. Verify the examples from a clean checkout on the presenter’s machine before repository sync, and document the prerequisites for colleagues who use the examples afterward.
