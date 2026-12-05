# Round 5: rules check of D166-D173 (4 Dec 2026)

Read: `docs/decisions.md` (all rows), `DESIGN.md` sections 7-11, `paste-removal-map.md`, mockup 07, and the code on `planV2` at 5672548. Nothing is changed. This file is the only new file.

Short result: no hard block. 9 notes are missing in the decision rows. 22 questions are open for the coders. The biggest risk is step 4 (the rows), because it changes every ADD EXERCISE at once.

## 1. Conflicts with older active decisions

Each line: the older decision, what collides, and the fix.

| # | Older | What collides | One-line fix |
|---|---|---|---|
| C1 | D114 | D114: a card shows all its variations. D171: a row card shows only the variants of its part and of a lit tool. | Add "Changes D114 (on the rows)" to D171. |
| C2 | D57, D55 | D57: a chip with no exercise is greyed. DESIGN 10.2: a chip of an unlit tool is hidden. D171 does not say which. | Add to D171: "a chip of an unlit tool is hidden, not greyed. Changes D57 on the rows." |
| C3 | D113, D117 | D113 gives the list a header (FILTERS, picked words, N EXERCISES) and the texts ADD TO TODAY / IN TODAY / REMOVE. D171 says only ADD TO DAY / IN THE DAY and "not a move count". | Add to D171: "the button text follows the entry (D113, D117, D154). The rows have no N EXERCISES. Changes D113." |
| C4 | D145 | D145: every way out of the list removes all picked filters; the first screen has nothing selected. FOCUS and GEAR stay and filter the first screen. | Add to D171: "FOCUS and GEAR are not picked words. D143 and D145 do not clear them." |
| C5 | D70, D72 | D70: nothing is hidden. D72: a move with no gear opens like any other. On the rows such a move is hidden. | Add to D171: "Changes D70 and D72 on the rows. They hold behind FILTERS." |
| C6 | D134, D123 | Both still name PASTE MY LIST (place in the title row, sheet height, I HAVE MY OWN). D166 removes only D125 and D146. | Add "Changes D123 and D134 (the PASTE MY LIST words)" to D166. |
| C7 | D158 | D158: a READY value changes only with BACK. D167 lets the user change GEAR on the plan screen, opened from READY. | Add to D167: "D158 holds: no pencil. The READY GEAR row shows the new value." |
| C8 | D123, D133 and the code | `planDayLabel` (`lib/labels.dart:43`) shows the name, else the type (PUSH DAY), else DAY n. D173 says the default name is DAY n. D170 says a type is "only a name". The two rows read in two ways. | Add to D173: "A day with a type and no name shows ... (owner picks, see G12)." |
| C9 | D136 | D136: the shared dialog is KEEP / the delete word. The kept keys say THIS REPLACES YOUR PLAN. / NO, and the detail speaks of "pasted" days. D168 wants REPLACE YOUR PLAN? / ALL DAYS GO. / KEEP / REPLACE. | No decision change. Rewrite the 4 `summary.planReplace*` texts in step 2 (see R3). |

Checked and fine: D143 (holds, D171 says so), D144, D149, D150-D152, D162, D163-D165, D89 (named in D167 and D171), D86, D87, D82 (named), D141, D147, D122 (named), D129, D137.

## 2. Gaps the coders will hit

Each line: the question, then my answer.

### GEAR and FOCUS

- **G1. Nothing lit in GEAR (D89 lets the user put out Bodyweight). What do the rows show?** All rows are hidden. Show one plain line (NO MOVES FOR YOUR GEAR.) and keep FILTERS, FORGE IT and DONE. No joke text (D134).
- **G2. BUILD A PLAN with nothing lit.** The button is off (dim). The GEAR card gets the pink outline (the FORGE rule of D83). Do not fall back to Bodyweight in secret.
- **G3. The builder finds 0 moves for the gear (for example only Bands).** Do not replace the plan. Show the same line as G1.
- **G4. Is FOCUS on HOME's CHALK and in a workout the same value?** Yes, `plan_focus_v1` (D170: one value for the app). Trap for the owner: a user with FOCUS ARMS sees only ARMS in a workout, and can change FOCUS only on the plan screen. Legs are then only behind FILTERS.
- **G5. FOCUS picked, but every FOCUS row is hidden by the gear.** Show the G1 line. Do not show the six parts in secret.
- **G6. WHOLE BODY row with a FOCUS picked.** Hidden. D171 gives it only for FOCUS NONE.
- **G7. FOCUS with all six parts.** The same rows as NONE, without WHOLE BODY. The builder lets the six parts take turns.
- **G8. `plan_focus_v1` and DELETE CHARACTER (D139), LOAD BACKUP (D157).** DELETE CHARACTER wipes it. LOAD BACKUP keeps the phone's value (it is not in the file).
- **G9. A class change in PROFILE.** `my_gear_v1` holds adds and removes on top of the class (`MyGear.lit`). So the lit set changes with the class, and the rows change. The plan does not (D162). FOCUS stays. No warning.
- **G10. A GEAR or FOCUS change with saved days.** Saved days do not change. Only the next BUILD A PLAN and the rows read the new values.
- **G11. The GEAR rack has two tap meanings.** On the plan screen a tap lights. In CHALK's map a tap picks a word and a long-press lights (D89). Use one widget with a flag. Add a test for each mode.

### Day names (D173)

- **G12. A day with a type and no name: DAY 1 or PUSH DAY?** Owner must say. My pick: the name, else the type, else DAY n (the code today). Then a built plan still reads PUSH DAY on HOME and on the FINISH sign.
- **G13. Is DAY n stored?** No. It is the place in the plan, so it follows a reorder and a delete. Only a typed name is stored (`PlanDay.name`).
- **G14. Max length of a typed name.** 16 letters. Scale down or cut with "…" on the HOME cards and the FINISH sign (D163, 360 dp).
- **G15. Only spaces typed.** Trim. Empty goes back to the default (`name` = null).
- **G16. Romanian letters.** Check that ArcadeKeyboard has ă â î ș ț. If not, the name is typed without them. Tell the owner.
- **G17. Tap area of the name.** 44 dp high (D100). The tap on the name must not open or close the day.

### The rows (D171)

- **G18. Header `x / y` for a row with one move.** Show only the part name (no `1 / 1`).
- **G19. The order of the moves in a row.** D171 does not say. Use the builder order: the most common first (rank). A move that is in the day keeps its place and shows IN THE DAY.
- **G20. The variant a card opens on.** The variant that is in the day (D117). Else the rack default; if it is HARD, the easiest that fits (commit 1fa641c). Only among the variants of that part and of a lit tool.
- **G21. HARD variants.** Shown with the HARD badge, not hidden (D70, D91).
- **G22. "The variants of its part".** Match on the primary muscle only (D52).
- **G23. FORGE IT and DONE.** D171 does not name them. FORGE IT once, after the last row (D82). DONE fixed at the bottom (D113).
- **G24. Forged moves.** Show a forged move in the row of its body part when its tool is lit, or when it has no tool.
- **G25. The swap icon (D143 exception).** It still opens the old results list with the words of the swapped move, not the rows.
- **G26. Row height.** A full card is about 650 dp (round 4 rules). One row is about one screen. Give each row the height of its tallest card after the filters, so a swipe does not make the list jump.

### BUILD A PLAN (D168, D169)

- **G27. How many days does it build?** The cycle of the class and mode (D123). The user's day count, types and typed names go. The dialog says ALL DAYS GO.
- **G28. "Built again with the same answers".** Keep no counter. Read the plan as it is: for each slot after the kept first move (2 from Sweat), take the next common move after the one in the day.
- **G29. A slot is left out (D169), so a day is short.** Accept it. Add a test: every class and mode with the class gear gives 3 moves or more per day.
- **G30. NEXT UP after REPLACE.** New day ids. Clear the pointer in `quest_days_v1`, so NEXT UP is day 1.
- **G31. "Off while a workout is open".** Dim and visible, no tap. The picked list on HOME (D152) is not a workout, so the button is on.
- **G32. BUILD ME ONE tapped a second time in the setup (after BACK).** The plan has days, so the dialog shows (D168 as written). Add a test. Today the setup keeps `_built` and `_own` apart (`lib/views/setup.dart:1075`); decide that one plan is left.
- **G33. Which day is open after a build.** DAY 1 (DESIGN section 8). In EDIT PLAN from a NEXT UP card, D149 wins before the build.

### HOME card (D172)

- **G34. What is "no plan"?** No day with a move (the same test as "no NEXT UP card"; D133 skips empty days). A plan of empty days still shows MAKE A PLAN.
- **G35. "Under" the FREE WORKOUT card.** HOME cards are pages with dots (D134). Follow mockup 07: the same page, below. If it does not fit on 360 × 790 dp, make it the next page.
- **G36. After exercises are picked on HOME (D152).** The list card with START WORKOUT replaces FREE WORKOUT. MAKE A PLAN stays.

### Romanian lengths (D68, D120)

- **G37.** BUILD A PLAN: "FĂ UN PLAN" (short, it sits beside PLANUL TĂU at 360 dp). MAKE A PLAN on HOME: "FĂ-ȚI UN PLAN". Check that the two do not read as one button.
- **G38.** The fixed line is about 46 letters in Romanian (FĂRĂ ZILE FIXE. ANTRENEAZĂ-TE CÂT DE DES POȚI.). Allow 2 lines.
- **G39.** FOCUS card: with 3 or more parts in Romanian (PICIOARE, UMERI, ABDOMEN) the folded card overflows. Show 2 names and "+n".
- **G40.** Keep `chalk.addDay` / `chalk.inDay` and `chalk.addToday` / `chalk.inToday`. They exist in both files.

## 3. Risks in the build order

Order: builder, paste out + BUILD A PLAN in, day names, rows in CHALK, HOME card, GEAR / FOCUS cards.

- **R1. FOCUS has no control until step 6, but steps 1, 2 and 4 read it.** The rows cannot be tested with a FOCUS on the phone. Fix: add the store value (`plan_focus_v1`, get, set, the D139 wipe) in step 1. Or move the cards to step 4, before the rows.
- **R2. `test/quest_personas_test.dart` uses `parsePlanText`.** Step 1 changes the builder and those tests. Rewrite that file first (the removal map says so), inside step 1, not step 2.
- **R3. The line numbers in `paste-removal-map.md` are from main at 1fa641c.** `planV2` comes from `world-buttons-c`. Grep again before the delete. Rewrite the 4 `summary.planReplace*` texts in the same step (C9).
- **R4. Step 2 changes the setup path.** BUILD ME ONE now presses a button in the sheet. Test D147 again: the choice counts, LET'S GO!!! works, no workout starts, and a closed sheet with no DONE keeps the built plan (D137).
- **R5. Three steps edit `plan_sheet.dart` (2, 3, 6) and two edit `chalk.dart` (4, 6).** Do not run them as parallel agents. Step 6 needs `_GearRack` and `_BodyTag` public: make them public in step 4.
- **R6. Step 3 is wider than the plan sheet.** The name shows on HOME cards, the FINISH sign and the KEEP / SAVE sheet (`planDayLabel`). ArcadeKeyboard lives in `forge.dart`; move it to its own file first. Decide G12 before this step.
- **R7. Step 4 is the big one.** It changes ADD EXERCISE in a started workout, the path the lifter uses in the gym. Card height (G26), a sideways swipe inside an up / down list (D66), and about 160 cards with FOCUS NONE (build them lazily). Phone test before steps 5 and 6.
- **R8. Until step 6, GEAR as a hard filter has no easy switch.** After step 4, a tool can be lit only with a long-press behind FILTERS. A user with a wrong gear sees too few moves. Do not ship step 4 to the phone without step 6, or do step 6 first.
- **R9. The builder order of step 1 and the row order of step 4 must be one function.** DESIGN 9 says the first card of a FOCUS row is the builder's pick. Two sort functions will drift.
- **R10. Tests and docs that move.** `shots_test.dart` (paste shot), `chip_census_test.dart` (new card place), the en / ro key test, `screenmap/` and `docs/HANDOFF.md`. Run `flutter analyze` and `flutter test` after each step, not only at the end.
- **R11. Backup.** `plan_focus_v1` is phone only, so the backup version stays 7. Add a test that an import does not clear FOCUS (G8).

## 4. For the owner (short)

1. G12: a day with a type and no name shows DAY 1 or PUSH DAY?
2. G4: FOCUS also filters ADD EXERCISE in a workout, with no way to change it there. OK?
3. G1 / G2: the plain line for "nothing fits your gear", and BUILD A PLAN off with no gear. OK?
