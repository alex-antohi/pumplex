# Home cards: spec

**Status:** reviewed by the Fable advisor; owner answered its nine questions.
**Branch:** `home-cards` (from main da5cc82).
**Prototype:** `docs/moodboard/simplify/home-cards.html` (owner: "it feels right", 14 Dec 2026).
**Decisions:** D473–D493 in `docs/decisions.md` (owner grilling Q1–Q19, the nine Fable review answers, and the data-model decisions D487–D493, 14 Dec 2026).
**Status update:** owner OK on the review answers, 14 Dec 2026. D487–D493 added after the Fable data-model check. Ready for to-tickets.

## Problem Statement

The Home is one list (D440–D472), but it still feels crowded and slow to change:

- The scene takes more than a third of the screen, so few set rows fit under it.
- The exercises run together as rows. The owner: "it looks just like a bunch of squares".
- To reorder an exercise, the lifter opens the EDIT sheet and taps MOVE EARLIER or MOVE LATER, once
  per step. To reorder a day, the lifter opens the DAY sheet. Both are slow.
- REMOVE hides in the EDIT sheet, and REMOVE DAY hides in the DAY sheet.
- + NEW WORKOUT makes an empty day even when the lifter picks nothing.
- The day swipe jumps on release. The lifter cannot peek at the next day.
- The day name sits on a sign inside the scene, away from the list it names.

## Solution

- The scene shows a window of about half the screen. Under it, a day title row shows the day name,
  its progress and one square per day.
- Each exercise is a card. A long press on its title lifts it. The lifter drags it to a new place, or
  to a trash at the top right to delete it.
- A long press on the day name lifts the whole day. The lifter drags it sideways to a new place, or
  to the trash.
- The EDIT sheet, the edit pencil, SWAP, the variant chips and NOT IN THE PLAN go. To change an
  exercise, the lifter adds the new one in CHALK, lifts it into place and drops the old one on the
  trash. A forged exercise is edited in FORGE, opened from CHALK.
- The DAY sheet loses MOVE and REMOVE DAY.
- One day may hold several variants of one exercise, as separate cards.
- Every logged set earns XP. No set exists without a card.
- The day swipe follows the finger and snaps by position and speed. It has two ends and no
  wrap-around.
- + NEW WORKOUT makes a day only when the lifter picks an exercise.

## User Stories

### Scene and day title row

1. As a lifter, I want the scene to take about half the screen, so that more of my sets fit under it.
2. As a lifter, I want the scene to keep its pixel-art sharpness, so that the character does not look
   blurred.
3. As a lifter, I want my whole character and the floor in view when the scene is smaller, so that only
   the sky is cut.
4. As a lifter, I want the day name directly above the exercise cards, so that I see which day the
   list belongs to.
5. As a lifter, I want the day progress ("2/5") next to the day name, so that I see how far I am.
6. As a lifter, I want one small square for each plan day next to the day name, so that I see how many
   days my plan has and where I am.
7. As a lifter, I want the square of the day I see to be filled, so that I know my place while I swipe.
8. As a lifter, I want today's square to have a lime outline, so that I see which day the rotation
   gives me today, even when I look at another day.
9. As a lifter, I want a last "+" square for + NEW WORKOUT, so that I know a new day is one swipe away.
10. As a lifter with 7 plan days, I want the "+" square to hide, so that I am not offered a day I
    cannot add.
11. As a lifter, I want a tap on a square to go to that day, so that I can jump past several days.
12. As a lifter, I want a tap on the day name to open the DAY sheet, so that I can rename the day.
13. As a lifter, I want the day name to slide with its day while the squares stay, so that the squares
    act as a fixed map.
14. As a lifter, I want the sign and the dots in the scene to go, so that the scene is only the scene.

### Exercise cards

15. As a lifter, I want each exercise on its own card with a border and a shadow, so that the
    exercises read apart.
16. As a lifter, I want the card to hold its title, its counter, its set rows and + ONE MORE SET,
    so that everything of one exercise is in one place. The title has no pencil: it only lifts.

### Lift and reorder an exercise

17. As a lifter, I want a long press on an exercise title to lift its card, so that I can move it
    without a sheet.
18. As a lifter, I want the lifted card to tilt and get a bigger shadow, so that I see it is movable.
19. As a lifter, I want the lifted card to show only its title, its first set and "..", so that it is
    small enough to move past other cards.
20. As a lifter, I want the other cards to slide and make room while I drag, so that I see where the
    card will land.
21. As a lifter, I want the list to scroll when I drag near its top or bottom edge, so that I can move a
    card past the cards out of view.
22. As a lifter, I want the new order saved to the plan day at the drop, so that next week starts in
    that order.
23. As a lifter in a workout, I want to reorder exercises after my first set, so that I can follow the
    free machines in the gym.
24. As a lifter, I want my open set to stay on its exercise when cards move, so that I log the set I
    chose.
25. As a lifter, I want a short vibration on lift and on drop, so that I feel the card is held and let
    go.
26. As a lifter, I want a long press on a set row or on the scene to do nothing new, so that I do not
    lift a card by mistake.

### Delete an exercise

27. As a lifter, I want a trash to show at the top right, over the scene, while I hold a card, so that
    I know where to drop it to delete it.
28. As a lifter, I want a drop on the trash to delete an exercise with no logged sets with no question,
    so that cleanup is fast.
29. As a lifter, I want one question first when the exercise has logged sets ("REMOVE BENCH PRESS? ITS 3 SETS GO TOO."),
    so that I do not lose sets and XP by mistake.
30. As a lifter, I want the exercise's logged sets and their XP to go with it, so that a delete means
    the exercise is gone.
31. As a lifter, I want a delete of the only exercise of a day to delete the day too, so that no empty
    day stays.
32. As a lifter, I want the question to say the day goes too ("DAY 2 GOES TOO."), so that I
    am not surprised.
33. As a lifter, I want one combined question when both apply ("ITS 3 SETS AND DAY 2 GO TOO."), so
    that I answer only once.
34. As a lifter, I want to land on the + NEW WORKOUT page after the day is deleted, so that I can
    start a new one.
35. As a lifter, I want my workout to be a draft again when I delete its last logged sets, so that the
    day swipe unlocks.
36. As a lifter, I want a drop anywhere else to cancel the delete, so that a missed drop is safe.

### Lift, reorder and delete a day

37. As a lifter, I want a long press on the day name to lift the whole day page, so that I can move a
    day without a sheet.
38. As a lifter, I want the lifted day to shrink a little and tilt like a lifted card, so that the two
    moves feel the same.
39. As a lifter, I want the other days to shrink into a row and slide aside while I drag sideways, so
    that I see where the day will land.
40. As a lifter, I want the row to scroll when I drag near the left or right screen edge, so that I can
    reach a far position.
41. As a lifter, I want the squares to show the new order after the drop, so that the map stays true.
42. As a lifter, I want a drop of a day on the trash to ask first every time, so that I never lose a
    whole day by mistake.
43. As a lifter, I want day moves only before my first set, so that the running workout keeps its day.
44. As a lifter, I want the LAST TIME page and the + NEW WORKOUT page to stay put, so that only plan
    days move.
45. As a lifter, I want the last plan day's delete to end the plan, so that the Home shows the no-plan
    state.

### Sheets

46. As a lifter, I want no EDIT sheet and no edit pencil on the card, so that a card title does one
    thing: a long press lifts it. (A forged exercise is edited in FORGE: stories 57 and 58.)
47. As a lifter, I want the DAY sheet to keep only the name (and SAVE AS PLAN DAY on a one-off), so
    that it is short.

### Day swipe

48. As a lifter, I want the day list to follow my finger, so that I can peek at the next day.
49. As a lifter, I want a release to snap to the day more than half in view, so that a slow drag lands
    where I see.
50. As a lifter, I want a fast flick to go to the next day, so that a short swipe still works.
51. As a lifter, I want the first day and + NEW WORKOUT to be the ends, with a bounce past them, so
    that I know where the days stop.
52. As a lifter, I want the swipe still locked from my first set until SAVE or DISCARD, so that the
    workout keeps its day.

### + NEW WORKOUT

53. As a lifter, I want + NEW WORKOUT to make a day only when I pick an exercise, so that no empty day
    is left behind.
54. As a lifter, I want to stay on the + NEW WORKOUT page when I close CHALK with no pick, so that I
    can try again.
55. As a lifter with no plan, I want the same rule for my first plan day, so that a plan never starts
    empty.

### Screen readers

56. As a lifter who uses TalkBack, I want "Move up", "Move down" and "Delete" actions on each card and
    day name, so that I can reorder and delete without a long press.

### Change an exercise, variants and XP

57. As a lifter, I want to change an exercise by adding the new one in CHALK, lifting it into place
    and dropping the old one on the trash, so that one way adds, orders and removes.
58. As a lifter, I want to edit a forged exercise in FORGE, opened from CHALK, so that the Home has no
    edit menu.
59. As a lifter, I want no SWAP and no variant chips on the Home, so that the cards stay short.
60. As a lifter, I want no NOT IN THE PLAN card, so that every card is an exercise of my day.
61. As a lifter, I want one day to hold several variants of one exercise as separate cards (incline
    barbell bench and incline dumbbell bench), so that I log each one on its own.
62. As a lifter, I want the same variant only once a day, with CHALK showing IN THE DAY, so that I do
    not add it twice by mistake.
63. As a lifter, I want the card title, the trash question and the screen-reader labels to show the
    variant's full name, so that I know which variant I lift or remove.
64. As a lifter, I want every logged set to earn XP, so that I never lose XP to a hidden cap.
65. As a lifter, I want CHALK to open each exercise on the gear's default variant, so that the first
    choice is always the same.
66. As a lifter, I want CHALK's preview to log no set, so that I add the exercise first and every set
    has a card.
67. As a lifter with an old open workout or backup, I want an old NOT IN THE PLAN exercise with sets
    to be added once to the end of its plan day, so that no set loses its card at the update.

## Implementation Decisions

- **D473 Scene window.** The scene keeps its whole-number pixel scale (2 on the owner's phones). Its
  shown height is cut from the top to about 230 dp, so the header, the scene and the day title row end
  near the middle of the screen. The full character and the floor stay in view. The layout code that
  picks the scale also gives the window height. D440 (one fixed height, no shrink with sets) stays.
- **D474 Day title row.** A 44 dp row between the scene and the list: the day name and progress on the
  left; a tap on the name opens the DAY sheet. The sign in the scene, its strip, the dots and the
  TODAY tag go. Replaces the sign part of D449.
- **D475 Day squares.** One square per plan day, then a "+" square for + NEW WORKOUT (hidden at 7
  days). The shown page's square is filled. Today's square (the next plan day in the rotation) has a
  lime outline. A tap goes to that page. The title row's name slides with its page; the squares do not.
- **D476 Exercise card.** Each exercise is one bordered card with a shadow: the title row (the
  variant's full name, n/m counter), the set rows and + ONE MORE SET. The pencil of the first design
  goes (D488).
- **D477 Lift an exercise.** A long press (about 400 ms) on the card's title lifts the card: tilt about
  3°, bigger shadow, collapsed to the title, the first set row and "..". Vertical drag; the other cards
  animate aside; the list scrolls near its edges. The drop writes the new order to the plan day (the
  same store change as the old MOVE). It works during a workout. The open set stays on its exercise.
  A light haptic on lift and on drop.
- **D478 Trash.** While a card or a day is lifted, a trash target shows at the top right over the
  scene. A drop there deletes. A drop elsewhere does not.
- **D479 Delete an exercise.** The drop removes the exercise from the plan day and from today's
  workout, with its logged sets and their XP (XP is counted again, as for a set delete). If it was the
  day's only exercise, the plan day goes too and the view moves to + NEW WORKOUT (if it was the last
  plan day, the plan goes). At most one question:

  | Logged sets | Only exercise | Question |
  |---|---|---|
  | no | no | none |
  | yes | no | REMOVE <NAME>? ITS N SETS GO TOO. |
  | no | yes | REMOVE <NAME>? <DAY> GOES TOO. |
  | yes | yes | REMOVE <NAME>? ITS N SETS AND <DAY> GO TOO. |

  Buttons REMOVE and KEEP (D414). With no logged set left, the workout is a
  draft again (D457) and the swipe unlocks. Replaces D387's "the sets stay in the workout" and D136's
  "every delete control asks" for this control.
- **D480 Lift a day.** A long press on the day name lifts the whole day page: about 85% scale, tilt
  about 3°, bigger shadow. The other plan days shrink to about 60% in a horizontal row and slide aside
  while the lifter drags sideways; the row scrolls near the screen edges. The drop sets the new order
  (the same store change as the old MOVE on the DAY sheet), and the squares update. A drop on the trash
  always asks (REMOVE THIS DAY? as now). Only before the first set. The LAST TIME and + NEW WORKOUT
  pages cannot be lifted. Haptic on lift and drop.
- **D481 DAY sheet.** The DAY sheet keeps the name (and SAVE AS PLAN DAY on a one-off); MOVE EARLIER,
  MOVE LATER and REMOVE DAY go. Replaces that part of D390. (Its EDIT-sheet part is replaced by
  D487 and D488.)
- **D482 Day swipe.** The day pages follow the finger. Release snaps to the page more than half in view,
  or one page on in the flick direction above a speed threshold. No wrap-around: a pull past the first
  day or + NEW WORKOUT bounces back. The lock from the first set (D448) stays. This replaces the
  release-only swipe; a standard page view with page snapping fits it, so the custom swipe helper is no
  longer used for days.
- **D483 No empty day.** + NEW WORKOUT opens CHALK and makes the plan day only on the first pick.
  Closing CHALK with no pick makes nothing; the view stays on + NEW WORKOUT. The same holds for the
  first plan day with no plan. With D479, a plan day always has at least one exercise. Replaces D426
  and the empty-day part of D470.
- **D485 Page order and today.** The day pages follow the plan order (DAY 1, DAY 2 ...), then
  + NEW WORKOUT. The Home opens on today's page. Today stays the plan day after the last trained one
  (D124), so a day move or delete can change it; a test covers it. Unnamed days take their name from
  their place, so a moved DAY 2 can become DAY 1. Replaces the "pages start at today" part of D448.
- **D486 Edge cases.**
  - Empty plan days from older saves, backups or MELT (D392) still show; the day trash removes them.
  - On the LAST TIME page (no plan), the trash is off for its only card.
  - The day squares are under 44 dp (accepted against D100: the swipe is the main way).
  - Only the finger point decides a drop on the trash, not the card's edges.
  - The lift and the slide respect the reduced-motion setting (D207): no tilt animation, instant moves.
- **D484 Screen readers.** Each card's title and the day name carry hidden semantic actions:
  Move up / Move down (Move earlier / Move later for days) and Delete. They use the same store changes
  and the same questions as the drag.
- **D487 No SWAP, no variant chips.** The Home has no SWAP and no variant chips. The lifter adds the
  new exercise in CHALK, lifts it into place and drops the old one on the trash (D477–D479).
  Replaces the SWAP and variant-chip parts of D112, D384 and D481, and every SWAP rule.
- **D488 No edit pencil, no EDIT sheet.** A card title does one thing: a long press lifts it. A
  forged exercise is edited in FORGE, opened from CHALK. Replaces the rest of D481's EDIT part.
- **D489 No NOT IN THE PLAN.** Replaces D423 and D486's NOT IN THE PLAN bullet. A plan-day list is
  the plan day's exercises, and D493 makes sure every set has a card.
- **D490 Variants as separate cards.** One day may hold several variants of one exercise, each as
  its own card. The same variant is held once a day: CHALK shows IN THE DAY. No data change: the
  stored exercise id already is the variant id. Card titles, the trash question and the
  screen-reader labels show the variant's full name.
- **D491 No XP cap.** Every logged set earns XP. The 10-set cap goes. It was set by D52, kept by D160
  and D407, and counted again in D416 and D428. All of them lose the cap. The grey +1 SET sign of a
  set past the cap goes too.
- **D492 Default variant.** CHALK opens each exercise on the gear's default variant. D190's "last
  pick, then last used today" ends.
- **D493 No set without a card.** CHALK's preview can no longer log a set: the lifter adds the
  exercise first. One fix of old data at the update: an old NOT IN THE PLAN exercise with sets in an
  open workout or a restored backup is added to the end of its plan day. It runs once. No backup
  version bump.
- **Store.** No new saved data. New reads and changes: the cards of any day page without opening it
  (for the peek and the 60% day row); move an exercise or a day to an index; remove an exercise with
  its sets (XP recount); make a new plan day with its first exercise in one step (CHALK and FORGE); the one-time old-data fix (D493).
- **Open a day only when the swipe settles.** Opening a day clears the draft, so a half swipe must not
  open the next day. Neighbour pages draw from the read above and take no taps.
- **One lift engine for cards and days.** A long-press recognizer (400 ms), a snapshot in an overlay,
  index maths and a ticker for edge scroll, in its own file. Not the stock reorderable list: it keeps
  the full slot height and cannot drop outside the list. No new package (D26).
- **Pager.** A page view with bounce physics, one scroll position per page, no scroll when locked.
- **Gestures.** While anything is lifted, every other tap and swipe is blocked. A sideways slip on a
  held ± button (D463) does not drag the page. After a drop, the list does not jump back to the open
  row unless it is hidden (D444).
- **Scene crop check.** The Buddy bubble, the scene marks (D461), the counter and the set badge stay
  inside the cut window.
- **Reuse.** The delete question uses the shared confirm dialog. The trash uses `PxIcon('trash')`. The
  DAY sheet stays. CHALK stays `showChalkSheet` and FORGE stays `showForge`. `showExerciseEdit`
  goes with the EDIT sheet (D488).

## Testing Decisions

- **Seam:** the flow tests in `test/flows/` drive the whole app by widget key and visible text. They
  are the one seam for this spec. A new file per area: cards and lift, delete, day title row and
  squares, day lift, day swipe, + NEW WORKOUT.
- Test behaviour, not widgets: "after a long press and a drag down past one card, the order is B, A, C
  on the Home and in the plan day after a restart"; "after a drop on the trash with 3 logged sets, the
  question names 3 sets; after REMOVE, XP drops by those sets".
- Drag tests use the widget tester's gesture with a long press, a move and a release, at 360 x 780 and
  360 x 791 with real insets (top about 36 dp plus a bottom inset), EN 1.0 and RO 1.6.
- The scene height test checks that the header, scene and title row end between 45% and 55% of the
  screen height on both sizes, and that the character's feet and head are inside the window.
- Prior art: `test/flows/logged_sets_test.dart` (trash and questions), `test/flows/home_test.dart`
  (list and open set), `test/day_pages_test.dart` (pages and lock), the `phone_r*` files.
- Each ticket ends with a phone round on the OPPO (one tester for the effort).

## Out of Scope

- Moving an exercise from one day to another by drag.
- Reordering or deleting sets by drag (the set trash stays as it is, D446).
- Changing the scene art, or a scene that scales by non-whole numbers.
- UNDO after a delete (D446 stays: no UNDO).
- The LAST TIME page's own rules beyond D483 (D450, D470 stay).

## Further Notes

- **The word:** REMOVE on the questions and buttons, per D414 (owner, 14 Dec 2026). The spec says
  "delete" for the action.
- **Build order (Fable advice, for to-tickets):** C0 first and alone, with no visible change: split the
  Home list into card, title-row and pager files, add the store reads and changes above, add drag test
  helpers, keep the old widget keys. C0 also removes SWAP, the variant change, the off-plan check (NOT IN THE PLAN)
  and the CHALK swap path, removes preview logging in CHALK (D493), and adds the one-time old-data fix
  (D487–D489, D493). Then in parallel: the scene window, the lift engine, no empty day
  (D483). Then one at a time, never two that rewrite the list together: title row, squares and cards;
  the pager (D482, D485); the exercise lift and delete (D477–D479); the day lift (D480). Old tests that
  use the dots, the sign tap, MOVE and REMOVE move to the new gestures in the ticket that removes them.
- The prototype stubs the DAY sheet and CHALK; the app's real ones stay. The prototype's edit
  pencil and SWAP are not in the app (D487, D488).
- Touch drag was not tested on a phone in the prototype; the phone tester checks it per ticket.
