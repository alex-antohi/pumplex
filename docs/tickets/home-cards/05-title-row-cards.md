# 05: Day title row, squares and cards

**What to build:** The day title row and the exercise cards (D474–D476).

**Blocked by:** 02, 04

**Status:** done

**Spec:** [SPEC.md](SPEC.md)

- [x] The sign in the scene, its strip, the dots and the TODAY tag go.
- [x] A 44 dp day title row between the scene and the list: day name and progress on the left; a tap on the name opens the DAY sheet.
- [x] One square per plan day, then a "+" square for + NEW WORKOUT (hidden at 7 days). The shown page's square is filled; today's square has a lime outline; a tap goes to that page.
- [x] Each exercise is one bordered card with a shadow: its title (variant's full name, n/m counter), its set rows and + ONE MORE SET.
- [x] RO at 1.6 fits with 7 days and the "+" square.

**Common to every ticket**
- [x] Tests first (tdd). Flow tests in `test/flows/` by widget key and visible text, at 360 x 780 and 360 x 791 with real insets (top about 36 dp plus a bottom inset), EN 1.0 and RO 1.6.
- [x] Old tests are moved to the new behaviour, never weakened. Run touched test files and each flow file one at a time; `flutter analyze lib test` is clean.
- [x] New texts in en and ro. No joke, tagline or flavour lines. On-screen word REMOVE (D414).
- [x] Reuse: `showChalkSheet`, the DAY sheet, `PxIcon('trash')`, the shared confirm dialog. No new package (D26).
- [x] `docs/product-rules.md` stays true; any new decision goes into `docs/decisions.md` and `product-rules.md` in the same commit (ask the main session for the D-number).
- [x] Tick the boxes, write a short "Built" section, merge into `home-cards` (fetch first, keep both sides' intent), rerun touched tests, push `home-cards`. Never `main`.

## Built

**Title row** (`lib/views/day_title.dart`, `DayTitleRow`, 44 dp)
- It is the top of the exercise part, over the list. Name and progress open the DAY sheet (key `day-edit`).
- Squares `day-sq-<page>`, inside them `square-on` and `square-today`. `daySquares(store)` gives them.
- In a workout the squares stay and take no tap. With no plan: LAST TIME and "+". Empty card: none.
- Progress is lime when every exercise has a set.
- Gone: the sign and its area looks (`area_signs.dart`), the dots, the TODAY tag, the sign strip in
  `workoutFrame`. The bubble's top is `coachBubbleTop` (54 dp) in all states.

**Cards** (`exercise_card.dart`): box `exercise-card`, violet border, hard shadow, 12 dp between cards.

**Bug B3** (emulator test): when a workout ends, the list starts at the top. A set or exercise removed on
the Home moves no list.

**Tests:** new `test/flows/title_row_test.dart`. Tests of the dots, the sign and the strip moved to the
squares and the row. The sign-colour tests went with the sign.

**For 06**
- The squares are in plan order (D475). The swipe pages (`store.dayPages`) still start at today's; D485 is 06.
- At 7 days `dayPages` still holds + NEW WORKOUT. It has no square.
- The name does not slide with its page yet.

**Open**
- Not tried on a phone or emulator.
- B1, B2 and B4 of the emulator test are not changed.
