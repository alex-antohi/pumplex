# PUMPLEX: taps to each goal

Date: 1 Dec 2026. Source: `screenmap/flowchart.md` draft 6 (the wanted flow, with the NEW items built). The counts are made from the flowchart. They were not counted on the phone.

## How the taps are counted

- One tap on a button, a card, a tile or a dialog button = 1.
- A swipe, a slider and a scroll = 0. Typing text = 0 (it is named where it is needed).
- Each path is the shortest one. The start of each path is in the table.
- "Now" is the app of today. "Wanted" is the flow after the owner's changes.

## The rule for "acceptable" (the agent's rule, not the owner's)

| Kind of goal | How often | Acceptable |
|---|---|---|
| Daily | each workout | 3 taps or less. 4 is the limit. |
| Sometimes | a few times a month | 6 taps or less |
| One time | the first run, or rare | 12 taps or less |

## Results

| # | Goal of the user | Start | Path (wanted flow) | Taps wanted | Taps now | Kind | Verdict |
|---|---|---|---|---|---|---|---|
| G1 | Start today's workout | App opens on HOME | START WORKOUT | 1 | 1 | Daily | OK |
| G2 | Log the first set of today | App opens on HOME | START WORKOUT, tap the object | 2 | 2 | Daily | OK |
| G3 | Start another plan day | HOME | swipe, START WORKOUT | 1 | 1 | Daily | OK |
| G4 | Finish the workout and be back on HOME | Workout | WORKOUT DONE, confirm. If the workout differs from the plan: KEEP or NOPE | 2 to 3 | 1 to 2 | Daily | OK, but 1 tap more than now |
| G5 | Cancel a started workout | Workout | CANCEL, confirm | 2 | not possible | Daily | OK |
| G6 | Add one exercise during a workout | Workout | swipe to the last card, ADD EXERCISE, a tool, ADD TO TODAY, DONE | 4 | 4 | Daily | At the limit |
| G7 | Free workout: start with one own exercise | HOME | swipe to NO PLAN, ADD EXERCISE, a tool, ADD TO TODAY, DONE, START WORKOUT | 5 | 4 | Daily or sometimes | NOT OK as a daily goal: 5, and 1 more than now |
| G8 | Change the weight or reps of a set by one step | Workout | minus or plus | 1 | 1 | Daily | OK |
| G9 | Change one exercise of a plan day | HOME | EDIT PLAN (the day opens), move pencil, a chip, DONE, DONE | 5 | 6 | Sometimes | OK |
| G10 | Add one exercise to a plan day | HOME | EDIT PLAN, ADD EXERCISE, a tool, ADD TO DAY, DONE, DONE | 6 | 7 | Sometimes | OK, at the limit |
| G11 | Remove one exercise from a plan day | HOME | EDIT PLAN, move trash, REMOVE, DONE | 4 | 5 | Sometimes | OK |
| G12 | Swap an exercise in a workout | Workout | pencil, SWAP, (confirm if it has sets), a tool, the new exercise | 4 to 5 | 4 to 5 | Sometimes | OK |
| G13 | Change the class | HOME | XP bar, CLASS tab, swipe, the small workout card | 3 | 3 | Sometimes | OK |
| G14 | See one past session | HOME | XP bar, the session tile, a day | 3 | 3 | Sometimes | OK |
| G15 | Save a backup | HOME | XP bar, SAVE BACKUP, Save on the phone screen | 3 | 3 | Sometimes | OK |
| G16 | Load a backup | HOME | XP bar, LOAD BACKUP, pick the file, LOAD | 4 | 4 | Rare | OK |
| G17 | Edit a forged exercise | Workout | pencil, tap the name, (change), SAVE, DONE | 4 | 2 (long press, SAVE) | Rare | OK, but 2 taps more than now |
| G18 | Make a new forged exercise and have it in the workout | Workout | ADD EXERCISE, a tool, FORGE IT, a MOVE word, FORGE IT, tap the NEW ITEM! card | 6 | 6 | Rare | OK |
| G19 | First run: have a workout to start, no plan choice | Fresh install | NEXT: CLASS, NEXT: STARTING AREA, NEXT: READY?, LET'S GO!!! | 4 | 4 | One time | OK |
| G20 | First run with BUILD ME ONE | Fresh install | 3 x NEXT, BUILD ME ONE, DONE, LET'S GO!!! | 6 | 6 | One time | OK |
| G21 | First run with an own plan, 1 exercise | Fresh install | 3 x NEXT, I HAVE MY OWN, ADD EXERCISE, a tool, ADD TO DAY, DONE, DONE, LET'S GO!!! | 10 | 10 | One time | OK |
| G22 | First run with an own plan, 3 days x 4 exercises, one tool per day | Fresh install | as G21, with + ADD DAY twice and 12 adds | 29 | about 40 (after each add CHALK goes back to its first screen) | One time | NOT OK by the rule. See note 3. |
| G23 | First run with a pasted plan | Fresh install | 3 x NEXT, I HAVE MY OWN, PASTE MY LIST, (paste the text), READ IT, USE THIS PLAN, confirm, DONE, LET'S GO!!! | 10 and the paste | 9 and the paste | One time | OK |

## Notes

1. **The daily path is very short.** Open the app, START WORKOUT, tap the object: 2 taps to the first logged set. No change is needed here.
2. **Three of the owner's changes add one tap each.** They are his decisions; the count only shows the price.
   - G4: the confirm on WORKOUT DONE adds 1 tap to each workout.
   - G7: "moves added from HOME do not start the workout" adds START WORKOUT. A free workout goes from 4 to 5 taps before the first set. This is the only daily goal over the limit. A way to keep the rule and lose the tap is not in the flowchart; it would be a new decision.
   - G23: the confirm on USE THIS PLAN shows every time, also when the plan is empty and nothing can be lost.
3. **Building a full plan by hand is long (G22: 29 taps).** It is one time, and BUILD ME ONE (6 taps) and PASTE MY LIST (10 taps) are the short ways. So the long path is not a problem as long as those two stay easy to find on READY.
4. **Picking exercises with different tools gets more taps with the new filter rule.** The owner wants FILTERS to remove all picked filters. Then each change of tool in CHALK costs 2 taps (FILTERS, the new tool) plus the add. With a body part filter it costs 3, because the body part must be picked again. In G22 with a different tool for each exercise this adds about 20 taps.
5. **Changes that save taps:** EDIT PLAN opens with the day of the card expanded (1 tap less in G9, G10, G11). CHALK stays on the exercise list after an add (2 taps less for each next exercise from the same list).
6. **G17 costs 2 taps more than now.** The long press on the name goes away, and the path goes through the EDIT sheet. It is a rare goal.

## Not sure

- G12 (SWAP) and G18 (FORGE) are counted from the flowchart text. The exact taps inside these screens were not walked on the phone.
- G6, G7, G10, G21: "a tool" assumes that one tap on a tool in the GEAR RACK opens the exercise list. A body part alone does not open it.
- The system screens of the phone (Save as, the file picker) are counted as 1 tap each. The real number depends on the phone.
