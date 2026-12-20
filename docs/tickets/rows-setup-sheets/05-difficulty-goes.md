# 05: DIFFICULTY goes

**What to build:** The DIFFICULTY card goes from the CLASS screen and from the profile's CLASS tab. Every lifter plans at Sweat: a built plan day has 4 exercises, and the plan builder keeps out variations above Sweat. Old data with a difficulty still loads.

**Blocked by:** 04

**Status:** built

**Spec:** [SPEC.md](SPEC.md), part C

- [x] `DifficultyCard` and its slider (keys `difficulty-card`, `slider-DIFFICULTY`, `value-DIFFICULTY`, `difficulty-line`) go from `ClassView` (setup and profile). The class card takes the room.
- [x] `LogStore.difficulty` returns 2 (Sweat) for every lifter: `daySize` gives 4; `isHardFor` keeps out scores above 3 (owner, 20 Dec 2026).
- [x] `Profile.difficultyId` stays in the model and the backup as a field that does nothing. New profiles write `sweat`. Old backups with any difficulty load (`backup_safety_test.dart`, `session_migration_test.dart`).
- [x] `onDifficulty`, `_pickDifficulty`, `difficultyId` parameters of `ClassView` / `LifterEditor` / `main.dart` go. The `difficulty.*` texts and `label.difficulty` go (en and ro). `difficulties` / `difficultyIndex` stay only if the data read needs them.
- [x] Tests: most test files make a profile with `difficultyId`; they keep working with the field. Move `class_screen_test.dart`, `plan_test.dart`, `setup_test.dart`, `profile_test.dart`, `a11y_text_test.dart`; check `quest_personas_test.dart` and `plan_test.dart` for day sizes by difficulty.

## Built

- `DifficultyCard`, `difficultyColor` and the slider keys are gone from `lib/views/setup.dart`; the class card now starts at the top (`classLayout` lost the difficulty height, gap and room loop). `ClassView`, `LifterEditor` and `main.dart` lost `difficultyId` / `onDifficulty` / `_pickDifficulty`.
- `LogStore.difficulty` is the constant 2 (Sweat): `daySize` 4, `isHardFor` keeps out scores above 3.
- `Profile.difficultyId` stays (default `'sweat'`; a backup without the key loads as `sweat`; any stored value loads as is). `_saveDraft` keeps the stored value or writes `sweat`.
- `Difficulty`, `difficulties`, `difficultyIndex` removed from `game/content.dart` (no data read needs them); `difficulty.*` and `label.difficulty` removed (en, ro).
- Tests moved: `class_screen_test`, `a11y_text_test` (RO class card has no difficulty card), `setup_test`, `flows/setup_test` (Sweat plan: 4 moves a day), `app_test` (HARD at Sweat for everyone; one push less), `plan_test`, `quest_personas_test`, `shots_test`.
- Not done here (not possible in this environment): phone check, graphify update, docs/raw + /wiki ingest.


**Common to every ticket**
- Tests first (tdd). Flow tests by widget key and visible text at 360 x 780 and 360 x 791 with real insets, EN 1.0 and RO 1.6.
- Old tests move to the new behaviour or go with their code; never weakened. Run only the touched test files; `flutter analyze lib test` is clean.
- New texts in en and ro. No joke, tagline or flavour lines (owner, 29 Nov 2026).
- Reuse the widgets named in the ticket. No look-alike controls. No new package.
- Phone check on both phones (`com.alex.pumplex` only; reach the screen with the app's own features). Both flows when the screen is in both (first setup and profile).
- After the code change: `graphify.exe update .`. At the end: lessons to `docs/raw/`, then `/wiki ingest`.
- Tick the boxes and write a short "Built" section.
