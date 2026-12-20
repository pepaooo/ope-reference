package iam.lesson

import data.iam.helpers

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

unknown_team := data.deep_dive_directory.users.missing.team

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
