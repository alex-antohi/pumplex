# 04: Set row touches

**What to build:** On the ladder, a tap on a ghost row copies its weight and reps to the dials and the slider (nothing is logged). A hold on a done row asks to remove it and removes it on yes, with its XP (D151). A tap on a done row still opens the existing set edit.

**Blocked by:** 03 (Set ladder on the exercise card)

**Status:** done, waits for the owner's merge

Spec: `../buddy-hub/SPEC.md`. Decisions: D278. Mockup: `docs/moodboard/buddy-hub/index.html`.

- [x] Tap ghost row: dials and slider take its values; no set is logged.
- [x] Hold done row: a confirm shows (reuse the app's confirm and `PxIcon('trash')`); yes removes the set and its XP, no keeps it.
- [x] Tap done row: the existing edit opens (D235).
- [x] New texts in en and ro; facts only, no joke, tagline or flavour lines (owner, 29 Nov 2026).
- [x] Tests on the spec's seams (whole app by widget key; the buddy line picker where lines change). Old tests that assert replaced behaviour are updated, not deleted.
- [x] `flutter analyze lib test` is clean; only the touched test files run while working.
- [x] Fits 360 x 780 dp at text scale 1.6 in Romanian (`workout_layout_test` where layout changes).
- [x] Phone check with `tools/phone/check.ps1` on `com.alex.pumplex` only; screenshots read (nothing clipped or overlapping).

## Built (13 Dec 2026): choices

- **Ghost tap:** the coming set takes the row's weight and reps as typed values (`store.setNextSetLog`). Nothing is logged. A done row left open closes, and the done set does not change. A tap on the coming set's own ghost row (it shows while a done row is open) only closes that row.
- **Hold:** on a done row, and on the number of an open done row. The dialog is `confirmRemove`: "REMOVE SET {n}?", "ITS XP GOES TOO.", KEEP, and REMOVE with `PxIcon('trash')` (new `yesIcon` of `confirmRemove`). Ghost rows take no hold. Cardio done rows take the hold too.
- **Remove:** `store.removeSet(id, at)` takes that set, its place in the set order and its XP (D151). The rows under it move up one number. The buddy says "Set {n} taken back." with the removed number. The −1 SET sign, the sound and the haptic are the ones of UNDO. After the newest set, the coming set keeps its values (D193), as with UNDO.
- A ghost tap and a hold do nothing on the CHALK preview card.
- New text keys: `set.removeTitle`, `set.removeDetail` (en, ro).
- Phone check: OPPO CPH2781, signed arm64 release, `adb install -r`, `com.alex.pumplex` only, adb taps and screenshots (not `check.ps1`: its debug APK cannot replace the release build). Seen: ghost tap (30 kg × 14 on the dials, XP the same), one test set logged and removed by a hold (210 → 220 → 210 XP), KEEP, a tap on a done row. Nothing clipped. The workout is as before.
