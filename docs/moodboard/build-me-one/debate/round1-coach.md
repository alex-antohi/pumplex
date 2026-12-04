# Round 1: the strength coach

## Position

Ask 3 things. Two are known and only need a confirm. Only FOCUS is new.

| # | Question | Options | Start value |
|---|----------|---------|-------------|
| 1 | GEAR | The 11 rack slots (the same rack as CHALK, D89) | `MyGear.lit` |
| 2 | FOCUS | Chest, Back, Shoulders, Arms, Legs, Core. Pick 0, 1 or 2. | none = balanced |
| 3 | DIFFICULTY | Sofa .. Nightmare | the setup mode |

Drop these questions:
- Days per week. The cycle has no weekdays.
- Goal. A goal changes sets and reps. D52 has none.
- Experience and session time. The difficulty mode covers both.
- Injuries. EDIT and the trash icon do this.

## "As often as you can"

Each day must be good alone, and no body part can wait long.
- Keep the 3 splits of today (Full A/B, Upper/Lower, Push/Pull/Legs).
- A focus part must come at least 2 times in a cycle.

## Builder rules

Body part of a move = body part of `primaryMuscles[0]` (`bodyPartOf`, the D52 rule).

A part "belongs" to a day kind when the kind's pattern list has a pattern of that part:
- chest: hpush, fly. back: hpull, vpull, shrug. shoulders: vpush, raise, rear.
- arms: triceps, biceps, forearms. legs: squat, hinge, single, calves, hamcurl.
- core: antiext, flex, rotation. Core belongs to every day.

```
build(classId, difficulty, lit, focus[0..2], avoid = {}):
  fits  = v -> lit.contains(chalkToolOf(v))
  S     = daySize(difficulty)
  F     = [1,1,2,2,2,3][difficulty]                // focus slots per day
  kinds = starter kinds (as today)

  // 1. Extra day: a focus part that belongs to only 1 day gets a B day.
  for part in focus:
    if count(kinds where part belongs) == 1:
      k = that kind; add a second k day, not next to the first
      // PPL + legs -> legs, push, legs, pull
      mark both k days as focusDay

  // 2. Fill each day.
  used = avoid
  for day in kinds:
    size = (focus.isEmpty || S == 8) ? S : S + 1
    list = dayPatterns[day.kind]
    if day is a B day: rotate list by 1
    if day is focusDay:
      moves = buildFromPatterns(list, size, avoid: used)
    else:
      parts = focus parts that belong to this day and have no extra day
      n     = parts.isEmpty ? 0 : F
      base  = buildFromPatterns(list, size - n, avoid: used)
      extra = n moves: parts in turn (the turn continues on the next day);
              each = lowest-rank move of that part, pattern in list,
              fits, not in base, not in used
      moves = base + extra
    if moves.length < size: fill from list (as today)
    used += moves on B days and focus slots only

  // 3. HARD rule (change to dayVariant):
  //    when all fitting variants of a move are HARD for the mode,
  //    skip the move.
```

Gear: lit tools only. A pattern with no lit move falls to the next pattern, as today.

## Worked examples

Picks by catalog rank; `dayVariant` chooses the variant.

**Scrapper, Sofa, Arms + Core. Lit: bodyweight, rings.**
- Kinds: Full A, Full B. S = 3, F = 1, size = 4. No extra day.
- Full A: Squat, Push-Up, Inverted Row + arms slot: Bench Dip.
- Full B: hinge (One-Leg RDL, or Glute Bridge if RDL is HARD), Pike Push-Up, vpull + core slot: Plank.
- A bodyweight vpull is a pull-up. If HARD on Sofa, rule 3 skips it (next: Lunge).
- Today: 3 moves, no arms, no core.

**Plate Paladin, Brutal, Legs. Lit: barbell, EZ bar, dumbbell, kettlebell, bodyweight.**
- Kinds: Push, Pull, Legs. Legs belongs to 1 day, so the cycle is Legs A, Push, Legs B, Pull.
- S = 6. Legs days have 7 moves. Push and Pull have 6.
- Legs A: squat, hinge, single, calves, hamcurl (or flex when no lit curl), flex, second squat.
- Legs B: the list starts at hinge, and Legs A moves are in `avoid`.
- Legs come 2 times in 4 days.

## MAKE ME ANOTHER (EDIT PLAN)

- Open the same 3 rows with the last answers (saved).
- The user can change all 3. D162 stays: this difficulty is only for the build.
- Variety: call `build` with `avoid` = the moves of the current plan, but keep move 1 of each day. Move 1 is the main lift.
- When `avoid` leaves a pattern empty, use the old move.
- The new plan replaces an edited plan. Ask first (the D136 confirm).

## My 3 strongest claims

1. One new question (FOCUS) gives most of the value.
2. With no days per week, the right promise is "a focus part comes 2 times a cycle". Slots or a B day do that.
3. `avoid` plus "keep move 1" makes MAKE ME ANOTHER different and still a good plan. No random numbers.

## 3 open questions for the owner

1. A focus adds 1 move to a day (Sofa 3 becomes 4). Is that OK, or must Sofa stay at 3?
2. Bodyweight has no "pull-up bar" slot. May the GEAR question add one? Without it, a Scrapper with no bar gets pull-ups.
3. In MAKE ME ANOTHER, does a new difficulty also change the profile mode, or only this plan?
