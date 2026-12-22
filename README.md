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
1. **Context-wear canary**: *designed*, [ADR-0006](docs/adr/0006-context-wear-canary.md).
   An agent's work gets worse as its context fills, and nothing in the session warns it. The Harness will plant small facts, rules and running values in the context, then probe them at context-fill milestones, or earlier when commands keep getting blocked or tests keep failing. Probe questions test non-literal recall, state tracking and whether the agent still follows a planted rule, and the CLI grades every answer exactly. A first failure warns the agent. Failures in a row require handoff notes and a fresh session, and a fill cap forces a handoff anyway. Results are logged next to session outcomes, so we can check later that the canary predicts bad work.
<!-- roadmap:end -->
