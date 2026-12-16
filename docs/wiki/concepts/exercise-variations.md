---
title: Exercise variations
aliases: [Variation fixes]
type: concept
created: 2026-12-16
updated: 2026-12-16
tags: [exercises, data]
sources: [report-variation-fixes]
---

# Exercise variations

How exercise cards, tools and variants work after the variation fixes (3 Dec 2026).

## Model

- A card is a move (144 cards). A tool is a way to do it (barbell, dumbbell, cable, bodyweight). A variant is a row in assets/exercises/exercises.json (533 rows).
- Each card has a tool order. Each tool has one normal variant.
- rackDefault in lib/game/chalk.dart picks the normal variant of the first ranked tool that the class has lit, else the first tool.
- CHALK opens on the rack default. New plan days and quest days use it too, unless it is HARD for the mode.

## Rules to keep

- Row ids never change. tools/frozen_ids.txt makes the build fail on a lost id. Aliases point to real ids, never to another alias.
- Chips show only the rows of the selected tool. A tool change keeps a value only if the new tool has it.
- A name never holds a default value. Name order: position, side, stance, width, hand, tool, attach, load, type, base.
- The build fails on bad mixes (for example one arm on a bar).

## Open

The report lists 26 calls that the plan did not cover. The owner may have answered them since; check docs/decisions.md.

## Related

- [[decision-log]]
- [[flow-tests]]
- [[report-variation-fixes]]
