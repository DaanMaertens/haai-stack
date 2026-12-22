---
name: issue
description: "Use when writing an issue body."
---

Use this template for the issue body. Write the prose with the humanizer skill.

```markdown
Part of #<parent>.          <!-- optional: parent or related issue -->

## TL;DR

> <1–5 lines in plain words: what changes for whom, and what the reader must do, if anything>

## <Problem | Request>

<the problem or request in plain words, without code, paths or line numbers>

<details>
<summary><b>For agents:</b> <what's inside, e.g. agent brief, acceptance criteria, code paths></summary>

<everything meant only for agents: agent brief, key interfaces, acceptance criteria, code paths and
file/line references, evidence, test seams, long diagrams, in the shape the calling skill asks for>

</details>
```

## Sections

**TL;DR** is for a person skimming the issue list. Name the people or process affected in the words of `GLOSSARY.md`, not the components.

**Problem or request** says what someone saw or wants, as they would tell it. Keep it short: the detail goes in the fold.

**For agents** is the only fold. Put it last and keep it closed. Use `###` headings inside it.

## No decision history

State what is wanted as it stands now, not how it was reached. Leave out the decision history (options weighed, alternatives rejected, questions asked and answered while grilling, dated lists of decisions) unless the user explicitly says it may go in this issue. A decision that shapes the work goes in as a requirement or acceptance criterion; one worth keeping goes in an ADR under `docs/adr/`.
