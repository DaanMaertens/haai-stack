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

**Handoff note**:
The note an agent session leaves for the next session on the same worktree and branch: what was done, what's left and what to watch out for.
_Avoid_: Summary, memory

**Worktree lock**:
The Harness's claim that a git worktree belongs to exactly one orchestrated agent, kept alive by the holder's PID and heartbeat.
_Avoid_: Lease, reservation

**Test queue**:
The single machine-wide queue through which the Harness runs test jobs in parallel, ordered by priority rules.
_Avoid_: Test runner, job pool

**Update source**:
The GitHub repository, and optionally a git ref, that the Harness updates itself from.
_Avoid_: Upstream, channel

**Privileged command**:
A `haai human` command, such as loosening guardrails or changing the Update source, that only a human at an interactive terminal can run.
_Avoid_: Admin command, sudo

**Preship run**:
A top-priority Test queue job for tests that gate shipping finished work, such as a deployment validation.
_Avoid_: Gate run, validation run, dry-run

**Orchestrator role**:
The permission, held by a session the Orchestrator CLI launched or granted by a human, to queue Preship runs.
_Avoid_: Admin session, lead agent

**Coordination daemon**:
The single on-demand background process per machine that runs the Test queue, holds Worktree locks and is the only writer to Session state.
_Avoid_: Server, broker

**Context wear**:
The drop in an agent's work quality as its context window fills during a session.
_Avoid_: Context rot, context fatigue

**Canary probe**:
A small batch of exactly graded questions about Plants that the Harness injects into a session to detect Context wear.
_Avoid_: Canary test, health check

**Plant**:
A fact, rule or running value the Harness puts into an agent's context so a later Canary probe can ask about it.
_Avoid_: Needle, seed
