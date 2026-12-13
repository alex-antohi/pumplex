# 01 Dialogue bar; DONE logs, world tap off

Status: done (12 Dec 2026, branch claude/priceless-morse-f8906d). Needs owner: no. Spec rules 1–3. D229, D230.

## What

- A `DialogueBar` widget under the world in `lib/views/workout.dart`: DONE – YOUR TURN (full width, biggest) and a row with TIP, NEXT MOVE, ONE MORE SET, UNDO (each ≥ 48 dp).
- DONE calls the same path as the old world tap (`_hit` → `store.addSet`), with the same haptics and sound.
- UNDO calls `_undo`. NEXT MOVE moves the carousel one card on; disabled on the last card.
- TIP and ONE MORE SET are wired as no-ops with keys for now (tickets 07 and 04).
- The world object no longer logs or undoes a set (remove `onHit` / hold from `AreaScene` for sets).
- Space: the world and card keep fitting on a 360 × 780 dp screen; check `workout_layout.dart`.

## Done when

- Widget tests: DONE adds one set; UNDO removes one; NEXT MOVE shows card 2; a tap on the world object adds nothing.
- Update the set-logging tests that tap the world object.
- `flutter analyze lib test` is clean. Phone check: nothing clipped.

## Notes (done)

- `lib/views/dialogue_bar.dart`: `DialogueBar`, 117 dp with the stage front's edge (`stageFrontHeight`). Keys `dialogue-done`, `-tip`, `-next`, `-more`, `-undo`. On HOME every button is off.
- `AreaScene`: `onHit` / `onUndo` / `hitLabel` are gone; `live` turns on the loops and critters. `world-object` is a keyed spot with no tap. The lifter tap zone is now the whole lifter.
- The set-count plate and the UNDO plate are gone; the world's marks show the count until ticket 04 adds the rows.
- The card title row is capped to the card room, so a large font on the least room shrinks the title (no 1 dp overflow).
- On a 360 x 780 view with a 101 dp top bar the signs now sit over the scene (D163 fallback). The owner's 360 x 790 phone keeps the sign strip.
- Test render at 360 x 790 dp: `docs/moodboard/lifting-buddy/app_t01_workout_test-render.png`.
- Phone check (OPPO CPH2781, LRV4L7TSW8T4BECU, 360 x 791 dp): done, nothing clipped. Shot (real data, so not in git; the repo is public): `build/phone/app_t01_start.png` in the main checkout.
- Choice: I did not run `tools/phone/check.ps1 -Build`. It builds a debug APK, which cannot replace the upload-key release build of `com.alex.pumplex` on the phone. The script would then open the old app and swipe hair and skin in the real character's head editor. Instead I built `flutter build apk --release --split-per-abi --target-platform android-arm64` with the upload key, ran `adb install -r` (data kept), opened the app and took one screenshot. No taps in the app: DONE would log a set in the owner's real data.
- Choice: the Romanian labels are GATA – RÂNDUL TĂU, SFAT, URMĂTORUL, ÎNCĂ O SERIE. The owner may change them.
- Choice: on HOME (no workout) all bar buttons are off; NEXT MOVE does not step through the day cards.
- Open: the sky hint still says "SCRATCH THE WALL" (tap the object). Ticket 02's bubble should replace it.
