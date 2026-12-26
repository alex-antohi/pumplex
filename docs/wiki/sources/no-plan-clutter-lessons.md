---
title: No-plan clutter lessons
aliases: [LAST TIME removed]
type: source
created: 2026-12-26
updated: 2026-12-26
tags: [home, plan, lessons]
raw_file: raw/no-plan-clutter-lessons.md
---

# No-plan clutter lessons

## Source

- **Raw file**: [raw/no-plan-clutter-lessons.md](../../raw/no-plan-clutter-lessons.md)
- **Type**: lessons by the main Claude session
- **Date**: 26 Dec 2026

## Summary

The owner asked to remove LAST TIME, NO PLAN and SAVE AS PLAN DAY. With no plan, Home now has one
page: the empty first day, titled DAY 1. The first exercise picked in CHALK makes DAY 1 of a plan.
The DAY sheet and the + NEW WORKOUT card are gone too. The + page is REORDER DAYS and needs a plan.

## Key points

- A lifter with past workouts and no plan also starts on the empty DAY 1. The history keeps the workouts.
- `SessionFrom` kind `last` is still read, because older saved workouts have it.
- `saveTodayAsDay` stays in the store for the first pick. It has no button.
- In tests, a one-off card is empty after FINISH ([[flow-tests]]).
- The last day removed on REORDER DAYS opens the empty DAY 1 (`removePlanDay` clears the page key).
- For the OPPO, build the release with `--split-per-abi`; else `adb install -r` fails with VERSION_DOWNGRADE ([[phone-check]]).
- Same day: the auto-built plan went too ([[plan-builder-removed-lessons]]).

## Related

- [[flow-tests]]
- [[rows-setup-sheets]]
- [[plan-builder-removed-lessons]] — 26 Dec 2026: the auto-built plan removed
