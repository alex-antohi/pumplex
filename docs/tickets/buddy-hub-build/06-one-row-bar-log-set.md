# 06: One-row bar with LOG SET

**What to build:** In the active workout the bar is one row: NEXT MOVE on the left and a wide LOG SET on the right (thumb side). DONE – YOUR TURN is renamed LOG SET with the same add-set path, haptics and sound. NEXT MOVE is disabled on the last card. UNDO lives only on its plate under the scene. The height the bar gives back goes to the world.

**Blocked by:** 01 (Bar takes a button set per state (prefactor)), 02 (Buddy tap gives a TIP), 05 (HISTORY line and + ONE MORE SET row)

**Status:** ready-for-agent

Spec: `../buddy-hub/SPEC.md`. Decisions: D275, D276, D280. Mockup: `docs/moodboard/buddy-hub/index.html`.

- [ ] One tap on LOG SET logs one set with the current weight and reps; haptics and sound as before (D186).
- [ ] NEXT MOVE moves to the next card; disabled on the last card.
- [ ] No UNDO in the bar; the plate under the scene still undoes.
- [ ] The world is taller than before by the bar's saved height.
- [ ] New texts in en and ro; facts only, no joke, tagline or flavour lines (owner, 29 Nov 2026).
- [ ] Tests on the spec's seams (whole app by widget key; the buddy line picker where lines change). Old tests that assert replaced behaviour are updated, not deleted.
- [ ] `flutter analyze lib test` is clean; only the touched test files run while working.
- [ ] Fits 360 x 780 dp at text scale 1.6 in Romanian (`workout_layout_test` where layout changes).
- [ ] Phone check with `tools/phone/check.ps1` on `com.alex.pumplex` only; screenshots read (nothing clipped or overlapping).
