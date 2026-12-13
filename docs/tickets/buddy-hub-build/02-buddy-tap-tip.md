# 02: Buddy tap gives a TIP

**What to build:** In the active workout, a tap on the Buddy puts the next TIP cue for the card's movement pattern in the bubble; each new tap gives the next cue. A tap during his lift animation ends it at once and shows the TIP. The lifter tap no longer opens the profile; the level bar still does. TIP leaves the bar. World taps never log a set.

**Blocked by:** None (can start immediately)

**Status:** ready-for-agent

Spec: `../buddy-hub/SPEC.md`. Decisions: D279. Mockup: `docs/moodboard/buddy-hub/index.html`.

- [ ] Tap the Buddy: the bubble shows the first TIP cue; tap again: the next cue.
- [ ] Tap during his turn: the animation stops at once and the TIP shows (D232).
- [ ] Tapping the lifter does not open the profile; tapping the level bar does.
- [ ] The bar has no TIP button; no world tap logs a set (D229).
- [ ] New texts in en and ro; facts only, no joke, tagline or flavour lines (owner, 29 Nov 2026).
- [ ] Tests on the spec's seams (whole app by widget key; the buddy line picker where lines change). Old tests that assert replaced behaviour are updated, not deleted.
- [ ] `flutter analyze lib test` is clean; only the touched test files run while working.
- [ ] Fits 360 x 780 dp at text scale 1.6 in Romanian (`workout_layout_test` where layout changes).
- [ ] Phone check with `tools/phone/check.ps1` on `com.alex.pumplex` only; screenshots read (nothing clipped or overlapping).
