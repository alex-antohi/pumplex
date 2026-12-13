# 04: The card is the plan day

**What to build:** A change on a plan day's card changes the plan day at once, also during a workout. EDIT is the only menu for one exercise: variant, SWAP, MOVE EARLIER / LATER, REMOVE (with the set count). CHALK only adds; the card has no trash; the plan has no arrows. A plan-day workout lists the plan day's exercises plus every exercise with sets today; an exercise removed or swapped out keeps its card, marked NOT IN THE PLAN, with its sets until FINISH. DISCARD keeps plan edits. The KEEP CHANGES / SAVE AS A PLAN DAY? sheet goes.

**Blocked by:** 03

**Status:** done

Spec: `../simplify/SPEC.md` (build order table, D435). Prototype: `docs/moodboard/simplify/new-screen-map.html`.

Decisions: D384 (EDIT part), D386, D387, D423, D433.

- [x] SWAP or REMOVE during a workout changes the plan day; the logged sets stay on a NOT IN THE PLAN card.
- [x] An edit writes only the plan day (one write).
- [x] No KEEP CHANGES sheet after FINISH.
- [x] REMOVE lives only in EDIT.
- [x] New or changed texts in en and ro; facts only, no joke, tagline or flavour lines (owner, 29 Nov 2026). Final words of D413–D415 for the screens this ticket touches.
- [x] Reuse the existing controls (`showChalkSheet`, `showExerciseEdit`, `PxIcon('trash')`, `PxIcon('edit')`, `GearRack`); no look-alikes (`CLAUDE.md`).
- [x] Tests through the widgets by key, with the store in memory. Old tests that assert replaced behaviour are updated, not deleted. Only touched test files run while working.
- [x] `flutter analyze lib test` is clean.
- [x] Fits 360 x 780 dp at text scale 1.6 in Romanian where layout changes (`workout_layout_test`).
- [ ] Emulator check: not done. The owner stopped emulator checks (README, "Device checks"); the phone-test session checks the build on the OPPO.

## Built (13 Dec 2026)

- `store.dart`: a plan-day card lists the plan day's exercises, then every exercise with sets that the day no longer
  has (`todayIds`, `isOffPlan`). An edit writes only the plan day, one write (`_saveToday`). One-off and LAST TIME
  cards work as before (REMOVE and SWAP there take the sets, with the question).
- A card off the plan shows NOT IN THE PLAN and has no pencil. CHALK offers it again (`isAdded`), which puts it back.
  It goes when its last set is taken back.
- REMOVE on a plan day asks REMOVE FROM THE PLAN? and counts the sets that stay. SWAP there asks nothing.
- EDIT: MOVE EARLIER / LATER count in the plan's exercises only. CHALK has no REMOVE; a full day (12) shows
  THE DAY IS FULL. The PLAN sheet lost its exercise arrows and trash (REMOVE is only in EDIT); the sheet goes in T5.
- H7 is gone (`showQuestDoneSheet`, `keepTodayInQuest`, `todayDiffersFromQuest`). `quest_done.dart` keeps
  `askFinish` and `QuestShake`. `saveTodayAsDay` stays for T5 (SAVE AS PLAN DAY); until T5 a one-off cannot be
  saved as a plan day.
- MELT also takes the exercise out of every plan day.
- Fixed on the way: a made-up variant in a plan day was dropped as unused.
- Words: "NO SUCH EXERCISE. FORGE IT?", "TAP YOUR GEAR".
- Tests: `test/card_plan_day_test.dart`, plus the old KEEP, CHALK REMOVE and plan tests updated.

### Fable advisor, main points

1. A made-up variant picked on a plan card was pruned, and the day got a stand-in. Fixed.
2. MELT needs its own path: the open sets go, and every plan day loses the exercise. Done.
3. A variant chip must not take a slot out of the plan day when the target is already in it. Done.
4. LOG SET must not write the plan, so a swapped-out exercise does not come back. Done.
5. An edit must not rebuild the draft (the CRITICAL roll stays). Write the resolved list. Done.
6. A removed plan day in an open workout: the card keeps its own list. Done in `setPlan`.
7. MOVE LATER must ignore the off-plan cards; a full day needs a visible state. Done.
8. Not done: a cache for the card list (no visible cost).

### Choices to check

- SWAP with sets asks no question, because nothing is lost. A skipped flow test expects the REMOVE question there.
- After a restart the card picked before shows. A skipped flow test (MOVE LATER) expects the first card.
- A forged exercise off the plan has no door to its FORGE page until FINISH.

### Checks

- Touched test files: all pass. `flutter analyze lib test`: clean.
- Ticket 04 flow tests (unskipped in a temporary copy): all pass except the two above. `test/flows/` is unchanged.
- No emulator or phone check.
