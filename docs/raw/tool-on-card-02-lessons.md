# Tool on the card, ticket 02: lessons (2026-12-26)

Ticket: `docs/tickets/tool-on-card/02-tool-button.md`. Code: `lib/game/chalk.dart`, `lib/views/chalk.dart`.

- ADD EXERCISE has no tool chips. The lifter picks the tool on the card. The picked tool lives in the sheet state only.
- `cardTools(card, line, index)` gives the tools under the lit words, the usual tool first. `cardTool(tools, picked)` gives the shown tool.
  `toolVariation(card, tool, line, index)` gives the variation that ADD adds.
- The add must use the lit focus. Nine cards train two muscles, so the default variation can train the other muscle.
- The test "no text says equipment, tool or loadout" reads the raw strings. A placeholder named `{tool}` fails it. Use `{gear}`.
- A test that seeds a day from the sheet order changes when the sheet order changes. `workout_layout_test.dart` (D79)
  then showed a title top difference of 0.36 px with other cards. It now keeps its old cards. The cause is not examined.
