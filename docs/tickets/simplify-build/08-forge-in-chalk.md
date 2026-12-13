# 08: FORGE in CHALK

**What to build:** FORGE opens from CHALK with the look of a CHALK page and returns to it; it stays its own route. After FORGE IT the anvil reveal and NEW ITEM! play (a tap skips them), then the sheet closes with the new exercise on the card, added once. A forged exercise is edited or melted from its EDIT sheet. The MELT question counts the sets and the plan days that use it; MELT removes it from those days. Phone back goes FORGE page, CHALK list, closed; back during the reveal skips it.

**Blocked by:** 04

**Status:** done (13 Dec 2026)

Spec: `../simplify/SPEC.md` (build order table, D435). Prototype: `docs/moodboard/simplify/new-screen-map.html`.

Decisions: D384 (FORGE part), D385, D392, D415 (FORGE word), D425.

- [x] No CHALK reopen and no "ADDED TO TODAY" hint after the reveal.
- [x] MELT question shows sets and plan days.
- [x] Back order works on Android back.
- [x] New or changed texts in en and ro; facts only, no joke, tagline or flavour lines (owner, 29 Nov 2026). Final words of D413–D415 for the screens this ticket touches.
- [x] Reuse the existing controls (`showChalkSheet`, `showExerciseEdit`, `PxIcon('trash')`, `PxIcon('edit')`, `GearRack`); no look-alikes (`CLAUDE.md`).
- [x] Tests through the widgets by key, with the store in memory. Old tests that assert replaced behaviour are updated, not deleted. Only touched test files run while working.
- [x] `flutter analyze lib test` is clean.
- [x] Fits 360 x 780 dp at text scale 1.6 in Romanian where layout changes (`workout_layout_test`).
- [ ] Emulator check (see README): debug build on `emulator-5554` at 360 x 780 dp; screenshots read (nothing clipped or overlapping).

## Built (13 Dec 2026)

- `showForge` stays its own route. It now opens over CHALK with no second scrim, with CHALK's title style and a
  BACK button in the bar (the BACK TO ADD EXERCISE button and its key are gone). It returns true after a forge,
  and CHALK then closes too.
- A tap during the reveal jumps to the loot card, and a tap on the card closes (as before). The phone's back
  closes at once.
- FORGE IT goes through `addToToday`, as CHALK's "+" does: after SWAP it takes the swapped exercise's place.
- The MELT question counts the sets and the plan days (`forge.meltDays.*`).
- Words (D413-D415), en and ro: the slots read Exercise and Gear; + TYPE THE EXERCISE / THE GEAR; PICK AN
  EXERCISE; EDIT EXERCISE; MELT THIS EXERCISE?; TAP TO TYPE; THE FORGE; COMMON. The ADDED TO hints are gone.
- Tests: `test/flows/forge_test.dart` runs in full (the MOVE tile key guess is fixed to `forge-move.`, and it
  has a SWAP test); `chalk_test`, `forge_test`, `forge_sheet_test`, `plan_sheet_test` updated.
- No emulator check (README): the OPPO tester checks after the merge.
