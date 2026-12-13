---
title: One home
labels: [wayfinder:grilling]
status: closed
assignee: claude (grilling)
parent: MAP.md
blocked_by:
  - 01-baseline-numbers.md
  - 10-research-simple-loggers.md
---

# One home

## Question

Can HOME and ACTIVE WORKOUT become one home with no separate start, and what happens to START WORKOUT,
FINISH and CANCEL? How does a workout (session, D150) begin and end, and how does a returning player log
a set in 1 tap from app open?

HOME is now the built Buddy hub (D271–D283): the day ladder (D272), the HOME bar with START WORKOUT,
NEW WORKOUT, EDIT PLAN and HISTORY (D273), the one-row workout bar with NEXT MOVE and LOG SET (D276), the
UNDO plate (D280) and the results state after FINISH (D281). Which of these stay, merge or go? The buddy stays (core).

## Resolution (13 Dec 2026)

Decisions D374–D383 in `docs/decisions.md` (owner, two grilling rounds and a prototype).

- One home: START WORKOUT goes. The open day card always shows its set ladder and the bar NEXT MOVE | LOG SET.
  The first LOG SET starts the session (D374, D379).
- Opens on: the open session, else today's plan day, else LAST TIME (no plan), else an empty card with ADD
  EXERCISE. Layout A, the day ladder (D272 kept): other days are thin rows, a tap opens one only before the
  first set; the rows fold away during a session (D375).
- One exit: FINISH on the exit sign, only with a session open; confirm SAVE / DISCARD / KEEP GOING. CANCEL goes
  (D376). Auto-save after 4 hours with no new set (D377). UNDO or removal of the only set ends the session (D380).
- No results state: after SAVE the home opens on the next plan day with the result lines in the bubble; BACK
  HOME and SEE SESSION go (D378). WORKOUT STARTED! goes (D381). HISTORY becomes a Buddy tap fact (D379).
- Handed to [One exercise editor](03-one-exercise-editor.md): where NEW WORKOUT and EDIT PLAN go, and the fate
  of H7 KEEP CHANGES / SAVE AS A PLAN DAY? (D379, D382).
- Words: **Home** and **Session** replace **Buddy hub** and **Active workout** in `GLOSSARY.md` (D383).
- Effect: returning player with a plan or history, 1 tap to a set (was 2–3). End a workout, 2 taps (was 3–4).
  HOME loses 2 of its 3 states and the buttons START WORKOUT, HISTORY, BACK HOME, SEE SESSION and CANCEL; NEW
  WORKOUT and EDIT PLAN move (ticket 03).
- Prototype: `docs/moodboard/simplify/one-home.html` (layouts A/B/C; A picked). No new fog.
