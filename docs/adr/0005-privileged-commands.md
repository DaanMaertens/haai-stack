---
status: accepted
---

# Privileged commands

Refines ADR-0001. Privileged commands are grouped under `haai human`: loosening guardrails, changing the Update source, building from a git ref, granting the Orchestrator role and moving a Test queue job to the front. There are two layers of protection. Hooks block agents from calling `haai human`, and the command itself refuses to run unless stdin is an interactive TTY. Each action then asks the human to type a short phrase specific to that action (for example `repoint` or `loosen`).

The output mode (`--human`) only changes formatting, so it can't be the proof that a human is present. A per-action phrase can't be satisfied by piping `y`, and it can't be reused by accident to confirm a different action.

## Considered options

- **Plain y/N prompt with a TTY check**: lighter, but easier to fake once a TTY is emulated.
- **OS authentication** (polkit, sudo-like): strongest, but platform-specific and heavy.
- **Names `admin`, `sudo`, `unlock`, `owner`, `trust`**: rejected because `human` says directly who the command is for.
