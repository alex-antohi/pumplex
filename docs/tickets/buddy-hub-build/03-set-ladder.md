# 03: Set ladder on the exercise card

**What to build:** The exercise card shows its sets as one ladder: done rows thin and lime above, ghost rows thin and dashed grey below, and the current set open in place with the existing weight dials (76 dp, D241), the total and the reps slider inside it. The separate log strip and the dots row go; the title row shows the name, "n / m" and the EDIT pencil. Bodyweight moves show only the slider. A tap on the weight total still opens the keypad.

**Blocked by:** None (can start immediately)

**Status:** done, waits for the owner's merge

Spec: `../buddy-hub/SPEC.md`. Decisions: D277. Mockup: `docs/moodboard/buddy-hub/index.html`.

- [x] Done, open and ghost rows render as in the mockup (`docs/moodboard/buddy-hub/index.html`, phone 3).
- [x] The open row holds the existing dials and slider (not rebuilt); bodyweight moves show only the slider.
- [x] "n / m" in the title row; no dots row; sideways swipe still moves cards (D66).
- [x] The keypad still opens from the weight total (D101).
- [x] New texts in en and ro; facts only, no joke, tagline or flavour lines (owner, 29 Nov 2026).
- [x] Tests on the spec's seams (whole app by widget key; the buddy line picker where lines change). Old tests that assert replaced behaviour are updated, not deleted.
- [x] `flutter analyze lib test` is clean; only the touched test files run while working.
- [x] Fits 360 x 780 dp at text scale 1.6 in Romanian (`workout_layout_test` where layout changes).
- [x] Phone check with `tools/phone/check.ps1` on `com.alex.pumplex` only; screenshots read (nothing clipped or overlapping).

## Built (13 Dec 2026): choices

- `SetLadder` and `ThinRow` are in `lib/views/set_rows.dart`. `ThinRow` (lime when filled, else a dashed grey outline) is the row for ticket 07. `DashedBorder` moved from the forge sheet to `lib/pumplex.dart`; both use it.
- The open row is `LogStrip` (`lib/views/set_log.dart`): the set number at the left, then the same dials and slider, in a 3 dp pink frame, 94 dp high.
- Ticket 04 (row touches): `SetLadder.onTapDone` opens a done row in place; a tap on its number closes it. Ticket 04 adds the hold and the ghost tap to `ThinRow`.
- The ladder scrolls. The open row never leaves the view: ONE MORE SET shows the new row only as far as the open row stays.
- **Bodyweight** (`hasWeight`): a 'body only' move has only the slider, centred. It keeps the dials when it is a Weighted variation, or when a set of today or of its last day had a weight. This changes lifting-buddy ticket 06 (dials on all bodyweight moves). Bands and balls keep the dials.
- Cardio logs no values: its rows stay thin, the current one in a pink frame.
- Rows read "10 KG × 8", or "8 REPS" with no weight. No new text keys.
- The dots stay on HOME only, until ticket 07.
- The title row is 41 dp (was 30), so the pencil's 44 dp tap box ends above the ladder.
- Not built here: the "LAST … · HISTORY" line and "+ ONE MORE SET" (ticket 05). The five-button bar stays (tickets 01 and 06), so the card is a little taller than in the mockup's room.
- Phone check: OPPO CPH2781 (360 x 791 dp), signed release build, `adb install -r`, on `com.alex.pumplex`. It was done with adb taps and screenshots on the workout card, not with `tools/phone/check.ps1`: that script installs a debug build (this phone rejects it) and drives the head editor. Seen: bodyweight and dumbbell cards, 2 sets logged, a done row opened, the keypad, ONE MORE SET. Nothing clipped. The check added Dumbbell Bicep Curl and 2 sets to the open test workout.

