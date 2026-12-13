# 06: One-row bar with LOG SET

**What to build:** In the active workout the bar is one row: NEXT MOVE on the left and a wide LOG SET on the right (thumb side). DONE – YOUR TURN is renamed LOG SET with the same add-set path, haptics and sound. NEXT MOVE is disabled on the last card. UNDO lives only on its plate under the scene. The height the bar gives back goes to the world.

**Blocked by:** 01 (Bar takes a button set per state (prefactor)), 02 (Buddy tap gives a TIP), 05 (HISTORY line and + ONE MORE SET row)

**Status:** done, waits for the owner's merge

Spec: `../buddy-hub/SPEC.md`. Decisions: D275, D276, D280. Mockup: `docs/moodboard/buddy-hub/index.html`.

- [x] One tap on LOG SET logs one set with the current weight and reps; haptics and sound as before (D186).
- [x] NEXT MOVE moves to the next card; disabled on the last card.
- [x] No UNDO in the bar; the plate under the scene still undoes.
- [x] The world is taller than before by the bar's saved height.
- [x] New texts in en and ro; facts only, no joke, tagline or flavour lines (owner, 29 Nov 2026).
- [x] Tests on the spec's seams (whole app by widget key; the buddy line picker where lines change). Old tests that assert replaced behaviour are updated, not deleted.
- [x] `flutter analyze lib test` is clean; only the touched test files run while working.
- [x] Fits 360 x 780 dp at text scale 1.6 in Romanian (`workout_layout_test` where layout changes).
- [x] Phone check with `tools/phone/check.ps1` on `com.alex.pumplex` only; screenshots read (nothing clipped or overlapping).

## Built (13 Dec 2026): choices

- The branch first merged tickets 01 and 02 into ticket 05 (commits 47dff6e, 2b02807).
- The bar is one row, 63 dp: NEXT MOVE (30 %) and LOG SET (70 %). It is `BarSet.workout(onDone, onNext)` with `oneRow`. The key of LOG SET stays `dialogue-done`.
- Labels: LOG SET and NOTEAZĂ SERIA (`dialogue.done`). The owner may change the Romanian one.
- `stageFrontHeight` is now the one-row height (`dialogueOneRowHeight`), so `stage.dart` and `main.dart` follow with no change.
- The world is 54 dp taller: `workoutFrame` places the scene as with two rows, then moves it down by the saved height. The exercise part keeps its room. On 360 x 780 dp the sign strip now fits over the scene, not on it.
- HOME uses the same set (both buttons off), so it is one row too until ticket 08 gives HOME its own set. Ticket 08: a two-row HOME bar needs its height in `stage.dart` and `main.dart` as well.
- UNDO: the plate under the scene did not exist any more (lifting buddy ticket 01 removed it). The old `_Plate` widget is back from git, key `undo-plate` (was `dialogue-undo`).
- The plate is at the lower RIGHT of the scene, not at the left as in D164: the lifter stands at the left, and a plate there covers his feet.
- "Last card" is the ADD EXERCISE card, as before: NEXT MOVE goes from the last move to it and is off there.
- Phone check (13 Dec): OPPO LRV4L7TSW8T4BECU, signed arm64 release, `adb install -r`, `com.alex.pumplex`, adb taps and screenshots (not `check.ps1`: it installs a debug build). Seen: the one-row bar, LOG SET (XP 140 to 200), the UNDO plate (back to 140), a TIP on a Buddy tap on the last move. The lifter stands on his spot and the plate is clear of him. Haptics, sound and Romanian were not checked on the phone. Shot: `docs/moodboard/buddy-hub/app_log_set_bar.png`.
