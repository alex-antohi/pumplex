# 07: HOME day ladder

**What to build:** HOME shows a day ladder: the open day is a full quest card (name, moves, last time); today's day (the plan pointer) has a pink TODAY tag and a lime frame; every other day (other plan days, LAST TIME) is a thin grey row with its move count and last date. A tap on a row opens it in place; today folds into a thin row that keeps its TODAY tag. HOME always opens on today. START WORKOUT starts the open day and EDIT PLAN opens the PLAN sheet on it. With no plan the open card is NO PLAN (MAKE A PLAN, JUST TODAY); with no workouts there is no LAST TIME row. The world stays grey with WHAT'S TODAY? (D132).

**Blocked by:** 03 (Set ladder on the exercise card)

**Status:** built on `claude/buddy-hub-07-5c95bd`, phone checked (13 Dec 2026)

Spec: `../buddy-hub/SPEC.md`. Decisions: D272, D274. Mockup: `docs/moodboard/buddy-hub/index.html`.

- [x] HOME opens on today with the TODAY tag and lime frame; other days are thin grey rows.
- [x] Tap a row: that day opens in place; today folds and keeps its tag.
- [x] START WORKOUT starts the open day (existing start paths); EDIT PLAN opens the PLAN sheet on the open day.
- [x] No plan: NO PLAN card with MAKE A PLAN and JUST TODAY; no workouts: no LAST TIME row.
- [x] The plan pointer rules do not change (D130).
- [x] New texts in en and ro; facts only, no joke, tagline or flavour lines (owner, 29 Nov 2026).
- [x] Tests on the spec's seams (whole app by widget key; the buddy line picker where lines change). Old tests that assert replaced behaviour are updated, not deleted.
- [x] `flutter analyze lib test` is clean; only the touched test files run while working.
- [x] Fits 360 x 780 dp at text scale 1.6 in Romanian (`workout_layout_test` where layout changes).
- [x] Phone check with `tools/phone/check.ps1` on `com.alex.pumplex` only; screenshots read (nothing clipped or overlapping).

## Choices (ticket 07)

- The ladder is `DayLadder` (`lib/views/day_ladder.dart`). Its rows are `ThinRow`, 36 dp high as in the mockup (under the 44 dp of D100, so that the card has room).
- Order: today, the other plan days in cycle order, LAST TIME, FREE WORKOUT. No plan: FREE WORKOUT (open), LAST TIME.
- With a plan the FREE WORKOUT row stays: it is the only way from HOME to a one-off workout until ticket 08 adds NEW WORKOUT. Ticket 08 can then remove it.
- The open day is `_openDay` / `_openKey` in `_WorkoutViewState`. It drops on a workout and on the lifter profile. CANCEL now returns to today, not to the card it started from.
- START WORKOUT and EDIT PLAN stay on the card. Ticket 08 moves them to the bar.
- The card is compact so that it fits: the tag sits on the frame, EDIT PLAN is on the title line, the moves flow in lines, MAKE A PLAN and JUST TODAY are side by side.
- LAST TIME has EDIT PLAN with a plan too. It opens the PLAN sheet on the day that was open last (LAST TIME is not a plan day).
- A day never done shows its move count only. The date is the app's short date, not "3 days ago".
- `today.quest.next` and `today.quest.or` are removed. New keys: `buddy.hub.today`, `justToday`, `last`, `moves`.
- Phone check on the OPPO (release build, adb taps, not `check.ps1`, which installs a debug build there). The owner said to cancel the open DAY 2 workout. Seen: HOME on today, a row opens in place, today keeps its tag, FREE WORKOUT, EDIT PLAN on today, START WORKOUT, HOME on today after a restart. Not seen on the phone: no plan, Romanian, large text (screenshot tests cover them).
