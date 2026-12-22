---
status: accepted
---

# v0 scope

Refines ADR-0001. The first version of the Harness (v0) is for internal use only. It proves the Tool CLI inside one person's interactive Claude Code sessions on Linux before any orchestration exists. It runs from a source checkout and is updated with `git pull`. Everything else is on the [roadmap](ROADMAP.md).

## In v0

- `haai init` writes the Claude Code hooks (SessionStart and PreToolUse) and the project config: `.haai/config.toml` is committed, and `.haai/config.local.toml` is gitignored for paths and loosening that only apply to one machine.
- The PreToolUse guardrail blocks writes outside the worktree, reads of credential files and destructive commands. It also blocks agent calls to `haai human` and agent edits to the haai config and hook config. Paths given to file-writing tools are checked exactly. Bash commands are only parsed on a best-effort basis (redirects, `tee`, `sed -i`, `cp`/`mv`/`rm` targets, force pushes, hard resets): a seatbelt, not a security boundary.
- A human loosens a guardrail by editing the config files by hand. The hook only stops agent tool calls.
- `haai test` runs the test command from the project config directly and records the result. There is no Test queue yet.
- `haai state log` appends a timestamped progress line. Handoff notes are Markdown files (ADR-0004). The SessionStart hook runs `haai state` with a summary flag, which gives a new session the latest handoff note, recent progress and the last test result.

## Interim storage: direct writes, no daemon

ADR-0002 makes the Coordination daemon the only writer to Session state. In v0 each `haai` process writes the WAL-mode SQLite database itself, with a busy timeout. This is enough for a few interactive sessions, and it keeps the daemon's socket and lifecycle out of the first version. The departure ends when the daemon arrives, which is the next roadmap item.

## Session state belongs to a worktree and branch

Every Session state row records the worktree root and branch it came from. haai reads these from git using its own working directory, so the agent never passes them in. A new session finds its predecessor's state by querying its own worktree and branch, because handoff notes are meant for the next session, and that session doesn't know the old session id.

Rows also record the Claude Code session id as metadata. Only hooks receive that id, so the SessionStart hook exports it as `CLAUDE_SESSION_ID` through `CLAUDE_ENV_FILE`, and `haai` calls made through Bash then see it. v0 doesn't query by session, but the canary (ADR-0006) and the Orchestrator CLI will, and recording the id now saves a migration.

## v0 is done when

- haai-stack's own development runs under v0's hooks for real work.
- Hook latency has been measured.
- An ADR records the choice between PackageCompiler and `juliac --trim` that ADR-0001 defers.

## Considered options

- **Daemon from day one**: follows ADR-0002 exactly, but makes the first version much bigger for a single user.
- **Files only, no SQLite**: the smallest v0, but ADR-0004's storage would have to be built in later anyway.
- **State keyed by session id**: matches the word "session", but a new session would have to be pointed at its predecessor's notes.
- **State keyed by repo root**: simple, but two worktrees of one repo would mix their progress.
- **OS sandbox for Bash now**: stronger than parsing, but Linux-specific and in the way of Claude Code's own process model. Kept on the roadmap.
