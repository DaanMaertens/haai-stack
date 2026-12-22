# haai-stack

Harness-Anchored AI: the command-line layer that anchors an AI skill stack to deterministic tooling and drives agent sessions.

## Language

**Harness**:
The tool CLIs and orchestrator CLI together: the deterministic layer wrapped around an agent host that a skill stack leans on.
_Avoid_: Agent host (a different thing), framework

**Skill stack**:
Any reusable body of agent instructions: a curated set of skills with flow conventions, a single skill, or a prompt library.
_Avoid_: Skill pack, prompt pack

**Agent host**:
The agent CLI a skill stack runs inside, such as Claude Code, Codex or OpenCode.
_Avoid_: Agent runtime; "harness" for this meaning

**Tool CLI**:
A command-line program a skill shells out to for deterministic work it would otherwise describe in prose.
_Avoid_: Helper script, skill tool

**Orchestrator CLI**:
A command-line program that drives headless agent host sessions in loops, worktrees or pipelines from outside the session.
_Avoid_: Runner, agent loop

**Session state**:
What the Harness records for an agent session outside the agent's context: work progress, handoff notes, test-run results and Worktree locks.
_Avoid_: Memory, context

**Worktree lock**:
The Harness's claim that a git worktree belongs to exactly one orchestrated agent.
_Avoid_: Lease, reservation

**Test queue**:
The single machine-wide queue through which the Harness runs test jobs in parallel, ordered by priority rules.
_Avoid_: Test runner, job pool

**Update source**:
The GitHub repository, and optionally a git ref, that the Harness updates itself from.
_Avoid_: Upstream, channel

**Privileged command**:
A Harness command that loosens guardrails or changes the Update source, and that only a human at an interactive terminal can run.
_Avoid_: Admin command, sudo
