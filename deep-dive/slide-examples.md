# Slide examples contract

Every query below runs from the repo root as:
`.tools/bin/opa eval -d deep-dive/policy -d deep-dive/data -i deep-dive/input/checkout.json '<query>'`.
All are Rego v1 snippets for package `iam.lesson` unless specified.

| Topic | Query | Expected |
|---|---|---|
| Input and data | `[input.subject, data.deep_dive_directory.users.ava.team]` | `["ava","payments"]` |
| References and dynamic keys | `data.deep_dive_directory.users[input.subject].team` | `"payments"` |
| Operators | `[input.amount >= 100, input.amount + 20, input.action != "delete"]` | `[true, 140, true]` |
| Assignment and unification | `data.iam.lesson.bound_subject` | `"ava"` |
| Rule head/body and AND/OR | `data.iam.lesson.allow` | `true` |
| Default and undefined | `data.iam.lesson.unknown_team` | `undefined` |
| Default and undefined | `data.iam.lesson.can_delete` | `false` |
| Function and split | `data.iam.lesson.resource_kind(input.resource)` | `"invoice"` |
| External data | `data.deep_dive_directory.teams.payments.permissions` | `["read","approve"]` |
| Iteration and membership | `data.iam.lesson.subject_has_action` | `true` |
| Array wildcard | `data.iam.lesson.has_approve` | `true` |
| Virtual set | `data.iam.lesson.approvers` | set `{"ava","ben"}` |
| Virtual object | `data.iam.lesson.team_by_user` | `{"ava":"payments","ben":"payments","cam":"support"}` |
| Array comprehension | `data.iam.lesson.subject_permissions` | `["read","approve"]` |
| Set comprehension | `data.iam.lesson.team_names` | set `{"payments","support"}` |
| Object comprehension | `data.iam.lesson.approval_directory` | `{"ava":"payments","ben":"payments"}` |
| Functions vs lookup | `data.iam.lesson.team_for("ava")` | `"payments"` |
| Modular imports | `data.iam.lesson.canonical_kind` | `"invoice"` |
| Negation and missing value | `data.iam.lesson.not_suspended` | `true` |
| Missing-safe existence | `data.iam.lesson.active_subject` | `true` |
| Any / all | `[data.iam.lesson.any_approve,data.iam.lesson.all_known]` | `[true,true]` |
| Every, empty array | `data.iam.lesson.all_actions_known([])` | `true` |
| Nonboolean decisions | `data.iam.lesson.decision` | `{"allow":true,"permissions":["read","approve"],"team":"payments"}` |
| Set union | `data.iam.lesson.effective_permissions` | set `{"approve","read","view_profile"}` |
| Join across users/teams | `data.iam.lesson.approvers` | set `{"ava","ben"}` |

Input:
```json
{"subject":"ava","action":"approve","resource":"invoice/123","amount":120}
```

External directory: users Ava and Ben belong to Payments; Cam belongs to Support. Payments has read and approve permissions, Support has read. Each user has an explicit suspended boolean. Baseline permissions contain view_profile.

## Rule examples

```rego
bound_subject := name if {
    name := input.subject
    name = "ava"
}

default allow := false

allow if {
    active_subject
    subject_has_action
}

allow if {
    input.subject == "system"
    input.action == "read"
}

unknown_team := data.deep_dive_directory.users["missing"].team

default can_delete := false

can_delete if {
    input.action == "delete"
    allow
}

resource_kind(resource) := split(resource, "/")[0]

subject_has_action if {
    team := data.deep_dive_directory.users[input.subject].team
    some permission in data.deep_dive_directory.teams[team].permissions
    permission == input.action
}

has_approve if {
    data.deep_dive_directory.teams.payments.permissions[_] == "approve"
}

approvers contains name if {
    some name, user in data.deep_dive_directory.users
    "approve" in data.deep_dive_directory.teams[user.team].permissions
}

team_by_user[name] := user.team if {
    some name, user in data.deep_dive_directory.users
}

subject_permissions := [permission |
    team := data.deep_dive_directory.users[input.subject].team
    some permission in data.deep_dive_directory.teams[team].permissions
]

team_names := {team | some team, _ in data.deep_dive_directory.teams}

approval_directory := {name: user.team |
    some name, user in data.deep_dive_directory.users
    "approve" in data.deep_dive_directory.teams[user.team].permissions
}

team_for(name) := data.deep_dive_directory.users[name].team

# helpers module: package iam.helpers
# kind(resource) := split(resource, "/")[0]
# lesson module imports data.iam.helpers
canonical_kind := helpers.kind(input.resource)

not_suspended if {
    not data.deep_dive_directory.users[input.subject].suspended
}

active_subject if {
    data.deep_dive_directory.users[input.subject].suspended == false
}

any_approve if {
    some permission in subject_permissions
    permission == "approve"
}

all_actions_known(actions) if {
    every action in actions {
        action in {"read", "approve"}
    }
}

all_known if {
    all_actions_known(subject_permissions)
}

decision := {"allow": allow, "team": team_for(input.subject), "permissions": subject_permissions}

effective_permissions := {permission | some permission in subject_permissions} | {permission | some permission in data.deep_dive_directory.baseline_permissions}
```

Safety counterexample (intentionally invalid, do not add to loaded modules):

```rego
unsafe_name if {
    not data.deep_dive_directory.users[name]
}
```

Bind variables positively before negation, e.g. `some name in ["ava", "ghost"]; not data.deep_dive_directory.users[name]`. Unknown subjects make `not_suspended` true but `active_subject` undefined. Explicit equality and existence protect the allow rule.

### Legacy quantifier migration

The original talk uses `any` and `all` built-ins. The standalone OPA 1.23.2 query `[any([false, true]), all([true, true]), any([]), all([])]` returns `[true,true,false,true]`. Rego v1 modules reject these deprecated built-in calls. Use `some` for existence and `every` for universal quantification as above. An empty collection has no witness for `some` and satisfies `every`.

### Deny fixture

`deep-dive/input/denied/checkout.json` changes the subject to Ben, who belongs to Payments but is suspended. Query `data.iam.lesson.allow` returns `false`; query `data.iam.lesson.decision` returns `{"allow":false,"permissions":["read","approve"],"team":"payments"}`. The permissions and approvers list describe assigned entitlements, including Ben; the allow field is the actual authorization result.
