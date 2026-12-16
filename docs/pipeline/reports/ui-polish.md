# UI polish pass: report

Branch `claude/ui-polish-b91c8c`. Audit and before shots:
[docs/moodboard/ui-polish/REPORT.md](../../moodboard/ui-polish/REPORT.md).
Mno picked the recommended set: items 1, 2, 4, 5, 7 and D670, D671.

## Fixed

| # | What | Where |
|---|---|---|
| 1 | Every `BrutalButton` takes a tap up to 48 dp a side. The look and the layout do not change: the new `TapPad` sends a touch in the margin to the nearest point of the button. (A small button is 33 dp high.) The margin works where the parents have room (gaps, dialog padding). | `lib/pumplex.dart` (`TapPad`, `RenderTapPad`) |
| 2 | The CHALK FOCUS body tags (40 dp) take a tap up to 48 dp high, with `TapPad`. | `lib/views/chalk.dart` |
| 4 | FORGE: BACK and MELT are normal buttons now, as high as FORGE IT / SAVE. | `lib/views/forge.dart` |
| 5 | The day-name sheet and the arcade keypad open with `showBrutalSheet` (280 ms up, 200 ms down, reduced motion: at once). `showBrutalSheet` now returns a value and takes `color` and `scrollControlled`. | `lib/pumplex.dart`, `lib/views/day_sheet.dart`, `lib/views/set_log.dart` |
| 7 | The day progress check is drawn with `PxIcon('check')` (key `day-progress-check`); the text is only `2/2`. Anton has no ✓. | `lib/views/day_title.dart` |
| D670 | Press pulse: after a tap, a `BrutalButton` scales to 1.05 and back in 140 ms. None with reduced motion. | `lib/pumplex.dart` |
| D671 | `askDialog` (FINISH, every delete question) drops in from 16 dp above with a fade in 180 ms; it leaves with a 120 ms fade. At once with reduced motion. | `lib/pumplex.dart` |

D670 and D671 are approved by Mno (16 Dec 2026) but are **not in
docs/decisions.md**: the orchestrator adds them with product-rules.md.
D675 (show the phone status bar) is proposed only; see the audit report.

Not done (not picked): 3 (mod chips tap area), 6 (10 sp mono text),
8 (shots keypad step), D672-D674.

## Tests

- New: `test/ui_polish_test.dart` (8 tests, written first, all red, then green).
- Changed: `test/world_buttons_test.dart`, `test/flows/title_row_test.dart`
  (the ✓ is now a drawn icon). `test/shots_test.dart`: Menu shot and the
  `dark-ro-x1.6` config.
- Run: the 29 test files that use the changed widgets and keys: 566 pass; the one fail
  (`title_row_test`, it expected the ✓ glyph) passes after the test change.
  `flutter analyze lib test`: no issues. The whole suite was not run.

## After shots

| ![](../../moodboard/ui-polish/after/forge-finish.png) | FORGE (EN, RO 1.6): BACK as high as FORGE IT. FINISH dialog (EN, RO 1.6). |
|---|---|
| ![](../../moodboard/ui-polish/after/check-menu-chalk.png) | Day title `4/4` with the drawn check (EN, RO 1.6), Menu, CHALK RO 1.6. |

## Phone steps

1. Open FINISH with a logged set. The dialog drops in. Tap just above DISCARD,
   about 1 mm (6 dp) off the edge: it still works. Tap KEEP GOING: it fades out.
2. Tap any big button (FINISH, SAVE): it gives a short pulse.
3. Turn on Settings > Accessibility > Remove animations. Repeat steps 1 and 2:
   no drop, no pulse.
4. Log a set on every card of a day: the title count shows `n/n` and a pixel
   check, in lime.
5. Open CHALK > FORGE IT: BACK and FORGE IT are the same height. On a plan day,
   tap the day name, then the name in the DAY sheet: the name sheet slides up
   and down like CHALK.
