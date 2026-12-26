---
title: Exercise variations
aliases: [Variation fixes]
type: concept
created: 2026-12-16
updated: 2026-12-26
tags: [exercises, data]
sources: [report-variation-fixes, rows-setup-sheets-lessons, launch-cut-lessons, tool-on-card-02-lessons, tool-on-card-03-lessons, tool-on-card-04-lessons, tool-on-card-05-lessons]
---

# Exercise variations

How exercise cards, tools and variants work after the variation fixes (3 Dec 2026).

## Model

- A card is a move (144 cards). A tool is a way to do it (barbell, dumbbell, cable, bodyweight). A variant is a row in assets/exercises/exercises.json (533 rows).
- Each card has a tool order. Each tool has one normal variant.
- rackDefault in lib/game/chalk.dart picks the normal variant of the first ranked tool. No class changes it ([[tool-on-card-05-lessons]]).
- CHALK opens on the rack default. New plan days and quest days use it too, unless it is HARD for the mode.

## Rules to keep

- Row ids never change. tools/frozen_ids.txt makes the build fail on a lost id. Aliases point to real ids, never to another alias.
- Chips show only the rows of the selected tool. A tool change keeps a value only if the new tool has it.
- A name never holds a default value. Name order: position, side, stance, width, hand, tool, attach, load, type, base.
- The build fails on bad mixes (for example one arm on a bar).

> ⚠️ Change (20 Dec 2026): CHALK has no variation chips any more ([[rows-setup-sheets]], ticket 12).
> The lifter does not pick a variation; CHALK adds the rack default. The chip rule is history.

> ⚠️ Change (24 Dec 2026): CHALK is one list under two chip rows ([[launch-cut]]). With a tool chip
> lit, a card adds a variation of that tool. With no tool chip it adds the rack default, as before.
> The gear rack is not in CHALK any more.

> Change (26 Dec 2026): CHALK has no tool chips. The lifter picks the tool on the card. ADD adds the
> variation of that tool that matches the lit focus ([[tool-on-card-02-lessons]]).

> Change (26 Dec 2026): with no pick, a card shows the tool that the lifter used last, from the log,
> the plan and the open page. The rule is in lib/game/picker.dart ([[tool-on-card-03-lessons]]).

> Change (26 Dec 2026): the card order starts with up to 5 movements that the day does not have, then
> the most common. The order is fixed when the sheet opens ([[tool-on-card-04-lessons]]).

## Open

The report lists 26 calls that the plan did not cover. The owner may have answered them since; check the tests.

## Related

- [[tool-on-card-04-lessons]]
- [[decision-log]]
- [[launch-cut]]
- [[launch-cut-lessons]]
- [[flow-tests]]
- [[report-variation-fixes]]
- [[rows-setup-sheets]]
- [[rows-setup-sheets-lessons]]
