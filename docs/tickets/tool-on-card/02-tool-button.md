# 02: Tool button on the card

**What to build:** Each card with two or more tools has a tool button beside the add button. The lifter opens it, picks DUMBBELL, and adds the dumbbell variation. The same exercise can go into the day a second time with another tool. The tool chip row goes away.

**Blocked by:** 01

**Status:** ready-for-agent

**Spec:** [SPEC.md](SPEC.md), part 2. Mockup: `docs/moodboard/smart-rows/tool-on-card.html`.

- [ ] The button shows the icon, the name and a small arrow. A tap opens the tools of this exercise inside the card, the usual tool first. A tap on a tool picks it and closes the list. One card is open at a time.
- [ ] A card with one tool has no tool button. A made-up variant gives no tool.
- [ ] With a focus lit, the card shows only the tools of the variations that match it.
- [ ] A card shows the picked tool, else the usual tool: the first ranked tool that the card shows now. (Ticket 03 adds the memory.)
- [ ] An add gives the normal variation of the shown tool that matches the focus; if there is none, the first real variation of that tool that matches, in card order.
- [ ] IN TODAY is for one variation. The tool button stays, and another tool brings the add button back. A test adds the same exercise with two tools.
- [ ] A full day shows its text as now, with no tool button.
- [ ] A picked tool that is not added is forgotten when the sheet closes.
- [ ] The tool chip row is gone. The list is the most common first, then by name. The class and "my gear" have no effect on the sheet, and the hidden "my gear" value for screen readers is gone.
- [ ] A screen reader hears the tool, its exercise, and if the list is open. The tap area is at least 44 dp, as the add button.
- [ ] Reuse the tool icons and the add button of the card. Write the new texts in both languages, with no joke or hint lines.

**Common to every ticket** (see [README.md](README.md))
- [ ] Tests first. An old test that describes the old behaviour moves with this ticket. Do not weaken other tests.
- [ ] 360 dp, both languages, text size 1.0 and 1.6: nothing is cut and nothing overflows.
- [ ] Only the touched test files run and pass. `flutter analyze lib test` is clean.
- [ ] The boxes are ticked and a short "Built" section says what changed and what is not checked.
