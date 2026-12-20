# Salary IAM walkthrough

All people and directory data are fictional. The JSON path consists of two segments, and employee IDs are lowercase.

## Self-only stage

`iam-examples/stages/self-only.rego`

```rego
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
```

## Complete stage

`iam-examples/policy/salary.rego` retains the entire self-only stage and adds these rules:

```rego
default manager_read := false

manager_read if {
    some employee in object.keys(data.salary_directory)
    valid_request(employee)
    input.user in data.salary_directory[employee].managers
}

allow if {
    manager_read
}
```

## Fixtures and evaluation

Directory file `iam-examples/data/directory.json`:

```json
{
  "salary_directory": {
    "bob": {"managers": ["alice", "fred"]},
    "alice": {"managers": ["fred"]},
    "carol": {"managers": []},
    "fred": {"managers": []}
  }
}
```

`iam-examples/input/self.json` is `{"method":"GET","path":["salary","bob"],"user":"bob"}`.

`iam-examples/input/manager/manager.json` is `{"method":"GET","path":["salary","bob"],"user":"alice"}`.

`iam-examples/input/denied/denied.json` is `{"method":"GET","path":["salary","bob"],"user":"carol"}`.

Run from the repository root with OPA 1.23.3 installed at `.tools/bin/opa-1.23.3`, or use `opa` if installed on your PATH:

```sh
.tools/bin/opa-1.23.3 eval -d iam-examples/stages/self-only.rego -d iam-examples/data -i iam-examples/input/self.json -f raw data.iam.salary.allow
# true
.tools/bin/opa-1.23.3 eval -d iam-examples/stages/self-only.rego -d iam-examples/data -i iam-examples/input/manager/manager.json -f raw data.iam.salary.allow
# false
.tools/bin/opa-1.23.3 eval -d iam-examples/policy -d iam-examples/data -i iam-examples/input/manager/manager.json -f raw data.iam.salary.allow
# true
.tools/bin/opa-1.23.3 eval -d iam-examples/policy -d iam-examples/data -i iam-examples/input/manager/manager.json -f raw data.iam.salary.self_read
# false
.tools/bin/opa-1.23.3 eval -d iam-examples/policy -d iam-examples/data -i iam-examples/input/denied/denied.json -f raw data.iam.salary.allow
# false
```
