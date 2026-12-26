---
title: Rows, setup, sheets effort
aliases: [Set rows and one-screen setup]
type: entity
created: 2026-12-20
updated: 2026-12-26
tags: [rows-setup-sheets, map]
sources: [rows-setup-sheets-lessons, no-plan-clutter-lessons]
---

# Rows, setup, sheets effort

The owner's list of 20 Dec 2026. Spec parts A-H and tickets 01-14 are in
docs/tickets/rows-setup-sheets/ (SPEC.md, README.md, set-rows-photo.jpg). All 14 tickets were
built in one cloud session and reached main on 20 Dec 2026 (b904378). See [[rows-setup-sheets-lessons]].

## Parts and tickets

| Part | What | Tickets |
|---|---|---|
| A | Set rows as in the photo: number, WEIGHT, REPS, check | 01, 02, 03 |
| B | CHALK without variation chips | 12 |
| C | One full-screen setup: class swipe, NEED A PLAN?, no DIFFICULTY, EN \| RO toggle | 04, 05, 06, 07 |
| D | A dropped day or card stays gone until the REMOVE answer | 13 |
| E | BUILD A PLAN FOR ME in the burger Menu | 11 |
| F | The profile as a sheet; the LIFTER tab joins BODY and CLASS | 09, 10 |
| G | An arrow-down on every sheet | 08 |
| H | FOCUS without JUMP, CARRY and CARDIO | 14 |

## Owner calls (20 Dec 2026)

- A tap on the check logs a set (no hold). A tap on a lit check un-logs it; the values stay.
  All rows are always open. Logged: lime check, white numbers. Each row keeps its own value.
  See [[set-feedback]].
- A bodyweight move has a live WEIGHT box ("—" until typed).
- One setup screen. LET'S GO!!! is always on. NEED A PLAN? is gone (26 Dec 2026, [[plan-builder-removed-lessons]]).
  The class swipe shows name, gear and dots. Language: no visible switch. Five quick taps on the PUMPLEX logo change EN / RO, in setup and on Home (owner, 26 Dec 2026).
- Without DIFFICULTY, a built plan day has 4 exercises (Sweat).
- The lifter does not pick a variation: CHALK adds the default one. See [[exercise-variations]].
- BUILD A PLAN FOR ME is gone from the Menu (26 Dec 2026, [[plan-builder-removed-lessons]]).
  See [[burger-menu]].
- The profile is a sheet at 82% (as CHALK) with tabs LIFTER | AREA | WORKOUTS and no BACK.
- A tap on the arrow-down closes the sheet. A drag down also closes it. Every sheet has the arrow.
- Days and cards stay gone until the REMOVE question is answered; KEEP brings them back.

## Open: check on the phone

These are agent choices. The owner did not see them on a phone yet ([[phone-check]]):

- An uncheck in the middle moves the later sets up.
- A check out of order logs that row's values as the next set. Since 23 Dec 2026 the values typed on the
  first open row move to the row that was checked, so nothing typed is lost.
- Planned grey is 60% ink (lighter than the photo, for 4.5:1 contrast).
- Every sheet is 40 dp taller (the arrow strip), CHALK and the profile too.
- The Buddy hint says "...instead: tap a check."

## Fixed after the effort (23 Dec 2026, 45d0ef6)

A code review found five bugs in the set rows and sheets. The tests are test/flows/row_values_test.dart
and test/flows/sheet_arrow_test.dart.

- A value typed after an un-log is saved by the next check.
- Values typed but not logged end with the workout (SAVE and DISCARD).
- An un-log of an extra set after an app restart keeps its row.
- A sheet has no 9/16 height limit any more. The arrow strip made the keypad too tall for it on 360 x 640 dp.

## Related

- [[no-plan-clutter-lessons]] — 26 Dec 2026: LAST TIME, NO PLAN and SAVE AS PLAN DAY removed
- [[rows-setup-sheets-lessons]] — source
- [[set-feedback]] — the new set rows
- [[exercise-variations]] — chips gone
- [[burger-menu]] — BUILD A PLAN FOR ME (gone)
- [[plan-builder-removed-lessons]] — 26 Dec 2026: the auto-built plan removed
- [[phone-check]] — open checks
- [[cloud-session]] — where it was built
- [[parallel-build-sessions]] — how the subagents ran
- [[cross-map-order]] — what is left to build
- [[tutorial]] — its steps must follow these controls
- [[lifting-buddy]] — its inputs became the set rows
