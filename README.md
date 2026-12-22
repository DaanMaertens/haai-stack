<div align="center">

<img src="logos/haai-fin.svg" alt="haai-stack logo: an amber pixel shark fin rising from a stack of layers" width="220">

# haai-stack

**Harness-Anchored AI**

*Skills that build and maintain a good harness around your AI, so it works reliably and efficiently.*

</div>

---

## Goal

**HAAI-stack** (pronounced like *high stack* with a longer "ah") stands for **H**arness-**A**nchored **AI**. The skills in this repo help you build a harness around an AI agent, so the model can do its work efficiently and reliably.

The idea behind it is that an AI agent shouldn't have to reinvent the wheel for programmatic tasks that a CLI can already do. It shouldn't even need to know what the CLI does behind the scenes. Handing that work to CLIs makes the agent's output more deterministic, and it uses fewer tokens because the agent treats each CLI as a black box.

Because this ties the AI to tools that people built, HAAI can also stand for **H**umans **A**nd **AI**: a good harness is how people and AI work well together.

## Roadmap

Planned work, in order. Each item links to the ADR with its design; [docs/adr/ROADMAP.md](docs/adr/ROADMAP.md) is the source.

<!-- roadmap:start -->
1. **v0**: *designed*, [ADR-0007](docs/adr/0007-v0-scope.md).
   The first version, for internal use only: the Tool CLI in one person's interactive Claude Code sessions on Linux, run from a source checkout. `haai init` wires up the hooks and project config. A guardrail hook blocks writes outside the worktree, reads of credential files, destructive commands and attempts by agents to switch the guardrails off. `haai test` runs the project's tests and records the result, and `haai state` keeps progress lines and handoff notes per worktree and branch, which a new session gets summarised at start. Session state is written straight to SQLite, with no daemon yet. v0 is done when haai-stack's own development runs under it, hook latency is measured, and the compile approach is chosen.
2. **Coordination daemon, Test queue and Worktree locks**: *designed*, [ADR-0002](docs/adr/0002-coordination-daemon.md), [ADR-0003](docs/adr/0003-test-queue-priority.md), [ADR-0005](docs/adr/0005-privileged-commands.md).
   One on-demand daemon per machine becomes the only writer to Session state, which ends v0's direct writes. It runs tests through one machine-wide queue in priority tiers, and it holds Worktree locks that are freed when their holder dies. `haai human` arrives here too, because moving a job to the front of the queue is a Privileged command.
3. **Orchestrator CLI**: *idea*.
   Drives headless Claude Code sessions in loops, worktrees or pipelines, one Worktree lock each. Sessions it launches get the Orchestrator role, so they can queue Preship runs. Open questions: whether skills and haai's own hooks still load under `claude -p --bare` ([#11](https://github.com/DaanMaertens/haai-stack/issues/11)); what a run record keyed to issues holds and where it lives; how a pause waiting on a human survives an orchestrator restart; which observability format to use (stream-json log, OTel or hooks over HTTP). Background: [orchestrator-clis.md](docs/adr/../research/orchestrator-clis.md), [claude-code-surface.md](docs/adr/../research/claude-code-surface.md).
4. **Tracker commands**: *idea*.
   The deterministic ticket and map steps in the skills (finding the frontier, claiming, resolving, wiring edges between tickets) become `haai` commands over GitHub Issues, so agents stop doing them in prose. Open questions: build these commands or adopt a store such as beads or Backlog.md, and whether to fork the skills to call `haai` or point `docs/agents/issue-tracker.md` at it, so `npx skills update` keeps working. Background: [mechanical-steps.md](docs/adr/../research/mechanical-steps.md), [tool-clis.md](docs/adr/../research/tool-clis.md), [pstack-cli.md](docs/adr/../research/pstack-cli.md).
5. **Context-wear canary**: *designed*, [ADR-0006](docs/adr/0006-context-wear-canary.md).
   An agent's work gets worse as its context fills, and nothing in the session warns it. The Harness will plant small facts, rules and running values in the context, then probe them at context-fill milestones, or earlier when commands keep getting blocked or tests keep failing. Probe questions test non-literal recall, state tracking and whether the agent still follows a planted rule, and the CLI grades every answer exactly. A first failure warns the agent. Failures in a row require handoff notes and a fresh session, and a fill cap forces a handoff anyway. Results are logged next to session outcomes, so we can check later that the canary predicts bad work.
6. **Secret redaction**: *idea*.
   Secrets in tool output, such as tokens printed by a command, are redacted before the agent sees them. v0 only blocks reads of credential files.
7. **OS sandbox for agent commands**: *idea*.
   Agent shell commands run in a sandbox (for example bubblewrap on Linux), so writes outside the worktree fail at the kernel rather than depending on v0's best-effort command parsing.
8. **Self-update and releases**: *idea*.
   Compiled bundles built in CI for each platform and published as GitHub Releases. The CLI verifies and installs them, keeps the previous version for rollback, and can be repointed to another Update source through `haai human`. Before a public release, settle the auth question: shelling out to a user's own subscription-logged-in `claude` is fine for personal use, but unclear once haai is distributed ([claude-auth-terms.md](docs/adr/../research/claude-auth-terms.md)).
9. **More agent hosts and macOS**: *idea*.
   An instruction block in AGENTS.md for agent hosts without hooks, such as Codex and OpenCode, and support for macOS alongside Linux.
<!-- roadmap:end -->
