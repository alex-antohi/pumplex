# 02: Tool button on the card

**What to build:** Each card with two or more tools has a tool button beside the add button. The lifter opens it, picks DUMBBELL, and adds the dumbbell variation. The same exercise can go into the day a second time with another tool. The tool chip row goes away.

**Blocked by:** 01

**Status:** built

**Spec:** [SPEC.md](SPEC.md), part 2. Mockup: `docs/moodboard/smart-rows/tool-on-card.html`.

- [x] The button shows the icon, the name and a small arrow. A tap opens the tools of this exercise inside the card, the usual tool first. A tap on a tool picks it and closes the list. One card is open at a time.
- [x] A card with one tool has no tool button. A made-up variant gives no tool.
- [x] With a focus lit, the card shows only the tools of the variations that match it.
- [x] A card shows the picked tool, else the usual tool: the first ranked tool that the card shows now. (Ticket 03 adds the memory.)
- [x] An add gives the normal variation of the shown tool that matches the focus; if there is none, the first real variation of that tool that matches, in card order.
- [x] IN TODAY is for one variation. The tool button stays, and another tool brings the add button back. A test adds the same exercise with two tools.
- [x] A full day shows its text as now, with no tool button.
- [x] A picked tool that is not added is forgotten when the sheet closes.
- [x] The tool chip row is gone. The list is the most common first, then by name. The class and "my gear" have no effect on the sheet, and the hidden "my gear" value for screen readers is gone.
- [x] A screen reader hears the tool, its exercise, and if the list is open. The tap area is at least 44 dp, as the add button.
- [x] Reuse the tool icons and the add button of the card. Write the new texts in both languages, with no joke or hint lines.

**Common to every ticket** (see [README.md](README.md))
- [x] Tests first. An old test that describes the old behaviour moves with this ticket. Do not weaken other tests.
- [x] 360 dp, both languages, text size 1.0 and 1.6: nothing is cut and nothing overflows.
- [x] Only the touched test files run and pass. `flutter analyze lib test` is clean.
- [x] The boxes are ticked and a short "Built" section says what changed and what is not checked.

## Built

- A card with two or more tools has a tool button beside ADD. The list opens inside the card. One card is open at a time.
- `cardTools`, `cardTool` and `toolVariation` in `lib/game/chalk.dart` decide the tools, the shown tool and the added variation.
  Ticket 03 changes the inside of `cardTool`.
- The added variation now matches the lit focus. A test adds the bench press with CHEST and with ARMS.
- The picked tool is state of the sheet only. Nothing goes to the store or to disk.
- The tool chip row, its `no tool` line and the hidden "my gear" screen reader value are gone.
- `chalkCards` orders by rank, then by name. The class and "my gear" have no effect.
- `rackOrder`, `classGear`, `MyGear`, `toggleGear` and `ChalkIndex.search(lit:)` stay until ticket 05.
- A new word `chalk.toolButton` in English and Romanian.
- `test/workout_layout_test.dart` now asks the index for its cards with the class gear first, as before.
  The test keeps the same 40 cards.

**Not checked:**

- No check on a phone and no TalkBack check (ticket 06).
- The full test suite did not run.

