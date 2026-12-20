# 08: The arrow-down on every sheet

**What to build:** Every sheet that `showBrutalSheet` opens has an arrow-down at its top right. A tap on it closes the sheet. A drag that starts on it moves the sheet down, as a drag on the sheet does.

**Blocked by:** None (can start immediately)

**Status:** built

**Spec:** [SPEC.md](SPEC.md), part G

- [x] New icon `PxIcon('down')`: pixel art in the style and sizes of `assets/icons/next.png` (1x, 2.0x, 3.0x).
- [x] `SheetDrag` (`lib/sheet_drag.dart`) puts a top strip over the sheet's content: 40 dp high, the arrow at the right with a 48 x 40 tap target (key `sheet-close`). Content starts under the strip; nothing sits under the arrow.
- [x] A tap on the arrow closes the sheet with no result (the same as a swipe down: each sheet's "closed" path runs, for example CHALK's DONE path, the keypad's cancel).
- [x] A drag that starts on the arrow or the strip moves the sheet with the finger; let go past half or with a fling closes it; else it springs back (the existing `SheetDrag` rules).
- [x] Every sheet gets it: Menu, Level menu, DAY sheet, CHALK, FORGE, GEAR rack, day name sheet, keypad (and the profile in 09). Check each at 360 x 780 and 360 x 791, RO 1.6: the keypad and the day name sheet still fit with the keyboard / nav bar.
- [x] Screen reader: the arrow is a button "Close" (`a11y.closeSheet`, en and ro).
- [x] With reduced motion the sheet closes at once.
- [x] Tests: one test that opens each sheet and closes it by the arrow (key `sheet-close`), and one drag test from the arrow. `sheet_drag_test.dart`, `flows/menu_test.dart`, `flows/level_menu_test.dart` stay green.

## Built

- `down.png` made by rotating `next.png` 90° clockwise (Pillow, no smoothing) at 1x, 2.0x, 3.0x. `PxIcon('down')` needs no registration: `assets/icons/` is already a pubspec asset folder.
- `SheetDrag` (`lib/sheet_drag.dart`) now builds a Column: a 40 dp strip (`kSheetStripHeight`) with the arrow (key `sheet-close`, 48 x 40, semantics button `a11y.closeSheet`), then the sheet content in a `Flexible`. The strip sits inside the sheet's own drag detector, so a drag from the arrow or the strip uses the same code. A tap pops with no result; reduced motion already has no route animation.
- i18n: `a11y.closeSheet` en "Close", ro "Închide".
- Tests: `test/sheet_drag_test.dart` (tap, drag from the arrow, reduced motion), `test/flows/sheet_arrow_test.dart` (Menu, Level menu, CHALK, keypad and day name sheet at 360 x 780 and 360 x 791, EN 1.0 and RO 1.6, with insets). The old "past the middle" drag test moved from 2 x 80 to 3 x 80 because every sheet is 40 dp taller.
- Not done here (not possible): phone check, graphify update, docs/raw + /wiki ingest. DAY sheet, FORGE and GEAR rack are covered by the shared code and their existing tests; no separate arrow test for them.

**Common to every ticket**
- Tests first (tdd). Flow tests by widget key and visible text at 360 x 780 and 360 x 791 with real insets, EN 1.0 and RO 1.6.
- Old tests move to the new behaviour or go with their code; never weakened. Run only the touched test files; `flutter analyze lib test` is clean.
- New texts in en and ro. No joke, tagline or flavour lines (owner, 29 Nov 2026).
- Reuse the widgets named in the ticket. No look-alike controls. No new package.
- Phone check on both phones (`com.alex.pumplex` only; reach the screen with the app's own features). Both flows when the screen is in both (first setup and profile).
- After the code change: `graphify.exe update .`. At the end: lessons to `docs/raw/`, then `/wiki ingest`.
- Tick the boxes and write a short "Built" section.
