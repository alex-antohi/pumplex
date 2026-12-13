# 09: Results after FINISH

**What to build:** After FINISH with sets: the KEEP CHANGES / SAVE AS A PLAN DAY? sheet first (when today differs from the plan), then a short results state: the Buddy gives sets done and the comparison with last time, one line per new best weight ("New best on bench: 62.5 kg."), and the next plan day (`buddy.result.*`). The bar has BACK HOME (big) and SEE SESSION (opens this session in the profile's past sessions). Then HOME. FINISH with 0 sets goes straight to HOME. No missed, overdue or streak words.

**Blocked by:** 08 (Live hub bar and buddy facts)

**Status:** done

Spec: `../buddy-hub/SPEC.md`. Decisions: D281, D282, D283. Mockup: `docs/moodboard/buddy-hub/index.html`.

- [x] Order: KEEP CHANGES sheet (when needed) → results → HOME.
- [x] New best weight only when the session's top weight beats the earlier all-time best; none for bodyweight moves (line picker tests).
- [x] BACK HOME goes to HOME; SEE SESSION opens this session in the profile.
- [x] FINISH with 0 sets: straight to HOME, nothing saved (D193).
- [x] Numbers follow the XP rules (D160).
- [x] New texts in en and ro; facts only, no joke, tagline or flavour lines (owner, 29 Nov 2026).
- [x] Tests on the spec's seams (whole app by widget key; the buddy line picker where lines change). Old tests that assert replaced behaviour are updated, not deleted.
- [x] `flutter analyze lib test` is clean; only the touched test files run while working.
- [x] Fits 360 x 780 dp at text scale 1.6 in Romanian (`workout_layout_test` where layout changes).
- [x] Phone check with `tools/phone/check.ps1` on `com.alex.pumplex` only; screenshots read (nothing clipped or overlapping).

## Choices (13 Dec 2026)

- `lib/views/quest_done.dart` is **kept**: it holds the KEEP / SAVE sheet and the shake. The WORKOUT COMPLETE! **card** (the intro card at FINISH) is **replaced** by the results state. Its title now sits in the sign strip.
- The session is saved when the sheet closes. Then the results show, with the heavy haptic and the shake of D127.
- The results state is a flag (`resultId`) on the workout scene. BACK HOME, the phone back button, the level bar and another scene end it.
- The card under the world is the HOME quest card: the day, sets, moves, XP (`sessionXp`, D160) and the move list. No buttons.
- "Last time": the workout before of the same plan day, or the one LAST TIME repeated (also after SAVE AS A PLAN DAY). A one-off workout has no comparison.
- The day name: the plan day, else the kind (as the FINISH sign says it).
- New best: the top weight is above the top weight of every workout before. A move never done with a weight has no line. A catalog "body only" move has no line, also with added weight.
- With more than one new best, the bubble takes the world's width. It shrinks when it is still too tall.
- New keys: `buddy.result.*`, `dialogue.backHome`, `dialogue.seeSession` (en and ro).
- The 360 x 780 / 1.6 / Romanian checks are in `test/quest_done_test.dart`, not in `workout_layout_test`.
- Phone check: by hand with adb on the OPPO (not `check.ps1`, as the brief says), release build of `com.alex.pumplex`.
