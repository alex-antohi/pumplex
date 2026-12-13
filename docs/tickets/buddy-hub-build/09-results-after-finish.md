# 09: Results after FINISH

**What to build:** After FINISH with sets: the KEEP CHANGES / SAVE AS A PLAN DAY? sheet first (when today differs from the plan), then a short results state: the Buddy gives sets done and the comparison with last time, one line per new best weight ("New best on bench: 62.5 kg."), and the next plan day (`buddy.result.*`). The bar has BACK HOME (big) and SEE SESSION (opens this session in the profile's past sessions). Then HOME. FINISH with 0 sets goes straight to HOME. No missed, overdue or streak words.

**Blocked by:** 08 (Live hub bar and buddy facts)

**Status:** ready-for-agent

Spec: `../buddy-hub/SPEC.md`. Decisions: D281, D282, D283. Mockup: `docs/moodboard/buddy-hub/index.html`.

- [ ] Order: KEEP CHANGES sheet (when needed) → results → HOME.
- [ ] New best weight only when the session's top weight beats the earlier all-time best; none for bodyweight moves (line picker tests).
- [ ] BACK HOME goes to HOME; SEE SESSION opens this session in the profile.
- [ ] FINISH with 0 sets: straight to HOME, nothing saved (D193).
- [ ] Numbers follow the XP rules (D160).
- [ ] New texts in en and ro; facts only, no joke, tagline or flavour lines (owner, 29 Nov 2026).
- [ ] Tests on the spec's seams (whole app by widget key; the buddy line picker where lines change). Old tests that assert replaced behaviour are updated, not deleted.
- [ ] `flutter analyze lib test` is clean; only the touched test files run while working.
- [ ] Fits 360 x 780 dp at text scale 1.6 in Romanian (`workout_layout_test` where layout changes).
- [ ] Phone check with `tools/phone/check.ps1` on `com.alex.pumplex` only; screenshots read (nothing clipped or overlapping).
