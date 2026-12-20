# 01: Set rows as in the photo, with the check

**What to build:** Every set row of a Home exercise card is always open, as in [set-rows-photo.jpg](set-rows-photo.jpg): the pink set number, the WEIGHT box, "×", the REPS box and the CHECK. A tap on a box opens the keypad for that row. A tap on the check logs the set; a tap on a lit check un-logs it and keeps its values. The open row, LOG SET (hold), DONE and the set trash go from the card.

**Blocked by:** None (can start immediately)

**Status:** not started

**Spec:** [SPEC.md](SPEC.md), part A

- [ ] A row (`set_rows.dart`): set number (pink, display font), WEIGHT box, "×", REPS box, CHECK button with the brutal shadow. Box fill and border as in the photo. Rows fit 360 dp at RO 1.6 (no clip, no overlap).
- [ ] A row that is not logged shows its planned values (`plannedSetLog`) in grey. A typed value shows in white.
- [ ] Each row keeps its own planned value: a value typed in row 1 does not change rows 2-4 (owner, 20 Dec 2026).
- [ ] A tap on a box opens `ArcadeKeypad` (digits only, a point for kg) for that row and that value. Reuse `NumberValue` for the box if it can take the photo look; else change it, no copy.
- [ ] A tap on the check logs the set: lime fill, dark `PxIcon('check')`, white numbers. Set sound, haptic, XP and bursts as LOG SET now. No hold, no fire.
- [ ] A tap on a lit check un-logs the set: its XP goes (as a deleted set now); the row keeps its values in white; the check goes dark. A tap again logs it with the same values.
- [ ] A logged set's box opens the keypad; the new value saves; the set stays logged.
- [ ] + ONE MORE SET stays under the rows. Cardio rows: the set number and the check only.
- [ ] The first row that is not logged is still the "next set" for the Buddy line and the hub bar (`store.openSet`).
- [ ] Screen reader: a row reads "Set n, w kg, r reps, logged / not logged"; the check is a button "Log set" / "Unlog set" (en and ro).
- [ ] CLAUDE.md "Work style": the set row lines say: a tap on the check logs a set; a tap on a lit check un-logs it; no trash, no DONE, no swipes (owner, 20 Dec 2026).
- [ ] Tests to move: `flows/log_set_button_test.dart`, `flows/logged_sets_test.dart`, `flows/support.dart`, `set_tap_test.dart`, `set_rows_test.dart`, `card_rows_test.dart`, `set_log_test.dart`, `number_inputs_test.dart`, `sound_test.dart`, `app_test.dart` (keys `log-set`, `set-done`, `set-delete`, `log-strip`).

**Common to every ticket**
- Tests first (tdd). Flow tests by widget key and visible text at 360 x 780 and 360 x 791 with real insets, EN 1.0 and RO 1.6.
- Old tests move to the new behaviour or go with their code; never weakened. Run only the touched test files; `flutter analyze lib test` is clean.
- New texts in en and ro. No joke, tagline or flavour lines (owner, 29 Nov 2026).
- Reuse the widgets named in the ticket. No look-alike controls. No new package.
- Phone check on both phones (`com.alex.pumplex` only; reach the screen with the app's own features). Both flows when the screen is in both (first setup and profile).
- After the code change: `graphify.exe update .`. At the end: lessons to `docs/raw/`, then `/wiki ingest`.
- Tick the boxes and write a short "Built" section.
