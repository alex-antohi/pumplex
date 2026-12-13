# 06: Setup in 2 steps

**What to build:** Setup is CHARACTER (sex, head, HEIGHT, MUSCLE), then CLASS with the MODE slider and LET'S GO!!!. The area is the class home area. LET'S GO!!! builds the first plan from the class gear, whole body and the mode's size and split, and the home opens on plan day 1, so a new player logs the first set in 3 taps. The STARTING AREA step, READY? and the UPGRADE scene go. WEIGHT, language and sound move to the profile BODY tab.

**Blocked by:** 02

**Status:** done (13 Dec 2026)

Spec: `../simplify/SPEC.md` (build order table, D435). Prototype: `docs/moodboard/simplify/new-screen-map.html`.

Decisions: D400–D405, D409 (MODE label), D417 (UPGRADE scene).

- [x] New player: NEXT: CLASS, LET'S GO!!!, LOG SET = first set.
- [x] The CLASS step fits 360 x 780 dp with the mode card and LET'S GO in the bar.
- [x] Language follows the phone; sound starts on.
- [x] The welcome burst stays.
- [x] New or changed texts in en and ro; facts only, no joke, tagline or flavour lines (owner, 29 Nov 2026). Final words of D413–D415 for the screens this ticket touches.
- [x] Reuse the existing controls (`showChalkSheet`, `showExerciseEdit`, `PxIcon('trash')`, `PxIcon('edit')`, `GearRack`); no look-alikes (`CLAUDE.md`).
- [x] Tests through the widgets by key, with the store in memory. Old tests that assert replaced behaviour are updated, not deleted. Only touched test files run while working.
- [x] `flutter analyze lib test` is clean.
- [x] Fits 360 x 780 dp at text scale 1.6 in Romanian where layout changes (`workout_layout_test`).
- [x] Emulator check (see README): debug build on `emulator-5554` at 360 x 780 dp; screenshots read (nothing clipped or overlapping).

## Built (13 Dec 2026)

- Setup is CHARACTER, then CLASS. The `Scene.summary` and `Scene.migrate` scenes, `SummaryView` and
  `MigrateView` are gone. `Scene.area` stays only for the profile AREA tab (`AreaView` lost its setup buttons).
- LET'S GO!!! (`_finishSetup` in `main.dart`) saves the profile, then builds the plan with `buildPlan` (class
  gear, whole body, no focus). It builds only when there is no plan.
- WEIGHT, EN / RO and SOUND show only in the profile BODY tab. The setup body card is 64 dp shorter
  (`bodyStage` panel: 172 dp + 44 dp for each text step).
- Words: MODE; "Build your character"; "No gear" (Scrapper). Dead keys of the cut screens are gone
  (`migrate.*`, `bar.area`, `bar.summary`, `nav.nextArea`, `nav.nextReady`, `summary.tag`, `label.class`,
  `label.gear`, `label.area`).
- Left for T9: `hasOldData`, `migrateOld`, `oldBackupJson` and their store tests. No screen calls them now.
- The phone back on CLASS is BACK (to CHARACTER). On CHARACTER it still leaves the app.
- The body slider label gets smaller when a large font leaves no room for the value.
- Tests: `test/setup_test.dart` and `test/flows/setup_test.dart` (its ticket 06 skips are removed), plus the old
  setup tests updated. The emulator check ran before the README changed to "No emulator".
- Emulator, 360 x 780 dp: `docs/moodboard/simplify-build/06/` (first setup, plan day 1, first set, profile BODY
  and CLASS, DELETE CHARACTER, and a second setup in Romanian at text size 1.6).
