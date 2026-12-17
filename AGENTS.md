## Agent skills

### Issue tracker

Issues live as GitHub issues (ericmasiello/SuperSub), managed via the `gh` CLI. See `docs/agents/issue-tracker.md`.

### Triage labels

Default label vocabulary (needs-triage, needs-info, ready-for-agent, ready-for-human, wontfix). See `docs/agents/triage-labels.md`.

### Next-action labels

`next:*` labels (grill, decide, design, split, wait, human-task) say what the maintainer does next with a ticket. When a session finishes the action one names, it removes that label and adds what comes next. See `docs/agents/triage-labels.md`; the `next-action` skill works through them.

### Domain docs

Single-context layout: root `GLOSSARY.md` + `docs/adr/`. See `docs/agents/domain.md`.
