# Report: progression 05b, the no-hole level row keeps its old height

- **Train:** progression
- **Branch and commit:** `claude/prog-05b` at `fba9208d` (pushed), from `origin/progression` (06 in, d11d7f94)
- **Checks:** pass, with no test number changed: `test/flows/scene_window_test.dart` (17), `test/flows/title_row_test.dart` (28), `test/flows/level_menu_test.dart`, `test/flows/unlock_test.dart`, `test/a11y_text_test.dart`, `test/semantics_labels_test.dart`, `test/workout_layout_test.dart`. `flutter analyze lib test`: clean. All of `test/flows` once: **676 pass, 0 fail**.

## What changed

- `lib/main.dart` `_TopBar`: on phones with no centre hole the bar is the old Row again: burger, the logo and the level row, with the same height as before ticket 05 (logo + 5 + 18 + 10). The 10 dp under the row move from the bar's padding into the row's slot. The tap area is a 44 dp box (`Positioned`, bottom of the slot) that reaches 11 dp up beside the logo and over the 10 dp below. `level` is now a builder `(compact) => LevelButton(...)`; the hole bar calls it with `false`.
- `lib/views/level_menu.dart`: `LevelButton(compact: true)`: one 18 dp line (LVL n, the title, the XP bar, the arrow) in a `Brutal` box, shrinks to fit; the Pressable (key `top-level`) is 44 dp; the lime dot sits on its corner. The centre-hole button is unchanged (two lines, 44 dp).
- No test changed.

## Decision rows (the orchestrator adds them)

| D | Decision | Date | Source |
|---|---|---|---|
| D680 | **The no-hole level row keeps its old height; the button is compact, its tap area 44 dp.** On phones with no centre camera hole the level row under the logo has the height it had before the level button (one 18 dp line: LVL n, title, XP bar, arrow, shrinks to fit). The tap area stays at least 44 dp (invisible). Refines D563. | 16 Dec 2026 | Owner / progression-05b |

product-rules.md line(s): where D563 says the no-hole button has a full-width level row, say: the level row keeps its old height; the button is one compact line; its tap area is 44 dp.

## Phone steps (the orchestrator runs them)

1. Samsung RZCW713YH4L (no hole): Home. The top bar is as high as before 05. The compact button shows LVL n, the title and a short XP bar; nothing is cut. Tap its middle, and a point just above and just below it: the Level menu opens each time (44 dp).
2. Long title (level 50) and the lime dot (after a new area): the title shrinks, the dot stays visible.
3. OPPO (centre hole): the two-line button is unchanged.

## Feel risks (what the owner should try)

- The compact button is 18 dp high: the type is small (LVL 12 dp, title 8 dp).

## Open questions

- None.
