# 03: Home B, FINISH, auto-save and result lines

**What to build:** FINISH on the exit sign shows only while a workout is open and asks SAVE, DISCARD or KEEP GOING; CANCEL goes. SAVE goes straight to the next plan day with the result lines (sets, exercises, XP, a new best) in the bubble; the results state and its BACK HOME / SEE SESSION buttons go. The lines stay until the next Buddy tap or set. A workout with no new set for 4 hours is saved at app open or on resume, ending at its last-set time, and the Buddy gives its result line once. HISTORY is one more fact in the Buddy tap cycle. On one tap the bursts play LET'S GO!!!, FIRST SET!, then LEVEL.

**Blocked by:** 02

**Status:** done (13 Dec 2026)

Spec: `../simplify/SPEC.md` (build order table, D435). Prototype: `docs/moodboard/simplify/new-screen-map.html`.

Decisions: D376–D378, D427, D430, D431.

- [x] End a workout in 2 taps (FINISH, SAVE).
- [x] DISCARD removes the sets and their XP.
- [x] Auto-save: a workout with a last set 4 h ago is saved at open and on resume; its end time is the last-set time.
- [x] The open workout saves its last-set time, its card list and its set order.
- [x] No results state; result lines stay until the next Buddy tap or set.
- [x] New or changed texts in en and ro; facts only, no joke, tagline or flavour lines (owner, 29 Nov 2026). Final words of D413–D415 for the screens this ticket touches.
- [x] Reuse the existing controls (`showChalkSheet`, `showExerciseEdit`, `PxIcon('trash')`, `PxIcon('edit')`, `GearRack`); no look-alikes (`CLAUDE.md`).
- [x] Tests through the widgets by key, with the store in memory. Old tests that assert replaced behaviour are updated, not deleted. Only touched test files run while working.
- [x] `flutter analyze lib test` is clean.
- [x] Fits 360 x 780 dp at text scale 1.6 in Romanian where layout changes (`workout_layout_test`).
- [x] Emulator check (see README): release x64 build on `emulator-5554` at 360 x 780 dp; screenshots read (nothing clipped or overlapping).

## Built

- FINISH sign (right, day line + FINISH) is the one exit. The EXIT sign and CANCEL are gone. The sign shows only
  in an open workout. It asks SAVE, DISCARD or KEEP GOING (`askFinish` in `quest_done.dart`, on the new
  `askDialog` in `pumplex.dart`, which `confirmRemove` also uses). A tap outside is KEEP GOING.
- SAVE: the home opens on the next plan day; the bubble holds the result lines (sets against last time,
  exercises and XP, new best, next day) until a Buddy tap or a set. The results state, its card, BACK HOME and
  SEE SESSION are gone.
- Auto-save: `LogStore.autoSave()` at open and on resume, 4 h after the last set, ending at that time. A set
  taken back does not move that time (`removeSet` no longer sets `lastMarkAt`).
- A Buddy tap in a workout steps through the card's TIP cues, then HISTORY, round and round.
- A first LOG SET ends the LET'S GO!!! burst, so FIRST SET! shows (D431).
- Tests: `test/home_finish_test.dart`, plus the old CANCEL and results tests updated.

### Choices to check

- "FINISH on the exit sign" (D376): the right sign stays, because it also names the open day. The prototype draws
  one sign at the left.
- The KEEP CHANGES / SAVE AS A PLAN DAY? sheet (H7) still opens after SAVE when the workout differs from its plan
  day, or is a one-off. It goes in T4; until then that case is 3 taps.

### Checks

- Touched test files: 610 tests pass. `flutter analyze lib test`: clean.
- Emulator, 360 x 780 dp: `docs/moodboard/simplify-build/03/` (dialog, result lines, auto-save on resume with the
  clock 5 h on, dialog and DISCARD at text size 1.6). Romanian was checked in widget tests only.
- Not from this ticket: at text size 1.6 a long TIP is cut to 3 lines in a workout.
