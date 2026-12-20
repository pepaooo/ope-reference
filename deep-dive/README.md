# Rego v1 deep dive for IAM

These labs accompany the Rego language deep dive presentation. Torin Sandall's [Rego Deep Dive](https://www.slideshare.net/slideshow/rego-deep-dive/96644608) introduces the language through query evaluation, rules, functions and collections. This version uses an original identity and permissions directory and runs on OPA 1.23.2 with Rego v1 syntax. See the [current Rego reference](https://www.openpolicyagent.org/docs/policy-language) for the language specification.

## Run the policy

Use the repository-local OPA 1.23.2 binary from the root of the repository.

```sh
.tools/bin/opa version
.tools/bin/opa fmt --fail --list deep-dive/policy
.tools/bin/opa check --strict deep-dive/policy
.tools/bin/opa test --fail-on-empty -v deep-dive/policy deep-dive/data
```

Expect sixteen passing tests. Explicitly loading the policy and data directories keeps the lab's document paths independent of the original repository examples.

```sh
.tools/bin/opa eval -f raw -d deep-dive/policy -d deep-dive/data \
  -i deep-dive/input/checkout.json 'data.iam.lesson.decision'
```

Expected JSON:

```json
{"allow":true,"permissions":["read","approve"],"team":"payments"}
```

Try a suspended subject with the same permission assignment.

```sh
.tools/bin/opa eval -f raw -d deep-dive/policy -d deep-dive/data \
  -i deep-dive/input/denied/checkout.json 'data.iam.lesson.decision'
```

Expected JSON:

```json
{"allow":false,"permissions":["read","approve"],"team":"payments"}
```

Evaluate `data.iam.lesson.allow` with either input to retrieve a boolean alone. The `approvers` set and `permissions` field enumerate role-assigned entitlements, including those assigned to suspended Ben. The `allow` field is the actual authorization result. This learning policy uses active status and team permission membership. Amount and resource illustrate operators and functions and are independent of authorization. The alternative `system` subject branch assumes an authenticated trusted subject has already been established.

## Guided labs

The [slide examples](slide-examples.md) contain the exact query, expected value and Rego snippet for each concept. The following sequence connects them to the source files.

1. **Evaluate simple expressions.** Use `input.subject` and `data.deep_dive_directory.users[input.subject].team` to distinguish a request from external data. Try `[input.amount >= 100, input.amount + 20, input.action != "delete"]`.
2. **Bind variables and build rules.** Evaluate `data.iam.lesson.bound_subject` with both fixtures. Inspect the `allow` rule's multiple conditions (AND), multiple bodies (OR), and `default`. Compare `unknown_team` (undefined) with `can_delete` (false).
3. **Walk collections.** Inspect the directory and evaluate `subject_has_action`, `has_approve` and `subject_permissions`. These demonstrate membership, existential iteration, indexing and array construction.
4. **Construct virtual documents.** Evaluate `approvers`, `team_by_user`, `team_names` and `approval_directory`. Sets have unique members, while objects map keys to values. OPA serializes sets as JSON arrays; their ordering has no semantic meaning.
5. **Call functions and use modules.** Compare `data.iam.lesson.team_for("ava")` with direct user lookup, then evaluate `resource_kind(input.resource)` and `canonical_kind`. The latter calls the separate `iam.helpers` package.
6. **Investigate safety and negation.** Use the queries below with a missing user. Inspect the intentionally invalid safety example in the slide contract and how positive membership binds the variable.
7. **Quantify and aggregate.** Evaluate `any_approve`, `all_known` and `all_actions_known([])`. The first uses existence and the last two use universal quantification. Legacy `any` and `all` built-ins are deprecated in Rego v1 modules; use the `some` and `every` keywords.
8. **Return and combine decisions.** Compare the two decision fixtures. Evaluate `effective_permissions` to see the union of team and baseline permission sets. Read the join in `approvers`, which follows each user's team key into the separate collection of team permissions.

Use this command pattern to run any of the queries.

```sh
.tools/bin/opa eval -f pretty -d deep-dive/policy -d deep-dive/data \
  -i deep-dive/input/checkout.json 'data.iam.lesson.approvers'
```

Expected set members are Ava and Ben. A join describes assigned capabilities; the allow rule adds the active-status condition.

### Missing values and safe variables

```sh
.tools/bin/opa eval -f pretty -d deep-dive/policy -d deep-dive/data \
  'data.iam.lesson.not_suspended with input as {"subject":"ghost"}'

.tools/bin/opa eval -f pretty -d deep-dive/policy -d deep-dive/data \
  'data.iam.lesson.active_subject with input as {"subject":"ghost"}'

.tools/bin/opa eval -f pretty -d deep-dive/policy -d deep-dive/data \
  'data.iam.lesson.allow with input as {"subject":"ghost","action":"approve"}'
```

Expected answers are `true`, `undefined` and `false`, respectively. Negating a suspended lookup succeeds when the lookup is missing. Requiring the value to equal `false` ensures that missing users cannot satisfy the active-user condition. A missing user can also leave other fields of the structured decision undefined, because the user's team lookup must succeed to construct the object.

To exercise safety, run:

```sh
.tools/bin/opa eval -d deep-dive/data 'not data.deep_dive_directory.users[name]'
```

Expect a `rego_unsafe_var_error` because `name` has no positive binding. Supply candidate names before the negative lookup.

```sh
.tools/bin/opa eval -f raw -d deep-dive/data \
  '{name | some name in ["ava","ghost"]; not data.deep_dive_directory.users[name]}'
```

Expected JSON array is `["ghost"]`.

## Invoke the same policy via HTTP

In one terminal, from the repo root, start OPA on localhost.

```sh
.tools/bin/opa run --server --addr 127.0.0.1:8181 deep-dive/policy deep-dive/data
```

In another terminal, submit the same input through OPA's Data API.

```sh
curl -sS -H 'Content-Type: application/json' \
  --data '{"input":{"subject":"ava","action":"approve","resource":"invoice/123","amount":120}}' \
  http://127.0.0.1:8181/v1/data/iam/lesson/decision
```

Expected response includes:

```json
{"result":{"allow":true,"permissions":["read","approve"],"team":"payments"}}
```

To ask a suspended user's decision, substitute `"ben"` for `"ava"`. Expect the same team and permissions with `"allow":false`. Ctrl-C in the OPA terminal stops the server.

## File map

- [policy/lesson.rego](policy/lesson.rego) – the small IAM policy and language examples.
- [policy/helpers.rego](policy/helpers.rego) – separate module imported by the policy.
- [policy/lesson_test.rego](policy/lesson_test.rego) – sixteen tests covering successful and unsuccessful cases.
- [data/directory.json](data/directory.json) – external user and team data.
- [input/checkout.json](input/checkout.json) and [input/denied/checkout.json](input/denied/checkout.json) – runnable request fixtures.
- [slide-examples.md](slide-examples.md) – query results and short rule snippets keyed to the presentation.
