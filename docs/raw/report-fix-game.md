# Fix report: game logic

Date: 11 December 2026. Branch: `claude/fix-game-7737e9`.

## The issue

BUILD A PLAN, built again with the same answers, changed the 2nd move of each day at Sweat.
At Sweat it must keep the first 2 moves of each day.

`buildPlan` in `lib/game/plan.dart` had `keep = difficulty <= 2 ? 1 : 2`.
Sweat is difficulty index 2, so Sweat kept only 1 move.

## The decision it breaks

D168: "Built again with the same answers, it changes the moves where a common one is left (the first move of each day stays, the first 2 from Sweat on)."

"From Sweat on" includes Sweat. Other places use the same meaning:

- D183: "from Sweat on: Pull-Up" (one step HARD at Sweat itself).
- `docs/moodboard/build-me-one/debate/round5-rules-check.md` G28: "the kept first move (2 from Sweat)".
- `docs/moodboard/build-me-one/DESIGN.md`: "keep the first move of each day (the first 2 from Sweat on)".
- `plan.dart` itself: "From Sweat on (mode 2)" for `difficulty >= 2` in `_pickSwap`.
- The P10 test skips 2 moves for `d >= 2`.

## How I proved it

New test in `test/plan_test.dart`: "D168: a rebuild at Sweat keeps the first 2 moves of each day".
It builds a plan at Sweat for each class, builds it again with the first plan as `previous`, and checks the first 2 moves of each day.

Before the fix it failed:

```
Expected: ['Dumbbell_Bench_Press', 'Bent_Over_Two-Dumbbell_Row']
  Actual: ['Dumbbell_Bench_Press', 'One-Arm_Dumbbell_Row']
bruiser day 0
```

## The fix

`lib/game/plan.dart`: `keep = difficulty < 2 ? 1 : 2`, and the doc comment now says "1 at Sofa and Warm-up, 2 from Sweat (index 2) on (D168)".
The old rebuild test had the same mistake (`k = d <= 2 ? 1 : 2`). I changed it to `d < 2`.

## Test results

- `flutter analyze`: no issues found.
- `flutter test`: all tests passed (478 passed, 14 skipped).

## Other issues I saw but did not fix

1. `docs/rules.md` §1 still says D160 (session bonus, cap per session) and D151 (CANCEL removes XP) are "Not built yet". The code has both (`_setsXp`, `xpEvents` in `lib/store.dart` count by session). Only the doc is old.
2. D97 says the recap shows "once per training day". Since D150 a day can have several sessions, and the code shows the recap once per session (`recapSession`, `setRecapSeen(s.id)`). The decision text was not updated. Ask the owner which one is right.
3. Set numbers on one move count in the order of the session's exercise entries, not the order the sets were logged (`_setsXp` in `lib/store.dart`). Example: variant A gets 2 sets, variant B 1 set, then A gets 1 more. A's 3rd set becomes set 3 and B's set becomes set 4. So a critical roll or the 10-set cap can move from one past set to another. The total stays the same rule, but the burst of a past set can differ from what is counted now. Small; not in a decision.
4. Possible improvement, not built: the level-up card checks only the new level (`isTitleLevel(after)` in `_addSet`, `lib/main.dart`). One set can jump 2 levels at the start: at 74 XP (level 2), a first set of a session at Nightmare with a critical gives +110 XP, so the lifter lands on level 4. The card then shows a joke line, and the new title of level 3 is never named (D96). Fix idea: name the highest title level in (before, after]. Very rare, and the fix is in `lib/main.dart`, outside this area.
5. `celebratePr` in `lib/pumplex.dart` has "PR" in its name, but D2 says no PRs. It is only a code name (it shows bursts such as GO), so no user sees it.
