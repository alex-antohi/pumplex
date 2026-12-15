# Swipe to log: spec

**Labels:** ready-for-agent
**Status:** written 15 Dec 2026 from the owner's decisions. Next: one Fable advisor review, then to-tickets.
**Branch:** `mockup/set-logging` (holds the decisions and the mockup; main merged in at d683eb88).
**Prototype:** `docs/moodboard/set-logging/index.html`, option C (owner pick, 15 Dec 2026).
**Decisions:** D506–D512 in `docs/decisions.md`. Rules in force: `docs/product-rules.md`.
**Not built yet.**

## Problem Statement

The lifter sets the weight and the reps on the open set in the list. Then the lifter must move the
thumb down to a separate LOG SET button in a dark bar at the bottom of the screen. The owner:

- The button is too far from the numbers it logs. Nothing on screen connects the two.
- The dark bar makes the screen look like it stops, with a button under it.
- To delete a logged set, the lifter opens it and finds a small trash icon. To close it, the lifter
  goes back down to the bar, which now reads DONE.

## Solution

The lifter logs a set where the numbers are: a swipe to the right on the open set.

- A swipe to the right that starts on the open set logs it. The row follows the finger, and lime
  shows under it. Past half the row width, the set logs. If the lifter lets go earlier, the row
  springs back and nothing happens.
- The bottom LOG SET button goes, and with it the whole bottom bar on Home. The list runs to the
  bottom edge of the screen.
- A logged set opened for edit closes with the same swipe to the right (DONE), or with a tap on
  another row.
- A swipe to the left on a logged set deletes it. It is the only way to delete a set. The trash on
  a set goes.
- There is no hint text. Until the lifter has logged 3 sets in the app, each newly opened row nudges
  right once, to show that it moves. A first-time tutorial and reminders come later (not in this
  spec).

## User Stories

### Log a set

1. As a lifter, I want to swipe the open set to the right to log it, so that I log the set where I
   set its numbers.
2. As a lifter, I want the row to follow my finger while I swipe, so that I see that the swipe works.
3. As a lifter, I want lime to show under the row as it moves, so that I know the swipe logs the set.
4. As a lifter, I want the set to log only past half the row width, so that a small slip logs nothing.
5. As a lifter, I want the row to spring back when I let go before half the width, so that I can
   change my mind.
6. As a lifter, I want the logged row to turn lime and the next set to open, as LOG SET did, so that
   the workout flow stays the same (D443, D454).
7. As a lifter, I want my first swipe to start the workout, as the first LOG SET did, so that there
   is still no start button (D374).
8. As a lifter, I want the same haptic, sound, XP burst, FIRST SET! and CRITICAL! as before, so that a
   logged set feels the same (D229, D188, D94).
9. As a lifter, I want the Buddy to do his lift after my swipe, as after LOG SET, so that his turn
   stays the rest (D232).
10. As a lifter, I want a swipe on an open set with no reps to log nothing and spring back, so that I
    never log an empty set (D468).
11. As a lifter, I want a set with no reps input (cardio) to log with a swipe, so that it is not held
    back (D468).
12. As a lifter, I want a swipe to the left on the open (unlogged) set to do nothing, so that I
    cannot delete a set that does not exist.
13. As a lifter, I want the swipe to start only on the open set, so that a swipe elsewhere in the
    list does not log a set.
14. As a lifter, I want a vertical drag on the open set to scroll the list, so that the swipe does
    not block scrolling.
15. As a lifter, I want the + and − buttons on the open set to keep their taps and hold-to-repeat,
    so that a swipe never fights the number buttons (D463).
16. As a lifter, I want a tap on a weight or reps number to open the keypad, as before, so that the
    swipe does not change number input (D463).
17. As a lifter, I want a set on a greyed plan day (not today) to log with a swipe once I tap its
    row open, so that D501 still holds.
18. As a lifter, I want the swipe on the open row to win over the day swipe before the first set,
    so that a log never changes the day page (D448, D482).
19. As a lifter, I want a sideways swipe that starts outside the open set to change the day page
    before the first set, as before, so that the day swipe still works (D448).
20. As a lifter, I want the list to keep the open set in view, so that I can always swipe it (D444).
21. As a lifter, I want the LEVEL card burst to never cover the open set, so that I can log while it
    shows (D411).

### Edit a logged set

22. As a lifter, I want a tap on a logged set to open it with its dials, as before, so that I can fix
    a number (D445).
23. As a lifter, I want my changes to an open logged set to save at once, as before, so that I never
    lose a fix (D445).
24. As a lifter, I want to swipe an open logged set to the right to close it (DONE), so that the same
    gesture finishes a new set and an edited one.
25. As a lifter, I want a blue DONE ✓ to show under the edited row as it moves, so that I see that
    this swipe closes the set and does not log a new one.
26. As a lifter, I want a tap on another row to close the edited set too, so that I am never stuck
    in edit.
27. As a lifter, I want the row that was open before to open again after DONE, so that I go back to
    my next set (D459).
28. As a lifter, I want DONE to log nothing and give no XP, so that an edit never adds a set.

### Delete a set

29. As a lifter, I want to swipe a logged set to the left to delete it, so that I can remove a wrong
    set fast.
30. As a lifter, I want a pink DELETE to show under the row as it moves left, so that I see what the
    swipe does before it happens.
31. As a lifter, I want the delete only past half the row width, so that a small slip deletes nothing.
32. As a lifter, I want the row to spring back when I let go earlier, so that I can stop a delete.
33. As a lifter, I want the swipe to the left to work on a closed logged set and on a set open for
    edit, so that there is one way to delete in both states.
34. As a lifter, I want the grey −1 SET sign, the delete sound and the light haptic after a delete,
    and the XP counted again, as before, so that a delete feels like a delete (D446, D428).
35. As a lifter, I want no question before a delete, as before, so that it stays fast (D446).
36. As a lifter, I want a delete of the only set of a workout to make it a draft again, as before
    (D457, D380).
37. As a lifter, I want no trash icon on a set, so that there is one clear way to delete.
38. As a lifter, I want the lift trash for a whole exercise or day to stay, so that removing an
    exercise or a day does not change (D478, D479).

### The screen

39. As a lifter, I want no dark bar at the bottom of Home, so that the screen does not look like it
    stops.
40. As a lifter, I want the list to run to the bottom edge, so that more set rows fit.
41. As a lifter, I want the scene to keep its fixed height, so that only the list gets the new room
    (D440, D473).
42. As a lifter, I want the last row of the list to scroll above the bottom inset, so that the
    system bar never covers a set.
43. As a lifter, I want FINISH and + ADD EXERCISE to stay at the end of the list, as before (D451,
    D504).

### Learning the swipe

44. As a new lifter, I want the newly opened set to nudge right once, with lime under it, so that I
    see that it moves.
45. As a lifter, I want the nudge to stop after I have logged 3 sets in the app, so that it does not
    bother me later (D512).
46. As a lifter who logged sets before this update, I want no nudge, so that an old user is not
    taught again.
47. As a lifter with reduced motion on, I want no nudge, so that nothing moves by itself (D207).
48. As a lifter, I want no hint text on the row, so that the row stays clean (D510).
49. As a lifter, I want the nudge to never log a set or block a tap, so that it is only a hint.

### Access

50. As a lifter who uses a screen reader, I want a "Log set" action on the open set, so that I can
    log without a swipe.
51. As a lifter who uses a screen reader, I want "Done" and "Delete set" actions on a logged set, so
    that I can edit and delete without a swipe.
52. As a Romanian lifter, I want DELETE and DONE in Romanian under the row, so that the words match
    my language.
53. As a lifter with large system fonts (1.6), I want the swipe labels to fit the row, so that
    nothing breaks (D120).

## Implementation Decisions

- **One swipe row widget.** A new widget wraps a set row and owns the horizontal drag: it moves the
  child with the finger, paints the colour and the word under it, and calls back past half the row
  width. It springs back below that. It takes two optional callbacks, one for right and one for left,
  with the colour and the word for each side. A side with no callback does not move. Used three ways:
  - the open (unlogged) set: right = log (lime, no word), left = none;
  - a logged set open for edit: right = DONE (blue, DONE ✓), left = delete (pink, DELETE);
  - a closed logged row: right = none, left = delete (pink, DELETE).
- **Interface sketch** (from the mockup, trimmed):
  ```
  SwipeRow(
    onRight: VoidCallback?,  rightColor, rightLabel,   // null: no right swipe
    onLeft:  VoidCallback?,  leftColor,  leftLabel,    // null: no left swipe
    nudge: bool,             // one slide right and back, then off
    child: Widget)
  threshold = 0.5 * row width; a vertical drag is not claimed (the list scrolls)
  ```
- **Gesture order.** The swipe row claims a horizontal drag before the day page view does, so a swipe
  that starts on a row never changes the day. The day swipe keeps every other start point. Buttons
  inside the row keep their taps and holds: a held step button already locks the day swipe (D482);
  the swipe row uses the same lock.
- **The log path does not change.** The right swipe on the open set calls the same handler that LOG
  SET calls today (the set, the XP, the burst, the haptic, the sound, the Buddy event, the pick of
  the next open row). The reps check (D468) moves from the button's on/off state into that path: with
  no reps the swipe springs back.
- **DONE and delete reuse the existing handlers.** The right swipe on an edited set calls the DONE
  handler. The left swipe calls the existing set delete (no question, −1 SET, sound, light haptic, XP
  counted again, draft again on the last set).
- **The trash on a set goes**, with its key and its text. The lift trash for cards and days stays.
- **The bottom bar goes on Home.** The workout screen no longer builds the dialogue bar or the stage
  front. The layout frame takes a front height of 0, so the list runs to the bottom inset. The bar's
  workout and DONE button sets go. Home is the only screen that uses the dialogue bar, so the bar
  widget and its tests go too.
- **The nudge needs no new data.** "Sets logged in the app" is the sum of the sets of all saved
  sessions and the open one, which the store can already count. The nudge shows when that sum is
  below 3, once per newly opened row, and never with reduced motion.
- **Words.** New text keys for DONE ✓ and DELETE under the row, in English and Romanian (DONE is GATA,
  D467). No hint text, no joke or flavour line (owner, 29 Nov 2026).
- **Screen reader.** The open set gets a "Log set" semantics action. A logged set gets "Done" (when
  open) and "Delete set" actions. They call the same handlers as the swipes.
- **Glossary.** "Log a set" changes from "its button is LOG SET" to "a swipe to the right on the
  **Open set**". The **Dialogue bar** entry notes that Home has none. "Delete a set" (swipe left) is
  added.

## Testing Decisions

- **One seam: the flow tests** in `test/flows`, which drive the whole app by widget key and visible
  text (owner, 15 Dec 2026). Test what the lifter sees and gets (rows, counters, XP, bursts, the bar's
  absence), not how the drag is coded.
- **The shared helpers change in one place.** `logSet()` becomes a swipe to the right on the open
  set. New helpers: a swipe to the right on an edited set (DONE), a swipe to the left on a logged set
  (delete), and a short swipe that must spring back. Tests that tap the LOG SET key directly (about
  32 files) move to the helpers.
- **New flow file for this spec**, one test per user story group: log, spring back, no reps, left on
  the open set, day swipe vs row swipe, edit DONE, tap another row, delete closed, delete open, no
  trash, no bar, nudge rules (first 3 sets, old user, reduced motion), screen reader actions.
- **Rewrite** the logged-sets flow file: DONE and the trash become swipes; its "fits in Romanian at
  1.6" test keeps the 360 × 780 and 360 × 791 dp checks.
- **Prior art:** the logged-sets, day-swipe, lift-exercise and owner-rules flow files; the
  bursts test that checks the LEVEL card against LOG SET now checks it against the open set.
- Tests for unbuilt tickets use `skippedTest(..., skip: 'until ticket NN')`. Run flow files one at a
  time. Use real phone insets in layout tests.
- **Phone check** after the merge: the swipe on a real touch screen, at both phone sizes, in both
  flows that reach the list.

## Out of Scope

- The first-time tutorial and the reminders (D510): a later design.
- Any change to how the weight and reps are set (D463–D472).
- The lift of a card or a day and its trash (D477–D479).
- Swipe left to skip a set, or any other swipe.
- An UNDO for a delete (D446 stands).

## Further Notes

- A delete has no question and no UNDO (D446, D511). A swipe that goes too far deletes a set for
  good. The half-width threshold is the only guard. If phone tests show false deletes, a short
  "−1 SET · tap to bring back" sign is a possible later decision.
- The screen reader actions are not in the owner's decisions; they are needed so that logging stays
  possible without a swipe. Confirm in the Fable review.
- The repo's CLAUDE.md says "remove = `PxIcon('trash')`". After D511 that no longer holds for sets.
  The owner decides if CLAUDE.md changes.
- The mockup also holds options A, B, D–I. They are not part of this spec.
