# Spec: the Home as one list

Status: agreed with the owner. Decisions D440–D452 (owner grilling) and D453–D462 (Fable advisor review, owner answers), 14 Dec 2026.
Prototype: `docs/moodboard/simplify/home-list.html`. Base: `main` at `2587e88` (the simple app, D374–D439).

## Problem Statement

The simple app shows one exercise card at a time. The lifter moves with NEXT, sees the other plan days as
rows under the card, and finishes from the sign in the scene. On the phone the owner found it slow and full:

- NEXT is one more tap per exercise, and the next exercise is out of sight.
- The day rows, the LAST TIME row and the HISTORY button take room from the card.
- The scene shrinks when a card has many sets (D437), so the world jumps.
- A logged set cannot be changed; UNDO takes back only the last one.
- + ONE MORE SET shows before any set and on every card.

## Solution

The scene keeps one fixed height. Under it, all exercises of the day are one free-scrolling list. One set row
in the whole list is open with its dials, and LOG SET logs that row. A horizontal swipe changes the day before
the first set. The list ends with + ADD EXERCISE and FINISH.

| Gone | In its place |
|---|---|
| NEXT button (D436, D439) | the next exercise is already below in the list |
| Day rows under the card (D375) | horizontal swipe between day pages, dots under the sign |
| LAST TIME row (D434) | a LAST TIME page only when there is no plan |
| HISTORY button on the card | HISTORY on the Buddy tap |
| FINISH on the sign | FINISH at the end of the list |
| UNDO plate (D280) | open a logged set, then its trash |
| Scene that shrinks (D437) | fixed scene, the list scrolls |

## User Stories

### The list

1. As a lifter, I want the scene to keep its height, so that the world never jumps when I add sets (D440).
2. As a lifter, I want all exercises of the day in one list under the scene, each title followed by its sets and the next exercise directly below, so that I see what comes next without a tap (D441).
3. As a lifter, I want the list to scroll freely, with no snap, so that I control where I look (D441).
4. As a lifter, I want set rows 44 dp high, so that they are easy to hit (D442).

### The open set

5. As a lifter, I want exactly one row open with its weight and reps dials, so that I always know what LOG SET logs (D443).
6. As a lifter, I want LOG SET to log the open row, then open the next unlogged set of that exercise, so that I log a set in one tap (D443).
7. As a lifter, I want the first set of the next exercise to open after the last planned set, so that I never press NEXT (D443).
8. As a lifter, I want a tap on a later unlogged row to copy its weight and reps into my coming set, so that I can pick a planned load; sets still log in order (D443, D453).
8a. As a lifter, I want the open row to move to the next exercise that still has an unlogged set, and LOG SET to switch off with FINISH showing when none is left (D454).
8b. As a lifter, I want the open row's exercise kept after an app restart, with its first unlogged row open (D458).
9. As a lifter, I want the list to move only when the open row would be hidden, by the least distance, so that it does not jump on its own (D444).
9a. As a lifter, I want LOG SET to work on the open row even when it is out of view, and the list then to show the next open row (D459).
10. As a lifter on the keypad, I want a tap on the open row's total to still open the keypad, so that I can type a weight (keypad kept, SPEC simplify).

### Logged sets

11. As a lifter, I want to tap a logged set to open it again with its dials, and have changes save at once, so that I fix a wrong weight (D445).
12. As a lifter, I want the bottom button to read DONE while a logged set is open, closing it and opening the next unlogged set, so that LOG SET never logs over a set (D445).
13. As a lifter, I want a trash icon on an open logged set that deletes it with no question, so that a wrong set goes in 2 taps (D446).
14. As a lifter, I do not want a trash icon on the fresh set I am about to log, so that I cannot delete what is not there (D446).
15. As a lifter, I want the −1 SET sign in the scene and a fresh XP count after a delete, so that the game stays honest (D446, D428).
16. As a lifter, I do not want an UNDO button any more (D446).
16a. As a lifter, I want DONE to take me back to the row that was open before my edit (D459).
16b. As a lifter, I want the delete of my only set to make the workout a draft again: FINISH hides, the swipe unlocks, and a NOT IN THE PLAN exercise leaves (D457).

### + ONE MORE SET

17. As a lifter, I want + ONE MORE SET under an exercise only when it has a logged set and its open row is its last planned set, or all its planned sets are logged, so that it shows only when it is useful (D447).
18. As a lifter, I want + ONE MORE SET to stay under the previous exercise after I move on, and its tap to add a row and open it, so that I can add a late set (D447).
19. As a lifter, I want the list to show the new row after + ONE MORE SET, so that I see what I added (D444, D447).

### Days

20. As a lifter, I want to swipe left and right before my first set to change the day: plan days in order from today's day, then + NEW WORKOUT, so that I pick a day without rows on screen (D448). + NEW WORKOUT makes a new plan day and opens CHALK; JUST TODAY goes (D455).
21. As a lifter, I want dots under the sign to show the pages, so that I know there are more days (D448).
22. As a lifter, I want the swipe locked from the first set until SAVE or DISCARD, so that I cannot change day by accident (D448).
23. As a lifter, I want the sign to show the day name and progress, and its tap to open the DAY sheet, so that I rename, move or remove the day there (D449).
24. As a lifter with no plan but past workouts, I want a LAST TIME page that looks like a plan day, with my last workout's exercises and sets, so that I repeat it in one tap (D450).
25. As a lifter with a plan, I do not want a LAST TIME page (D450).
26. As a new lifter with no plan and no history, I want the empty card with + ADD EXERCISE and BUILD A PLAN, and + ADD EXERCISE to start DAY 1 of a plan (D450, D455, D405).

### End of the list

27. As a lifter, I want + ADD EXERCISE at the end of the list, and my pick to join the list end with its first row open, written to the plan day (D451, D460, D423).
28. As a lifter, I want FINISH at the end of the list once I have logged a set, with SAVE / DISCARD / KEEP GOING, so that I end the workout where the list ends (D451, D376).
29. As a lifter, I do not want FINISH on the sign (D451).

### The Buddy

30. As a lifter, I want a Buddy tap to cycle tips, then facts (last time, best), then HISTORY (the last 3 workouts of the lift, one line each), all for the open row's lift, so that history stays one tap away (D452, D239). Before the first set the tap still shows the day facts and ends the result lines (D461).

### Kept details

31. As a lifter, I want the open row's LAST line, the 2 / 5 counter on each title, and the scene marks and lifter following the open row's exercise (D461).
32. As a lifter, I want the open row's dials to become buttons in the owner's design (D456, ticket H5).

## Implementation Decisions

- **One list widget** replaces the single exercise card and the day rows: a vertical scroll view of exercise sections
  (title row with the EDIT pencil, set rows, the optional + ONE MORE SET row), then the end block.
- **Open row state** moves from "picked card" to "open set": (exercise id, set index). The store keeps it as phone
  state, like the picked card before (D429). LOG SET and DONE act on it.
- **Edit of a logged set** writes the set in the open workout and recounts XP from the sets (D428). The −1 SET sign
  reuses the UNDO burst; the UNDO plate and its code go.
- **Day pages**: no `PageView` (the store holds one draft). Reuse `SwipeCarousel` (`carousel.dart`) on the list area; at
  settle call `openCard(key)` and reset the list scroll to the top. Before the first set it pages plan days, or
  LAST TIME with no plan, then + NEW WORKOUT. A logged set disables paging.
- **Sets stay positional** (`sets` plus `log`): a later-row tap copies values (D453); no model or backup change.
- **Gestures**: until the button dials (H5) the dials catch drags on the open row (D456).
- **Scene height** is fixed; D437's height logic goes.
- **NOT IN THE PLAN** exercises (D423) stay sections in the list at their place; NEXT rules D436/D439 go with NEXT.
- Reuse: `showChalkSheet` (ADD EXERCISE), `showExerciseEdit` (pencil), the DAY sheet (sign tap), `PxIcon('trash')`,
  `PxIcon('edit')`, the dials and `ArcadeKeypad` of `set_log.dart`, the FINISH dialog of ticket 03.
- Words: no joke, tagline or flavour lines. New texts in en and ro: DONE (exists), + ADD EXERCISE (exists).

### Build order (for `/to-tickets`, D462)

| Ticket | Delivers | Blocked by |
|---|---|---|
| H1 List and open set | fixed scene, one list, open row (D443, D453, D454, D458, D459), LOG SET flow, 44 dp rows, no NEXT, end block with + ADD EXERCISE (D460) and FINISH, sign with day and progress that opens the DAY sheet; the day rows stay at the list end until H3 | none |
| H2 Logged sets | tap to reopen, DONE, trash, −1 SET, UNDO and hold-to-remove gone, delete of the only set (D457), + ONE MORE SET rules, minimal scroll | H1 |
| H3 Day pages | swipe, dots, lock after the first set, LAST TIME page with no plan, + NEW WORKOUT makes a plan day, JUST TODAY gone (D455), day rows and LAST TIME row gone | H2 |
| H4 Buddy HISTORY | tips, facts, 3-line HISTORY for the open row's lift; HISTORY button gone; D461 Buddy rules | none (touches the Buddy lines only) |
| H5 Button dials | the owner's button design for the open row (D456) | H1 and the owner's design |

H2 and H3 both rewrite `workout.dart`, so they run in order. H4 runs in parallel from the start.

## Testing Decisions

- Flow tests in `test/flows/` from the stories above, written first, skipped until their ticket merges.
- Layout tests use real phone insets (top about 36 dp plus a bottom inset), 360 x 780 and 360 x 791 dp, English
  at 1.0 and Romanian at 1.6.
- The OPPO tester checks each merge on the phone. Run flow files one at a time.

## Out of Scope

- New exercises, new XP rules, sound, the profile, setup and FORGE.
- Landscape (D438).

## Further Notes

- Changed decisions: D388 (JUST TODAY goes, D455), D375 (day rows), D434 (LAST TIME row), D436 and D439 (NEXT), D437 (shorter scene), D280 (UNDO plate),
  and the sign part of D376 (FINISH moves to the list end). Each new D-row names the one it replaces.
