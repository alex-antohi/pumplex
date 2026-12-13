# 08: Live hub bar and buddy facts

**What to build:** On HOME the bar is live: START WORKOUT (big); NEW WORKOUT, EDIT PLAN, HISTORY. NEW WORKOUT turns the bar into PLAN DAY (the PLAN sheet, new plan day), JUST TODAY (CHALK, one-off workout) and BACK. The bubble gives fact lines about the open day (`buddy.hub.*`): "Today: LEGS. 5 moves. Last LEGS: 8 days ago.", "Today is LEGS. PUSH instead: tap START WORKOUT.", "No plan yet. Make one, or pick moves for today." A tap on the Buddy on HOME gives the next fact about the open day. HISTORY puts a history line in the bubble.

**Blocked by:** 01 (Bar takes a button set per state (prefactor)), 02 (Buddy tap gives a TIP), 07 (HOME day ladder)

**Status:** ready-for-agent

Spec: `../buddy-hub/SPEC.md`. Decisions: D271, D273, D279. Mockup: `docs/moodboard/buddy-hub/index.html`.

- [ ] HOME bar shows START WORKOUT, NEW WORKOUT, EDIT PLAN, HISTORY; LAST TIME is not a button.
- [ ] NEW WORKOUT → PLAN DAY opens the PLAN sheet, JUST TODAY opens CHALK, BACK restores the bar.
- [ ] The bubble shows the right fact line for today, another day and no plan (line picker tests).
- [ ] A Buddy tap on HOME gives the next fact line; facts only.
- [ ] New texts in en and ro; facts only, no joke, tagline or flavour lines (owner, 29 Nov 2026).
- [ ] Tests on the spec's seams (whole app by widget key; the buddy line picker where lines change). Old tests that assert replaced behaviour are updated, not deleted.
- [ ] `flutter analyze lib test` is clean; only the touched test files run while working.
- [ ] Fits 360 x 780 dp at text scale 1.6 in Romanian (`workout_layout_test` where layout changes).
- [ ] Phone check with `tools/phone/check.ps1` on `com.alex.pumplex` only; screenshots read (nothing clipped or overlapping).
