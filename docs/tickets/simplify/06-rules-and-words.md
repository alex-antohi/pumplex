---
title: Rules and words
labels: [wayfinder:grilling]
status: closed
assignee: claude (grilling)
parent: MAP.md
blocked_by:
  - 01-baseline-numbers.md
---

# Rules and words

## Question

Which game rules and player words can go or merge without losing the fun? Review the XP bonuses (first set,
first 10 sets, critical sets), the 6 difficulty modes, level titles and mark colours, the recap card, and the
button and tag words. The core stays (XP bursts, critical sets, levels and titles); only the number of rules
inside it is open.

From [One exercise editor](03-one-exercise-editor.md) (D393): pick one word for "move" vs "exercise" (the UI uses both).

## Resolution (13 Dec 2026)

Decisions D406–D415 in `docs/decisions.md`. The owner said "yes to all" to the recommended answers in one round
(relayed by the map session). That yes includes the remark sets and stands as the OK on this summary.

- XP rules 11 → 5. Every set gives 10 XP in every mode. The mode rate, the hidden exercise score cap and the
  loaded rule go, which fixes baseline defects 1 and 2 (D406). The 10-set cap stays, and past the cap the burst is
  only "+1 SET" (D407). FIRST SET! (+50), CRITICAL! (8%, ×3) and the XP take-back stay. A test must check
  the removal of a set in the middle first (D408).
- The 6 modes stay, but they only shape the plan. "A workout keeps its mode" goes, and DIFFICULTY becomes MODE (D409).
  Cutting to 3 modes was not chosen.
- Levels: mark colours open only on title levels (SKY 5 → 6) (D410). The LEVEL card becomes a burst with no tap,
  and SEE IT goes (D411). The 19 dead joke keys go and the 5 `levelup.*` lines stay. "Sweat Rookie" becomes "Gym Rookie".
  The recap card was already gone, so its dead code goes (D412).
- Words, one per meaning: **exercise** (NEXT MOVE → NEXT; "move" only as a verb), **variant** (D413); **workout**
  on screen, with SESSIONS → WORKOUTS on the profile, which changes D399's tab word; REMOVE / DELETE / MELT / UNDO
  each for one job (D414); **gear**, **mode**, **character**, **forge** (D415). New terms are in `GLOSSARY.md`.
- Effect: rules about 71 → 64, the level-up tap goes, and 8 groups of two-words-for-one-thing go.
- Prototype: `docs/moodboard/simplify/rules-and-words.html` (bursts, the mode card, before / after words).
- Graduated fog: [Save format](11-save-format.md). XP no longer depends on the mode or a score, so a set's XP
  follows from the set alone.
- Not decided here: the exact i18n key changes (ticket "i18n strings and tests" fog, which graduates with the spec).
