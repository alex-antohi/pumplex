---
title: Active workout for climbing
labels: [wayfinder:prototype]
status: closed
assignee: wb-07
parent: MAP.md
blocked_by:
  - 04-climbing-grades-and-sends.md
---

# Active workout for climbing

## Question

How does the player log sends per grade during a climbing session (D246) with one hand and chalky fingers, for routes, bouldering and gym bouldering in one flow? What does the buddy do between climbs, and what does the summary show?

## Resolution (13 Dec 2026)

Owner answers on the mockup `docs/moodboard/workout-buddy/07-climbing/` (all recommendations accepted). Decisions D344–D352.

- Log: +1 TRY and SEND as the big split bottom row, NO SEND small; one row per climb (D344).
- Grade: `RepsSlider` with a grade list (D345). Three swiped cards, one per kind (D346). Rows fixed by a tap (D347).
- Scales, gym colours, style from tries (D348, D349). Between climbs, screen on (D350, D352). Summary: the WORKOUT COMPLETE card (D351).

For the spec:

- Reused widgets: the lifting workout layout, `CoachBubble`, `DialogueBar` (needs its labels, keys and the split big row as parameters), `RepsSlider` (needs a range, labels, a wider ruler; the lifting keys and tests stay), `SetRowsBox` (needs a grade cell and the no-send look; it is typed to `SetLog` today), the card dots, `IntroCard`.
- The climb row (for ticket 09): kind, scale, grade, rank, result, tries (≥ 1), time, critical roll, and a gym id (empty in v1) so several gyms need no migration. Style is computed from the tries (D349), not stored; this changes ticket 04's row.
- The 20-a-day XP cap counts by each row's time (a session can run over midnight, D150); a removed row frees its place.
- Left to ticket 09 on purpose: the +50 (D253) when FINISH has no rows (compare D270 for time sports).
- Not asked, proposals only: NO SEND is off at 0 falls; with falls open, a grade change makes the buddy say them ("V5. 3 falls open."); a fixed row keeps its first critical roll, so a toggle cannot reroll; a session with no send reads "0 SENDS · 8 TRIES"; check the two big buttons with one thumb on the phone.

New ticket: [Climbing pencil: grade scale and gym colour map](07a-climbing-pencil-scales-and-colours.md).
