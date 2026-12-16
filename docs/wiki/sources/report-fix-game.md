---
title: "Report: fix game logic"
aliases: [fix game logic]
type: source
created: 2026-12-16
updated: 2026-12-16
tags: [bugfix, plan]
raw_file: raw/report-fix-game.md
---

# Report: fix game logic

## Source

- **Raw file**: [raw/report-fix-game.md](../../raw/report-fix-game.md)
- **Type**: fix report
- **Date**: 11 Dec 2026

## Summary

Rebuilding a plan at Sweat changed the second move of each day. D168 says Sweat keeps the first 2 moves.

## Key points

- Cause: the keep rule used difficulty <= 2 instead of < 2.
- Fix: keep = difficulty < 2 ? 1 : 2 in lib/game/plan.dart. The old test had the same mistake.
- Lesson: 'from Sweat on' includes Sweat. Other docs agree (D183, DESIGN.md).
- Open: docs/rules.md still marks D160 and D151 as not built; the code has both.

State facts are dated. Check the repo before you rely on them.

## Related

- [[bug-fix-reports]]
