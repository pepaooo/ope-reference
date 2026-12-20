package iam.salary

import rego.v1

test_employee_can_read_own_salary if {
	allow with input as {"method": "GET", "path": ["salary", "bob"], "user": "bob"}
}

test_each_direct_manager_can_read_employee_salary if {
	every manager in ["alice", "fred"] {
		allow with input as {"method": "GET", "path": ["salary", "bob"], "user": manager}
	}
}

test_manager_access_is_independent_of_self_access if {
	request := {"method": "GET", "path": ["salary", "bob"], "user": "alice"}
	not self_read with input as request
	manager_read with input as request
	allow with input as request
}

test_unrelated_employee_cannot_read_salary if {
	not allow with input as {"method": "GET", "path": ["salary", "bob"], "user": "carol"}
}

test_employee_cannot_read_manager_salary if {
	not allow with input as {"method": "GET", "path": ["salary", "alice"], "user": "bob"}
}

test_write_methods_denied if {
	every method in ["POST", "PUT", "PATCH", "DELETE"] {
		not allow with input as {"method": method, "path": ["salary", "bob"], "user": "bob"}
	}
}

test_incomplete_or_unrelated_paths_denied if {
	every path in [["salary"], ["benefits", "bob"], ["salary", "bob", "history"], "salary/bob"] {
		not allow with input as {"method": "GET", "path": path, "user": "bob"}
	}
}

test_unknown_user_and_resource_denied if {
	not allow with input as {"method": "GET", "path": ["salary", "bob"], "user": "unknown"}
	not allow with input as {"method": "GET", "path": ["salary", "unknown"], "user": "unknown"}
	not allow with input as {"method": "GET", "path": ["salary", "unknown"], "user": "fred"}
}

test_missing_identity_denied if {
	not allow with input as {"method": "GET", "path": ["salary", "bob"]}
}

test_manager_must_exist_in_trusted_directory if {
	not allow with input as {"method": "GET", "path": ["salary", "bob"], "user": "unknown"}
		with data.salary_directory.bob.managers as ["unknown"]
}

test_hierarchy_does_not_grant_transitive_access if {
	not allow with input as {"method": "GET", "path": ["salary", "bob"], "user": "fred"}
		with data.salary_directory.bob.managers as ["alice"]
}
