# OPA for IAM teams

Learn Open Policy Agent through employee salary authorization and an AI agent acting on a user's behalf. Start with a Rego decision, then see a gateway enforce it over HTTP.

## Quick start

The IAM team presentation uses **OPA 1.23.3 and Rego v1**. The CLI examples need only OPA. The gateway also uses Python 3.9 or newer and `curl`. [OPA 1.23.3 release and downloads](https://github.com/open-policy-agent/opa/releases/tag/v1.23.3) · [OPA installation guide](https://www.openpolicyagent.org/docs#1-download-opa)

From the repository root, create `.tools/bin` and save the OPA 1.23.3 release binary for your platform as `.tools/bin/opa-1.23.3`. On macOS or Linux run `chmod +x .tools/bin/opa-1.23.3` once and check the version with `.tools/bin/opa-1.23.3 version`. Project-local binaries are ignored by Git. The earlier Rego deep dive uses `.tools/bin/opa` for its OPA 1.23.2 exercises.

```sh
.tools/bin/opa-1.23.3 eval -d policy -d data -d fixtures -f raw \
  'data.iam.documents.allow with input as data.scenarios["direct-allow"]'
```

Expect `true`. Try `direct-deny`, `agent-allow`, or `agent-deny` in the same query. Use [the four fixtures](fixtures/scenarios.json) to see which input fields changed. The [Rego policy](policy/documents.rego) looks up the employee and document in the [fictional directory](data/directory.json).

```sh
.tools/bin/opa-1.23.3 fmt --fail --list policy
.tools/bin/opa-1.23.3 check --strict policy
.tools/bin/opa-1.23.3 test --fail-on-empty -v policy data fixtures
python3 -B -m unittest discover -s tests -v
```

The Python tests use local loopback ports. The policy tests run entirely in the OPA CLI.

## Learn and present

- [Original presentation references](references/README.md) with links to the three source PDFs.
- [Seven-day study guide](docs/study-guide.md) with exercises and rehearsal checkpoints.
- [Salary authorization walkthrough](iam-examples/README.md) with self-read, manager-read, and denied requests from the presentation.
- [Local demo runbook](demo/README.md) with commands, expected outcomes, and a CLI fallback.
- [Envoy and Gatekeeper walkthroughs](docs/integrations.md) showing two integration patterns.
- [Editable PowerPoint deck](presentation/opa-for-iam-teams.pptx) and [timed speaker notes](presentation/speaker-notes.md) for the one-hour session.

## Rego language deep dive

Use the [full Rego v1 presentation](presentation/rego-deep-dive-v1.pptx), [speaker notes](presentation/rego-deep-dive-notes.md) and [hands-on labs](deep-dive/README.md) to study the language in detail. The material uses original IAM examples for policy evaluation, rules and functions, collections, joins, modular policies, negation, and structured outcomes. It follows the topics introduced in Torin Sandall’s [Rego Deep Dive](https://www.slideshare.net/slideshow/rego-deep-dive/96644608) and uses the [current OPA policy language reference](https://www.openpolicyagent.org/docs/policy-language).

Run all three policy suites together from the repository root:

```sh
.tools/bin/opa-1.23.3 test --fail-on-empty policy data fixtures deep-dive/policy deep-dive/data iam-examples/policy iam-examples/data
```
