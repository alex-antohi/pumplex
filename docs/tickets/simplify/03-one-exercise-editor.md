---
title: One exercise editor
labels: [wayfinder:grilling]
status: closed
assignee: claude (grilling)
parent: MAP.md
blocked_by:
  - 01-baseline-numbers.md
  - 10-research-simple-loggers.md
---

# One exercise editor

## Question

How do EDIT PLAN, CHALK, FORGE and the EDIT sheet shrink to fewer places? Which one sheet (or two) adds,
makes, edits, removes and plans exercises, and what stays of the plan (days, BUILD ME ONE, I HAVE MY OWN)?
Reuse `showChalkSheet` and `showExerciseEdit` where they fit (`CLAUDE.md`).

Include the Buddy hub's planning doors: NEW WORKOUT with PLAN DAY (the PLAN sheet) and JUST TODAY (CHALK), and
EDIT PLAN on the HOME bar (D273), and NO PLAN with MAKE A PLAN and JUST TODAY (D274).

From [One home](02-one-home.md) (D379, D382): the home bar is now only NEXT MOVE | LOG SET, so NEW WORKOUT and
EDIT PLAN need a new place (or go). This ticket also decides whether H7 (KEEP CHANGES / SAVE AS A PLAN DAY?)
stays; if it stays, it opens after FINISH (SAVE).

## Resolution (13 Dec 2026)

Decisions D384–D393 in `docs/decisions.md` (owner, three grilling rounds, an advisor check and a prototype).

- Two exercise sheets: CHALK adds and makes (FORGE is a page inside it); EDIT is the only menu for one exercise
  (variant, SWAP, MOVE EARLIER / LATER, REMOVE, edit or MELT of a forged exercise). CHALK has no REMOVE, the card
  has no trash, the plan has no arrows (D384). After FORGE IT the reveal plays and the sheet closes (D385).
- The day ladder is the plan: the YOUR PLAN sheet goes, and a plan day is edited on its own card (D386). Changes
  on a plan day's card change the plan day at once, also during a session; DISCARD keeps them. H7 KEEP CHANGES /
  SAVE AS A PLAN DAY? goes (D387).
- Doors: a + NEW WORKOUT row at the end of the ladder opens PLAN DAY | JUST TODAY | BACK; it folds during a session
  (D388). BUILD A PLAN shows only with no plan, opens the GEAR rack first when no gear is set; REPLACE YOUR PLAN?
  goes (D389). EDIT PLAN and MAKE A PLAN go (D386).
- One DAY sheet from the pencil on the day line: name, MOVE EARLIER / LATER, REMOVE DAY; on a one-off card only
  SAVE AS PLAN DAY, also during a session; 7-day limit shows PLAN IS FULL (D390). One-off cards never change the
  plan (D391). MELT keeps today's rule and also counts the plan days (D392).
- Words: **Plan** and **Forge** in `GLOSSARY.md`; **One-off workout** now covers LAST TIME. "Move" vs "exercise"
  goes to [Rules and words](06-rules-and-words.md) (D393).
- Effect: exercise sheets 6 → 3 (CHALK, EDIT, DAY): FORGE, YOUR PLAN and H7 go, the day-name sheet merges into
  DAY. The REPLACE dialog goes. FINISH loses the H7 tap. Doors to plan editing: 3 → 0 (edits sit on the card).
- Prototype: `docs/moodboard/simplify/one-exercise-editor.html` (layouts A Sheets / B Inline / C Day list; A picked).
- Implementation notes (advisor): edits write the session and the plan day in one store step; a removed plan day
  with an open session or history falls back to a one-off; "last time" follows the exercise id after a SWAP; phone
  back goes FORGE page → CHALK list → closed, and back during the reveal skips it. No new fog.
