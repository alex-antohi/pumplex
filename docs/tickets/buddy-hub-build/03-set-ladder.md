# 03: Set ladder on the exercise card

**What to build:** The exercise card shows its sets as one ladder: done rows thin and lime above, ghost rows thin and dashed grey below, and the current set open in place with the existing weight dials (76 dp, D241), the total and the reps slider inside it. The separate log strip and the dots row go; the title row shows the name, "n / m" and the EDIT pencil. Bodyweight moves show only the slider. A tap on the weight total still opens the keypad.

**Blocked by:** None (can start immediately)

**Status:** ready-for-agent

Spec: `../buddy-hub/SPEC.md`. Decisions: D277. Mockup: `docs/moodboard/buddy-hub/index.html`.

- [ ] Done, open and ghost rows render as in the mockup (`docs/moodboard/buddy-hub/index.html`, phone 3).
- [ ] The open row holds the existing dials and slider (not rebuilt); bodyweight moves show only the slider.
- [ ] "n / m" in the title row; no dots row; sideways swipe still moves cards (D66).
- [ ] The keypad still opens from the weight total (D101).
- [ ] New texts in en and ro; facts only, no joke, tagline or flavour lines (owner, 29 Nov 2026).
- [ ] Tests on the spec's seams (whole app by widget key; the buddy line picker where lines change). Old tests that assert replaced behaviour are updated, not deleted.
- [ ] `flutter analyze lib test` is clean; only the touched test files run while working.
- [ ] Fits 360 x 780 dp at text scale 1.6 in Romanian (`workout_layout_test` where layout changes).
- [ ] Phone check with `tools/phone/check.ps1` on `com.alex.pumplex` only; screenshots read (nothing clipped or overlapping).
