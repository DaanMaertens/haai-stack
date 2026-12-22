# Research: probes for a context-wear canary

Researched 2026-12-22. Sources are primary (papers on arXiv, vendor engineering posts and docs). Lines marked **Inference** are this note's reasoning, not something a source shows.

## Question

The Harness could inject a small probe into a live agent session through agent-host hooks (for example Claude Code `additionalContext`). Can such a probe detect **context wear**, meaning output quality that drops as the context window fills? Which kind of probe should it be? Three candidates:

- **A. Planted-fact recall**: needle-in-a-haystack (NIAH) style.
- **B. Micro-tasks**: variable tracking, multi-hop questions over planted facts, latent-structure queries, and checks on a rule planted earlier.
- **C. Passive signals**: token usage, tool-error rate, repeated identical tool calls, reverted edits.

Constraints: a probe costs at most a few hundred tokens, a CLI must be able to grade it with exact or rule-based matching (no LLM judge), and a hook must be able to inject it.

## Short answer

1. **Don't use literal NIAH recall as the canary.** It saturates. Frontier models score near 100% on it out to 1M tokens or more, while harder long-context tasks are already failing ([HELMET](https://arxiv.org/abs/2410.02694), [RULER](https://arxiv.org/abs/2404.06654), [GPT-4.1](https://openai.com/index/gpt-4-1/), [Gemini 1.5](https://arxiv.org/abs/2403.05530)). Reasoning quality also drops with length even when retrieval is perfect ([Du et al. 2025](https://arxiv.org/abs/2510.05381)). Passing a recall check therefore says little about task quality.
2. **Use recall that is made hard on purpose, inside a micro-task.** In the literature, the probes that degrade earliest share three traits:
   - the question has no literal word overlap with the planted fact ([NoLiMa](https://arxiv.org/abs/2502.05167));
   - the haystack holds distractors that look like the target ([RULER MK](https://arxiv.org/abs/2404.06654), [MRCR](https://arxiv.org/abs/2409.12640));
   - the answer must be computed from scattered pieces (latent structure or variable tracking; [Michelangelo](https://arxiv.org/abs/2409.12640), [BABILong](https://arxiv.org/abs/2406.10149)).

   All three can be graded exactly. Pick a design whose answer is a computed value (an integer, a hash fragment or a list) that appears nowhere in the context.
3. **Pair it with a planted-rule adherence check and with passive signals (C).** Instruction drift is documented within about 8 dialogue rounds ([Li et al. 2024](https://arxiv.org/abs/2402.10962)). Passive signals cost no context and cannot contaminate the session. They are the only signals that measure the real task, though no source validates them as wear detectors.
4. **Treat the result as a trend against a per-session baseline, never as a single pass/fail.** Degradation varies a lot between models and is noisy ([Chroma](https://www.trychroma.com/research/context-rot), [Laban et al.](https://arxiv.org/abs/2505.06120)). **Inference:** calibrate at low fill, ask several items per probe, and alarm on k-of-n failures.
5. **Main gap:** no primary source validates any small in-session probe against agentic task quality. The design is defensible, but its accuracy as a detector is unproven. The Harness should log probe results next to task outcomes so they can be validated later.

## 1. Does literal recall track reasoning and agentic quality at long context?

**Mostly no.** Recall degrades, but later and less than reasoning does, and models can recall perfectly while their reasoning degrades.

**Evidence that literal recall is a weak measure:**

- **RULER** (Hsieh et al. 2024). Models "achieve nearly perfect accuracy in the vanilla NIAH test" yet "exhibit large performance drops as the context length increases" on the harder tasks: multi-key NIAH, variable tracking and aggregation. Only half of the 17 models, all of which claim 32K+ context, perform satisfactorily at 32K. [arXiv:2404.06654](https://arxiv.org/abs/2404.06654)
- **HELMET** (Yen et al. 2024). Across 35 models at 128K, "synthetic tasks like NIAH do not reliably predict downstream performance". NIAH is "saturated for almost all models": scores are near-perfect or near-zero, with few in between. No synthetic task reaches an average Spearman correlation above 0.8 with downstream tasks. [arXiv:2410.02694](https://arxiv.org/abs/2410.02694)
- **Du et al. 2025** (EMNLP Findings). The setup gave models perfect retrieval of the evidence. Math, QA and coding performance still fell by 13.9% to 85% as input grew. The drop persisted when the filler was whitespace or masked out, and when the evidence sat right before the question. Length itself hurts reasoning, independent of recall. [arXiv:2510.05381](https://arxiv.org/abs/2510.05381)
- **Vendors report saturated NIAH.** OpenAI reports that GPT-4.1 "consistently retrieves the needle accurately at all positions and all context lengths" up to 1M tokens. It introduced MRCR and Graphwalks because "few real-world tasks are as straightforward as retrieving a single, obvious needle". [OpenAI](https://openai.com/index/gpt-4-1/). Gemini 1.5 reports ">99%" retrieval up to 10M tokens. [arXiv:2403.05530](https://arxiv.org/abs/2403.05530)
- **Chroma "Context Rot"** (July 2025, 18 models). NIAH "typically assesses direct lexical matching", and strong NIAH scores have given a false impression that long-context performance is uniform. [Chroma](https://www.trychroma.com/research/context-rot)
- **Agentic evidence: degradation has causes other than recall.**
  - Sinha et al. (ICLR 2026) find per-step execution accuracy decays over long horizons partly through *self-conditioning*: "models become more likely to make mistakes when the context contains their errors from prior turns". Thinking models mitigate this. [arXiv:2509.09677](https://arxiv.org/abs/2509.09677)
  - Laban et al. report a 39% average drop in multi-turn settings, mostly from increased *unreliability* rather than lost aptitude. [arXiv:2505.06120](https://arxiv.org/abs/2505.06120)
  - SlopCodeBench (2026) finds code-quality erosion rises in 77% of coding-agent trajectories and verbosity in 75.5%. [arXiv:2603.24755](https://arxiv.org/abs/2603.24755)

  **Inference:** a recall probe cannot see any of these failure modes.

**Evidence that recall carries some signal:**

- Recall does degrade with length and with position ("Lost in the Middle": accuracy is best when the evidence sits at the start or end of the input). [arXiv:2307.03172](https://arxiv.org/abs/2307.03172)
- **Harder** recall tracks better. HELMET: "harder recall-type tasks are more reflective of real-world categories", citing RULER MK (distracting needles) and JSON KV. Its RAG-style tasks "better predict other downstream performance". [arXiv:2410.02694](https://arxiv.org/abs/2410.02694)
- Anthropic itself defines context rot as declining recall: "the model's ability to accurately recall information from that context decreases". [Anthropic](https://www.anthropic.com/engineering/effective-context-engineering-for-ai-agents)

**Counter-evidence for agentic settings:**

- LoCoBench-Agent reports that "agents exhibit remarkable long-context robustness" from 10K to 1M tokens. [arXiv:2511.13998](https://arxiv.org/abs/2511.13998)
- Raju et al. find that successful SWE-bench agent runs stay "under 20k-30k tokens", and longer contexts correlate with lower success. Agent harnesses succeed by keeping each step short. [arXiv:2602.16069](https://arxiv.org/abs/2602.16069)

**Inference:** the wear a canary should catch may often be a long-horizon or self-conditioning effect rather than a pure context-length effect.

## 2. Which cheap probes degrade earliest and track quality best?

| Finding | Source | What it suggests for the canary |
|---|---|---|
| With no literal overlap between question and needle, 11 of 13 models fall below 50% of their short-context baseline at 32K. GPT-4o drops from 99.3% to 69.7%. | [NoLiMa](https://arxiv.org/abs/2502.05167) | Ask in words that don't appear in the planted fact. |
| Two-hop latent questions are harder than one-hop, and the gap widens with length. CoT helps but does not fix it past 16K. | [NoLiMa](https://arxiv.org/html/2502.05167) | One extra hop makes the probe sensitive earlier. |
| A distractor that literally matches the question keyword cuts GPT-4o's effective length to 1K. | [NoLiMa](https://arxiv.org/html/2502.05167) | Distractors make probes sensitive, and they also show how the canary could hurt the real task (see section 4). |
| Lower needle-question similarity makes degradation faster. Even one distractor lowers accuracy. | [Chroma](https://www.trychroma.com/research/context-rot) | Same as the previous row. |
| Latent-structure tasks (Latent List, MRCR) show a "sharp super-linear drop" early. On MRCR "all models experience significant fall off ... before 32K". The authors recommend MRCR to replace NIAH. | [Michelangelo](https://arxiv.org/html/2409.12640v2) | State-tracking probes fail early, and their answers can be graded exactly. |
| Variable tracking and aggregation drop far more than vanilla NIAH. | [RULER](https://arxiv.org/abs/2404.06654) | Same as the previous row. |
| Models use effectively only "10-20% of the context" for multi-fact reasoning (fact chaining, counting, lists). | [BABILong](https://arxiv.org/abs/2406.10149) | Same as the previous row. |
| Instruction drift appears "within eight rounds", attributed partly to attention decay away from the system prompt. | [Li et al.](https://arxiv.org/abs/2402.10962) | A rule-adherence probe targets a different failure axis than recall. |
| Accuracy falls as the number of instructions grows (68% at 500 instructions for the best models), with a bias toward earlier instructions. | [IFScale](https://arxiv.org/abs/2507.11538) | Same as the previous row. |
| LongBench v2 is realistic but expensive: 503 long MCQs, humans score 53.7%. | [LongBench v2](https://arxiv.org/abs/2412.15204) | Useful as offline ground truth for validation, not as a canary. |

**Inference, recommended probe shape:**

1. **Plant:** early in the session, inject 3 to 5 tiny facts in separate hook messages. For example, "Locker K-17 holds the brass key", plus a few look-alike distractor facts.
2. **Ask:** later, ask a two-hop or state question phrased without the planted words. For example, "which locker holds the item that opens the cellar?", with "the brass key opens the cellar" planted elsewhere.
3. **Or track a value:** plant variable updates ("V3 = V1 + 4") and ask for the final value as an integer.

Either way, the probe is about 100 to 300 tokens and the answer can be matched exactly.

## 3. What agent hosts and vendors document

- **Anthropic, context engineering** (Sept 2025). Describes context rot and a finite "attention budget". Mitigations: compaction, tool-result clearing ("one of the safest lightest touch forms of compaction"), structured note-taking and sub-agents with clean context. **It describes no in-session detection method.** [Anthropic](https://www.anthropic.com/engineering/effective-context-engineering-for-ai-agents)
- **Anthropic, context editing and memory tool.** Context editing clears stale tool results near the limit. On an internal agentic-search eval, context editing plus memory gave +39% and context editing alone +29%. On a 100-turn web-search eval, context editing cut token use by 84%. [Claude blog](https://claude.com/blog/context-management)
- **Claude API context docs.** These say "As token count grows, accuracy and recall degrade". Server-side compaction is the "primary strategy" for long agentic work. Sonnet 4.5 and Haiku 4.5 receive injected token-budget tags (`<budget:token_budget>`, plus a `<system_warning>Token usage: ...</system_warning>` after each tool call). Response `usage` reports tokens consumed per request. [Claude docs](https://platform.claude.com/docs/en/build-with-claude/context-windows)
- **Cognition (Devin), "context anxiety".** Sonnet 4.5 took "shortcuts or [left] tasks incomplete when it believed it was near the end of its window" and "consistently underestimates how many tokens it has left". Enabling the 1M beta but capping use at 200K fixed it. [Cognition](https://cognition.com/blog/devin-sonnet-4-5-lessons-and-challenges). **Inference:** a probe that mentions context fill could trigger this behaviour.
- **Claude Code hooks.** Relevant facts from the [hooks docs](https://code.claude.com/docs/en/hooks):
  - **Where it can inject:** `additionalContext` is accepted on `SessionStart`, `UserPromptSubmit`, `PreToolUse`/`PostToolUse`, `Stop` and others.
  - **How it is delivered:** it is wrapped in a system reminder and not shown to the user.
  - **Size cap:** 10,000 characters per field.
  - **Persistence:** it is saved to the transcript and replayed on `--resume`.
  - **Compaction hooks:** `PreCompact`/`PostCompact` exist.
  - **Transcript access:** every hook gets `transcript_path`, and `Stop` gets `last_assistant_message`.
  - **Phrasing:** the docs warn that imperative, system-command-like text can trip prompt-injection defenses, and recommend factual phrasing.
- **None of the vendors above documents a canary or probe for in-session wear.** Their documented practice is to manage context proactively (compaction, clearing, sub-agents) rather than detect wear.

## 4. Pitfalls

- **The probe contaminates the session.** Planted facts are distractors for the real task, and distractors measurably hurt accuracy ([Chroma](https://www.trychroma.com/research/context-rot), [NoLiMa](https://arxiv.org/html/2502.05167)). **Inference:** keep probe content far from the task's vocabulary, keep it tiny, and run probes rarely. Phrase probes as neutral facts, never as context-fill warnings (Cognition's context anxiety). Use factual wording so Claude Code doesn't flag the probe as an injection ([hooks docs](https://code.claude.com/docs/en/hooks)).
- **The answer gets copied.** Each probe question and answer stays in context and becomes a recent, literal copy for the next probe. **Inference:**
  - Use a fresh item set for every probe.
  - Never echo the correct answer or the grade back into context.
  - Ask for a *computed* value, such as the final variable value or the count of items matching a property, that is never written out anywhere.
- **The agent reads the transcript.** The planted text is on disk at `transcript_path` ([hooks docs](https://code.claude.com/docs/en/hooks)), so an agent could grep it. **Inference:** a guardrail hook should block agent reads of the transcript directory during a probe. Recitation from context is fine, since that is still recall. Du et al. show recitation improves the result ([arXiv:2510.05381](https://arxiv.org/abs/2510.05381)), so expect a model that recites to score better, and keep the prompt wording the same across probes.
- **Compaction and clearing confound the result.** Compaction, and tool-result clearing if the plant lives in a tool result, can delete planted facts. A failure after compaction then measures summary loss, not wear. **Inference:**
  - Plant in user-turn hooks (`UserPromptSubmit`), not tool results.
  - Record compaction events from `PreCompact`/`PostCompact`.
  - Re-plant after compaction and reset the baseline.
- **Models differ.** Effective lengths vary widely across models ([NoLiMa](https://arxiv.org/abs/2502.05167), [RULER](https://arxiv.org/abs/2404.06654)), and Claude models abstain where GPT models hallucinate under distractors ([Chroma](https://www.trychroma.com/research/context-rot)). **Inference:**
  - Take a per-session baseline at low fill.
  - Grade "I don't know" separately from a wrong answer.
  - Never compare raw scores across models.
- **Single probes are noisy.** Laban et al. show variance (unreliability) dominates multi-turn degradation ([arXiv:2505.06120](https://arxiv.org/abs/2505.06120)). **Inference:** ask 3 to 5 items per probe, alarm on a sustained trend (for example 2 failing probes in a row below baseline), and log the token count at each probe.
- **Thinking models behave differently.** Thinking reduces self-conditioning ([arXiv:2509.09677](https://arxiv.org/abs/2509.09677)) and CoT partly helps latent recall ([NoLiMa](https://arxiv.org/html/2502.05167)). Probe sensitivity will therefore depend on the thinking setting, which should be recorded alongside the results.

## Comparison against the constraints

| Probe kind | Tokens | Deterministic grading | Hook-injectable | Degrades early / avoids saturation | Evidence it tracks task quality | Contamination / cheat risk |
|---|---|---|---|---|---|---|
| A1 Literal NIAH (single fact, literal question) | ~50-150 | Yes, exact | Yes | **No**, saturated ([HELMET](https://arxiv.org/abs/2410.02694), [RULER](https://arxiv.org/abs/2404.06654)) | Weak (HELMET correlation ≤0.8; [Du et al.](https://arxiv.org/abs/2510.05381)) | Low contamination; easily copied or grepped |
| A2 Non-literal / associative recall (NoLiMa-style) | ~100-200 | Yes, if the answer is a planted token | Yes | Yes, below 50% at 32K for most models ([NoLiMa](https://arxiv.org/abs/2502.05167)) | Indirect only | Medium: designing the latent link takes care |
| A3 Recall with look-alike distractors (RULER MK / MRCR-style) | ~150-300 | Yes | Yes | Yes ([Michelangelo](https://arxiv.org/html/2409.12640v2), [RULER](https://arxiv.org/abs/2404.06654)) | Better than vanilla NIAH ([HELMET](https://arxiv.org/html/2410.02694)) | Higher: distractors pollute context |
| B1 Variable tracking / latent list | ~100-300 | Yes, integer or list | Yes, plant across several hooks | Yes, early drop ([Michelangelo](https://arxiv.org/html/2409.12640v2), [RULER](https://arxiv.org/abs/2404.06654)) | Plausible, unvalidated for agents | Low copy risk: the answer is computed |
| B2 Multi-hop over planted facts | ~150-300 | Yes | Yes | Yes, two-hop worse than one-hop ([NoLiMa](https://arxiv.org/html/2502.05167), [BABILong](https://arxiv.org/abs/2406.10149)) | Plausible, unvalidated | Low to medium |
| B3 Follow-a-planted-rule (format or code word) | ~30-80 to plant; check is free | Yes, regex | Yes | Drift seen within 8 rounds ([Li et al.](https://arxiv.org/abs/2402.10962)) | A different axis from recall ([IFScale](https://arxiv.org/abs/2507.11538)) | Rule could leak into real outputs; keep it scoped to probe answers |
| C Passive signals (tokens, tool errors, repeats, reverts) | 0 | Yes, counters | No injection needed (PostToolUse / transcript) | Unknown | Measures the real task directly; no source validates these as wear detectors | None; noisy and confounded by task difficulty |

## Open questions

- **Does any probe kind predict agentic task failure?** No source tests this. A validation could run sessions to high fill with probes on, logged next to outcomes such as test pass rate, reverts and user corrections.
- **What failure is the canary actually for?** If most agentic wear is self-conditioning or long-horizon drift ([Sinha et al.](https://arxiv.org/abs/2509.09677), [SlopCodeBench](https://arxiv.org/abs/2603.24755)) rather than length, recall-style probes may miss it, and passive signals (C) may matter more.
- **How often can the canary probe before it becomes the distraction?** No source measures the cost of repeated small probes on a live task.
- **Where does the agent answer, and how does it stay out of the agent's view?** Two candidate answer channels: a CLI call the agent makes (`haai ...`), or a parse of `last_assistant_message` on `Stop`. Either way, grading must happen outside the context.
- **How do compaction and context editing interact with planted state?** The Claude Code compaction prompt can be steered through `PreCompact` stdout. Whether the planted facts should survive compaction is a design choice.
- **Is LoCoBench-Agent's robustness finding real or a benchmark artefact?** Only that paper's full results could tell. The same question applies to newer agent-trajectory work that this note did not verify, such as ClayBuddy (arXiv 2606.19380).

## Sources

- Hsieh et al., RULER, 2024: https://arxiv.org/abs/2404.06654
- Modarressi et al., NoLiMa, 2025: https://arxiv.org/abs/2502.05167 (full text https://arxiv.org/html/2502.05167)
- Yen et al., HELMET, 2024: https://arxiv.org/abs/2410.02694
- Du et al., Context Length Alone Hurts LLM Performance Despite Perfect Retrieval, 2025: https://arxiv.org/abs/2510.05381
- Vodrahalli et al., Michelangelo, 2024: https://arxiv.org/abs/2409.12640 (full text https://arxiv.org/html/2409.12640v2)
- Kuratov et al., BABILong, 2024: https://arxiv.org/abs/2406.10149
- Bai et al., LongBench v2, 2024: https://arxiv.org/abs/2412.15204
- Liu et al., Lost in the Middle, 2023: https://arxiv.org/abs/2307.03172
- Hong, Troynikov, Huber, Context Rot (Chroma), 2025: https://www.trychroma.com/research/context-rot
- Laban et al., LLMs Get Lost in Multi-Turn Conversation, 2025: https://arxiv.org/abs/2505.06120
- Li et al., Measuring and Controlling Instruction (In)Stability, 2024: https://arxiv.org/abs/2402.10962
- Jaroslawicz et al., IFScale, 2025: https://arxiv.org/abs/2507.11538
- Sinha et al., The Illusion of Diminishing Returns, 2025: https://arxiv.org/abs/2509.09677
- Orlanski et al., SlopCodeBench, 2026: https://arxiv.org/abs/2603.24755
- Qiu et al., LoCoBench-Agent, 2025: https://arxiv.org/abs/2511.13998
- Raju et al., The Limits of Long-Context Reasoning in Automated Bug Fixing, 2026: https://arxiv.org/abs/2602.16069
- Gemini Team, Gemini 1.5, 2024: https://arxiv.org/abs/2403.05530
- OpenAI, Introducing GPT-4.1, 2025: https://openai.com/index/gpt-4-1/
- Anthropic, Effective context engineering for AI agents, 2025: https://www.anthropic.com/engineering/effective-context-engineering-for-ai-agents
- Anthropic, Managing context on the Claude Developer Platform, 2025: https://claude.com/blog/context-management
- Anthropic, Context windows (Claude API docs): https://platform.claude.com/docs/en/build-with-claude/context-windows
- Anthropic, Claude Code hooks reference: https://code.claude.com/docs/en/hooks
- Cognition, Rebuilding Devin for Claude Sonnet 4.5, 2025: https://cognition.com/blog/devin-sonnet-4-5-lessons-and-challenges
