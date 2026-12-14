package iam.documents

default allow := false

allow if {
	input.mode == "direct"
	can_read
}

allow if {
	input.mode == "agent"
	can_read
	delegated_read
}

can_read if {
	input.action == "read"
	user := data.directory.users[input.user]
	document := data.directory.documents[input.document]
	document.approved == true
	user.team == document.team
}

delegated_read if {
	is_string(input.agent)
	input.agent != ""
	input.delegation.user == input.user
	input.delegation.agent == input.agent
	input.delegation.action == input.action
	input.delegation.document == input.document
}
