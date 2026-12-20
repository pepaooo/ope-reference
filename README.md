# OPA for IAM teams

Learn Open Policy Agent by deciding whether an employee or an AI agent acting on the employee's behalf can read a fictional document. Start with the Rego decision, then see a gateway enforce it over HTTP.

## Quick start

From the repository root, check `opa version`. The examples were verified with **OPA 1.23.2**, the latest stable release when built. The CLI example needs only OPA. The gateway also uses Python 3.9 or newer and `curl`. [OPA 1.23.2 release and downloads](https://github.com/open-policy-agent/opa/releases/tag/v1.23.2) · [OPA installation guide](https://www.openpolicyagent.org/docs#1-download-opa)

To use a project-local binary on macOS or Linux, create `.tools/bin` and save the release binary for your platform as `.tools/bin/opa`. Run `chmod +x .tools/bin/opa` once, then `export PATH="$PWD/.tools/bin:$PATH"` in each demo terminal. The project-local copy is ignored by Git.

```sh
opa eval -d policy -d data -d fixtures -f raw \
  'data.iam.documents.allow with input as data.scenarios["direct-allow"]'
```

Expect `true`. Try `direct-deny`, `agent-allow`, or `agent-deny` in the same query. Use [the four fixtures](fixtures/scenarios.json) to see which input fields changed. The [Rego policy](policy/documents.rego) looks up the employee and document in the [fictional directory](data/directory.json).

```sh
opa fmt --fail --list policy
opa check --strict policy
opa test --fail-on-empty -v policy data fixtures
python3 -B -m unittest discover -s tests -v
```

The Python tests use local loopback ports. The policy tests run entirely in the OPA CLI.

## Learn and present

- [Original presentation references](references/README.md) for later review.
- [Seven-day study guide](docs/study-guide.md) with exercises and rehearsal checkpoints.
- [Local demo runbook](demo/README.md) with commands, expected outcomes, and a CLI fallback.
- [Envoy and Gatekeeper walkthroughs](docs/integrations.md) showing two integration patterns.
- [Editable PowerPoint deck](presentation/opa-for-iam-teams.pptx) and [timed speaker notes](presentation/speaker-notes.md) for the one-hour session.

## Rego language deep dive

Use the [full Rego v1 presentation](presentation/rego-deep-dive-v1.pptx), [speaker notes](presentation/rego-deep-dive-notes.md) and [hands-on labs](deep-dive/README.md) to study the language in detail. The material uses original IAM examples for policy evaluation, rules and functions, collections, joins, modular policies, negation, and structured outcomes. It follows the topics introduced in Torin Sandall’s [Rego Deep Dive](https://www.slideshare.net/slideshow/rego-deep-dive/96644608) and uses the [current OPA policy language reference](https://www.openpolicyagent.org/docs/policy-language).

Run both sets of policy tests together from the repository root:

```sh
.tools/bin/opa test --fail-on-empty policy data fixtures deep-dive/policy deep-dive/data
```
