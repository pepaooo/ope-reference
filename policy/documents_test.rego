package iam.documents_test

import data.iam.documents.allow

test_direct_read_by_document_team if {
	allow == true with input as data.scenarios["direct-allow"]
}

test_direct_read_by_other_team_is_denied if {
	allow == false with input as data.scenarios["direct-deny"]
}

test_agent_with_matching_delegation if {
	allow == true with input as data.scenarios["agent-allow"]
}

test_agent_with_other_document_scope_is_denied if {
	allow == false with input as data.scenarios["agent-deny"]
}

test_agent_without_delegation_is_denied if {
	request := object.remove(data.scenarios["agent-allow"], {"delegation"})
	allow == false with input as request
}

test_agent_with_wrong_identity_is_denied if {
	request := object.union(data.scenarios["agent-allow"], {"agent": "other-assistant"})
	allow == false with input as request
}

test_agent_cannot_expand_user_access if {
	request := object.union(data.scenarios["agent-allow"], {"user": "devon", "delegation": {"user": "devon"}})
	allow == false with input as request
}

test_agent_cannot_reuse_grant_for_another_user if {
	request := object.union(data.scenarios["agent-allow"], {"delegation": {"user": "devon"}})
	allow == false with input as request
}

test_agent_with_write_scope_cannot_read if {
	request := object.union(data.scenarios["agent-allow"], {"delegation": {"action": "write"}})
	allow == false with input as request
}

test_unknown_document_is_denied if {
	request := object.union(data.scenarios["direct-allow"], {"document": "unknown"})
	allow == false with input as request
}

test_unapproved_document_is_denied if {
	request := object.union(data.scenarios["direct-allow"], {"document": "iam-draft"})
	allow == false with input as request
}

test_unsupported_action_is_denied if {
	request := object.union(data.scenarios["direct-allow"], {"action": "write"})
	allow == false with input as request
}

test_missing_request_context_is_denied if {
	allow == false with input as {}
}
