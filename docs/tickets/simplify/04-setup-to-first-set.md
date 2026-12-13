---
title: Setup to the first set
labels: [wayfinder:grilling]
status: closed
assignee: claude (grilling)
parent: MAP.md
blocked_by:
  - 01-baseline-numbers.md
  - 10-research-simple-loggers.md
---

# Setup to the first set

## Question

How short can the path from first launch to the first logged set be? Which of the 4 setup steps (CHARACTER,
CLASS with difficulty, AREA, READY) stay, which get defaults, and which move to later (for example to PROFILE)?

## Resolution (13 Dec 2026)

Decisions D400–D405 in `docs/decisions.md`. One grilling round (5 questions); the owner said yes to every
recommended answer, through the map session ("respond yes to all"). That yes is the OK on this summary.

- Setup has 2 steps: CHARACTER, then CLASS with the difficulty slider and LET'S GO!!!. AREA and READY? go; the
  area is the home area of the class and changes in the profile AREA tab (D400).
- CHARACTER shows sex, head, HEIGHT and MUSCLE. WEIGHT, EN / RO and SOUND move to the profile BODY tab only;
  language follows the phone, sound starts on (D401).
- LET'S GO builds the plan: BUILD A PLAN with the class gear, whole body, the difficulty day size and split, no
  GEAR rack. The home opens on plan day 1, so the first set is LOG SET. Only the first setup builds a plan (D402).
  This last point was not asked: it is the simplest rule that keeps the player's plan safe.
- The welcome burst stays (D403). LOAD BACKUP stays out of setup, in the profile SESSIONS tab (D404).
- Effect: new player 9 → 3 taps (NEXT: CLASS, LET'S GO!!!, LOG SET); setup steps 4 → 2; CHARACTER controls
  7 → 4. Word **Setup** in `GLOSSARY.md` (D405).
- Prototype: `docs/moodboard/simplify/setup-to-first-set.html` (tap counter; the class and difficulty change the
  first plan day). No new fog. Not checked: whether the CLASS step fits at 360 x 780 dp with the difficulty card
  and LET'S GO in the bar (the build ticket checks it on the phone).
