# PASTE MY LIST: removal map (4 Dec 2026)

The owner decided to remove PASTE MY LIST and all of its functionality (DESIGN.md section 7). This is the map for the build. Nothing is removed yet. Line numbers are from a grep on main at 1fa641c.

## Remove

| Where | What |
|---|---|
| `lib/game/paste.dart` (whole file) | `PastedDay`, `parsePlanText`, `matchExerciseLine`, `aliasMap`, the normalizer and the Dice score. Only paste code, plan_sheet and tests use it. CHALK and FORGE do not. |
| `lib/views/plan_sheet.dart:12` | the `paste.dart` import |
| `plan_sheet.dart:142-155` | `_paste()` |
| `plan_sheet.dart:180` | the `plan-paste` chip (`summary.planPaste`). Its place gets the new plan-builder button. |
| `plan_sheet.dart:503-660` | `_PasteSheet` and its state (`_use`, `_readIt`, `_toDays`; keys `paste-*`) |
| `plan_sheet.dart:3` | edit the header comment |
| `assets/i18n/en.json` and `ro.json` 114-121 | `summary.planPaste`, `planPasteHint`, `planRead`, `planFound`, `planFound1`, `planNotFound`, `planNothing`, `planUse` |
| `test/paste_test.dart` (whole file) | parser and matcher tests |
| `test/plan_sheet_test.dart` 171-262, 599-606, 640-642, 665-670 | the paste tests and the paste chip layout checks. Keep the rest. |
| `test/shots_test.dart:411-415` | the paste preview screenshot |

## Keep (other code uses it)

- `summary.planReplace`, `planReplaceDetail`, `planReplaceYes`, `planReplaceNo` (en/ro 122-125): reuse them for the confirm before a plan builder replaces the plan.
- `fitsMyGear` (`lib/store.dart:743`), `confirmRemove` (`lib/pumplex.dart:1002`), `_freshId`, `dayKindOf`, `maxPlanDays`.

## Rewrite first

- `test/quest_personas_test.dart:12, ~140` uses `parsePlanText` to build a persona plan. Build those `PlanDay` lists by hand (or with `buildDay`) first, then drop the import.

## Docs

- `docs/decisions.md` D125 and D146: do not delete the rows. A new decision marks them removed.
- Edit `docs/HANDOFF.md:8`, `screenmap/build-notes-C.md:6`, `screenmap/test-map.md:65`, `screenmap/pumplex-screen-map.drawio:131, :309`.
- After the removal: `flutter analyze`, `flutter test`, and check the en/ro key-parity test.
