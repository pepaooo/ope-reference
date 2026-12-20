# Rego Deep Dive — speaker notes

Use the pinned OPA 1.23.2 binary and the lab in [deep-dive](../deep-dive/README.md). Rehearse using the [slide-example contract](../deep-dive/slide-examples.md).

# 1. Rego Deep Dive

- Ask the audience which existing entitlement checks are embedded in application code.

# 2. Workshop roadmap

- Use the same request and directory throughout. Keep a terminal and the lab files open.

# 3. Where OPA sits in the request path

- Distinguish the point that evaluates a permission from the component that actually protects the resource. Explain that directory and policy may be distributed via bundles.

# 4. Calling the Data API

- REST envelope uses input. An undefined rule produces a response without result, so the caller needs a clear contract. The response shown is simplified.

# 5. Run the same decision locally

- Launch from repo root. The rest of the workshop uses the same -d and -i flags.

# 6. The request fixture

- Have attendees predict whether approval succeeds before exposing directory permissions. The fixture is shown formatted.

# 7. The directory fixture

- The diagram is a compact view of the JSON fixture; the actual user records also contain suspended flags.

# 8. Input and data are separate roots

- Run the entire array query to see two values in a single result. data also contains virtual policy documents.

# 9. References and dynamic keys

- Change the subject to unknown using with input.subject as "ghost". Explain the difference between a missing lookup and null.

# 10. Comparisons and arithmetic

- Ask what changes at amount 99. Comparisons in a rule body need to succeed.

# 11. Assignment, equality and unification

- Show data.iam.lesson.bound_subject. Its rule assigns name then unifies it with "ava". Recommend := and == for intent and reserve = for deliberate unification.

# 12. A rule has a head and a body

- Evaluate the rule. With a different subject there is no value for bound_subject.

# 13. AND within a rule body

- A boolean head without an assignment is shorthand for a true result when its body succeeds. For ava, both succeed.

# 14. OR across rules with the same head

- The example system branch is pedagogical. A production integration must authenticate the system identity before providing it as input.

# 15. Defaults make boolean decisions explicit

- Contrast the rule with unknown_team on the next slide.

# 16. Undefined, false and null

- null is a defined JSON value. For undefined Data API results, result may be absent. At the CLI, output format affects the display.

# 17. Functions and string context

- Demonstrate split("invoice/123", "/") by itself. A function can access global documents, so its named arguments need not be its only dependencies.

# 18. Arrays, objects and sets

- Sets serialize as arrays in JSON output. Set ordering should not be used as evidence.
- Run explicit membership queries to distinguish array indexing from set membership.

# 19. Array iteration with some in

- Query data.iam.lesson.subject_has_action and then inspect the permissions under the selected team.

# 20. Existential matching

- Run the two expressions as one ad hoc query. Ask how many matches result if the equality is omitted.

# 21. Wildcard iteration

- For shared index or key relationships, use a named variable instead.

# 22. Iterating object keys and values

- Run a query that returns name and user.team. The key and object stay associated for each match.

# 23. Membership with in

- Run both standalone membership queries. The first returns true and the second returns false. In a rule body a false result fails that condition.

# 24. Virtual sets collect rule results

- The result is a Rego set, usually shown by standard JSON formats as an array. Cam is excluded by the membership constraint.

# 25. Virtual objects map keys to values

- If two successful bindings generate distinct values for one complete object key, OPA reports a conflict.

# 26. Array comprehensions

- An empty match yields an empty collection. Use count and explicit constraints if the absence of values has semantic importance.

# 27. Set comprehensions

- Compare with an array comprehension over users' teams to illustrate how duplicate membership can appear in an array.

# 28. Object comprehensions

- Same join as approvers, but a different output shape. Query data.iam.lesson.approval_directory.

# 29. Set union combines permissions

- The union can support least privilege reviews by exposing everything granted to the current subject. In the file, the variable is named permission.

# 30. Join records through matching keys

- Project only names here. A richer object comprehension could return both name and team. This resembles a relational join on team ID.

# 31. Finite constraints and safe variables

- Try the invalid example separately with opa check. Do not put it in the lab modules. OPA reports an unsafe variable.

# 32. Functions have defined input arguments

- Rego supports finding values through unification and collections. A user-defined function expects its input arguments to be safe and returns one consistent value per input.

# 33. Modules and imports

- Query data.iam.lesson.canonical_kind. Expected "invoice". OPA 1.23.2 already supports Rego v1 keywords by default.

# 34. Negation succeeds when a query fails

- Override subject to ghost. Explain why a negative assertion alone can grant access to an unknown identity.

# 35. Require an explicit active identity

- Query active_subject with a ghost subject, then query allow. The default allow value is false for this scenario, assuming action remains approve.

# 36. Any match versus every match

- Compare with data.iam.lesson.any_approve and data.iam.lesson.all_known. Both are true for checkout.
- Legacy any and all built-ins work in ad hoc CLI queries but are deprecated and rejected in Rego v1 modules. Use some and every in modules.

# 37. Every over an empty collection

- Test [] then ["delete"]. The latter is undefined for this rule because the body fails, unless a caller supplies a default or evaluates a boolean expression around it.
- The older CLI query [any([]), all([])] returns [false, true].

# 38. Deriving universal checks from negation

- This is an isolated equivalent teaching example, separate from the lab. empty actions produces no counterexample. every expresses it more directly in Rego v1.

# 39. Structured decisions can return context

- Query data.iam.lesson.decision. For an unknown identity, team_for is undefined and this complete object expression is undefined. The client should handle that.

# 40. Rego v1 rule syntax

- Historical syntax is shown for migration only. v1 also reserves in and every. import rego.v1 can help older compatible versions use the new syntax.

# 41. Validate migration and behavior

- Run on the pinned OPA version and check both positive and negative cases.

# 42. Tests describe expected decisions

- Illustrative test structure. Inspect the lab's actual test module for exact names. Discuss testing the difference between undefined and false.

# 43. Try a policy change before rerunning tests

- Ask learners to make predictions first, then use with input.subject as "cam" or input overrides. Use the lab tests to verify before editing policy.

# 44. Workshop review

- Ask attendees to build a small rule in their own domain and name a negative case that could reveal a permissive policy.

# 45. References and local practice

- The workshop is an original adaptation using IAM examples and Rego v1. It credits the original topic source and relies on official language references.

## Sources

- Torin Sandall, Rego Deep Dive (2018), https://www.slideshare.net/slideshow/rego-deep-dive/96644608
- Open Policy Agent, Policy Language, https://www.openpolicyagent.org/docs/policy-language
- https://www.openpolicyagent.org/docs/rest-api
- https://www.openpolicyagent.org/docs/v0-upgrade
- https://www.openpolicyagent.org/docs/policy-testing
