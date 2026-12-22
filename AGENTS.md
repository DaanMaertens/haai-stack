# haai-stack

## Agent skills

### Issue tracker

Issues are tracked in GitHub Issues on DaanMaertens/haai-stack (via `gh`). See `docs/agents/issue-tracker.md`.

### Triage labels

Default vocabulary: needs-triage, needs-info, ready-for-agent, ready-for-human, wontfix. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: one `GLOSSARY.md` and `docs/adr/` at the repo root. See `docs/agents/domain.md`.

### Architecture decisions

`docs/adr/0001-harness-design-and-goals.md` holds the project's general design and goals. Read it before design work. Sub-ADRs (`docs/adr/0002-*` onward) record specific decisions: read one only when your task touches its area, judging by its title. Record new specific decisions as sub-ADRs that refine 0001; don't edit 0001 to add them.

### GitHub text

Write issues, PRs and comments with the humanizer skill. Issue bodies follow the issue skill, PR bodies the pr skill, including when another skill (to-spec, to-tickets, triage, wayfinder) asks for an issue. Never put decision history in an issue, PR or comment unless the user explicitly allows it for that one.

The pr and issue skills are our own and stay out of `skills-lock.json`, so `npx skills update` leaves them alone.
