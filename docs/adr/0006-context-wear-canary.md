---
status: accepted
---

# Context-wear canary

Refines ADR-0001. An agent's work gets worse as its context fills (**Context wear**), and nothing in the session tells it so. The Harness therefore runs a **Canary probe**: a small check, injected through hooks and graded by the CLI, that tests the abilities wear erodes first. When probes keep failing, the Harness makes the agent hand off to a fresh session. The design is settled here. Implementation comes later (see the [roadmap](ROADMAP.md)). The evidence behind it is in [context-wear-probes.md](../research/context-wear-probes.md).

## Probe

A probe is a batch of 3 to 5 tiny items, a few hundred tokens in total, and the CLI grades every answer exactly. Each item answers a question about a **Plant**, a fact or rule the Harness put into the context earlier in the session. There are three kinds of item:

1. **Non-literal recall.** The question shares no words with the Plant, or it needs one hop, or a look-alike distractor sits beside it. Literal needle recall is not used, because it saturates and doesn't predict task quality.
2. **State tracking.** Variable assignments or list operations are planted across the session, and the item asks for the final computed value. The answer appears nowhere in the context, so it can't be copied.
3. **Planted-rule check.** An early instruction, such as a fixed suffix on canary answers, is checked for whether the agent still follows it. This measures instruction drift.

Probes present themselves as a routine `haai check`, and Plants are stated as plain facts. Probes never mention context, wear or fill level, because that can make a model rush near its limit, and imperative injected text can trip an Agent host's prompt-injection defenses. The agent answers by running `haai canary answer`. The CLI grades the answers and records the result in Session state, so the canary also works on hosts without hooks.

## Grading

- Recall and rule-check items have a fixed pass mark: a wrong answer is a miss.
- State-tracking items are judged against a session baseline: a probe taken early, while the context is nearly empty.
- A probe fails if any fixed-pass item is missed, or if the state-tracking score falls below the baseline by more than a configurable margin (default: one item).

## When probes fire

- **Fill milestones.** A probe fires when context crosses set fill levels, which are configurable and spaced more closely as the context fills (for example 30, 50, 65 and 80%). Fill is read from the token usage in the host's transcript.
- **Triggers.** An extra probe fires after 3 guardrail-blocked commands within the last 10 tool calls, or after 3 Test queue runs in a row fail from the session's worktree. Both thresholds are configurable. A trigger only brings a probe forward. It never counts as wear by itself, because a sharp agent can still be stuck on a hard problem.
- **Compaction.** When the Agent host compacts or clears context, the old Plants are discarded, new ones are planted and a new baseline is taken. The session after compaction is treated as a fresh segment.

## Response

The response is graduated:

1. **First failure.** The agent is warned, and the failure is recorded in Session state.
2. **Repeated failure.** After a configurable number of failures in a row (default 2), the agent must write handoff notes. The Orchestrator CLI restarts an orchestrated session fresh from those notes. In an interactive session, the human is told.
3. **Fill cap.** At a configurable fill level (default 85%), handoff is required whatever the probes say. This is the backstop for wear the canary misses.

The canary is on by default in both orchestrated and interactive sessions, and a project can turn it off.

## Integrity and validation

- Session state stores only salted hashes of expected answers, because any `haai` process, and so the agent, can read the database (ADR-0002).
- The guardrail hook blocks agent reads of the host's transcript, so Plants can't be looked up instead of recalled. This extends ADR-0001's guardrails from writes to this one read.
- No source validates a small in-session probe against real agentic task quality. Every probe result is therefore logged in Session state with its fill level and the session's outcome signals: test results, blocked commands and handoffs. A later `haai canary report` can show whether failures predict bad work, and the thresholds can be tuned from that data.

## Considered options

- **Literal needle recall only**: cheap, but models pass it at a million tokens while real task quality has already dropped.
- **Reasoning micro-tasks only**: state tracking needs a baseline and is noisier. Recall items, made hard with no word overlap, hops and distractors, add a cheap fixed-pass signal alongside it.
- **Passive signals only**: costs no context, but the signals are indirect and confuse a hard problem with a worn context. They are kept as triggers.
- **Weighted single score**: smoother, but it hides which ability failed.
- **Hard handoff on first failure**: a single fluke would cost a restart.
- **Answers parsed from the agent's reply**: needs no extra tool call, but parsing is fragile and only works through hooks.
- **Transparent "context test" phrasing**: honest, but it risks the model rushing near its limit.
