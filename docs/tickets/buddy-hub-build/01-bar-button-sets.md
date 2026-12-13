# 01: Bar takes a button set per state (prefactor)

**What to build:** The dialogue bar draws any set of buttons, chosen by the screen state (HOME, NEW WORKOUT choice, active workout, results), with a big button or none, and reports its own height to the workout layout maths. Nothing the lifter sees changes yet: today's buttons come out of the new per-state set.

**Blocked by:** None (can start immediately)

**Status:** ready-for-agent

Spec: `../buddy-hub/SPEC.md`. Decisions: D271, D273, D276. Mockup: `docs/moodboard/buddy-hub/index.html`.

- [ ] The bar takes its buttons (labels, actions, enabled, big or small) from a per-state set, not hard-coded rows.
- [ ] Its height follows the set (one row or two) and the workout layout uses that height.
- [ ] Today's HOME and workout bars look and behave exactly as before (existing `dialogue_bar_test` passes).
- [ ] New texts in en and ro; facts only, no joke, tagline or flavour lines (owner, 29 Nov 2026).
- [ ] Tests on the spec's seams (whole app by widget key; the buddy line picker where lines change). Old tests that assert replaced behaviour are updated, not deleted.
- [ ] `flutter analyze lib test` is clean; only the touched test files run while working.
- [ ] Fits 360 x 780 dp at text scale 1.6 in Romanian (`workout_layout_test` where layout changes).
- [ ] Phone check with `tools/phone/check.ps1` on `com.alex.pumplex` only; screenshots read (nothing clipped or overlapping).
