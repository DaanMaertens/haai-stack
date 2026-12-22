---
status: accepted
---

# Session state storage

Refines ADR-0001. Structured Session state (work progress, test-run results and Worktree locks) lives in one SQLite database in WAL mode under `~/.haai/state/`. Its location can be overridden. Many agents produce this state at once, and humans and agents both query it, so it needs a real database. The Coordination daemon (ADR-0002) is its only writer. Handoff notes are stored as Markdown files next to the database so a human can open them directly. `haai state` shows the database as human output or JSON.

## Considered options

- **JSON files per session**: readable with any tool, but we'd have to build concurrent writes and queries across sessions ourselves.
- **All Markdown/YAML**: the most readable for humans, but the weakest for concurrency and querying.
