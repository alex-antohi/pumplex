# Launch cut: what was built and what we learned (24 Dec 2026)

Written by the cloud Claude session that did the work, on the branch `claude/magical-mccarthy-nnyf5b`.

## The effort

- Goal (owner): launch a version; "the app became too complicated"; suggest simplifications.
- Mockup: `docs/moodboard/launch-cut/launch-cut.html` (NOW pictures beside tappable CUT phones, two rounds).
- Owner decisions: keep height, weight and muscle in the setup and add arrows; keep the drag on the Home
  and make it more obvious with no buttons; ADD EXERCISE = version B (two chip rows); ignore the old saved
  focus. Later the same day: hide FORGE, and correct README and GLOSSARY.

## What changed

- Setup (`lib/views/setup.dart`): two 48 dp arrows beside the class name (`class-prev`, `class-next`).
- ADD EXERCISE (`lib/views/chalk.dart`): one list under two chip rows (`ChalkChips`: body part, tool).
  The GEAR and FOCUS fold cards, the body figure and the sideways rows are gone. A tool chip only filters;
  with one lit a card adds a variation of that tool (`_onTool`), else the rack default (D492).
- The gear rack (`GearRack`) lives only in BUILD A PLAN, and only when no tool is lit. "My gear" has no
  other control: it is the class gear.
- The plan focus is gone: `buildFreshPlan` passes no focus, and the store has no `planFocus`. A value under
  `plan_focus_v1` on a phone is not read (`test/day_sheet_test.dart`).
- The grip (`LiftGrip` in `lib/views/lift.dart`, icon `grip`): six dots at the start of an exercise title
  and of the day name. A drag on it lifts at once; a hold on it or on the title lifts after 400 ms.
- FORGE is hidden: `forgeShown` in `lib/views/forge.dart` is false, so CHALK shows no FORGE IT and no pencil
  on a forged card. The page, its rules and its tests stay; the FORGE tests set the flag to true.

## Lessons

- An answer to a design question is not a go-ahead to build. "Version B two rows" chose a mockup version;
  the session built it and the owner was surprised. Ask "build it now?" when the owner only picks a version.
- A filter can also be a setting. The GEAR and FOCUS cards of the old picker filtered the list and also
  fed the plan builder. Before a control is removed, grep every reader of what it writes, and tell the
  owner the side effects before the build, not after.
- The picker list must not be lazy. A `SliverList` broke 36 tests that find a card or FORGE IT off screen.
  The list is a plain Column in a `SingleChildScrollView`; speed on a phone is not measured yet.
- A handle inside a handle: the grip is an immediate-drag `LiftHandle` inside the title's hold handle. Both
  hear the touch, so the engine keeps two recognizers (`_recognizer`, `_gripRecognizer`); the first to win
  lifts. With one recognizer a thumb that stayed still on the grip lifted nothing
  (`test/flows/day_hold_phone_test.dart`, edge-left, found it).
- The grip needs a small slop (1.5 dp): with the phone's slop the list scroll wins a vertical drag.
- New pixel icon: add it to `tools/moodboard/icons.mjs`, run it, and copy the 48 px PNG
  (`docs/moodboard/icons/png/2.0x/<id>.png`) to `assets/icons/`, `2.0x/` and `3.0x/` (all three are 48 px).
- A test of a chip row must use a chip that is on screen at 360 dp: a chip past the right edge takes no tap.

## Open

- The phone check on the owner's PC (a cloud session has no phone).
- The whole test suite is not run.
