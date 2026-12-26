# Tool on the card, ticket 04: lessons (2026-12-26)

Ticket: `docs/tickets/tool-on-card/04-smart-order.md`. Code: `lib/game/picker.dart`, `lib/views/chalk.dart`.

- ADD EXERCISE now shows up to 5 lead cards first: movements that the day does not have. Then the common order.
- `SmartOrder` in `lib/game/picker.dart` holds the rule. It has no store and no UI.
- The sheet makes `SmartOrder` when it opens. It holds the memory and the missing movements of that moment.
  So an add moves no card. The tool names still change, because the sheet reads a new memory after an add.
- A chip makes the lead cards again from the same missing movements.
- With exercises on the page, only the first 8 patterns of the day kind count. The core patterns of an empty page have no cut.
- A lead card has no label and no colour.
- The real exercise list gives each row of the table in spec part 4.
- A card does not lead when it shows a tool that the lifter left. Example: with machine and ball left, Leg Curl does not lead.
- `store.chalkCards` is the common order only. Only tests call it.
