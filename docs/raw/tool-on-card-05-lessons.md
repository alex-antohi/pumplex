# Tool on the card, ticket 05: lessons (2026-12-26)

Ticket: `docs/tickets/tool-on-card/05-class-is-an-outfit.md`. Code: `lib/game/chalk.dart`, `lib/store.dart`, `lib/views/setup.dart`.

- The class is only an outfit. No class has gear. The setup and the LIFTER tab show the class name only.
- `rackDefault(card)` is the usual tool. It takes no class and no list of tools.
- The keys `myGear` and `pickedVariants` of the save have no effect. The backup still reads and writes them.
  The store reads them only to write a backup. Do not delete them: two people have old saves.
- A test limits the gear of the day builder with `catalog:`, not with a filter.
- `test/fixtures/cards.dart` gives all cards in the common order.
- A card title that is too long for one line is scaled down. Its top moves by less than 1 dp; its middle does not.
  A layout test compares the middle.
- With no class gear, a card that no class could do before now opens on its first ranked tool.
