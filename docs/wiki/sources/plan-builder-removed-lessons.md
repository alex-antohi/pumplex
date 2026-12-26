---
title: Plan builder removed lessons
aliases: [auto-built plan removed]
type: source
created: 2026-12-26
updated: 2026-12-26
tags: [setup, plan, lessons]
raw_file: raw/plan-builder-removed-lessons.md
---

# Plan builder removed lessons

## Source

- **Raw file**: [raw/plan-builder-removed-lessons.md](../../raw/plan-builder-removed-lessons.md)
- **Type**: lessons by the main Claude session
- **Date**: 26 Dec 2026

## Summary

The owner asked to remove the auto-built plan. Plan days on Home stay.

## Key points

- Gone: NEED A PLAN? on the setup screen, BUILD A PLAN FOR ME and REPLACE YOUR PLAN? in the Menu, and the gear rack sheet that the builder opened.
- LET'S GO!!! is always on. It opens the empty DAY 1. The first pick in CHALK makes the plan day.
- Plan days stay: REORDER DAYS, names, order and history. A plan the builder made earlier stays as it is.
- The gear rack opened only when no tool was lit, and only the rack could put a tool out. So in practice nobody could reach it. The saved gear stays in the store and the backup, but no screen changes it.
- Tests still need ready plans. `test/fixtures/plan_days.dart` holds `starterCycle` and `buildDay` for tests only.
- Test trap: `store.addToToday` alone makes no plan day when there is no plan. The Home screen makes DAY 1 when CHALK closes. A test must open CHALK, pick, then go back.

## Related

- [[no-plan-clutter-lessons]]
- [[rows-setup-sheets]]
- [[burger-menu]]
- [[flow-tests]]
- [[clutter-five-lessons]]
