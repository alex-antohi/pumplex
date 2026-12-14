# 05: Day title row, squares and cards

**What to build:** The day title row and the exercise cards (D474–D476).

**Blocked by:** 02, 04

**Status:** ready-for-agent

**Spec:** [SPEC.md](SPEC.md)

- [ ] The sign in the scene, its strip, the dots and the TODAY tag go.
- [ ] A 44 dp day title row between the scene and the list: day name and progress on the left; a tap on the name opens the DAY sheet.
- [ ] One square per plan day, then a "+" square for + NEW WORKOUT (hidden at 7 days). The shown page's square is filled; today's square has a lime outline; a tap goes to that page.
- [ ] Each exercise is one bordered card with a shadow: its title (variant's full name, n/m counter), its set rows and + ONE MORE SET.
- [ ] RO at 1.6 fits with 7 days and the "+" square.

**Common to every ticket**
- [ ] Tests first (tdd). Flow tests in `test/flows/` by widget key and visible text, at 360 x 780 and 360 x 791 with real insets (top about 36 dp plus a bottom inset), EN 1.0 and RO 1.6.
- [ ] Old tests are moved to the new behaviour, never weakened. Run touched test files and each flow file one at a time; `flutter analyze lib test` is clean.
- [ ] New texts in en and ro. No joke, tagline or flavour lines. On-screen word REMOVE (D414).
- [ ] Reuse: `showChalkSheet`, the DAY sheet, `PxIcon('trash')`, the shared confirm dialog. No new package (D26).
- [ ] `docs/product-rules.md` stays true; any new decision goes into `docs/decisions.md` and `product-rules.md` in the same commit (ask the main session for the D-number).
- [ ] Tick the boxes, write a short "Built" section, merge into `home-cards` (fetch first, keep both sides' intent), rerun touched tests, push `home-cards`. Never `main`.
