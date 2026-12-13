---
title: New screen map
labels: [wayfinder:prototype]
status: closed
assignee: claude (main session)
parent: MAP.md
blocked_by:
  - 02-one-home.md
  - 03-one-exercise-editor.md
  - 04-setup-to-first-set.md
  - 05-profile-shape.md
  - 06-rules-and-words.md
---

# New screen map

## Question

How does the whole simple app look and flow? One mockup page in `docs/moodboard/simplify/` with every
screen and sheet that is left, the taps to the first set, and the before / after numbers from the baseline.

## Resolution (13 Dec 2026)

Prototype: [new-screen-map.html](../../moodboard/simplify/new-screen-map.html). One clickable phone holds the whole
simple app from D374–D415: setup (2 steps), HOME with the day ladder, LOG SET, FINISH, CHALK with the FORGE page,
EDIT, DAY, the + NEW WORKOUT chooser and the profile tabs. It has 5 start cases with a tap counter, and a before / after table.
The owner asked for it ("then you do a prototype of all", 13 Dec 2026). The owner has not reviewed it yet.

| Measure | Before (c1f3251) | After |
|---|---|---|
| Screens + sheets | 17 (10 + 7) | 10 (6 + 4) |
| Confirm dialogs | 10 | 7 |
| First set: new / plan / history / nothing | 9 / 2 / 3 / 5 | 3 / 1 / 1 / 2 |
| End a workout | 3–4 taps | 2 |
| Setup steps | 4 | 2 |

- Screens left: CHARACTER, head editor, CLASS + MODE, HOME, PROFILE, one past workout.
- Sheets left: CHALK (FORGE inside), EDIT, DAY, number keypad.
- The target was "about 8" screens and sheets. 10 is the result. The number keypad (H6) was not reviewed by any ticket:
  the weight dials and the reps slider may make it dead. That would give 9. The spec must check it.
- Checked in the browser by a script: the five start cases, FINISH and SAVE, FORGE, EDIT REMOVE, JUST TODAY, the DAY sheet,
  the profile tabs, and UNDO of the only set. There were no errors. The fonts and the area art do not load in the browser
  preview. Open the file from disk to see them.
