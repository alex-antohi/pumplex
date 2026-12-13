# 02: Home A, the first set starts the workout

**What to build:** The home is one state. The open card is a draft workout in memory: it shows its set ladder and the bar NEXT | LOG SET before any set, and the first LOG SET saves it and starts the workout. The home opens on the open workout, else today's plan day, else LAST TIME (no plan), else an empty card. Other days are thin rows under the card (empty plan days show as EMPTY; LAST TIME stays as a row with a plan); a tap swaps the draft. The rows fold away after the first set. UNDO of the only set returns to the draft. START WORKOUT goes; NEXT MOVE reads NEXT.

**Blocked by:** 01

**Status:** done (13 Dec 2026)

Spec: `../simplify/SPEC.md` (build order table, D435). Prototype: `docs/moodboard/simplify/new-screen-map.html`.

Decisions: D374, D375, D379, D380, D413 (NEXT), D422, D426, D434.

- [x] A returning player with a plan logs a set in 1 tap from app open; with only history, also 1 tap.
- [x] Before the first set nothing is saved (close and reopen: no workout).
- [x] The opening order holds for all 4 start cases.
- [x] Empty plan days show as EMPTY rows; LAST TIME row stays with a plan.
- [x] Day rows fold after the first set and come back after the workout ends.
- [x] UNDO of the only set leaves no workout and gives the XP back.
- [x] New or changed texts in en and ro; facts only, no joke, tagline or flavour lines (owner, 29 Nov 2026). Final words of D413–D415 for the screens this ticket touches.
- [x] Reuse the existing controls (`showChalkSheet`, `showExerciseEdit`, `PxIcon('trash')`, `PxIcon('edit')`, `GearRack`); no look-alikes (`CLAUDE.md`).
- [x] Tests through the widgets by key, with the store in memory. Old tests that assert replaced behaviour are updated, not deleted. Only touched test files run while working.
- [x] `flutter analyze lib test` is clean.
- [x] Fits 360 x 780 dp at text scale 1.6 in Romanian where layout changes (`workout_layout_test`).
- [x] Emulator check (see README): release x64 build on `emulator-5554` (the debug APK does not fit) at 360 x 780 dp; screenshots read (nothing clipped or overlapping).

## Built

- `store.dart`: one card field `_card` and one write point `_put`. The draft is saved only when it has a set.
  `openCard(key)` swaps the draft. UNDO of the only set keeps the session id (the critical roll stays the same).
  `startPicked`, `startLast`, `acceptQuest`, `acceptSideQuest`, `planDayHasMoves` are gone. `addSet` starts the workout.
- `workout.dart`: one HOME. No START WORKOUT, no EDIT PLAN or HISTORY bar buttons, no quest card, no grey world,
  no start flash. `day_ladder.dart`: thin day rows under the card (38 dp, so that two rows fit at 360 x 780).
- Interim, until the later tickets:
  - + NEW WORKOUT opens PLAN DAY | JUST TODAY | BACK, so the PLAN sheet stays reachable (T5 replaces it).
  - With no plan, the empty card has MAKE A PLAN (BUILD A PLAN is T5).
  - HISTORY is the last Buddy fact before the first set (the full cycle is T3).
  - Edits of a plan day's draft before the first set stay in memory only (T4).
- The rows scroll when there are more than two (a plan with 3 days shows 2 rows).
- Before the first set the title row is low (about 25 dp), so the set controls move a little at the first LOG SET.

### Fable advisor, main points

1. Keep the draft idea (D422), but use one field and one write point, not two fields. Done.
2. The store owns the opening order. Done.
3. Critical risk: a new id after UNDO re-rolls the critical. The card keeps its id. Done.
4. Demotion must cover trash, swap and melt. `_put` does this. A plan change, import, FINISH and CANCEL drop the draft.
5. Keep one bar height before and after the first set. Keep free-card picks after UNDO. Drop a saved open session with
   no sets at load. Remove the FINISH-with-no-sets code. All done.

### Checks

- Touched test files: all pass. `flutter analyze lib test`: clean.
- Emulator, 360 x 780 dp: `docs/moodboard/simplify-build/02/` (open workout, draft, first set, UNDO, results,
  rows, + NEW WORKOUT bar, text size 1.6). Romanian was checked in widget tests only.
