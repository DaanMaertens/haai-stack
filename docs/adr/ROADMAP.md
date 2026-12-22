# Roadmap

What haai-stack plans to build next, in order. Each item has a status (*idea*, *designed*, *in progress* or *done*) and links to the ADR that records its design. This file is the source: `scripts/sync-roadmap.sh` copies it into the README, and an agent edit to it runs the script automatically.

<!-- roadmap:start -->
1. **Context-wear canary**: *designed*, [ADR-0006](0006-context-wear-canary.md).
   An agent's work gets worse as its context fills, and nothing in the session warns it. The Harness will plant small facts, rules and running values in the context, then probe them at context-fill milestones, or earlier when commands keep getting blocked or tests keep failing. Probe questions test non-literal recall, state tracking and whether the agent still follows a planted rule, and the CLI grades every answer exactly. A first failure warns the agent. Failures in a row require handoff notes and a fresh session, and a fill cap forces a handoff anyway. Results are logged next to session outcomes, so we can check later that the canary predicts bad work.
<!-- roadmap:end -->
