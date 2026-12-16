# Report: progression 01, Reward ladder module

- **Train:** progression
- **Branch and commit:** `claude/prog-01-a708c0` at `73a5614b` (pushed)
- **Checks:** `test/reward_ladder_test.dart` (new), `test/ink_test.dart`, `test/levels_recap_test.dart`, `test/flows/xp_test.dart` pass, unchanged; `flutter analyze lib test`: clean

## What changed

- `lib/game/reward_ladder.dart` (new, pure): `rewardLadder` (18 rungs), `openAt`, `rungsBetween`, `nextRung`, `itemRungShows`, `titleNoAt`, `isTitleRung`, `inkOpensAt`, `inkOpenLevel`. Item rungs hide with no art (`ItemArt`, default none).
- `lib/game/content.dart`: `levelTitleLevels`, `levelTitle`, `isTitleLevel` read the ladder.
- `lib/game/rules.dart`: `inkLevels`, `inkOpen`, `inkAtLevel` read the ladder. `nextInkLevel` still walks `inkLevels` (now ladder-made).
- `test/reward_ladder_test.dart` (new): data, open levels, news between levels, next rung, top and above 50, hidden items.
- Ticket 01 is not edited (the integration branch tick is the orchestrator's merge job).

## Decision rows (the orchestrator adds them)

None.

## Phone steps (the orchestrator runs them)

None: no visible change. Optional: reach level 6 and check the SKY mark colour still opens.

## Feel risks (what the owner should try)

- None.

## Open questions

- None. Note: area ids sit in the ladder as plain strings; ticket 02 (store) should read `openAt(...).areas`.
