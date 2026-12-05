# Round 2: the strength coach

I ran these rules in a node copy of `plan.dart` over `exercises.json` (4 classes x 6 modes). Not the Dart code.

## What I got wrong in round 1

- My examples. Scrapper/Sofa today is: Squat, Knee Push-Up, Inverted Row / One-Leg Romanian Deadlift, Pike Push-Up (score 3), Band-Assisted Pull-Up. Four of 6 are HARD.
- "Skip a move when all variants are HARD" fails. On Sofa, HARD is score above 1, and bodyweight has no such pull.

## The 5 conflicts

1. **Builder first: rules is right.** Rules A to C work with no focus. Every class and mode gets legs, push, pull and core in the cycle. No day is short.
2. **Focus: I concede.** +1 move per day, after the base. The base loses no move. No B days.
3. **Difficulty: I concede to UX.** One value. A Pain plan with a Sofa profile shows HARD on most rows. The slider saves to the profile on BUILD.
4. **The fixed line: rules is right** (D134). The cycle needs no line.
5. **MAKE ME ANOTHER: rules is half right.** Numbers below.

## Final builder rules

```
pick(pattern, d, fits, used, part?):          // replaces the inner loop
  for g in pool (by rank), g.pattern == pattern, g not in used:
    v = dayVariant(g, d, fits); skip if null or part mismatch
    if !isHardFor(v, d): return v             // A
    remember first v with score <= d + 2      // one step HARD
  return remembered or null                   // B

// C. new list heads: a 3-move day is legs + 2 of (push, pull, core)
fullB: hinge, vpull, flex, vpush, single, ... (was hinge, vpush, vpull)
lower: squat, hinge, single, antiext, calves, ...

build(classId, d, lit, focus[0..2], prev = null):
  fits  = v -> lit.contains(chalkToolOf(v))
  kinds = starterCycle kinds (no change); S = daySize(d)
  avoid = prev == null ? {} :
          moves of prev, minus the first K of each day (K = 1 if d <= 2, else 2)
  used = {}
  // 1. all base days first
  for day in kinds: day.moves = fill(dayPatterns[kind], S)
  // 2. then the focus: +1 move per day
  i = 0
  for day in kinds, if focus not empty:
    part = focus[i++ % focus.length]
    m = pick(next pattern of part, part: part)   // patterns in turn
    if m != null: day.moves.add(m)

fill / pick with avoid (D):
  m = pick without the avoid moves
  if m == null or rank(m) > 60: m = best of (m, pick with them)
```

Part patterns: as in round 1.

## Worked examples (from the run)

**Scrapper, Sofa, Arms + Core. Lit: bodyweight, rings.**
- Full A: Squat, Knee Push-Up, Inverted Row + Bench Dip (arms).
- Full B: Glute Bridge, Band-Assisted Pull-Up, Crunch + Dead Bug (core).
- 4 of 8 are one step HARD (score 2). No score 3.
- "Band-Assisted" is a bodyweight variant in the data, but it needs a bar and a band.

**Plate Paladin, Brutal, Legs.**
- Push: the 6 moves of today (Barbell Bench Press first) + Dumbbell Goblet Squat.
- Pull: the 6 moves of today (Barbell Bent-Over Row first) + Barbell Hip Thrust.
- Legs: Barbell Squat, Barbell Romanian Deadlift, Barbell Lunge, Barbell Calf Raise, Nordic Curl, Crunch + Dumbbell Step-Up.
- Legs come on every day.

## MAKE ME ANOTHER, same answers (measured)

| Case | Moves changed | Notes |
|---|---|---|
| Paladin, Brutal | 8 of 18 | Skullcrusher, Preacher Curl, Step-Up. Bench, Squat, Row stay. |
| Bruiser, Sweat | 5 of 8 | One-Arm Row, Arnold Press, Deadlift. |
| Scrapper, Sofa | 1 of 6 | Crunch becomes Sit-Up. |

- Without rule D, Sofa lost push and pull, and Brutal got Pistol Squat and Pogo Hops.
- With little gear and a low mode, the plan is almost the same. Only a changed answer helps there.
- The third build gives the first plan again. Nothing is stored.

## Open for the owner

1. Sofa + focus = 4 moves. OK?
2. A pull-up bar slot in the gear rack?
3. The panel slider changes the profile mode. OK?
