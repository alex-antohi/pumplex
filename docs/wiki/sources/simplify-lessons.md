---
title: Simplify lessons
aliases: [Simplify effort]
type: source
created: 2026-12-13
updated: 2026-12-16
tags: [simplify, process, testing]
raw_file: raw/simplify-lessons.md
---

# Simplify lessons

## Source

- **Raw file**: [raw/simplify-lessons.md](../../raw/simplify-lessons.md)
- **Type**: effort report by the main Claude session
- **Date**: 13 Dec 2026; merged into main as 08232a8

## Summary

The owner asked to "massively simplify the app without losing functionality, fun and character".
A wayfinder map (docs/tickets/simplify/MAP.md) settled the design in 11 decision tickets. The spec
(docs/tickets/simplify/SPEC.md) holds D374–D435. Nine tracer-bullet tickets were then built in
parallel on the branch simplify-build. See [[parallel-build-sessions]].

Two test sessions checked every merge. One wrote flow tests from the spec ([[flow-tests]]). The other
drove the release build on the OPPO ([[phone-check]]). The phone found about 20 bugs that widget tests
missed. During the build the owner added D436–D439.

## Key points

- The prototype counts: screens and sheets 17 to 10, dialogs 10 to 7, setup 4 to 2 steps, XP rules 11 to 5.
- End state: 207 flow tests and the whole suite (996 pass, 0 fail) green; 7 phone rounds.
- Romanian at text scale 1.6 broke the most layouts. A one-word label shrinks; it never breaks inside the word.
- D436/D439: NEXT on a NOT IN THE PLAN card goes to the next plan exercise and skips other off-plan cards.
- D437: the scene gets shorter so the whole card fits before the first set. D438: portrait only.
- No migration: the owner allowed loss of com.alex.pumplex data (backup v9).

## Known gaps

- ChalkPick in chalk.dart is dead code; plan_asked_v1 is not in the backup.
- tools/import_original.mjs files no longer load; forged exercises are not in the backup (D78).
- Auto-save after 4 h was checked by tests only.

## Related

- [[phone-check]]
- [[flow-tests]]
- [[parallel-build-sessions]]
- [[home-list-lessons]] — the next effort
- [[simplify-effort]]
