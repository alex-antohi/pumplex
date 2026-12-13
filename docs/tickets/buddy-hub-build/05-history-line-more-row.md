# 05: HISTORY line and + ONE MORE SET row

**What to build:** The open set row shows a "LAST 60 x 8 · HISTORY" line; a tap puts the history line in the bubble (first last time, then all-time best, as D239). The ladder ends with a "+ ONE MORE SET" row that adds one ghost row (no log, no XP). Both HISTORY and ONE MORE SET leave the bar.

**Blocked by:** 03 (Set ladder on the exercise card)

**Status:** done, waits for the owner's merge

Spec: `../buddy-hub/SPEC.md`. Decisions: D277. Mockup: `docs/moodboard/buddy-hub/index.html`.

- [x] The HISTORY line shows last time's numbers for this set and fires the existing history event on tap.
- [x] "+ ONE MORE SET" adds one ghost row past the target, logs nothing.
- [x] The bar no longer has HISTORY or ONE MORE SET.
- [x] New texts in en and ro; facts only, no joke, tagline or flavour lines (owner, 29 Nov 2026).
- [x] Tests on the spec's seams (whole app by widget key; the buddy line picker where lines change). Old tests that assert replaced behaviour are updated, not deleted.
- [x] `flutter analyze lib test` is clean; only the touched test files run while working.
- [x] Fits 360 x 780 dp at text scale 1.6 in Romanian (`workout_layout_test` where layout changes).
- [x] Phone check with `tools/phone/check.ps1` on `com.alex.pumplex` only; screenshots read (nothing clipped or overlapping).

## Built (13 Dec 2026): choices

- The history line is `HistoryLine` in `lib/views/set_rows.dart`, key `set-history`. It is inside the pink frame of the open row, under the dials and the slider, 28 dp high. The open row is now 122 dp (was 94).
- Text: "LAST 60 × 8 · HISTORY ›". The values are last time's set with the same number as the open row, or last time's last set when that day had fewer (the dials' LAST rule, `lastSetOf`). With no weight: "LAST 8 REPS · HISTORY". With no last time: "HISTORY".
- Cardio has no controls, so the line is under its thin open row, inside the pink frame. Without it, cardio would lose HISTORY.
- "+ ONE MORE SET" is a dashed `ThinRow` at the end of the ladder, key `set-more`, 32 dp high. It calls the same `_oneMore` action and the buddy says the same line.
- The bar keeps TIP, NEXT MOVE and UNDO over DONE. Tickets 01 and 06 change the rest.
- i18n: new `card.historyLast` and `card.oneMore`. `dialogue.more` is gone. `dialogue.history` stays (the card uses it with no last time, and the HOME bar of D273 can use it).
- Not changed: the buddy's history line (last time, then the best, D239).

- On a long ladder, ONE MORE SET adds the row and the view goes back to the open set (ticket 03's rule: the open row stays in view). The new row is at the end.
- Phone check: OPPO LRV4L7TSW8T4BECU, signed arm64 release, `adb install -r`, on `com.alex.pumplex`, with adb taps and screenshots (not `check.ps1`: it installs a debug build). Seen on the dumbbell curl card: the line, both history lines in the bubble, the three-button bar, the row at the end, row 11 added, XP unchanged. No sets logged. The added planned row stays in the open test workout. Bodyweight and cardio lines were checked in tests only.

## For the merge with ticket 01 (`claude/buddy-hub-01-097227`)

Ticket 01 moved the bar's buttons into `BarSet.workout(...)`. In the merge, drop these lines:

- `lib/views/dialogue_bar.dart`, `BarSet.workout`: the parameters `onHistory` and `onMore`, and the `dialogue-history` and `dialogue-more` `BarButton` lines. `dialogue.more` is no longer in the i18n files.
- `lib/views/workout.dart`, the `BarSet.workout(...)` call: the `onHistory:` and `onMore:` arguments (with the whole `onMore` closure). The card's ladder does both now.
- `test/dialogue_bar_test.dart`: ticket 01's new tests may name the five buttons; keep three (TIP, NEXT MOVE, UNDO).
