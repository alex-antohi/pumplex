---
title: Buddy hub and a calmer active workout
labels: [wayfinder:map]
status: open
created: 2026-12-13
---

# Buddy hub and a calmer active workout

## Destination

A `SPEC.md` and an HTML mockup in `docs/moodboard/buddy-hub/` for the **Buddy hub** (HOME and after FINISH) and a redraw of the **Active workout** (dialogue bar, exercise card, world). The owner gives an OK, then the spec goes to `/to-tickets`.

## Notes

- Branch: `wayfinder/buddy-hub`, cut from `origin/lifting-buddy` (a3c6909). Worktree `../pumplex-buddy-hub`. Do not read the "workout buddy pivot" work of other sessions.
- Terms: `GLOSSARY.md` (Buddy hub, Log a set, Plan day, One-off workout). Grilling tickets also use the grilling and domain-modeling skills.
- Base spec: `docs/tickets/lifting-buddy/SPEC.md`. Flows: `screenmap/flowchart.md`. Layout maths: `lib/views/workout_layout.dart`.
- Fixed rules: a set stays one tap; the big button is **LOG SET**, in the thumb zone; every button is at least 48 dp; the keypad stays as a fallback.
- Reuse the app's screens: `showPlanSheet` (plan day), `showChalkSheet` (pick moves), `showExerciseEdit` (edit), `PxIcon('trash')`, `PxIcon('edit')`. No look-alikes.
- No joke, tagline or flavour lines in new UI text (owner, 29 Nov 2026). Say so in every brief that adds text.
- Mockups: HTML pages with shared components (one card component reused on every screen), real fonts and pixel art. No Subframe.
- Prototype tickets show 2 or 3 options side by side; the owner picks.
- Constraints: [constraints.md](constraints.md) lists every D-number the design must keep or that the owner must change. Each open ticket names its own CHANGE items under "Owner calls".

## Decisions so far

<!-- one line per closed ticket -->

- [Decision constraints](01-decision-constraints.md): about 35 decisions apply; 10 CHANGE items, each assigned to the ticket that decides it. The hub stays a state of the workout scene (D49 "no hub screen").
- [World touches](04-world-touches.md): a Buddy tap gives the next TIP line; the profile opens only from the level bar.
- [Buddy hub on HOME](02-buddy-hub-home.md): A4, day ladder: today is an open card with a TODAY tag; other days are grey rows that open in place; START WORKOUT starts the open day.
- [Exercise card layout](03-exercise-card-layout.md): B, Ladder: the current set row opens in place with the dials; done and ghost rows stay thin; shorter world.
- [Active workout bar](05-active-workout-bar.md): B, one row: NEXT MOVE + wide LOG SET; ONE MORE SET is a row at the end of the ladder; HISTORY is a line in the open set row.
- [Hub loose ends](07-hub-loose-ends.md): LAST TIME only as a row; Buddy tap on HOME gives facts; KEEP CHANGES sheet before results; NO PLAN card; new keys `buddy.hub.*`, `buddy.result.*`.
- [After FINISH](06-after-finish.md): a short results state before HOME, with best-weight lines, the next plan day, BACK HOME and SEE SESSION.

## Not yet specified

- Nothing left. Destination reached: [SPEC.md](SPEC.md) (D271-D283) and the mockup `docs/moodboard/buddy-hub/index.html`. Waiting for the owner's OK, then `/to-tickets`.

## Out of scope

- Sports other than lifting (running, climbing and others): a later map. The hub design must not block them.
- The profile screen (history, backups, lifter editor) stays as it is.
