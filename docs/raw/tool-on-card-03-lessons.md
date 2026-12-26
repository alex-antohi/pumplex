# Tool on the card, ticket 03: lessons (2026-12-26)

Ticket: `docs/tickets/tool-on-card/03-tool-memory.md`. Code: `lib/game/picker.dart`, `lib/views/chalk.dart`.

- A card now shows the tool that the lifter used last. `ToolMemory` in `lib/game/picker.dart` holds the rule. It has no store and no UI.
- `ToolMemory.tool(card, shown, picked:)` gives the shown tool. `ToolMemory.left` gives the tools that the lifter left.
  `cardTool` in `lib/game/chalk.dart` is gone.
- The sheet reads the log, the plan and the open page when it opens and after an add. A store change alone does not read them again.
- "Logged most" counts workouts, over all cards. A tool counts one time in each workout.
- The other plan days come from their saved ids. They are not padded as `questTemplate` pads them.
- "Left" is one set for all cards. The usual tool that it compares with is the first tool of the whole card.
- The open page counts, also with no logged set. A day with an incline dumbbell press shows Dumbbell on Bench Press.
  The old flow test for this moved.
- `lib/views/chalk.dart` has CRLF line ends. A script that replaces text in it must keep them.
