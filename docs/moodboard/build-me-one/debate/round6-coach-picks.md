# Round 6 — coach picks (Q7, Q9, Q5)

Date: 4 Dec 2026. Branch planV2. Nothing in `lib/` changed. All results below come from a throwaway test (deleted).

Setup used: class Scrapper, lit gear `bodyweight`, `rings`, `dumbbell`.
The phone mode is most likely **Warm-up** (mode index 1). Only that mode gives both moves the owner saw: Dumbbell Squeeze Bench Press on day 1 and Scapular Pull-Up on day 2.

What BUILD A PLAN gives today (no focus):

| Mode | Day 1 (fullA) | Day 2 (fullB) |
|---|---|---|
| 0 Sofa | Squat, Knee Push-Up, Dumbbell Bent-Over Row | Glute Bridge, **Scapular Pull-Up**, Dead Bug |
| 1 Warm-up | Dumbbell Squat, **Dumbbell Squeeze Bench Press**, Dumbbell Bent-Over Row | Dumbbell Romanian Deadlift, **Scapular Pull-Up**, Crunch |
| 2 Sweat | Dumbbell Squat, Dumbbell Bench Press, Dumbbell Bent-Over Row, Plank | Dumbbell Romanian Deadlift, Negative Pull-Up, Dumbbell Shoulder Press, Crunch |
| 3 Pain | ... Dumbbell Bench Press ... | ... Pull-Up ... |

---

## Q7 — Bench Press: only ANGLE chips, default Dumbbell Squeeze Bench Press

### Cause

There are two causes. Both come from the data of the Squeeze variant.

Data (`assets/exercises/exercises.json`, card `Bench Press`, rank 1, pattern `hpush`):

| Variant | muscle | score | normal |
|---|---|---|---|
| Dumbbell Bench Press | chest | 3 | yes |
| Dumbbell Squeeze Bench Press (id `Close-Grip_Dumbbell_Press`) | **triceps** | **2** | no |
| Incline Dumbbell Squeeze Bench Press | **triceps** | **2** | no |

**Cause A: the card with only ANGLE chips is the card of the ARMS row, not of the CHEST row.**

- `chalkGroupedRows` (`lib/game/chalk.dart` lines 427-433) cuts each card to the variants of the row's body part that use a lit tool.
- The two Squeeze variants have the muscle `triceps`. They are the only dumbbell variants of Bench Press that are ARMS.
- So the ARMS row has a Bench Press card with 2 variants: Squeeze flat and Squeeze incline. They differ only in the angle. The card shows only the ANGLE chips.
- This cut card has no normal variant. `rackDefault` (`chalk.dart` lines 252-259) falls to "first real variant". That is Dumbbell Squeeze Bench Press.
- Bench Press has rank 1. So this odd card is the **first card of the ARMS row**.
- The CHEST row is correct today. Its card opens on Dumbbell Bench Press with ANGLE, GRIP and ARMS chips. It has no TYPE chip, because the Squeeze variants are not chest.
- The lit-tool filter is not the cause. It only removes the barbell, Smith and EZ bar chips, as planned (D170).

**Cause B: the plan of Warm-up puts the Squeeze variant on day 1.**

- `dayVariant` (`lib/game/plan.dart` lines 85-93): the rack default is Dumbbell Bench Press, score 3. It is HARD for Warm-up (`isHardFor`: 3 > 1 + 1).
- The fallback takes the lowest score that fits the gear. That is the Squeeze variant, score 2.
- The score 2 comes from `tools/exercise_variants.mjs` line 697: `change: { ..., Squeeze: -1, ... }`.

### Coach view

- A squeeze press is a chest move. The dumbbells touch and the lifter presses them together. The triceps help, as in every press. The muscle `triceps` is a rest of the old database name "Close-Grip Dumbbell Press".
- A squeeze press is not easier than a plain dumbbell bench press. It is the same press with an extra squeeze. It must not be the "easy version" of the bench press.

### The change (data only, no app code)

File `tools/exercise_variants.mjs`:

1. Line 697, card `Bench Press`: remove `Squeeze: -1` from `change`. The Squeeze variants get score 3.
2. The FIX block (near line 216, where `Cable_Hip_Adduction: { primaryMuscles: ['adductors'] }` is): add `'Close-Grip_Dumbbell_Press': { primaryMuscles: ['chest'] }`. Check that the grid variant `bench press|dumbbell|squeeze|incline` copies the muscle; if it does not, add it too.
3. Run the tool again (`node tools/exercise_variants.mjs ...`, then `tools/exercise_select.mjs`) to write `assets/exercises/exercises.json`.

Note: the other close-grip bench variants (barbell, Smith, EZ bar) also have the muscle `triceps`. That is correct. A Plate Paladin still gets a Bench Press card in ARMS, with the close-grip variants. No change there.

### What the CHEST card must show (checked with the changed data)

- CHEST row, first card: **Bench Press**, open on **Dumbbell Bench Press**.
- Chips: TYPE (Normal / Squeeze), ANGLE (Flat / Incline / Decline), GRIP (Overhand / Neutral), ARMS (Both / One Arm).
- ARMS row: no Bench Press card for this gear. The row starts with Push-Up (close grip), Bicep Curl, Dip.
- Warm-up day 1 becomes: Dumbbell Squat, **Push-Up**, Dumbbell Bent-Over Row. All bench variants are score 3 (one step HARD), so `_pick` takes the next common move that is not HARD. Push-Up (score 2, rank 4) is the right first press for a Scrapper.
- From Sweat on, day 1 has Dumbbell Bench Press, as today.

### Test idea

- `test/chalk_rows_test.dart`: lit `bodyweight, rings, dumbbell`. The CHEST row's Bench Press card: `rackDefault` is `Dumbbell_Bench_Press`, and `axesFor` has the `type` axis. The ARMS row has no card with the key of Bench Press.
- Data test (`test/variations_test.dart`): every variant with `type: Squeeze` on Bench Press has the muscle `chest` and the same score as the normal dumbbell variant.
- `test/plan_test.dart`: Scrapper + dumbbell, modes 0 to 5: no day holds a variant with `type: Squeeze`.

---

## Q9 — BUILD A PLAN day 2 has Scapular Pull-Up

### Cause

Day 2 is `fullB`: `hinge, vpull, flex, ...` (`plan.dart` line 29). The `vpull` moves in the data, by rank:

| Move (card) | rank | fits this gear | score |
|---|---|---|---|
| Pull-Up | 8 | yes | Pull-Up 4, Negative Pull-Up 3, Band-Assisted 2 (needs bands: not lit) |
| Lat Pulldown | 10 | no (cable) | |
| Straight-Arm Pulldown | 60 | no (cable) | |
| Muscle-Up | 96 | yes | 6 |
| Scapular Pull-Up | 98 | yes | 2 |
| High Pulley Row | 113 | no (cable) | |

At Warm-up (mode 1):

1. `dayVariant` for the Pull-Up card: the default Pull-Up has score 4, HARD. The fallback gives Negative Pull-Up, score 3. It is still HARD (3 > 2).
2. `_pick` (`plan.dart` lines 108-115) keeps it only as `soft` (one step HARD) and looks on for a move that is not HARD.
3. Scapular Pull-Up (score 2) is not HARD. `_pick` returns it. The rank does not count here: a niche drill of rank 98 beats the best-known pull of rank 8.

At Sofa (mode 0) the Negative Pull-Up is two steps HARD, so only Scapular Pull-Up is left (one step HARD).

Why not a normal Pull-Up: its score is 4 (Pain). At Warm-up that is two steps HARD. D169 allows one step at most. This is correct: most Warm-up lifters cannot do one strict pull-up.

### The rule I pick

**A common move that is at most one step HARD beats a niche move that is not HARD.**
"Niche" is rank > 60. `_pickSwap` already uses this limit (`plan.dart` line 132).

Why this rule, as a coach:

- A beginner must learn the big, well-known moves. A move one step above the mode is a fair goal. The card shows HARD, and the chips give an easier or harder variant.
- A scapular pull-up is a shoulder-blade drill with a very small range. It is a warm-up for people who can hang. It does not train the pull. It is a bad main "pull" of a day.
- The other choice (skip variants named Scapular, Hold, Negative) needs a word list that someone must keep. It also throws out the Negative Pull-Up, the standard step to the first pull-up. The rank rule needs no list and works for every pattern.

Second, small rule for Sofa: **when the `vpull` slot has no move, or only a niche HARD move, the day takes one more `hpull` move.** A row is the plain, well-known pull for a lifter who cannot hang yet. It is like P5 (flex / antiext share one slot).

### The change

File `lib/game/plan.dart`:

1. `_pick`, after line 109 (the `continue` line), add one line:
   `if (soft != null && g.rank > 60) break;`
   The pool is sorted by rank, so `soft` is always the more common move.
   Update the doc comment of `_pick` (lines 96-100).
2. `buildFromPatterns`, before line 181 (`if (m == null) continue;`), add:
   ```dart
   // A vertical pull that is missing or a HARD niche drill gives way to a row.
   if (p == 'vpull' && (m == null || (m.$2.rank > 60 && isHardFor(m.$1, difficulty)))) {
     final alt = _pickSwap(pool, 'hpull', used, shunned, difficulty: difficulty, fits: fits);
     if (alt != null) m = alt;
   }
   ```

Result with both rules (checked):

| Mode | Day 2 pull today | Day 2 pull after |
|---|---|---|
| 0 Sofa | Scapular Pull-Up | Dumbbell One-Arm Row (Inverted Row with only bodyweight + rings) |
| 1 Warm-up | Scapular Pull-Up | **Negative Pull-Up** (on the PULL-UP card, HARD by one step) |
| 2 Sweat | Negative Pull-Up | Negative Pull-Up (no change) |
| 3+ | Pull-Up | Pull-Up (no change) |

The other moves of the days do not change at modes 0 to 3 with this gear.

Open choice for the owner: at Warm-up the card says "Negative Pull-Up". If the owner wants the plain name "Pull-Up" from Sweat on (score 4 = one step HARD at Sweat), `dayVariant` can keep a rack default that is one step HARD when the move has rank <= 60. I do not pick this now: it also changes Knee Push-Up and other good easy variants. It needs its own check.

Scapular Pull-Up stays in the list. The lifter can add it by hand in ADD EXERCISE (BACK row).

### Test idea

`test/plan_test.dart`:

- Every class, every mode: when a day has a move of rank > 60 in a pattern, no move of the same pattern with rank <= 60 exists that fits the gear with a score <= mode + 2 and is not in the plan.
- Scrapper + dumbbell: no mode gives `Scapular_Pull-Up` in `buildPlan`.
- Scrapper, Warm-up: day 2 holds a variant of the card `move:Pull-Up`. Sofa: day 2 holds an `hpull` move and no `vpull` move.
- Run the persona tests (`test/quest_personas_test.dart`) again: the `break` can change other niche picks (for example `rotation`, `plyo` slots).

---

## Q5 — FOCUS with JUMP, CARRY, CARDIO (D178)

### What the data has

The words map to patterns in `chalkPatternWords` (`chalk.dart` lines 42-44): `jump` = `plyo` + `power`, `carry` = `carry`, `cardio` = `cardio`. Use the same map in the plan. Do not use the muscle: these moves have leg or forearm muscles in the data, but they are whole-body work.

| Word | Patterns | Moves (rank, gear, score) |
|---|---|---|
| JUMP | `plyo`, `power` | Mountain Climber (48, bodyweight, 2), Burpee (68, bw, 3), Jump Squat (70, bw 3 / barbell 4), Jump: Box Jump, Star Jump... (71, bw, 2-4), Jumping Lunge (114, bw 3 / dumbbell 4), Long Jump (115, bw, 3), Running Drill (135, bw, 2-3); power: Power Clean (93, barbell, 5), Ball Slam (101, ball, 2), Turkish Get-Up (125, kettlebell, 5) |
| CARRY | `carry` | Farmer's Walk (46, dumbbell or kettlebell, 2). Only this one move. |
| CARDIO | `cardio` | Cardio Machine: Treadmill, Bike... (73, machine, 2), Jump Rope (92, bodyweight, 2) |

### The change

1. `lib/game/plan.dart`, `focusPatterns` (lines 221-228): add
   `'jump': ['plyo', 'power'], 'carry': ['carry'], 'cardio': ['cardio'],`
2. `_focusPick`, line 244: the body-part filter must be off for these words:
   `part: bodyPartById(part) == null ? null : part`
   (today `part: part` makes `_pick` ask for `bodyPartOf(v.muscle)?.id == 'jump'`, which is never true).
3. `buildPlan`, line 267: `parts` takes only ids of `bodyParts` today. Add the three words after the body parts, in the order jump, carry, cardio:
   `for (final w in const ['jump', 'carry', 'cardio']) if (focus.contains(w)) w`
   A shared constant is cleaner (for example `wholeBodyWords`, next to `chalkWholeBodyRow` in `chalk.dart` line 393).
4. `lib/store.dart`, `planFocus` (line 807) and `setPlanFocus` (line 813): both drop every id that is not a body part. Let the three words through.
5. `chalkGroupedRows` (`chalk.dart` line 412): `wanted` also drops them. For D178 each picked word gets its own row (words `pattern.jump`, `pattern.carry`, `pattern.cardio`). This is the ADD EXERCISE part, not the plan part.

No other rule changes: the move must fit the gear, must not be in the day, and follows the HARD rule of `_pick`. The near-duplicate check (`dup`) still works.

### Result (checked, Warm-up, focus = jump + carry + cardio)

- Gear bodyweight + rings + dumbbell: day 1 gets Mountain Climber, day 2 gets Dumbbell Farmer's Walk.
- Gear bodyweight + rings: day 1 gets Mountain Climber. CARRY has no move (no dumbbell), so day 2 gets Jump Rope.
- Focus chest + cardio: day 1 gets Dumbbell Fly, day 2 gets Jump Rope.

### Coach notes

- The focus move goes at the end of the day. That is right for CARRY and CARDIO (finishers). For JUMP a coach puts jumps first, when the legs are fresh. The first JUMP pick is Mountain Climber, which is conditioning, so the end is fine for v1.
- One focus move per day, in turns (the rule of D169). With 2 days and 3 picks, one pick gets no move. Open choice: give the whole-body words their own turn, so a day can get 1 body-part move and 1 whole-body move.
- CARRY with no dumbbell or kettlebell gives nothing. The FOCUS screen can dim CARRY then, or the plan skips it without a word (as now).
- Jump Rope is `bodyweight` in the data, but it needs a rope. Accept it, or the Scrapper has no CARDIO move at all.
- Burpee and Jump Squat are score 3: they come from Sweat on. At Sofa every JUMP move is one step HARD (score 2); `_pick` still gives Mountain Climber as the soft pick.

### Test idea

`test/plan_test.dart`:

- Focus `{jump}`, every class and mode: each day's last move has the pattern `plyo` or `power`, fits the gear, and is not twice in the day.
- Focus `{carry}`, Scrapper with no added gear: the plan equals the plan with no focus (no move, no crash).
- Focus `{cardio}`, Cablemancer: the added move is of the Cardio Machine card; Scrapper: Jump Rope.
- Focus `{chest, cardio}`: one day ends with a chest move, the other with a cardio move.
- Store: `setPlanFocus({'jump', 'legs'})` then `planFocus` returns both.
