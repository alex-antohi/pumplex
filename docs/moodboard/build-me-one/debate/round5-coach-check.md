# Round 5: the coach checks the real builder

I ran the Dart `buildPlan` (lib/game/plan.dart, branch planV2) on 4 Dec 2026.
The run used a throwaway test. The test file is deleted.

- Classes: scrapper, bruiser, paladin, cablemancer. Gear: the class gear (`MyGear.none.lit`).
- Modes: index 0 (Sofa), 2 (Sweat), 4 (Brutal).
- Focus: none, and arms + core.
- Rebuild: one build with `previous` = the first plan.

Marks: `(2)` is the score. `!` is HARD for the mode. `+` is the focus move. `>` shows what the rebuild puts there.

## 1. The dump, short form

### Sofa (index 0), Full A / Full B, 3 moves

| Class | Full A | Full B |
|---|---|---|
| scrapper | Squat (1), Knee Push-Up (1), Inverted Row (2!) | Glute Bridge (1), Band-Assisted Pull-Up (2!), Crunch (2!) |
| bruiser | Squat (1), Knee Push-Up (1), Dumbbell Bent-Over Row (2!) | the same as scrapper |
| paladin | the same as bruiser | the same as scrapper |
| cablemancer | Squat (1), Knee Push-Up (1), Smith Bent-Over Row (2!) | Glute Bridge (1), Assisted Machine Pull-Up (1), Crunch (2!) |

Focus arms + core, Sofa:

- scrapper: A + Bench Dip (2!). B + Dead Bug (1).
- bruiser, paladin: A + Dumbbell Squeeze Bench Press (2!). B + Dead Bug (1).
- cablemancer: A + Machine Dip (1). B + Dead Bug (1).

Rebuild, Sofa:

- scrapper: only Crunch > Sit-Up (2!). 1 of 6 changes.
- bruiser, paladin: Knee Push-Up (1) > Dumbbell Squeeze Bench Press (2!). Row > Dumbbell One-Arm Row (2!). Crunch > Sit-Up (2!).
- cablemancer: Knee Push-Up (1) > Smith Bench Press (2!). Row > Seated Cable Row (2!). Assisted Machine Pull-Up (1) > Lat Pulldown (2!). Crunch > Sit-Up (2!). HARD goes from 2 of 6 to 5 of 6.

### Sweat (index 2), 4 moves

| Class | Day 1 | Day 2 |
|---|---|---|
| scrapper (Full A / B) | Squat, Push-Up, Inverted Row, Plank | One-Leg RDL, Band-Assisted Pull-Up, Crunch, Pike Push-Up (3) |
| bruiser (Upper / Lower) | DB Bench Press (3), DB Bent-Over Row, DB Shoulder Press (3), Band-Assisted Pull-Up | DB Squat, DB RDL, DB Lunge, Plank |
| paladin (Upper / Lower) | Barbell Bench Press, Barbell Row, Barbell Shoulder Press, Band-Assisted Pull-Up (2) | Barbell Squat, Barbell RDL, Barbell Lunge, Plank |
| cablemancer (Upper / Lower) | Smith Bench Press, Smith Row, Machine Shoulder Press, Assisted Machine Pull-Up (1) | Smith Squat, Smith RDL, Lunge, Plank |

No move is HARD at Sweat.

Focus arms + core, Sweat:

- scrapper: A + Bench Dip. B + Plank (Plank is also in A).
- bruiser, paladin, cablemancer: Upper + Close-Grip Knee Push-Up (2). Lower + Crunch.

Rebuild, Sweat:

- scrapper: Plank > Ab Wheel Rollout (3). Crunch > Hanging Knee Raise (3). 2 of 8 change.
- bruiser, paladin: Row > DB One-Arm Row. Shoulder Press > DB Arnold Press. RDL > DB Deadlift. Lunge > DB Step-Up. Plank > Ab Wheel Rollout. 5 of 8 change. Bench and Squat stay.
- cablemancer: Row > Seated Cable Row. Pull-Up > Lat Pulldown. RDL > Glute Bridge (1). Lunge > Step-Up. Plank > Ab Wheel Rollout.
- Focus on rebuild: Close-Grip Knee Push-Up > Bicep Curl (the tool of the class). Crunch > Hanging Knee Raise.

### Brutal (index 4), 6 moves

scrapper (Full A / B):

- A: Squat, Push-Up, Inverted Row, Plank, Lunge, Dip (4).
- B: One-Leg RDL, Pull-Up (4), Crunch, Pike Push-Up, Lunge, Prone Y-T-W Raise.
- Focus: A + Dead Hang (arms). B + Plank (core).
- Rebuild: Plank > Ab Wheel Rollout. Lunge > Step-Up (on both days). Crunch > Hanging Leg Raise (4). 4 of 12 change.

bruiser / paladin / cablemancer (Push / Pull / Legs). The tool changes, the moves are the same:

- Push: Bench Press, Shoulder Press, Dip (4), Lateral Raise, Push-Up (2), Fly.
- Pull: Bent-Over Row, Pull-Up (4), Bicep Curl, Face Pull or Reverse Fly, One-Arm Row or Seated Cable Row, Hammer Curl.
- Legs: Squat, RDL, Lunge, Calf Raise, leg curl, Crunch. The leg curl is Exercise Ball Leg Curl (bruiser), Nordic Curl (5) (paladin), Machine Leg Curl (cablemancer).
- Focus: Push + Bicep Curl. Pull + Crunch. Legs + Close-Grip Bench Press (paladin: EZ bar; cablemancer: Smith) or Dumbbell Squeeze Bench Press (bruiser).
- Rebuild push: Dip > Skullcrusher or Pushdown. Lateral Raise > Upright Row. Fly > Dumbbell Pullover. cablemancer: Push-Up > Machine Chest Press.
- Rebuild pull: Curl > Preacher Curl. Second row > Inverted Row. Hammer Curl > Concentration Curl (cablemancer: Cable Bicep Curl).
- Rebuild legs: Lunge > Step-Up. Crunch > Hanging Leg Raise (4).
- 7 to 9 of 18 change. Bench, Shoulder Press, Row, Pull-Up, Squat and RDL stay.

Third build with `previous` = the second plan: it gives the first plan again in 20 of 24 cases.
It does not for bruiser and paladin at Sofa with focus, and for cablemancer at Brutal.

## 2. What is good

- Every cycle has legs, push, pull and core.
- Upper / Lower at Sweat is clean: 2 pushes, 2 pulls; 3 leg moves and a plank.
- Push / Pull / Legs at Brutal has the right main lifts, in the right order at the top.
- No pick is more than one step HARD.
- The rebuild keeps the main lifts and changes the accessory moves. At Sweat and Brutal the variety is real and not random.
- Core focus picks are good: Dead Bug at Sofa, Crunch or Plank later.

## 3. Problems, each with the change

### P1. The rebuild makes a Sofa plan harder (serious)

- Seen: Knee Push-Up (1) > Squeeze Bench Press (2!). Assisted Machine Pull-Up (1) > Lat Pulldown (2!). cablemancer goes from 2 HARD to 5 HARD.
- Cause: `_pickSwap` (plan.dart lines 116-121) takes the swap when its rank is <= 60. It does not compare HARD.
- Change: keep the plain pick when the swap is HARD for the mode and the plain pick is not.
  Line 119 becomes: `if (m == null || m.$2.rank > 60 || (isHardFor(m.$1, difficulty) && plain is not HARD)) m = plain;`
- Result: a Sofa rebuild changes little. That is correct. Round 2 said it: "only a changed answer helps there."

### P2. The rebuild can swap a loaded lift for a much easier one

- Seen: cablemancer, Sweat, Lower: Smith Romanian Deadlift (2) > Glute Bridge (1). The day loses its only loaded hinge.
- Cause: the same line. The swap has no lower limit.
- Change: in `_pickSwap`, take the swap only when its score is >= the plain pick's score - 1 and the mode is 2 or more. Or: keep K = 2 for Upper / Lower days (line 195: `difficulty <= 1 ? 1 : 2`), so squat and hinge both stay.

### P3. The arms focus picks a chest press or a knee push-up

- Seen: Sofa, bruiser and paladin: + Dumbbell Squeeze Bench Press, HARD, next to Knee Push-Up. Two horizontal pushes in a 4-move day.
- Seen: Sweat, 3 classes: + Close-Grip Knee Push-Up on a day that has a bench press. A knee push-up for a lifter who benches.
- Seen: Brutal: Legs + Close-Grip Bench Press. A second bench in the cycle, on leg day.
- Cause: line 211 calls `_pickSwap(pool, null, ...)`. Any pattern can win. The part filter looks at the variant's muscle, so a triceps variant of Bench Press (rank 1) or Push-Up (rank 4) beats Bicep Curl (rank 5).
- Change: give each part a pattern list, as round 2 said ("next pattern of part"). Arms: `biceps`, `triceps`, `forearms` last. Core: `flex`, `antiext`, `rotation`. Chest: `fly`, `hpush`. Back: `hpull`, `vpull`, `rear`. Shoulders: `raise`, `vpush`, `rear`. Legs: `single`, `hamcurl`, `calves`, `squat`, `hinge`.
  At line 211, loop over the part's patterns and pass the pattern, not `null`. Start with the pattern the day has least.
- Data: Dumbbell Squeeze Bench Press has muscle `triceps` in assets/exercises/exercises.json. It is a chest move. Change it to `chest`.

### P4. The arms focus for Scrapper at Brutal is Dead Hang

- Seen: Full A + Dead Hang (forearms, rank 86). The day has Dip already, and no curl fits the gear.
- Change: with P3, `forearms` is the last arms pattern. Before it, try a pull with an underhand grip (Chin-Up, an arms move in practice). If the data has no such tag, accept Dead Hang. It is not wrong, only weak.

### P5. Crunch is HARD at Sofa, and an easy core move is in the list

- Seen: all 4 classes get Crunch (2!) in Full B at Sofa. Dead Bug and Bird Dog (score 1, `antiext`) fit all gear.
- Cause: Full B asks for `flex` only (line 29). `_pick` takes the one-step HARD move of that pattern.
- Change: treat `flex` and `antiext` as one core slot. In `buildFromPatterns` (line 148): when the pick of a core pattern is HARD, try the other core pattern first and take it when it is not HARD.
- Result: Sofa goes from 3 HARD of 6 to 2 of 6 (the two pulls). Those two are correct: no easier pull is in the list.

### P6. Band-Assisted Pull-Up and Ab Wheel Rollout are "bodyweight"

- Seen: paladin and scrapper have no bands, and they get Band-Assisted Pull-Up. All classes get Ab Wheel Rollout on rebuild.
- Cause: data. Both have `equip: Bodyweight` (mods `load: Band Assisted`, `type: Ab Wheel`). `chalkToolOf` (chalk.dart line 241) reads `equip` only.
- Change: in `chalkToolOf`, `load == 'Band Assisted'` gives the tool `bands`. Keep Ab Wheel Rollout out of the builder pool (`_pool`, line 64) or give it its own tool.
- Effect to check: paladin at Sweat then has no easy vertical pull. It gets Pull-Up (4, one step HARD). This is the open "pull-up bar" question of round 2.

### P7. Core comes in the middle of the day

- Seen: scrapper Brutal Full A: Squat, Push-Up, Row, **Plank**, Lunge, Dip. Full B: RDL, Pull-Up, **Crunch**, Pike Push-Up, Lunge.
- Seen: Lower at index 3 and up: Plank comes before Calf Raise and the leg curl.
- Cause: the D169 list heads put core early, so a 3 or 4 move day has core. A longer day keeps that order.
- Change: keep the lists. At the end of `buildFromPatterns` (before line 155), move the core moves (`flex`, `antiext`, `rotation`) to the end of the day. Keep the order of the others. The focus move still comes last.

### P8. Push day: Push-Up after Bench Press and Dip

- Seen: Brutal push: Bench, Shoulder Press, Dip, Lateral Raise, **Push-Up (2)**, Fly. Push-Up is a near-same move as the bench, and too easy as move 5.
- Cause: the push list has `hpush` twice before `fly` (line 33).
- Change: line 33 becomes `'hpush', 'vpush', 'triceps', 'raise', 'fly', 'triceps', 'hpush', 'antiext',`. A 6-move push day is then Bench, Shoulder Press, Dip, Lateral Raise, Fly, Skullcrusher or Pushdown.
- test/plan_test.dart line 106 checks only the first 4 patterns. It stays green.

### P9. The rebuild gives two near-same curls

- Seen: Brutal pull rebuild (bruiser, paladin): Preacher Curl and Concentration Curl. The first plan had Curl and Hammer Curl, which is better.
- Cause: both `biceps` slots are shunned, and the next two by rank are both supinated isolation curls.
- Change: shun only one move per pattern per day. In `buildFromPatterns`, after a swap is taken for a pattern, the next slot of the same pattern uses the plain pick. Result: Preacher Curl and Hammer Curl, or Bicep Curl and Concentration Curl.

### P10. The same single-leg move on both Scrapper days

- Seen: scrapper Brutal: Lunge in Full A and Full B. Rebuild: Step-Up in both.
- Cause: each day is built alone (line 203). No day knows the other.
- Change: in `buildPlan`, pass the moves of the earlier days after their first K as `shun` to the next day. With the rank <= 60 rule, Full B then takes Step-Up and Full A keeps Lunge. Main lifts are not touched.

### P11. Small notes, no change needed now

- Sofa plans of bruiser, paladin and cablemancer have almost no class gear: all bodyweight but one row. This follows from the HARD rule. It is safe. The owner can decide if a Goblet Squat (if its score is 2) is better than Squat for a class with dumbbells.
- Sofa has push 1 time and pull 2 times in the cycle. That is fine for a beginner.
- Nordic Curl (5) is the leg curl of paladin at Brutal. It is not HARD by the rule (5 <= 4 + 1), but it is the hardest move of the plan. A hip thrust or a second hinge is the usual choice. Option: when the only `hamcurl` has a score above the mode, skip to the next pattern.
- Upright Row replaces Lateral Raise on rebuild. Both have pattern `raise`. Some lifters get shoulder pain from it. Acceptable.
- The third build is not always the first plan (4 of 24 cases). Nothing is stored, so this is only a note for the docs.

## 4. Order of work

1. P1 (the rebuild makes Sofa harder).
2. P3 (arms focus picks) with the data fix.
3. P5 and P6 (Sofa HARD count, gear tags).
4. P7, P8 (order, push list).
5. P2, P9, P10 (rebuild quality).
