# 05: HISTORY line and + ONE MORE SET row

**What to build:** The open set row shows a "LAST 60 x 8 · HISTORY" line; a tap puts the history line in the bubble (first last time, then all-time best, as D239). The ladder ends with a "+ ONE MORE SET" row that adds one ghost row (no log, no XP). Both HISTORY and ONE MORE SET leave the bar.

**Blocked by:** 03 (Set ladder on the exercise card)

**Status:** ready-for-agent

Spec: `../buddy-hub/SPEC.md`. Decisions: D277. Mockup: `docs/moodboard/buddy-hub/index.html`.

- [ ] The HISTORY line shows last time's numbers for this set and fires the existing history event on tap.
- [ ] "+ ONE MORE SET" adds one ghost row past the target, logs nothing.
- [ ] The bar no longer has HISTORY or ONE MORE SET.
- [ ] New texts in en and ro; facts only, no joke, tagline or flavour lines (owner, 29 Nov 2026).
- [ ] Tests on the spec's seams (whole app by widget key; the buddy line picker where lines change). Old tests that assert replaced behaviour are updated, not deleted.
- [ ] `flutter analyze lib test` is clean; only the touched test files run while working.
- [ ] Fits 360 x 780 dp at text scale 1.6 in Romanian (`workout_layout_test` where layout changes).
- [ ] Phone check with `tools/phone/check.ps1` on `com.alex.pumplex` only; screenshots read (nothing clipped or overlapping).
