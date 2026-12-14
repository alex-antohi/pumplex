# Home list: phone check

## Round 1 (H1 + H4)

- Build: `home-list` at `e9cd9ee`, arm64 release, `com.alex.pumplex`.
- Phone: OPPO CPH2781, 1080 x 2372 px (360 x 791 dp), 14 Dec 2026.
- Checked at: English font 1.0, Romanian font 1.6. The phone is back at English, font 1.0.
- Screenshots: `docs/moodboard/home-list/phone/`.

### Bugs (most severe first)

| # | Step | Expected (D) | Seen | Screenshot |
|---|---|---|---|---|
| 1 | Log a set on a lift with one past workout. Tap the Buddy until HISTORY. | One line for each workout, shrunk to fit, no wrap (D452, H4 "Built"). | The line wraps to 2 lines (EN) or 3 lines (RO 1.6). "× 8" or "kg" goes to the next line. Cause: `lib/views/coach_bubble.dart`, `list = oneEach && text.contains('\n')` is false for one workout. | `r1-history-one-workout-wraps.png`, `r1-history-wraps-ro-16.png` |
| 2 | Same, with two past workouts. | HISTORY is easy to read (D452). | The longest line shrinks the whole text to about half size. The owner decides if this is OK. | `r1-history-two-workouts-tiny.png` |
| 3 | Open a set on a lift that has a last time. | One LAST line on the open row (D461). | Two: "LAST 60" under the weight, and "LAST 60 × 8" under the dials. | `r1-two-last-lines.png` |
| 4 | With a Buddy line on screen, change EN to RO in the profile. Go back. | The line is in Romanian. | It stays in English ("One more set added.") until the next line. The bubble keeps the translated text (`_tell`, `workout.dart`). Probably older than H1. | `r1-ro-16-old-language-and-breve.png` |
| 5 | RO 1.6, look at the UNDO plate. | The text is inside the plate. | The mark of "Ă" in "ANULEAZĂ" crosses the top border. H2 removes this plate. | `r1-ro-16-old-language-and-breve.png` |
| 6 | Log all planned sets of the day. | FINISH shows whole (D454). | The list stops with the FINISH drop shadow cut at the bottom edge. Cosmetic. | `r1-all-logged-finish-shadow.png` |

### Note, not a bug

- The list moves by the least distance (D444). The open row can then be at the top with its title out of view, and the
  next title visible below it. Seen after the last exercise wraps to the first one. The owner decides.

### Passed

- Scene height stays fixed. The list scrolls freely. No NEXT button.
- LOG SET goes set by set, then to the next exercise; the Buddy names it. After the last exercise it goes to the top (D454).
- LOG SET works with the open row out of view, and the list shows the next open row (D459).
- A drag on the open row does not scroll the list (D456).
- A tap on a later row copies weight and reps (D453). A tap on a row of another exercise opens that exercise.
- App kill and reopen: the same exercise is open (D458).
- All sets logged: LOG SET is off, FINISH shows (D454). + ONE MORE SET adds a row, opens it, and LOG SET is on again.
- + ADD EXERCISE opens CHALK. The pick joins the list end, opens, and stays in the plan day (D451, D460).
- FINISH: SAVE, DISCARD, KEEP GOING. DISCARD gives back the XP. No FINISH before the first set, none on the sign.
- Sign tap opens the DAY sheet. The pencil opens the EDIT sheet. The keypad opens from the weight and the reps totals.
- Day rows at the list end change the day.
- Buddy: day facts before the first set; then tips, last time, best, HISTORY, and round again. No HISTORY button on the card.
- Result lines after SAVE fit in the bubble (EN 1.0 and RO 1.6). The character does not cover them.
- UNDO takes back the newest set.

### Not tested

- 360 x 780 dp (the Samsung). Landscape.
- A lifter with no plan or no history, and NOT IN THE PLAN sections.
- REMOVE DAY, MOVE and rename from the sheet; REMOVE from the EDIT sheet; hold a logged set to remove it.
- H2, H3 and H5 are not merged.

### Test data left on the phone

- Three new saved workouts (DAY 2 twice, DAY 3 once), and Barbell Bench Press added to DAY 2.

## Round 2 (H2 + H5)

- Build: `home-list` at `539786b`, arm64 release, installed with `adb install -r`.
- Phone: the same OPPO, 14 Dec 2026. English font 1.0 and Romanian font 1.6.
- The phone is left in English at font 1.0, with no open workout.
- Round-1 bugs 1-4 and 6 were not tested again (a fix is in progress).

### Bugs (most severe first)

| # | Step | Expected (D) | Seen | Screenshot |
|---|---|---|---|---|
| 1 | With the open row first in the list, pencil → MOVE EARLIER → DONE. Or REMOVE the exercise that has the open row and a logged set. | The open row stays in view (D444: the list moves when the open row would be hidden). | The list does not move. The open row is out of view. LOG SET still logs it and shows the next row (D459). | `r2-open-row-out-of-view-after-move.png`, `r2-open-row-out-of-view-after-remove.png` |
| 2 | RO 1.6. Pencil → SCOATE. Look at PĂSTREAZĂ. | The text is inside the button. | The marks of both "Ă" go into the top border. The dialog is probably older than this branch. Same kind as round-1 bug 5. | `r2-ro-16-breve-on-button-border.png` |
| 3 | RO. Compare the button on an open logged set with the button at the list end. | Two actions have two names. | DONE is "GATA" and FINISH is "GATA!". The owner decides. | `r2-ro-16-finish-dialog-gata.png` |

### Notes, not bugs for this round

- LOG SET logs a set with no numbers ("— KG × —") on a lift with no history, and gives XP. The owner decides if this is
  OK. It was probably the same before H5 (not checked on the old build). `r2-empty-set-logged-no-history.png`
- With no history, the open row has an empty band under the inputs, where the LAST line goes.
- W1 and R1 have each number between its buttons, not over them as in the prototype. H5 "Built" asks the owner to
  confirm. `r2-w1-r1-open-row.png`

### Passed

- W1: −10, −2.5, +2.5, +10. It stops at 0 and near 999. A typed 22 gives 22.5 (D463).
- R1: − and +. A hold repeats after 0.5 s and gets faster.
- A tap on a number opens the keypad. A drag on the open row scrolls the list and does not change a value.
- A tap on a logged set opens it, with the trash under its number. The bar button reads DONE (GATA). DONE goes back to
  the row that was open before (D445, D459).
- A tap and a hold on a logged set are saved: both stay after an app kill.
- Trash: no question, −1 SET (−1 SERIE), XP and level counted again, rows numbered again (D446).
- Delete of the only set: FINISH goes away and the day rows come back. A NOT IN THE PLAN exercise leaves the list (D457).
- + ONE MORE SET: not there with rows still to log. There after the last planned set, and it stays after the list moves
  on. A tap adds row 4 and opens it (D447). No UNDO plate.
- NOT IN THE PLAN after REMOVE of an exercise with sets. The confirm dialog says how many sets stay.
- Exercise MOVE EARLIER and REMOVE. Day rename, MOVE EARLIER, REMOVE DAY with its confirm.
- A new plan day with no exercise: the Buddy says so, and LOG SET is off.
- A lift with no history: "—" and "LAST —". + on reps starts from 8.
- RO 1.6: the open row, DONE, −1 SERIE, + ÎNCĂ O SERIE, NU E ÎN PLAN, the EDIT sheet and the FINISH dialog fit.
  Nothing overlaps.

### Not tested

- A lifter with no plan at all, or with no workout at all. It needs all plan days removed or the app data cleared.
- MOVE LATER of an exercise or a day, the swap button of the EDIT sheet, cardio rows.
- 360 x 780 dp (the Samsung). Landscape.

### Test data changes

- DAY 1: Barbell Bench Press was removed and added again. It is now last.
- DAY 3: Crunch was removed and is not back. Plank is the only exercise.
- A DAY 4 was made, renamed and removed. No new saved workout.

## Round 3 (H3, D465, D466, round-1 fixes)

- Build: `home-list` at `f6e3a53`, arm64 release, installed with `adb install -r`.
- Phone: the same OPPO, 14 Dec 2026. English font 1.0 and Romanian font 1.6.
- The phone is left in English at font 1.0, with no open workout.
- Round-2 bugs 1 and 2 were not tested again (a fix is in progress).

### Bugs (most severe first)

| # | Step | Expected (D) | Seen | Screenshot |
|---|---|---|---|---|
| 1 | No plan. On LAST TIME, + ADD EXERCISE, pick Bench press, DONE (the sign shows 0/2). Swipe to + NEW WORKOUT and back. | The pick stays (D448, D450: the swipe only changes the page). | The pick is gone. The sign shows 0/1. No message. | `r3-last-time-pick-before-swipe.png`, `r3-last-time-pick-gone-after-swipe.png` |
| 2 | RO 1.0. During a workout, tap the Buddy until "Data trecută". | "60 kg × 8" stays on one line. | "8." goes to the next line. Cosmetic. HISTORY itself is fine. | `r3-ro-last-time-line-wraps.png` |

### Notes, not bugs for this round

- LOG SET logs "22 KG × —" (a set with no reps). D468 says no; it is not in this build.
- FINISH is still "GATA!" in Romanian. D467 is not in this build.
- A typed number that is not logged stays with the exercise. Plank still showed 99 reps after all plan days were removed
  and Plank was added again. The owner decides.
- After the first set on LAST TIME, the sign changes to "LEG DAY".
- CHALK: after the FOCUS panel closes, there is an empty area above the filters. Probably older than this branch.

### Passed

- H3: the swipe goes from today's day to + NEW WORKOUT and round, in both directions. Dots show the page. A tap on each
  dot opens its page (also a tap low on the dot).
- The first set locks the swipe and removes the dots. SAVE, DISCARD and the trash of the only set unlock it.
- After SAVE: the next day is TODAY, the list is at the top, and the Buddy recap fits (`r3-after-save.png`).
- + NEW WORKOUT makes a plan day and opens CHALK, with a plan and with no plan (it made DAY 1).
- JUST TODAY, the day rows and the LAST TIME row are gone.
- No plan: the pages are LAST TIME and + NEW WORKOUT, with BUILD A PLAN. A tap on the LAST TIME sign gives
  SAVE AS PLAN DAY.
- Round-1 bug 1 and 2: HISTORY is one line for each workout at normal size. The wide bubble hides no words. At RO 1.6
  only the line that is wider than the screen shrinks.
- Round-1 bug 4: the Buddy line changes with the language.
- Round-1 bug 6: the FINISH shadow shows whole (EN and RO 1.6).
- D466: a bodyweight move shows a greyed weight. A tap does nothing. Reps work.
- D465: a typed 22 stays 22 kg. A typed 0 gives 1 rep and a typed 100 gives 99.

### Not tested

- How the list slides after SAVE. The OPPO blocks screen recording, so only the end state was checked.
- No plan and no history (the empty card, where + ADD EXERCISE makes DAY 1). It needs the character deleted.
- LAST TIME page at RO 1.6. 7 days and PLAN IS FULL. 360 x 780 dp. Landscape.

### Test data changes

- All old plan days were removed. The new plan: DAY 1 (Barbell Squat, Barbell Bench Press), DAY 2 (Barbell Squat),
  DAY 3 (Crunch, Plank).
- Two new saved workouts, one set each.
- A `screenrecord` process from my test stays on the phone (PID 14154). `adb` may not stop it. A restart of the phone
  removes it.

## Round 4

Build: `home-list` at cd57490 (merge 0eb3134), arm64 release, `install -r` on the OPPO. 14 Dec 2026.
Fonts: 1.0 and 1.6. Languages: English and Romanian.

No new bug.

### Notes for the owner, not bugs

1. A weight off the 2.5 kg grid: 22 kg and one +10 give 30 kg, not 32 kg. The code first moves the value down to the grid (20), then adds 10 (`lib/views/number_inputs.dart`). D465 says "keep the 2.5 kg steps". Is 30 correct for the big buttons?
2. With empty reps and no history, the first + gives 9, not 1.
3. Thin rows say "1 REPS" and "1 REPETĂRI". The bubble says "1 rep." correctly. Screenshot: `r4-one-rep-plural.png`.
4. After MOVE EARLIER on a row that is not open, that moved exercise becomes the open row.
5. D469: the sky-blue weight inputs and the sky-blue BUILD A PLAN button do not look alike in use. The button is one wide block below the set box. Screenshot: `r4-no-plan-build-a-plan.png`.

### Passed

- D444: the open row stays in view after MOVE EARLIER (3 times) and after REMOVE of an exercise with a logged set.
- PĂSTREAZĂ fits its border at RO 1.6 (`r4-ro-16-keep-dialog.png`). The EDIT sheet accents do not collide at RO 1.6 (`r4-ro-16-edit-sheet-accents.png`).
- D467: RO shows TERMINĂ for FINISH and GATA for DONE.
- D468: LOG SET is off until reps are 1 or more. Reps start at the last value. They start empty with no history, also when a weight history exists with no reps.
- D469: weight inputs are sky blue, reps inputs orange, bodyweight weight greyed, a held button lime.
- D470: with no plan, a pick on LAST TIME makes DAY 1 with the LAST TIME exercise and the pick. DAY 1 stays after a swipe away and back.
- D470: CHALK closed with no pick makes no plan.
- "60 kg × 8." stays on one line in RO at 1.0 and 1.6.
- RO 1.6: + ADAUGĂ EXERCIȚIU is not hidden under the bottom bar, on a plan day and on LAST TIME (after a scroll to the end).

### Not tested

- REMOVE, MOVE and SWAP on LAST TIME after a swipe: known open, being fixed.
- Animation (screen recording is blocked on this phone).

### Test data changes

- All 3 plan days removed, then a new plan: DAY 1 (Squat, Bent-over row), DAY 2 (Bent-over row), DAY 3 (Crunch, Plank).
- The open workout was discarded. No open workout now.
- Phone left in English at font 1.0.
- A `screenrecord` process from round 3 still runs on the phone (PID 14154). adb cannot stop it. A phone restart removes it.

## Round 5

Build: `home-list` at 00ee77f, arm64 release, `install -r` on the OPPO. 14 Dec 2026.
Fonts: 1.0 and 1.6. Languages: English and Romanian.

**Result: not fully clean. One small bug. No data loss.**

| # | Step | Expected (D) | Seen | Screenshot |
|---|------|--------------|------|------------|
| 1 | No plan. LAST TIME, open row is the first exercise. Pencil, MOVE LATER twice, DONE. | The open row stays in view (D444). | DAY 1 is made, but the list is at the top. The open row is almost all under the LOG SET bar. Also seen with MOVE EARLIER of a 2-row exercise above the open row (the reps inputs are hidden). A scroll by hand shows the row. | `r5-open-row-cut-after-move-on-last-time.png`, `r5-open-row-cut-after-move-earlier.png` |

Probable cause: the move happens in the sheet, then `_keepCards` makes DAY 1 after the sheet closes. A new day runs `_scroll.jumpTo(0)` (`lib/views/workout.dart`, near line 586). The `seen` key has no day, so `_follow` does not run again. A normal plan day is correct.

### Notes for the owner, not bugs

1. The bubble says "1 kilos" for 1 kg.
2. A new variation (Pendlay row) can show "LAST 22" from the other variation while the weight input is empty. After a save it showed "LAST —".

### Passed

- D470: with no plan, SWAP, MOVE, REMOVE and a variation chip on LAST TIME make DAY 1. It stays after a swipe away and back.
- "1 REP" (EN) and "1 REPETARE" (RO) on the number, the bubble and a thin row.
- After MOVE, the open row stays on its exercise.
- D471: with no history, reps start at 8 and LOG SET is on. With history, they start at the last value.
- D472: 22 kg: +10 gives 32; −2.5 then −10 gives 9.5. At 999, +2.5 and +10 do nothing. At 1 kg, −2.5 and −10 do nothing.
- Full workout to SAVE in EN at 1.0 (4 sets, +90 XP, DAY 2 is next).
- Full workout to SAVE in RO at 1.6 (3 sets, +80 XP). Nothing clipped on the Home, the list end or the finish dialog.

### Not tested

- Animation (screen recording is blocked on this phone).

### Test data changes

- 2 workouts saved (4 sets and 3 sets). The level is now 7.
- The old plan was removed. The plan now has DAY 1 only (Deadlift, Crunch, Pendlay row).
- No open workout. Phone left in English at font 1.0.
- A `screenrecord` process from round 3 may still run on the phone. A phone restart removes it.

### Round 5 bug 1: fixed

The owner said "fix it first". The follow key in `lib/views/workout.dart` now has the day. A new test is in `test/flows/phone_r2_test.dart`: red before the fix, green after it.
`flutter test test/flows test/app_test.dart`: 282 passed. `flutter analyze lib test`: no issues.
On the OPPO, the same steps (MOVE LATER twice on LAST TIME) keep the open row in view: `r5-fixed-open-row-after-move.png`. Result of round 5 with the fix: clean.

The branch then merged `origin/home-list` (072aa59, with the other round 5 fixes). No conflict. The same two test paths: 284 passed. On the OPPO: the bubble says "1 kilo" for 1 kg, and the Pendlay row shows "LAST —" with an empty weight input.
