package iam.lesson_test

import data.iam.lesson

checkout := {"subject": "ava", "action": "approve", "resource": "invoice/123", "amount": 120}
denied := {"subject": "ben", "action": "approve", "resource": "invoice/123", "amount": 120}

test_input_and_data_references if {
	subject := checkout.subject
	data.deep_dive_directory.users[subject].team == "payments"
	data.deep_dive_directory.teams.payments.permissions[0] == "read"
}

test_comparison_and_arithmetic if {
	checkout.amount >= 100
	checkout.amount + 20 == 140
	checkout.action != "delete"
}

test_assignment_and_unification if {
	lesson.bound_subject == "ava" with input as checkout
	not lesson.bound_subject with input as denied
}

test_and_or_allow if {
	lesson.allow with input as checkout
	not lesson.allow with input as denied
	not lesson.allow with input as {"subject": "cam", "action": "approve"}
	lesson.allow with input as {"subject": "cam", "action": "read"}
	lesson.allow with input as {"subject": "system", "action": "read"}
	not lesson.allow with input as {"subject": "system", "action": "approve"}
}

test_undefined_default_and_missing if {
	not lesson.unknown_team
	lesson.can_delete == false with input as checkout
	lesson.allow == false with input as {"subject": "ghost", "action": "approve"}
}

test_split_and_modular_import if {
	lesson.resource_kind("invoice/123") == "invoice"
	lesson.resource_kind("report/456") == "report"
	lesson.canonical_kind == "invoice" with input as checkout
}

test_membership_and_wildcard if {
	lesson.subject_has_action with input as checkout
	not lesson.subject_has_action with input as {"subject": "ava", "action": "write"}
	lesson.has_approve
	not lesson.has_approve with data.deep_dive_directory.teams.payments.permissions as ["read"]
}

test_virtual_set_and_join if {
	lesson.approvers == {"ava", "ben"}
	lesson.approvers == {"ava", "ben", "cam"} with data.deep_dive_directory.teams.support.permissions as ["read", "approve"]
}

test_virtual_object if {
	lesson.team_by_user == {"ava": "payments", "ben": "payments", "cam": "support"}
}

test_comprehensions if {
	lesson.subject_permissions == ["read", "approve"] with input as checkout
	lesson.subject_permissions == [] with input as {"subject": "ghost"}
	lesson.team_names == {"payments", "support"}
	lesson.approval_directory == {"ava": "payments", "ben": "payments"}
}

test_function_lookup if {
	lesson.team_for("ava") == "payments"
	lesson.team_for("cam") == "support"
	not lesson.team_for("ghost")
}

test_safe_variable_binding if {
	missing := {name |
		some name in ["ava", "ghost"]
		not data.deep_dive_directory.users[name]
	}
	missing == {"ghost"}
}

test_negation_missing_value_pitfall if {
	lesson.not_suspended with input as checkout
	not lesson.not_suspended with input as denied
	lesson.not_suspended with input as {"subject": "ghost"}
	not lesson.active_subject with input as {"subject": "ghost"}
	lesson.active_subject with input as checkout
	not lesson.active_subject with input as denied
}

test_any_and_every if {
	lesson.any_approve with input as checkout
	not lesson.any_approve with input as {"subject": "cam"}
	lesson.all_known with input as checkout
	lesson.all_actions_known(["read", "approve"])
	not lesson.all_actions_known(["read", "write"])
	lesson.all_actions_known([])
	not lesson.any_approve with input as {"subject": "ghost"}
}

test_nonboolean_decision if {
	lesson.decision == {"allow": true, "team": "payments", "permissions": ["read", "approve"]} with input as checkout
	lesson.decision == {"allow": false, "team": "payments", "permissions": ["read", "approve"]} with input as denied
}

test_set_union if {
	lesson.effective_permissions == {"approve", "read", "view_profile"} with input as checkout
	lesson.effective_permissions == {"read", "view_profile"} with input as {"subject": "cam"}
	lesson.effective_permissions == {"approve", "read", "view_profile"} with input as checkout with data.deep_dive_directory.baseline_permissions as ["read", "view_profile"]
}
