# Report: progression 05, level button, Level menu and the profile doors

- **Train:** progression
- **Branch and commit:** `claude/prog-05` at `9677c9b6` (pushed), from `origin/progression` (02 and 04 in)
- **Checks:** pass: `test/flows/level_menu_test.dart` (new, 13), `test/flows/areas_test.dart`, `test/flows/profile_test.dart`, `test/flows/menu_test.dart`, `test/flows/menu_backup_test.dart`, `test/flows/lift_exercise_test.dart`, `test/highest_level_test.dart`, `test/app_test.dart`, `test/profile_test.dart`, `test/setup_test.dart`, `test/class_screen_test.dart`, `test/area_lifter_test.dart`, `test/body_card_scale_test.dart`, `test/body_slider_steps_test.dart`, `test/loops_test.dart`, `test/a11y_text_test.dart`, `test/semantics_labels_test.dart`, `test/phone_bugs_test.dart`, `test/phone_bugs_r4_test.dart`, `test/workout_layout_test.dart`. `flutter analyze lib test`: clean. Whole suite not run.

## What changed

- `lib/views/level_menu.dart` (new): `LevelButton` (a `Brutal` box in a `Pressable`, key `top-level`; line 1 `LVL n` + title of the Highest level in a FittedBox, line 2 the XP bar `level-bar`, the `PxIcon('next')` arrow, 44 dp tap box), `showLevelMenu` (a `showBrutalSheet`, no title row), `LevelMenuSheet`: head (LVL of the level now, title of the Highest level, PROFILE sky with `PxIcon('user')`, key `level-menu-profile`), XP bar with `into / need XP`, the NEXT box (`level-next`, gone at the top), the ladder (`ladder-row-<level>`: check = open, lime = next, lock = locked; item rows only with art, so none today). Open area rows have a sky AREA button (`ladder-area-<id>`, 44 dp). Locked rows take no tap. Back, a tap outside and a swipe down close the sheet; the list scrolls.
- `lib/main.dart`: the old `_TopLevel` is gone. The button opens only the Level menu. PROFILE runs `_openProfile` (BODY). AREA runs `_openProfileArea`: it sets the profile area (only an open area), then opens the profile on tab 2 (AREA). No-hole phones: the button has its own row under the logo row, full width (D563). Centre hole: the button sits right of the hole as before (D589). The button is not shown while the profile is open (its tall bar took room from the tabs: `a11y_text_test` failed in RO x1.3 until I did this); the bar shows its info text there, as the burger already hides there.
- Texts, EN and RO: `a11y.levelBar` changed (adds the title and "opens the level menu"), `level.profile`, `level.next`, `level.xp`. The AREA label reuses `editor.area`. No joke or flavour text.
- Tests: the door helper `openProfile` (flows/support) and the new `test/level_door.dart` (`openProfileDoor`) tap the level button, then PROFILE. About 45 old taps on `top-level` now use the door. Changed asserts: `semantics_labels_test` (new label text), `workout_layout_test` (finds the level text by key `level-button-lvl`). Nothing else weakened.

## Decision rows (the orchestrator adds them)

None new (D560–D565, D569, D574, D575, D578 cover it). One small call you may want a row for: **the level button is hidden while the profile is open.**

## Phone steps (the orchestrator runs them)

1. OPPO (centre camera hole): Home. The button sits right of the hole: LVL n + title on line 1, the XP bar on line 2, the arrow. Nothing is cut; the logo and burger are left of the hole. Tap it: the Level menu rises. Check the ladder scrolls, NEXT shows the right rung, open rows have a check and AREA.
2. Samsung RZCW713YH4L (no hole, D563): the button is on its own row under the logo row, full width. Same checks. Compare the bar height with before: it is about 26 dp taller.
3. In the menu: PROFILE opens the profile on BODY. Back to Home, open the menu, tap AREA on an open row (a character with a later area): the profile opens on the AREA tab on that area and the HOME scene is that area afterwards.
4. Phone back, a tap on the dark part and a swipe down each close the menu. The button presses in when tapped.

## Feel risks (what the owner should try)

- The no-hole bar is taller (a second row of 44 dp); the world gets less height on small phones.
- The title is 9 dp mono (as in the mockup); with a long title it scales down.
- The profile no longer shows the level button: the owner may want the level there too.

## Open questions

- Is it right to hide the button in the profile? (I did it to keep the profile tabs' room.)
