# Popups: one component, Level drag fix

Branch `claude/popups`, from origin/next 27b937a0.

## Built
- Every popup already goes through `showBrutalSheet` (CHALK, Menu, DAY, name,
  Level menu, keypad, FORGE). No other sheet route exists. It has the same
  slide-up (280 ms out-cubic, 200 ms back), the same barrier and the same
  1:1 drag (`SheetDrag`). Reduced motion: no slide. Dialogs are unchanged.
- Cause of "CHALK just appears": CHALK builds a very heavy tree. The first
  frame took longer than the 280 ms slide, so the slide was over before it
  showed. New option `shellFraction` on `showBrutalSheet`: the sheet slides
  in as an empty shell of its height and builds its content when the slide
  is done. CHALK uses it (`kChalkSheetFraction`).

## Cause of the Level drag jump
`SheetDrag._onScroll`: when the finger went up after a pull down, the code
called `position.jumpTo(0)` to put the list back at its top. `jumpTo` ends
the list drag. The scroll-end handler then ran `_end(0)` and sprang the
sheet back (or closed it) in the middle of the drag. Fix: `correctBy(-delta)`
puts the list back and does not end the drag. The sheet now follows the finger
both ways and snaps only on release.

## Tests
- `test/sheet_drag_test.dart`: two new tests (down then up, on a scroll view
  and on a plain sheet). The scroll-view test failed before the fix (35 dp, not 50).
- `test/popup_test.dart`: CHALK is a shell while it slides, the rows come after.
- Also run: day_sheet, chalk, chalk_rows, forge_sheet tests. `flutter analyze lib test` is clean.

## Phone steps
1. Open the Level menu. Drag down 100 px, then up 40 px, without lifting. The sheet follows the finger. Let go: it springs back.
2. Tap ADD EXERCISE. The sheet slides up (empty at first for a moment, then the rows).
3. Open the Menu and the DAY sheet: same slide, same drag.
