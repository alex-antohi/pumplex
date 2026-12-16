# Day drag fix (owner finger check, build 2031)

Branch `claude/day-drag-fix` (from origin/next 27b937a0). No decision rows, no product-rules edits.

## 1. A hold on the day name did nothing on the phone
Could not reproduce with a clean hold: the hit test, the gesture arena (only the tap and the lift recogniser compete, the lift wins) and the deferred measure all work at 360x780 and 360x791 with phone insets.

Most likely cause (red test, now green): the hold lives only 400 ms and ends if the finger drifts past the touch slop. Android's slop is about 8 dp (Flutter's default is 18 dp); a thumb drifts about 9 dp in 400 ms. On a card title the list then scrolls, so the owner sees something. On the day name nothing else claims the touch, so the tap and the lift both give up and nothing happens. Same class as swipe-log C.1.
Fix: `_LiftLayerState._holdSettings` gives the lift recogniser `max(phone slop, kTouchSlop)`.
Test: `test/flows/day_hold_phone_test.dart` (9 tests): `physicalTouchSlop: 24`, hold on the text, the left edge and the right of the name, jitter 0 / 3 / 6 dp on each axis (6 dp = 8.5 dp drift). The 6 dp cases failed before the fix.
Not proven on the phone. If it still fails there, check the system back-gesture zone at the left edge (the name starts at 10 dp) and note which point of the name was held.

## 2. REORDER DAYS
- A button on the + NEW WORKOUT card, under + NEW WORKOUT (`day-reorder`, BrutalButton, sky). en REORDER DAYS, ro ORDINEA ZILELOR (`day.reorder`). Shows when the plan has days.
- It opens the same day rows (`DayRows(reorder: true)`) over the list, in the current order, with the TODAY box and a DONE button (`day-reorder-done`). A hold on a row lifts it with the engine (same lift, same look); a drop moves it; a drop on the trash asks REMOVE THIS DAY? (KEEP / REMOVE); the screen stays until DONE or back. Back with a row held only puts the row down. Removing the last day ends the plan and closes the screen. A tap on a day square closes it. The pages are locked while it shows.
- Screen readers: each row has Move earlier / Move later / Remove.
- Code: `workout.dart` (`_reorder`, `_liftDays()` returns a non-outside list in this mode, PopScope), `day_rows.dart`, `day_pager.dart` (`DayEndBlock.onReorder`).

## 3. TODAY box
The TODAY tag is gone. A box in the app's lime (`p.accentText(p.lime)`, the colour of the TODAY square; the app has no true yellow) with a 3 dp line is drawn around today's place (place number and row); the word TODAY (ro AZI) breaks the top line at the right. The box is in the fixed layer: it stays while rows slide or a row is held. The place column is now 44 dp wide (no tag); row pitch 66 dp, gap 8 dp.

## 4. Boxed day name
The name sits in a box (`day-title-box`: panel fill, 2 dp ink line, 8 dp side padding, 3 dp above and below in the 44 dp row), wider and taller than the text. The tap area is the box row: a tap opens the DAY sheet; a hold lifts the day.

## Tests
New: `test/flows/day_reorder_screen_test.dart` (30), `test/flows/day_hold_phone_test.dart` (9). Moved: `test/flows/day_drag_test.dart` (TODAY helper and word checks for the box). Phones 360x780 / 360x791, EN / RO 1.6, 1 / 7 / 15 days for the REORDER screen. Touched-area files run one at a time; `flutter analyze lib test` clean.

## Phone steps
1. Hold the day name about half a second, finger as still as you can, then with a small drift (a thumb roll): the day rows come in each time.
2. + NEW WORKOUT card: REORDER DAYS shows under + NEW WORKOUT. Open it: days in their current order, TODAY box with the word at the top right of the box. Hold a row, drag, drop. Drop one on the trash: REMOVE THIS DAY?. DONE closes. Back closes.
3. The TODAY box stays on its place while rows move.
4. The day name looks like a field; tap opens the DAY sheet.
5. Do 1 to 4 with 1, 7 and 15 days, and Romanian at the biggest text size once.

## Feel risks
- The wider hold slop (18 dp) lets a thumb drift more before the hold dies; a very slow scroll start on a card title is unchanged (the list's own slop wins first).
- The TODAY word overlaps the bottom line of the row above by about 1 to 2 dp at the right. Check on the phone.
- The wide name box makes the title row look busier next to the day squares. At RO 1.6 the name scales down inside the box.
