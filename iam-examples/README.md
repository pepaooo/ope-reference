# Salary IAM authorization lab

This fictional directory models whether an authenticated user can read salary information. A `GET /salary/{employee}` request succeeds when both identities are known and the requester is the employee or a recorded direct manager of that employee. All other requests default to `false`.

The examples were verified with OPA 1.23.3 and use Rego v1 syntax. Run the following commands from the repository root. They use the versioned local binary `.tools/bin/opa-1.23.3`; if you installed OPA on your PATH, substitute `opa`.

## 1. Start with employees reading their own salary

The teaching stage `stages/self-only.rego` defines the shared `valid_request(employee)` guard and a single way to allow a request. The `self_read` rule passes the requester's own ID to the guard, which requires an exact two-segment path to that employee's salary.

```sh
.tools/bin/opa-1.23.3 eval -d iam-examples/stages/self-only.rego -d iam-examples/data -i iam-examples/input/self.json -f raw data.iam.salary.allow
# true
.tools/bin/opa-1.23.3 eval -d iam-examples/stages/self-only.rego -d iam-examples/data -i iam-examples/input/manager/manager.json -f raw data.iam.salary.allow
# false
```

Bob can read Bob's salary. Alice cannot yet read Bob's salary, even though the directory lists her as his manager.

## 2. Grant recorded direct managers access

The completed `policy/salary.rego` adds a `manager_read` rule and a second `allow` rule. The `some employee in` expression binds an employee ID from the directory. The shared guard identifies the employee requested in the path. The final membership expression checks the requester's ID against that employee's managers. Either `allow` rule can succeed to produce `true`.

```sh
.tools/bin/opa-1.23.3 eval -d iam-examples/policy -d iam-examples/data -i iam-examples/input/manager/manager.json -f raw data.iam.salary.allow
# true
.tools/bin/opa-1.23.3 eval -d iam-examples/policy -d iam-examples/data -i iam-examples/input/manager/manager.json -f raw data.iam.salary.self_read
# false
.tools/bin/opa-1.23.3 eval -d iam-examples/policy -d iam-examples/data -i iam-examples/input/manager/manager.json -f raw data.iam.salary.manager_read
# true
.tools/bin/opa-1.23.3 eval -d iam-examples/policy -d iam-examples/data -i iam-examples/input/self.json -f raw data.iam.salary.allow
# true
.tools/bin/opa-1.23.3 eval -d iam-examples/policy -d iam-examples/data -i iam-examples/input/denied/denied.json -f raw data.iam.salary.allow
# false
```

| Requester | Target | Self | Direct manager | Allow |
| --- | --- | --- | --- | --- |
| Bob | Bob | true | false | true |
| Alice | Bob | false | true | true |
| Fred | Bob | false | true | true |
| Carol | Bob | false | false | false |

Load either the teaching stage or the completed policy in each command. They define the same package and rules.

## 3. Run the authorization tests

```sh
.tools/bin/opa-1.23.3 test -v iam-examples/policy iam-examples/data
```

The tests cover self-access, both recorded managers, unrelated employees, incorrect HTTP methods and paths, unknown employees and requesters, missing identity, and a hypothetical indirect manager relationship.

## 4. Call the policy over HTTP

Start the complete salary policy in one terminal from the repository root.

```sh
.tools/bin/opa-1.23.3 run --server --addr=127.0.0.1:8181 iam-examples/policy iam-examples/data
```

Submit Alice's request from another terminal.

```sh
curl -sS -H 'Content-Type: application/json' \
  --data '{"input":{"method":"GET","path":["salary","bob"],"user":"alice"}}' \
  http://127.0.0.1:8181/v1/data/iam/salary/allow
```

OPA returns `{"result":true}`. Change `"alice"` to `"carol"` to receive `{"result":false}`. Both are successful HTTP evaluations. Stop the server with Ctrl-C before starting the document gateway demonstration, which uses the same OPA port.

## Trust boundaries

- `input.user` represents a subject ID established by the application after verifying the requester's identity. The policy checks the subject exists in the directory. The application must derive that identity from authenticated context and prevent the caller from substituting another ID.
- `data.salary_directory` contains trusted authorization data, with manager lists maintained by an authoritative identity or HR source. The lab loads fictional JSON with OPA's `-d` option. In a deployment, the policy enforcement component must securely obtain the directory data and control its updates.
- `input.method` and `input.path` are request attributes supplied by the application. The policy enforces an exact `GET` request and two path segments so even a direct manager cannot implicitly gain write access or authorization for other endpoints.
- Manager relationships are direct. Fred manages Bob because Fred appears in Bob's `managers` array. If Fred were only recorded as Alice's manager, that relationship would grant no access to Bob's salary. A transitive hierarchy would need explicit modeling and authorization logic.
- The decision is a Boolean. The application enforcing the policy uses that result before accessing the salary resource.
