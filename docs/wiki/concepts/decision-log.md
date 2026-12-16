---
title: Decision log
aliases: [D-numbers, Product rules]
type: concept
created: 2026-12-14
updated: 2026-12-16
tags: [process, decisions]
sources: [home-list-lessons]
---

# Decision log

Product decisions have D-numbers in docs/decisions.md, one table row each. Agents cite them in
briefs, code and tests, so every session uses the same exact rule.

## Two files

- **docs/decisions.md** is the history: every decision, with its reason and what it replaces.
- **docs/product-rules.md** lists only the rules in force now, grouped by screen, one line each with
  its D-numbers. Read it first. Open decisions.md only to see why.
- Add a decision to both files in the same commit (repo CLAUDE.md).
- docs/rules.md is a different file: the XP and game numbers table.

## Rules for parallel sessions

- The main session hands out the D-numbers in each brief and keeps the "next free" count. Sessions
  that pick their own numbers clash.
- A session that changes or widens an owner rule says so in its report. The main session asks the
  owner before the merge.
- Read each D-number in its own topic. A later row can replace only part of an older one.

## Related

- [[home-list-lessons]] — why product-rules.md exists
- [[parallel-build-sessions]] — the sessions that write decisions
- [[bug-fix-reports]]
- [[d-number-blocks]]
- [[exercise-variations]]
- [[set-feedback]]
- [[simplify-effort]]
