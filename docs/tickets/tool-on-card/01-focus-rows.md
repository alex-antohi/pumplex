# 01: Fixed focus row with the muscles below

**What to build:** ADD EXERCISE opens with four equal chips: UPPER, LOWER, CORE and FULL BODY. They never change place. A tap on a part shows its cards, and its muscles in a second row. A tap on BICEPS shows only biceps cards. The tool chip row stays below for now; ticket 02 takes it away.

**Blocked by:** None (can start immediately)

**Status:** built 26 Dec 2026; the phone check is in ticket 06

**Spec:** [SPEC.md](SPEC.md), part 1. Mockup: `docs/moodboard/smart-rows/tool-on-card.html`.

- [x] No part is lit when the sheet opens, and all cards show. There is no ALL chip: a tap on the lit part puts it out.
- [x] Row 2 has the muscles of the table in spec part 1, at most three in a line. CORE has no row 2. With large text a line can have two chips.
- [x] A tap on another part puts out the muscle. A tap on the lit muscle shows the whole part.
- [x] Row 1 has the same place before and after each tap. A tap on a muscle moves no chip.
- [x] A card matches when one of its variations trains the lit part or muscle. A jump, carry or cardio exercise is in FULL BODY only.
- [x] A test on the real exercise list holds the number of cards for each chip in the table. Each of the 144 cards is in at least one part. Each card of a part with a row 2 is in at least one of its muscles.
- [x] The list starts at the top after a chip tap. DONE and a new visit start with no lit chip.
- [x] A screen reader hears the name of each chip and if it is lit. The chip tap area stays 48 dp.
- [x] Reuse the chip of the sheet. The old search words keep working where FORGE (hidden) uses them.

**Common to every ticket** (see [README.md](README.md))
- [x] Tests first. An old test that describes the old behaviour moves with this ticket. Do not weaken other tests.
- [x] 360 dp, both languages, text size 1.0 and 1.6: nothing is cut and nothing overflows.
- [x] Only the touched test files run and pass. `flutter analyze lib test` is clean.
- [x] The boxes are ticked and a short "Built" section says what changed and what is not checked.

## Built

- Row 1 has UPPER, LOWER, CORE and FULL BODY. The ALL chip and the old body chips are gone.
- The lit part shows its muscles: three chips in a line, or two when a word does not fit.
- The search has new `focus.<id>` words (`chalkFocus` in `lib/game/chalk.dart`). The old words stay.
- FORGE (hidden) gets the old words for the lit chips (`chalkOldWords`).
- The card counts on the real list are the same as the spec table. A test holds them.
- The tool chip row stays below until ticket 02.

**Not checked:**

- No check on a phone and no TalkBack check (ticket 06).
- The full test suite did not run.
- With a muscle lit, ADD TO TODAY still adds the gear's default variation. Nine cards train two muscles,
  so the added variation can be for the other muscle. Ticket 02 changes what is added.
