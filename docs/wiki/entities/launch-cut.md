---
title: Launch cut
aliases: [Launch cut effort]
type: entity
created: 2026-12-24
updated: 2026-12-26
tags: [launch-cut, map]
sources: [launch-cut-lessons, tool-on-card-01-lessons, tool-on-card-02-lessons, tool-on-card-04-lessons]
---

# Launch cut

The effort of 24 Dec 2026 to make the app simpler before a launch. The mockup is
docs/moodboard/launch-cut/launch-cut.html. The work is on the branch claude/magical-mccarthy-nnyf5b;
it is not on main yet. See [[launch-cut-lessons]].

## Owner calls (24 Dec 2026)

- The setup keeps height, weight and muscle. It gets two arrows beside the class name.
- The Home keeps the drag. It must be more obvious, with no buttons: a grip.
- ADD EXERCISE is version B: one list under two chip rows.
- The plan builder ignores a focus that an older version saved.
- FORGE is hidden (a later call on the same day).

## What was built

- **Setup arrows**: `class-prev` and `class-next` in lib/views/setup.dart, 48 dp each. Also in the LIFTER tab.
- **ADD EXERCISE**: `ChalkChips` in lib/views/chalk.dart. Row 1: ALL, six body parts, JUMP, CARRY, CARDIO.
  Row 2: one chip for each tool, the class tools first. A tool chip only filters. With one lit, a card
  adds a variation of that tool; with none lit it adds the rack default ([[exercise-variations]]).
- **Grip**: `LiftGrip` in lib/views/lift.dart, icon `grip`. It is at the start of each exercise title and
  of the day name. A drag on it lifts at once. A hold on it or on the title lifts after 400 ms.
- **FORGE hidden**: `forgeShown` in lib/views/forge.dart is false. CHALK has no FORGE IT and no pencil on a
  forged card. The page and its tests stay; the FORGE tests set the flag to true.
- **No plan focus**: `buildFreshPlan` passes no focus. The store has no `planFocus`.

> Change (26 Dec 2026): row 1 is now UPPER, LOWER, CORE and FULL BODY, with the muscles of the lit part
> below it. There is no ALL chip ([[tool-on-card-01-lessons]]).

> Change (26 Dec 2026): ADD EXERCISE has no tool chip row. A card with two or more tools has a tool button.
> The class and "my gear" have no effect on the sheet ([[tool-on-card-02-lessons]]).

> Change (26 Dec 2026): ADD EXERCISE puts first up to 5 movements that the day does not have
> ([[tool-on-card-04-lessons]]).

## Side effects

- "My gear" has no control in the picker. Until 26 Dec 2026 the gear rack showed only in BUILD A PLAN when no tool was lit; it is gone ([[plan-builder-removed-lessons]]),
  so the gear is the class gear.

## Open

- The phone check ([[phone-check]]): a cloud session has no phone.
- The whole test suite is not run.

## Related

- [[launch-cut-lessons]]
- [[tool-on-card-01-lessons]]
- [[tool-on-card-02-lessons]]
- [[tool-on-card-04-lessons]]
- [[exercise-variations]]
- [[flow-tests]]
- [[phone-check]]
- [[simplify-effort]]
- [[cloud-session]]
