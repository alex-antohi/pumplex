# Variation fixes: build report

Date: 3 Dec 2026. Branch: `variation-fixes`. Spec: `docs/variation-fixes-plan.md` (B1-B6 > owner answers 1-9 > S1-S4 > R1-R9).

## 1. Counts

| | Before | After |
|---|---|---|
| Cards | 147 | **144** (B6: -5 merged cards, +Jump, +Glute-Ham Raise) |
| Variants (rows in `assets/exercises/exercises.json`) | 564 | **533** |
| Aliases in the app list | 28 | **67** (39 added: 30 `ALIAS` + 9 `GRID_ALIAS`) |
| Normal variants (one per card + tool) | - | 283 |

- Database row ids did not change. No alias points to another alias (`checkFrozen`).
- `tools/frozen_ids.txt` now also holds the 65 ids and aliases of the app list before this work (527 -> 592 lines). So the build fails on any lost current id.
- The build throws on the R4 mixes (one arm on a bar, an angle on a card with no bench or tilt, a grip width on a one-hand tool). The exceptions are `Bent_Over_One-Arm_Long_Bar_Row` (Q9) and the Landmine Press card.
- The build throws on a "Standard" word, and on a card + tool with no word for "no position" or "no attachment".

## 2. Class defaults (top 30 cards)

The real code made this table: `rackDefault` (`lib/game/chalk.dart`) with `MyGear.none.lit(class)`. To make it again, run:

```
DEFAULTS_TABLE=table.md flutter test test/rack_default_test.dart
```

A star (*) means that no tool of the card is lit for the class, so the card opens on its first ranked tool (B3).

| # | Card | Scrapper | Bruiser | Paladin | Cablemancer |
|---|---|---|---|---|---|
| 1 | Bench Press | Barbell Bench Press * | Dumbbell Bench Press | Barbell Bench Press | Smith Machine Bench Press |
| 2 | Squat | Squat | Dumbbell Squat | Barbell Squat | Smith Machine Squat |
| 3 | Shoulder Press | Barbell Shoulder Press * | Dumbbell Shoulder Press | Barbell Shoulder Press | Machine Shoulder Press |
| 4 | Push-Up | Push-Up | Push-Up | Push-Up | Push-Up |
| 5 | Bicep Curl | EZ Bar Bicep Curl * | Dumbbell Bicep Curl | EZ Bar Bicep Curl | Cable Bicep Curl |
| 6 | Bent-Over Row | Barbell Bent-Over Row * | Dumbbell Bent-Over Row | Barbell Bent-Over Row | Smith Machine Bent-Over Row |
| 7 | Romanian Deadlift | One-Leg Romanian Deadlift | Dumbbell Romanian Deadlift | Barbell Romanian Deadlift | Smith Machine Romanian Deadlift |
| 8 | Pull-Up | Pull-Up | Pull-Up | Pull-Up | Pull-Up |
| 9 | Deadlift | Barbell Deadlift * | Dumbbell Deadlift | Barbell Deadlift | Barbell Deadlift * |
| 10 | Lat Pulldown | Lat Pulldown * | Lat Pulldown * | Lat Pulldown * | Lat Pulldown |
| 11 | Crunch | Crunch | Crunch | Crunch | Crunch |
| 12 | One-Arm Row | Dumbbell One-Arm Row * | Dumbbell One-Arm Row | Dumbbell One-Arm Row | Dumbbell One-Arm Row * |
| 13 | Plank | Plank | Plank | Plank | Plank |
| 14 | Calf Raise | Calf Raise | Dumbbell Calf Raise | Barbell Calf Raise | Machine Calf Raise |
| 15 | Fly | Dumbbell Fly * | Dumbbell Fly | Dumbbell Fly | Cable Fly |
| 16 | Lunge | Lunge | Dumbbell Lunge | Barbell Lunge | Lunge |
| 17 | Lateral Raise | Dumbbell Lateral Raise * | Dumbbell Lateral Raise | Dumbbell Lateral Raise | Cable Lateral Raise |
| 18 | Dip | Dip | Dip | Dip | Dip |
| 19 | Triceps Pushdown | Triceps Pushdown * | Band Triceps Pushdown | Triceps Pushdown * | Triceps Pushdown |
| 20 | Leg Press | Leg Press * | Leg Press * | Leg Press * | Leg Press |
| 21 | Seated Cable Row | Seated Cable Row * | Seated Cable Row * | Seated Cable Row * | Seated Cable Row |
| 22 | Leg Curl | Machine Leg Curl * | Exercise Ball Leg Curl | Machine Leg Curl * | Machine Leg Curl |
| 23 | Leg Extension | Leg Extension * | Leg Extension * | Leg Extension * | Leg Extension |
| 24 | Skullcrusher | EZ Bar Skullcrusher * | Dumbbell Skullcrusher | EZ Bar Skullcrusher | Cable Skullcrusher |
| 25 | Overhead Triceps Extension | Dumbbell Overhead Triceps Extension * | Dumbbell Overhead Triceps Extension | Dumbbell Overhead Triceps Extension | Cable Rope Overhead Triceps Extension |
| 26 | Hammer Curl | Dumbbell Hammer Curl * | Dumbbell Hammer Curl | Dumbbell Hammer Curl | Cable Rope Hammer Curl |
| 27 | Preacher Curl | EZ Bar Preacher Curl * | Dumbbell Preacher Curl | EZ Bar Preacher Curl | Machine Preacher Curl |
| 28 | Shrug | Barbell Shrug * | Dumbbell Shrug | Barbell Shrug | Smith Machine Shrug |
| 29 | Hip Thrust | Barbell Hip Thrust * | Dumbbell Hip Thrust | Barbell Hip Thrust | Barbell Hip Thrust * |
| 30 | Hanging Leg Raise | Hanging Leg Raise | Hanging Leg Raise | Hanging Leg Raise | Hanging Leg Raise |

Notes:
- Romanian Deadlift, Scrapper: the only bodyweight row is the one-leg lift, so it is the bodyweight normal.
- Lunge, Cablemancer: Bodyweight ranks before Smith (rank Barbell, Dumbbell, Bodyweight, Smith), so the default is the bodyweight lunge.

## 3. What was built

Data (generator: `tools/exercise_variants.mjs`, `tools/exercise_select.mjs`, `tools/exercise_names.mjs`):
- `CARDS` was rewritten for all 144 cards. Each card has a tool order (the tool rank; Rings is always last) and one normal variant per tool.
- New mechanisms: `fold` (a tool's default value is null in the data, and its word becomes the chip word), `remap` (a value moves to another axis, for example a bench on a curl becomes a position, R5), and `none` (a chip word per card or tool).
- Each app row now has `toolRank`, `normal: true` (on one row per tool) and `none` (axis -> English word for the "no value" chip of that tool).
- The `setup`, `bands` and `chains` axes are gone. Trap Bar, Leg Press, Ab Wheel and the cardio machines are types. Bench Dip is a type. Bands and Chains are values of Load. Plate-Loaded merged into Machine. The towel rows are aliases.
- Merges: the Crossover, Dumbbell Swing, Calf Raise on a Dumbbell, Split Squat and Towel Triceps Extension cards. New cards: Jump and Glute-Ham Raise. The Kettlebell Swing card is now Swing.
- Names: the order is position/angle, side, stance, width, hand, tool, attach, load, type, base. A default value is never in the name. A hyphen comes before a noun. There is no word twice ("Close Reverse-Grip Lat Pulldown"). Tool-qualified gym names use `name.move.<base>.<tool>.<value>`, for example Trap Bar Deadlift and One-Arm T-Bar Row.
- R6: the 27 special names (`exercise.<id>`) of app rows were removed. Their old en and ro names are now search words, with the B4 words.

App (`lib/`):
- `CatalogExercise`: `toolRank`, `normal` and `none` are new. A made-up variant takes the rank and the words of its tool. It is never normal.
- `rackDefault(g, lit)` (`lib/game/chalk.dart`): the normal of the first ranked lit tool, else of the first tool, else the first real variant. It is used by `variantFor`, by the old favorite card keys, by the Today migration and by the CHALK search. The search puts the rack default, or the best lit normal among the matches, first.
- Chips: each card shows the rows of the selected tool (`axesFor`), not all rows (R2). The "no value" chip shows the tool's word (`chipLabel` in `lib/labels.dart`). A type with no word shows the move name. A card's own word comes first (`mod.wrist curl.Reverse Grip` = Reverse).
- `chipVariant` on a tool change (B1): a value that is the new tool's default becomes null. A null whose old word is a value of the new tool becomes that value. A value that the new tool does not have becomes the new tool's normal value. An axis that the old tool has no choice on takes the normal value. If there is no exact row, the made-up variant copies the new tool's normal.
- Card-key aliases: `ExerciseCatalog.movedCards` and `resolveKey`. `groupKeyOf` sends `movedMoves` targets through `resolveId`. `_picked`, favorites and the old Today use the key aliases on load. The entry `move:glute-ham raise` was removed from `movedMoves` (B2).
- The Dart `composeName` matches the JS one: tool-qualified names and the Grip merge.

## 4. Calls the plan did not cover (open)

1. `Body_Tricep_Press` -> alias of `Bench_Dips` (to keep 144 cards).
2. `Bodyweight_Rear_Delt_Row` -> alias of `Inverted_Row`.
3. `Lying_Cable_Curl` -> alias of `Standing_Biceps_Cable_Curl` (Cable Bicep Curl).
4. `Seated_Close-Grip_Concentration_Barbell_Curl` -> alias of `Close-Grip_Standing_Barbell_Curl`.
5. Other merges with no plan line: `Barbell_Side_Bend` -> Dumbbell Side Bend; `Standing_Concentration_Curl` -> Concentration Curl; `Smith_Machine_Leg_Press` -> Leg Press; `Smith_Machine_One-Arm_Upright_Row` -> Smith Upright Row (R4); the Leverage and Shoulder Press duplicates -> the kept presses; `Knee_Hip_Raise_On_Parallel_Bars` -> Hanging Knee Raise; Stiff-Legged deadlifts -> Romanian Deadlift.
6. Skullcrusher: I judged the 2 one-arm "Triceps Extension" rows as lying lifts, so they stay on Skullcrusher (S4 asked for a check).
7. Tool ranks that I chose: Russian Twist Ball, Dumbbell, Bodyweight, Cable. Calf Raise Machine, Barbell, Dumbbell, Smith, Bodyweight, Bands. Lunge Barbell, Dumbbell, Bodyweight, Smith. Side Bend Cable, Dumbbell (from the draft). Pullover Dumbbell, Barbell.
8. Pullover: Straight-Arm is the dumbbell default (no word in the name).
9. Overhead Triceps Extension: the Cable normal is Rope. The cable "no attachment" word is Straight Bar.
10. T-Bar Row: "V-Bar T-Bar Row" for the V-bar handle. "Machine T-Bar Row" drops Lying (the machine is the lying one).
11. One-arm cable rows keep the Medium Grip filler. The R4 check allows only Medium Grip there.
12. `tools/frozen_ids.txt` now holds the 65 current ids and aliases too.
13. Load names: "Barbell Bench Press with Bands" style (en), as the lead asked. In ro: "Împins cu halteră cu benzi". The keys are tool-qualified (`name.move.<base>.Barbell.Bands`), so the Bands tool row stays "Band Squat".
14. Sumo (Wide Stance) applies to the whole Squat card, not only to the dumbbell squat.
15. A tool-qualified gym name leaves out the tool word.
16. The TOWEL word in CHALK now finds only forged towel moves. I kept it, because FORGE can still make a towel move. The words `name.Towel` and `mod.Towel` stay for forged names.
17. Old move keys (`move.crossover` and others) stay in the i18n files. Old saved names can still use them.
18. The Seated Cable Row machine keeps its gym name.
19. Chip words that I chose: Straight Weight / Greutate simplă (Load on Bench, Squat, Deadlift, B4), Palms Up, Clean Grip, Straight Bar (T-Bar handle).
20. Reverse Fly: the default position word is "Standing" (bent over standing).
21. Chips follow the tool (R2). Before, the card showed the same rows for every tool. The UI now hides a row that has one value for the selected tool.
22. `chipVariant`: an axis that the old tool has no choice on takes the new tool's normal value. Example: Dumbbell -> Cable on Overhead Triceps Extension gives the Rope normal, not a made-up straight-bar row.
23. ro `name.Standing` is now "în picioare" (it was empty). A name shows Standing only where it is not the default. Some ro names are now longer than 32 letters, for example "Presă umeri cu gantere în picioare".
24. "Ball Back Extension" is now "Exercise Ball Back Extension" (S2: Exercise Ball on stability lifts).
25. en `name.move.lat pulldown.Reverse Grip` = "Reverse-Grip Lat Pulldown": the same name as the composed one. The key stays only because en and ro must have the same keys. ro keeps "Tracțiuni supinate la helcometru".
26. `exerciseLabel` of an alias id (not resolved first) still shows the English name. This is old behaviour; the app resolves saved ids on load.

## 5. Tests changed and why

| Test | What changed | Decision |
|---|---|---|
| `test/app_test.dart` fixed data | 564 -> 533 rows, 147 -> 144 cards | B6 |
| same | `move:glute-ham raise` is its own card | Q6, B2 |
| same | new checks for `movedCards` / `resolveKey` | B1 |
| same | Trap Bar is a `type` | S4 |
| same | Towel rows are aliases (not body-only rows) | R3, B3 |
| same | Bands/Chains on the `load` axis, not `bands`/`chains` | R3 (owner) |
| same | Dumbbell chip from a flat barbell press = Dumbbell Bench Press (width drops) | B1 |
| same | Dip: Bench is a type; no setup row | S4 |
| `test/all_variants_test.dart` | made-up records built with `madeUpVariant` (the Dumbbell chip from Cable Rope now gives a real row); the chip tests use Kneeling + Rope on Cable; chip loops use `axesFor` | B1, R2 |
| `test/chalk_test.dart` every word finds something | TOWEL skipped (forged moves only) | R3 |
| same, user-test gaps | towel + row finds nothing; `Towel_Row` -> `Inverted_Row` | R3, B3 |
| same, CHALK card chips | only the selected tool's chips; the card from `store.chalkCards` (the rack order) | R2, R1 |
| same, chips stable -> chips follow the tool | rows = `axesFor(selected)`; stable on one tool | R2 |
| `test/variations_test.dart` legacy names | 14 renamed ids skip the old-word check (`_renamed`, with the reasons) | S2, B4, Q6, Q7, S4, R6 |
| same | `Butterfly` = "Machine Fly"; "butterfly" is a search word | R6 |
| same | ro label of the moved grid id `lunge|barbell|bulgarian split squat` | B4, B2 |
| same, EDIT sheet chips | rows per tool | R2 |
| same, every chip open | the tool chip is checked for its tool only | B1 |
| `test/exercise_alias_test.dart` | 527 -> 592 frozen ids; Bands/Chains via `load`; the jump lifts on the Jump card | frozen ids, R3, Q6 |
| `test/today_test.dart` CHALK preview | picks a bench variant that is not in Today (the CHALK card opens on the rack default) | R1 |
| `test/rack_default_test.dart` (new) | one normal per tool, ranks, the rack default rule, the table above | R1, B1 |

## 6. Follow-up: Today plans use the rack default (owner, 3 Dec 2026)

- `dayVariant` (`lib/game/plan.dart`) now takes the rack default (the normal of the first ranked tool that fits the gear, the same variant CHALK opens on) for new plan days, quest days and the starter Today.
- When that default is HARD for the mode, the old rule stays: the easiest variant that fits and is not HARD.
- Test: `test/plan_test.dart` "dayVariant: the rack default ...", every card for the 4 class racks, at Nightmare and at Sofa.
