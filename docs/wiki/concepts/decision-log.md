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

> Retired 16 Dec 2026: decisions.md and product-rules.md were deleted; old D-numbers are labels only; see git history `git show 35f1695a:docs/decisions.md`.

Product decisions had D-numbers in the old decisions.md, one table row each. Agents cite them in
briefs, code and tests, so every session uses the same exact rule.

## Now

- The tests are the rules. No file holds decisions or rules any more.
- docs/rules.md is a different file: the XP and game numbers table.

## Rules for parallel sessions

- Historical: the main session handed out D-numbers. No agent writes D-numbers now.
- A session that changes or widens an owner rule says so in its report. The main session asks the
  owner before the merge.
- Read each D-number in its own topic. A later row can replace only part of an older one.

## Related

- [[home-list-lessons]] — why the rules list existed
- [[parallel-build-sessions]] — the sessions that write decisions
- [[bug-fix-reports]]
- [[d-number-blocks]]
- [[exercise-variations]]
- [[set-feedback]]
- [[simplify-effort]]
