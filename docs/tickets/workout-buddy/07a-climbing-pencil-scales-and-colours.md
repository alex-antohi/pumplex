---
title: Climbing pencil: grade scale and gym colour map
labels: [wayfinder:prototype]
status: closed
assignee: wb-07a
parent: MAP.md
blocked_by:
  - 07-climbing-active-workout.md
---

# Climbing pencil: grade scale and gym colour map

## Question

What does the pencil on a climbing card open (D278), with one hand: the scale choice per kind, and the edit of the one gym colour map (which colours, their order, their V bands, colour names for colour-blind players)? What happens to an open climb when the scale changes? Reuse the exercise edit sheet's parts (`ExerciseEditSheet`, `showBrutalSheet`, `PickChip`); no look-alikes. A mockup page in `docs/moodboard/workout-buddy/07a-climbing-pencil/` first.

## Resolution (13 Dec 2026)

Owner answers on the mockup `docs/moodboard/workout-buddy/07a-climb-scales/`. Decisions D324–D326.

- The pencil: one sheet per card with SCALE chips. Routes French or YDS; boulders and gym boulders V or Font (D324).
- No gym colours at all (owner: "no colours just the grade"). So no colour map, order, bands or colour names, and no colour-blind question (D325).
- A scale change keeps the open climb; only its label changes (D326).

For the spec:

- Do not build the colour parts of ticket 07 (its resolution, its mockup frame "Q4 · GYM COLOURS") or the `gym_colour` scale of ticket 04's research.
- Three cards stay (D276).
- Reused widgets: `showBrutalSheet`, `PickChip`, the DONE button of the EDIT sheet (`BrutalButton`), `PxIcon('edit')`.
- For ticket 09: there is no `gym_colour` scale. The gym id of ticket 07's climb row has no use in v1; ticket 09 decides if it stays.
