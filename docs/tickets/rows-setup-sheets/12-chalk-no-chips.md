# 12: CHALK without variation chips

**What to build:** The variation chips go from the CHALK result cards. Each card shows its move on the gear's default variation and adds that one. The lifter does not pick a variation.

**Blocked by:** None (can start immediately)

**Status:** built

**Spec:** [SPEC.md](SPEC.md), part B

- [x] The result card in `lib/views/chalk.dart` has no `ModChips`; it shows the default variation (D492) name and ADD TO TODAY adds it.
- [x] `ModChips`, `ChipFlow` and `lib/views/mod_chips.dart` go, and `chipVariant` in `lib/game/exercises.dart` if no other user (check with `graphify.exe callers`). (`chipVariant` stays: no lib user is left, but app_test, all_variants_test, variations_test, card_plan_day_test and others test its logic.)
- [x] Search finds a move by any of its words (a variation word too); the card adds the default variation.
- [x] IN THE DAY shows when the default variation is in the day.
- [x] Exercises in plans and history keep their variation. FORGE and the plan builder do not change.
- [x] Tests to move: `variations_test.dart`, `chalk_test.dart`, `today_card_test.dart` (keys `mod-row-*`).


## Built

- `lib/views/chalk.dart`: `_LootCard` has no `ModChips` and no `_sel`; it shows `card.variants.first`, the gear's default (D492). Search cards go through `_onDefault` (`rackDefault` first), so a search by a variation word finds the move and the card adds the default. The hammer icon (made-up variant) went with the chips: a made-up variant can no longer be picked here.
- `lib/views/mod_chips.dart` (`ModChips`, `ChipFlow`, `chipAreaRows`) deleted. `chipVariant` kept (tests of its logic use it). `packChipLines` etc. in `workout_layout.dart` stay (own tests).
- Tests moved: `chalk_test.dart`, `today_test.dart`, `all_variants_test.dart` (no chips; add the default), `variations_test.dart` and `workout_layout_test.dart` (the ModChips widget test and the `chipAreaRows` test went with their code). New test: search by a variation word adds the default.
- Not done here (no phone, no tools): phone check, graphify update, docs/raw + /wiki ingest.

**Common to every ticket**
- Tests first (tdd). Flow tests by widget key and visible text at 360 x 780 and 360 x 791 with real insets, EN 1.0 and RO 1.6.
- Old tests move to the new behaviour or go with their code; never weakened. Run only the touched test files; `flutter analyze lib test` is clean.
- New texts in en and ro. No joke, tagline or flavour lines (owner, 29 Nov 2026).
- Reuse the widgets named in the ticket. No look-alike controls. No new package.
- Phone check on both phones (`com.alex.pumplex` only; reach the screen with the app's own features). Both flows when the screen is in both (first setup and profile).
- After the code change: `graphify.exe update .`. At the end: lessons to `docs/raw/`, then `/wiki ingest`.
- Tick the boxes and write a short "Built" section.
