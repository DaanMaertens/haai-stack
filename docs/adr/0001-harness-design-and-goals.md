---
status: accepted
---

# Harness design and goals

haai-stack is a **Harness**: one Julia CLI (working name `haai`) that does both jobs, **Tool CLI** and **Orchestrator CLI**. It takes over every deterministic task an agent would otherwise do in prose, and drives multiple headless agent sessions on one machine. The goals are to make agent output more reliable, to spend fewer tokens, and to have one tool that both humans and agents can use safely. This ADR records the principles. Specific design decisions go in sub-ADRs that refine it.

## Principles

1. **Agent and human friendly.** Every command serves both audiences. When one output can't serve both, the CLI switches between agent output (compact, JSON) and human output (formatted). It picks automatically (TTY or agent-host detection), and `--json` / `--human` override it. The output mode changes only formatting, never permissions.

2. **The agent calls the CLI.** The agent records **Session state** through the CLI instead of keeping it in context: work progress, handoff notes, test-run results and **Worktree locks**. Tests run through a machine-wide **Test queue** that runs jobs in parallel. Priority comes from rules; agents may raise a job's priority up to a cap, and only a human may move a job to the front. During orchestration each agent is confined to its own git worktree, so parallel agents never contend.

3. **Everything deterministic lives in the CLI.** If a task can be done by code, the CLI does it, and the agent treats the CLI as a black box. **Agent hosts** call it through hooks where they support them (Claude Code first). Elsewhere, instructions tell the agent to call it. `haai init` wires a project up for its agent host by writing the hook config, or an instruction block in AGENTS.md where hooks aren't available.

4. **Guardrails are on by default, and an agent can't switch them off.** The CLI blocks destructive agent actions, including writes outside the agent's assigned worktree (enforced by a hook). It keeps secrets away from the agent: credential files are blocked and secrets are redacted in output. It verifies every update it downloads. Loosening guardrails and changing the **Update source** are **Privileged commands**: hooks block agents from running them, and they also require an interactive confirmation on a real TTY.

5. **Self-updating and repointable.** The CLI updates itself from GitHub Releases. By default it only notifies a human about a new release. Updating from the official source may run in agent mode. Repointing to another repository's releases, or building from a git ref, is privileged. The install root keeps the versioned bundles separate from state and config, so an update never touches state and the previous version stays available for rollback. The location of Session state can be overridden. For now, self-update covers only the CLI. The skills in this repo are dev-only tooling for building haai-stack.

## Non-goals

- **Not an Agent host.** haai never runs a model. It wraps agent hosts and drives them headlessly.
- **No cross-machine coordination.** Locks, the Test queue and Session state are single-machine. There's no shared server.

## Consequences

- **Julia is a known risk.** Hooks run on every tool call, so startup latency counts. Trimmed compilation (`juliac --trim`) is experimental, and bundles are large. We start with Julia all-in and add a thin hook shim if latency or bundle size becomes a problem.
- **Compilation is deferred.** We choose between PackageCompiler and `juliac --trim` after the first version is built.
- **Updates swap a directory, not a file.** Releases need one CI runner per platform, because Julia can't cross-compile.
- **Human presence is proved by the TTY, not the output mode.** `--human` makes output readable. It doesn't grant privilege.
