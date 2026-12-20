package iam.salary

import rego.v1

default allow := false

default self_read := false

valid_request(employee) if {
	input.method == "GET"
	input.path == ["salary", employee]
	input.user in object.keys(data.salary_directory)
	employee in object.keys(data.salary_directory)
}

self_read if {
	valid_request(input.user)
}

allow if {
	self_read
}
