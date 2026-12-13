# 04: Set row touches

**What to build:** On the ladder, a tap on a ghost row copies its weight and reps to the dials and the slider (nothing is logged). A hold on a done row asks to remove it and removes it on yes, with its XP (D151). A tap on a done row still opens the existing set edit.

**Blocked by:** 03 (Set ladder on the exercise card)

**Status:** ready-for-agent

Spec: `../buddy-hub/SPEC.md`. Decisions: D278. Mockup: `docs/moodboard/buddy-hub/index.html`.

- [ ] Tap ghost row: dials and slider take its values; no set is logged.
- [ ] Hold done row: a confirm shows (reuse the app's confirm and `PxIcon('trash')`); yes removes the set and its XP, no keeps it.
- [ ] Tap done row: the existing edit opens (D235).
- [ ] New texts in en and ro; facts only, no joke, tagline or flavour lines (owner, 29 Nov 2026).
- [ ] Tests on the spec's seams (whole app by widget key; the buddy line picker where lines change). Old tests that assert replaced behaviour are updated, not deleted.
- [ ] `flutter analyze lib test` is clean; only the touched test files run while working.
- [ ] Fits 360 x 780 dp at text scale 1.6 in Romanian (`workout_layout_test` where layout changes).
- [ ] Phone check with `tools/phone/check.ps1` on `com.alex.pumplex` only; screenshots read (nothing clipped or overlapping).
