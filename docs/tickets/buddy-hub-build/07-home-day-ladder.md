# 07: HOME day ladder

**What to build:** HOME shows a day ladder: the open day is a full quest card (name, moves, last time); today's day (the plan pointer) has a pink TODAY tag and a lime frame; every other day (other plan days, LAST TIME) is a thin grey row with its move count and last date. A tap on a row opens it in place; today folds into a thin row that keeps its TODAY tag. HOME always opens on today. START WORKOUT starts the open day and EDIT PLAN opens the PLAN sheet on it. With no plan the open card is NO PLAN (MAKE A PLAN, JUST TODAY); with no workouts there is no LAST TIME row. The world stays grey with WHAT'S TODAY? (D132).

**Blocked by:** 03 (Set ladder on the exercise card)

**Status:** ready-for-agent

Spec: `../buddy-hub/SPEC.md`. Decisions: D272, D274. Mockup: `docs/moodboard/buddy-hub/index.html`.

- [ ] HOME opens on today with the TODAY tag and lime frame; other days are thin grey rows.
- [ ] Tap a row: that day opens in place; today folds and keeps its tag.
- [ ] START WORKOUT starts the open day (existing start paths); EDIT PLAN opens the PLAN sheet on the open day.
- [ ] No plan: NO PLAN card with MAKE A PLAN and JUST TODAY; no workouts: no LAST TIME row.
- [ ] The plan pointer rules do not change (D130).
- [ ] New texts in en and ro; facts only, no joke, tagline or flavour lines (owner, 29 Nov 2026).
- [ ] Tests on the spec's seams (whole app by widget key; the buddy line picker where lines change). Old tests that assert replaced behaviour are updated, not deleted.
- [ ] `flutter analyze lib test` is clean; only the touched test files run while working.
- [ ] Fits 360 x 780 dp at text scale 1.6 in Romanian (`workout_layout_test` where layout changes).
- [ ] Phone check with `tools/phone/check.ps1` on `com.alex.pumplex` only; screenshots read (nothing clipped or overlapping).
