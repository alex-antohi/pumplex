---
title: Reminders, skip, replay and the tap-to-log setting
labels: [wayfinder:grilling]
status: closed
assignee: claude
parent: MAP.md
blocked_by: [02-tutorial-steps.md]
---

# Reminders, skip, replay and the tap-to-log setting

## Question

When does a Reminder come back: what counts as "stuck" (for example an open row with no log for a time,
a wrong-way swipe, a tap on a set row) and what counts as a long break? What does a Reminder show?
Where are the settings: tips off, replay the Tutorial, and the tap-to-log setting of D516 (what a tap does
then, and whether the swipes still work)?

Also settle (from "Which things get a first-time Tip"): where the seen state of each Tip and Tutorial step lives,
how the tips-off setting works with it, and one Romanian word for a set: the app says "seria", the ticket 02 drafts
say "setul".

## Resolution (15 Dec 2026)

Owner answers, one grilling round (7 questions). Decisions D610–D616 in `docs/decisions.md`; rules in
`docs/product-rules.md` (section Tutorial). D617–D619 are free.

- **No tap-to-log setting** (D610): the swipe is the only way; the screen-reader actions of D516 stay. Tutorial lines
  and `tip.done` always say swipe. Changes D516 and D600.
- **Menu** (D611): a new group with TIPS ON / TIPS OFF and REPLAY TUTORIAL. **Open point for the burger map**:
  place the group and change D580 (Menu rows are fixed by D580–D584).
- **Replay** (D612): the full 3 steps, with the spotlight, on the next open row; Tips are not reset.
- **Reminders** (D613, D614):

| Trigger | Line | Look |
|---|---|---|
| 2 short swipes in a row (released before half) | `tutorial.swipeFurther` | bubble + ring on the row |
| 2 taps on the open row outside its buttons and numbers | `tutorial.logSet` | bubble + ring on the row |
| First open row after 4+ weeks with no workout | `tutorial.logSet`, once | bubble + ring on the row |

  Only after the Tutorial ends or SKIP. No idle timer, no spotlight, no SKIP. Max 1 per app open; each trigger max
  3 times ever, and it stops once 20 sets are logged after it showed. It waits for a step or a Tip.
- **Seen state** (D615): flags and counts in the Save and the backup; LOAD BACKUP takes them (no flags = all seen);
  DELETE CHARACTER clears them. TIPS OFF stops Tips and Reminders, marks nothing seen; not the Tutorial or the D512 nudge.
- **Romanian** (D616): a set is serie / seria everywhere. Ticket 02 drafts change from "setul";
  the FIRST SET! burst becomes PRIMA SERIE!.

Draft ro for the ticket 02 lines (owner reviews):

| Key | ro |
|---|---|
| `tutorial.logSet` | Glisează seria spre dreapta ca s-o notezi. |
| `tutorial.openSet` | Atinge o serie ca s-o deschizi. |
| `tutorial.editRemove` | Atinge o serie ca s-o schimbi. Glisează-o spre stânga ca s-o scoți. |
| `workout.firstSet` | PRIMA SERIE! |

Open items for the spec: the Menu group place (burger map); the TIPS / REPLAY row texts above are drafts.
