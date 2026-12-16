# Report: progression 04, areas open by level and the AREA tab

- **Train:** progression
- **Branch and commit:** `claude/prog-04` at `d8140f7c` (pushed), from `origin/progression` (02 in; 03 is a separate branch and not needed)
- **Checks:** pass: `test/flows/areas_test.dart` (new, 8), `test/highest_level_test.dart`, `test/app_test.dart`, `test/setup_test.dart`, `test/flows/setup_test.dart`, `test/loops_test.dart`, `test/area_lifter_test.dart`, `test/class_screen_test.dart`, `test/profile_test.dart`, `test/flows/profile_test.dart`, `test/flows/xp_test.dart`, `test/a11y_text_test.dart`, `test/semantics_labels_test.dart`. `flutter analyze lib test`: clean. Whole suite not run.

## What changed

- `lib/game/content.dart`: `Area.defaultFor` and `defaultAreaFor` go; `startArea` (Riptide Shore). `lib/main.dart`: setup starts in Riptide; a class pick no longer changes the area.
- `lib/store.dart`: `openAreaIds` = areas the Highest level opens on the ladder + the kept area.
- `lib/views/setup.dart` `AreaView`: the prefactor and the lock in one change. It keeps a shown card (`_shown`) apart from the picked area (`widget.areaId`). A swipe or dot tap on a locked card shows it and calls no `onPick`. Locked card: grey scene (`area-locked-scene`), `PxIcon('lock')`, `LEVEL n`, `LOCKED · LEVEL n` under the name, no colour row. `area.home` tag and `isDefault` go. The picked area is the only one that `onPick` changes.
- `lib/views/carousel.dart` `CarouselDots`: `lockedIds`; a locked dot is bigger with a small lock.
- `lib/views/area_life.dart`: `LifterFx.areaLocked`; `lib/views/lifter_editor.dart` hides its lifter while a locked card shows and passes `openAreas`. Screen-reader labels: the card and the dots read "name, locked, level n.".
- Texts, EN and RO (`assets/i18n`): `area.level`, `area.locked`, `a11y.areaLocked` added; `area.home` removed. No joke or flavour text.
- Old tests moved to the new behaviour (assertions kept, values changed): `app_test` (areas data test: start area Riptide; saved area after setup Riptide; the Arcade dot is locked so nothing is picked), `setup_test` (Scrapper starts in Riptide), `flows/setup_test`, `area_lifter_test` (Riptide), `loops_test` (profile has Highest 20 so Arcade is open).

## Decision rows (the orchestrator adds them)

None new. D568, D570, D575 cover it. product-rules.md: the class-home-area line (D400) must say "every lifter starts in Riptide Shore; the class picks no area" (the orchestrator checks the line).

## Phone steps (the orchestrator runs them)

1. New character on the test app (or edit one): profile (top-bar level), tab AREA.
2. Swipe left on the card: a grey card with a lock, LEVEL 8 and LOCKED · LEVEL 8 shows, the lifter is gone. Swipe back: Riptide, lifter back. The scene on HOME is still Riptide.
3. Tap a locked dot: same grey card. Check the small lock on the 4 locked dots.
4. On an old character in a later area (kept): that area is open and stays picked.

## Feel risks (what the owner should try)

- The grey card swaps with the usual 240 ms slide; the lifter hides without its own fade.
- The lock dot is 20 dp (open dots are 12 dp): check it does not crowd on 360 dp.

## Open questions

- None. Not built here (other tickets): the Level menu AREA door, NEW AREA burst, coach line, new-area dot.
