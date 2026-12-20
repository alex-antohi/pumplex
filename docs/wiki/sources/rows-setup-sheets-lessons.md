---
title: Rows, setup, sheets lessons
aliases: [Set rows and one-screen setup lessons]
type: source
created: 2026-12-20
updated: 2026-12-20
tags: [rows-setup-sheets, process, testing, cloud]
raw_file: raw/rows-setup-sheets-lessons.md
---

# Rows, setup, sheets lessons

## Source

- **Raw file**: [raw/rows-setup-sheets-lessons.md](../../raw/rows-setup-sheets-lessons.md)
- **Type**: effort report by the main Claude session
- **Date**: 20 Dec 2026; main moved by fast-forward to b904378

## Summary

The owner gave a list of 14 changes on 20 Dec 2026: set rows as in a photo, no variation chips,
weight always editable, no DIFFICULTY, one full-screen setup with a class swipe, NEED A PLAN?,
an EN | RO toggle, BUILD A PLAN FOR ME in the Menu, the profile as a sheet, an arrow-down on every
sheet, a dropped day stays gone until the answer, and FOCUS without JUMP, CARRY and CARDIO.
See [[rows-setup-sheets]] for the owner calls.

A grill of 20 questions (5 rounds of 4, one option marked Recommended) gave the owner calls. There
was no mockup. The spec and tickets 01-14 are in docs/tickets/rows-setup-sheets/.

The whole effort ran in one cloud session. Sonnet subagents built the tickets as
[[parallel-build-sessions]], each in its own worktree, in waves by file overlap. The main session
merged one branch at a time, ran analyze and the cross-ticket tests, and pushed. There was no
[[phone-check]]: the cloud has no phone. See [[cloud-session]].

## Key points

- Agent worktrees start from origin/main, not from the integration branch. The first step of each
  brief must be `git merge --ff-only <integration branch>`.
- Agents grep their own widget keys. Old tests find a moved control by its visible text too, so 6
  tests broke outside the agents' lists. The full suite at the end found them.
- Git merged two tickets cleanly, but analyze failed: one ticket used a field that the other removed.
  Run analyze after every merge.
- When a control goes, grep its label in assets/i18n: a Buddy hint still said "tap LOG SET".
- A cloud APK cannot replace the phone apps. The owner got a side-by-side preview APK.

## Data

- Final checks: analyze clean; full suite 1459 pass, 13 skipped, 6 failed, then fixed (they were
  old BUILD A PLAN list tests, moved to the Menu row).
- Ticket 01 (set rows) took 38 minutes. 4 CPUs for up to 5 agents: tests ran with `-j 2`.
- Preview APK: 20 MB, arm64 release, about 8.5 minutes for the first build, about 1 minute later.

## Related

- [[rows-setup-sheets]] — the effort and its owner calls
- [[parallel-build-sessions]] — how the tickets ran
- [[cloud-session]] — what the cloud can and cannot do
- [[flow-tests]] — the tests that moved with the controls
- [[set-feedback]] — the new set rows
- [[exercise-variations]] — CHALK without chips
- [[burger-menu]] — BUILD A PLAN FOR ME
- [[phone-check]] — the checks still open
- [[home-list-lessons]] — an earlier effort of the same kind
