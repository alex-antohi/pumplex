# Report: swipe-log-07 (the bottom bar goes)

- **Train:** D
- **Branch and commit:** `claude/swipe-log-07-4c7495` at `a02dd3bb` (pushed)
- **Checks:** touched test files pass, one at a time (list below); `flutter analyze lib test`: clean. The whole suite was not run.

Tests run: `test/flows/bar_goes_test.dart` (17, new), `test/world_buttons_test.dart` (28), `test/workout_layout_test.dart` (32), `test/flows/scene_window_test.dart` (17), `test/card_fits_test.dart`, `test/card_rows_test.dart`, `test/chalk_test.dart`, `test/home_finish_test.dart`, `test/hub_bar_test.dart`, `test/quest_cards_test.dart`, `test/quest_done_test.dart`, `test/rules_bursts_test.dart`, `test/today_test.dart`, `test/trash_test.dart`, `test/semantics_labels_test.dart`, `test/app_test.dart` (64), and the flows `home`, `finish`, `setup`, `profile`, `title_row`, `day_rail`, `day_rail_polish`, `day_rail_aim`, `day_rail_direct`, `day_swipe`, `lift_day`, `lift_exercise`, `swipe_log`, `logged_sets`, `other_days`, `owner_rules`, `nudge`, `phone_r1`.

## What changed

- `lib/views/dialogue_bar.dart`: deleted (bar widget, `BarSet`, `BarButton`, heights). `test/dialogue_bar_test.dart` deleted with it.
- `lib/views/workout_layout.dart`, `lib/views/stage.dart`, `lib/main.dart`: no `front` parameter, no `stageFrontHeight`; `workoutFrame` returns `{scene, scale}`. The shell's lifter and the workout screen use the same layout, so they agree (front = 0).
- `lib/views/workout.dart`: no bar, no `_StageFront`. `_ExercisePanel` runs from the scene to the bottom edge; its list is padded `inset + 8 dp` at the bottom. FINISH, + ADD EXERCISE and the open set follow stay above the inset.
- `lib/views/lift.dart`: comments only (the held day keeps to the screen; before, to the area above LOG SET). The held day area is now the whole panel.
- `assets/i18n/en.json`, `ro.json`: removed `dialogue.done` and `dialogue.editDone`. No new text.
- `GLOSSARY.md`: Home has no bar; "Log a set" = swipe right on the Open set; "Delete a set" (swipe left) added.
- Tests: new `test/flows/bar_goes_test.dart` (stories 39–43; 360 x 780 and 360 x 791 with a 24 dp bottom inset, EN 1.0 and RO 1.6). Old tests that tapped LOG SET or used the bar as a marker now use the swipe, `open-set`, `day-title` or `exercise-part`; layout tests now expect the panel to reach the bottom edge. No old test was weakened: each bar check became a check of the new rule.

## Decision rows (the orchestrator adds them)

| D | Decision | Date | Source |
|---|---|---|---|
| D636 | **The list ends 8 dp above the bottom inset.** The list background runs to the bottom edge and under the inset (D515). The scroll area ends `inset + 8 dp` above it, so the last row, FINISH, + ADD EXERCISE and the open set (when the list follows it, D444) stay clear of the system bar. Refines D508, D515. | 16 Dec 2026 | swipe-log-07 |

product-rules.md line: "Home has no bottom bar. The list runs to the bottom edge; its rows end 8 dp above the bottom inset (D508, D515, D636). The scene keeps its height (D440, D473)."

## Phone steps (the orchestrator runs them)

Run both flows on both phones: a new character (first setup, then Home) and an existing character (profile -> BODY, then back to Home). Insets: the Samsung is 360 x 780, the OPPO 360 x 791.

1. Home: no dark bar at the bottom, no LOG SET. The list background reaches the screen bottom.
2. Swipe the open set right: it logs. Do it until the list scrolls: the open set stays fully above the gesture bar, with a small gap.
3. Reach the end with the workout FOCUS filter or by scrolling: + ADD EXERCISE and FINISH show whole above the gesture bar.
4. Log a set that levels up: the LEVEL burst does not cover the open set.
5. Lift a card and a day (long press): the held day can move over the lower part of the screen; check it does not look cut at the bottom.
6. Screenshots: read them for clipping at the bottom and for the scene height (it must not change).

## Feel risks (what the owner should try)

- The gap between the last row and the gesture bar is 8 dp plus the inset. It may feel too small or too big.
- Rows are now clipped at the line above the inset, not drawn under it. If the owner wants them to scroll under a see-through bar, this needs a change.
- A held day or card can now go down to the bottom edge (it stopped above the bar before).
- More set rows fit (63 dp more). The open set may sit lower on the screen than before.

## Open questions

- None. (The ticket's last box said to merge into `swipe-log`; the pipeline rule won: branch pushed, not merged.)
