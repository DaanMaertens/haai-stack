---
status: accepted
---

# Test queue priority

Refines ADR-0001. The Test queue orders jobs in fixed tiers, highest first:

1. **Preship run** (`haai test --preship`): tests that gate shipping finished work, such as a deployment validation.
2. A single test, or a re-run of a failure.
3. Tests for changed files.
4. The full suite.

Within a tier, the job that has waited longest runs first. A job's tier comes from what the job is. An agent may only reorder its own jobs within a tier, never move one into a higher tier. Only sessions with the **Orchestrator role**, or a human through `haai human`, may queue a Preship run, and only `haai human` can move a job to the front.

Preship runs come first because a test that is needed to deliver finished work matters more than a test run during a TDD loop. Restricting who can queue them keeps any single agent from using the tier to jump everyone else.

The Orchestrator CLI gives the Orchestrator role to every session it launches. A human can grant it to an interactive session with `haai human`. An agent can never grant the role to itself.

## Considered options

- **Origin-based ordering** (human > orchestrator > agent): a full suite started by a human would block quick agent re-runs.
- **Preship allowed once work is marked finished**: agents control that progress marker themselves, so they could game it.
- **Role granted by a launch env var**: an agent could set the env var for its own subprocesses.
