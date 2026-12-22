---
status: accepted
---

# Coordination daemon

Refines ADR-0001. Many agents in separate worktrees share one machine. They need a single Test queue, Worktree locks that never conflict, and safe concurrent writes to Session state. So one **Coordination daemon** per machine owns all three. The first `haai` call that needs it starts it, it exits when idle, and it listens on a Unix socket in `~/.haai/state/` that only the user can access. It is the only writer to the Session state database; any `haai` process may read the database directly.

A Worktree lock records its holder's PID and a heartbeat that the hooks refresh. The daemon treats a lock as stale when the PID is dead or the heartbeat is older than a TTL. It then frees the worktree, keeping the worktree's contents, and drops the holder's queued test jobs.

## Considered options

- **Daemonless file locks**: no background process, but priority, queue-jumping and stale-holder cleanup are spread across every process.
- **Persistent system service** (systemd/launchd): always warm, but the install is platform-specific and the process runs when nothing needs it.
- **Daemon handles every call, hooks included**: would remove Julia startup from the hot path, but the client would still have to start fast. That is the hook-shim fallback ADR-0001 already allows for, not a reason to design around it now.
