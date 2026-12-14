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
