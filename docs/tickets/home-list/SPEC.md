# Spec: the Home as one list

Status: draft for the owner. Decisions D440–D452 (owner grilling, 14 Dec 2026).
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
8. As a lifter, I want to tap any unlogged row to open it, so that I can do sets out of order (D443).
9. As a lifter, I want the list to move only when the open row would be hidden, by the least distance, so that it does not jump on its own (D444).
10. As a lifter on the keypad, I want a tap on the open row's total to still open the keypad, so that I can type a weight (keypad kept, SPEC simplify).

### Logged sets

11. As a lifter, I want to tap a logged set to open it again with its dials, and have changes save at once, so that I fix a wrong weight (D445).
12. As a lifter, I want the bottom button to read DONE while a logged set is open, closing it and opening the next unlogged set, so that LOG SET never logs over a set (D445).
13. As a lifter, I want a trash icon on an open logged set that deletes it with no question, so that a wrong set goes in 2 taps (D446).
14. As a lifter, I do not want a trash icon on the fresh set I am about to log, so that I cannot delete what is not there (D446).
15. As a lifter, I want the −1 SET sign in the scene and a fresh XP count after a delete, so that the game stays honest (D446, D428).
16. As a lifter, I do not want an UNDO button any more (D446).

### + ONE MORE SET

17. As a lifter, I want + ONE MORE SET under an exercise only when it has a logged set and its open row is its last planned set, or all its planned sets are logged, so that it shows only when it is useful (D447).
18. As a lifter, I want + ONE MORE SET to stay under the previous exercise after I move on, and its tap to add a row and open it, so that I can add a late set (D447).
19. As a lifter, I want the list to show the new row after + ONE MORE SET, so that I see what I added (D444, D447).

### Days

20. As a lifter, I want to swipe left and right before my first set to change the day: plan days in order from today's day, then + NEW WORKOUT, so that I pick a day without rows on screen (D448).
21. As a lifter, I want dots under the sign to show the pages, so that I know there are more days (D448).
22. As a lifter, I want the swipe locked from the first set until SAVE or DISCARD, so that I cannot change day by accident (D448).
23. As a lifter, I want the sign to show the day name and progress, and its tap to open the DAY sheet, so that I rename, move or remove the day there (D449).
24. As a lifter with no plan but past workouts, I want a LAST TIME page that looks like a plan day, with my last workout's exercises and sets, so that I repeat it in one tap (D450).
25. As a lifter with a plan, I do not want a LAST TIME page (D450).
26. As a new lifter with no plan and no history, I want the empty card with + ADD EXERCISE and BUILD A PLAN (D450, D405).

### End of the list

27. As a lifter, I want + ADD EXERCISE at the end of the list, so that I add an exercise from CHALK (D451).
28. As a lifter, I want FINISH at the end of the list once I have logged a set, with SAVE / DISCARD / KEEP GOING, so that I end the workout where the list ends (D451, D376).
29. As a lifter, I do not want FINISH on the sign (D451).

### The Buddy

30. As a lifter, I want a Buddy tap to cycle tips, then facts (last time, best), then HISTORY (the last 3 workouts of the lift, one line each), all for the open row's lift, so that history stays one tap away (D452, D239).

## Implementation Decisions

- **One list widget** replaces the single exercise card and the day rows: a vertical scroll view of exercise sections
  (title row with the EDIT pencil, set rows, the optional + ONE MORE SET row), then the end block.
- **Open row state** moves from "picked card" to "open set": (exercise id, set index). The store keeps it as phone
  state, like the picked card before (D429). LOG SET and DONE act on it.
- **Edit of a logged set** writes the set in the open workout and recounts XP from the sets (D428). The −1 SET sign
  reuses the UNDO burst; the UNDO plate and its code go.
- **Day pages**: a horizontal pager over the list area only (the scene does not move). Before the first set it pages
  plan days, or LAST TIME with no plan, then + NEW WORKOUT. A logged set disables paging.
- **Scene height** is fixed; D437's height logic goes.
- **NOT IN THE PLAN** exercises (D423) stay sections in the list at their place; NEXT rules D436/D439 go with NEXT.
- Reuse: `showChalkSheet` (ADD EXERCISE), `showExerciseEdit` (pencil), the DAY sheet (sign tap), `PxIcon('trash')`,
  `PxIcon('edit')`, the dials and `ArcadeKeypad` of `set_log.dart`, the FINISH dialog of ticket 03.
- Words: no joke, tagline or flavour lines. New texts in en and ro: DONE (exists), + ADD EXERCISE (exists).

### Build order (for `/to-tickets`)

| Ticket | Delivers | Blocked by |
|---|---|---|
| H1 List and open set | fixed scene, one list, open row, LOG SET flow, 44 dp rows, no NEXT, end block with ADD EXERCISE and FINISH, FINISH off the sign | none |
| H2 Logged sets | tap to reopen, DONE, trash, −1 SET, UNDO gone, + ONE MORE SET rules, minimal scroll | H1 |
| H3 Day pages | swipe, dots, lock after first set, sign opens DAY sheet, LAST TIME page with no plan, day rows and LAST TIME row gone | H1 |
| H4 Buddy HISTORY | tips, facts, 3-line HISTORY for the open row's lift; HISTORY button gone | H1 |

H2, H3 and H4 can run in parallel after H1.

## Testing Decisions

- Flow tests in `test/flows/` from the stories above, written first, skipped until their ticket merges.
- Layout tests use real phone insets (top about 36 dp plus a bottom inset), 360 x 780 and 360 x 791 dp, English
  at 1.0 and Romanian at 1.6.
- The OPPO tester checks each merge on the phone. Run flow files one at a time.

## Out of Scope

- New exercises, new XP rules, sound, the profile, setup and FORGE.
- Landscape (D438).

## Further Notes

- Changed decisions: D375 (day rows), D434 (LAST TIME row), D436 and D439 (NEXT), D437 (shorter scene), D280 (UNDO plate),
  and the sign part of D376 (FINISH moves to the list end). Each new D-row names the one it replaces.
