# OPA IAM Workshop Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox syntax for tracking.

**Goal:** Deliver a one-hour presentation, seven days of practice, and local authorization examples verified on the latest stable OPA release.

**Architecture:** `data.iam.documents.allow` answers requests against a synthetic directory. The HTTP gateway resolves scenario context on the server side, sends `{"input": ...}` to OPA, and returns documents only on an explicit boolean allow.

**Tech Stack:** OPA 1.23.2 (latest stable at build time), Rego v1, Python 3 standard library, JSON, Markdown, editable PowerPoint.

**Spec:** `docs/superpowers/specs/2026-12-14-opa-iam-workshop-design.md`

## Global Constraints

- Use fictional identities and documents throughout.
- Use a deterministic tool request to simulate the AI agent so the demo can run without model credentials or a cloud account.
- The presenter runs the commands during the talk.
- Verify the examples from a clean checkout on the presenter’s machine before repository sync.

## Review Focus

- A different team with a matching delegation still receives a deny.
- Missing delegation, an agent mismatch, and an unknown document each deny access.
- A malformed decision, a missing `result`, and an OPA connection failure each return HTTP `503` without a document.
- The displayed allow and deny use the same requester, agent, action, and document, changing only the delegated document scope.
- The deck and runbook agree on paths, requests, outcomes, and minute markers.

## Task 1 · Rego decision and fixtures

Files: `policy/documents.rego`, `policy/documents_test.rego`, `data/directory.json`, `fixtures/scenarios.json`.

- [x] Add tests for `data.iam.documents.allow` with direct allow, other-team deny, delegated allow, scope deny, missing grant, incorrect agent, insufficient direct rights, and unknown resource. Confirm red with `opa test --fail-on-empty -v policy data fixtures`.
- [x] Implement the rule using `user`, `mode`, `agent`, `action`, `document`, and `delegation` from the input. Use an explicit default of `false`. Store fixtures under `data.scenarios` and directory attributes under `data.directory`.
- [x] Check formatting, strict compilation, test outcomes, and direct `opa eval` commands on OPA 1.23.2.

## Task 2 · HTTP gateway and demo

Files: `demo/gateway.py`, `tests/test_gateway.py`, `demo/README.md`.

- [x] Write integration tests covering success, policy denial, unavailable/malformed decisions, and unknown routes. Confirm red before adding the gateway.
- [x] Expose `GET /scenarios/<id>` on `127.0.0.1:8080`. Resolve the complete OPA input from `fixtures/scenarios.json` and use `POST /v1/data/iam/documents/allow` on `127.0.0.1:8181`. Return `200` with the fictional document, `403` without the document on a boolean deny, `503` without the document on an unavailable or invalid decision, and `404` for unknown routes.
- [x] Run `python3 -B -m unittest discover -s tests -v`. Run the live examples with both processes and capture the expected outcomes for rehearsal.

## Task 3 · Presentation and practice

Files: `README.md`, `docs/study-guide.md`, `docs/integrations.md`, `presentation/opa-for-iam-teams.pptx`, `presentation/speaker-notes.md`.

- [x] Author the seven-day guide with runnable commands, checkpoints, and answers. Add documented configuration excerpts for Envoy and Gatekeeper.
- [x] Build an editable deck with the approved agenda and speaker notes. Include the local authorization flow, a readable Rego fragment, both agent outcomes, and practical IAM questions.
- [x] Render and inspect every slide. Check that the study guide, README, and deck refer to the same commands and results.
- [ ] Verify from a clean checkout, review against the specification, and sync the deliverables on a feature branch.
