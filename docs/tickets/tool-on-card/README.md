# ADD EXERCISE: tickets

Spec: [SPEC.md](SPEC.md). Mockup: `docs/moodboard/smart-rows/tool-on-card.html` ("Button on the card", "Two lines").

| # | Ticket | Blocked by | Status |
|---|---|---|---|
| [01](01-focus-rows.md) | Fixed focus row with the muscles below | – | built |
| [02](02-tool-button.md) | Tool button on the card | 01 | built |
| [03](03-tool-memory.md) | The card remembers the tool | 02 | built |
| [04](04-smart-order.md) | Smart order | 03 | built |
| [05](05-class-is-an-outfit.md) | The class is only an outfit | 02 | built |
| [06](06-phone-check.md) | Phone check and lessons | 03, 04 and 05 | open |

- Use one new session for each ticket. Start with 01.
- Tickets 01 to 04 change the same screen, so do them one after the other.
- Ticket 05 can start after 02, but it changes many test files. If 03 or 04 runs at the same time, use separate worktrees.
- Each ticket gives an app that works. The owner merges.
- Start from a branch that has this folder: `claude/smart-order-spec`, or `main` after the merge. Commit only your own files, and push to a branch, never to `main`.
- The spec wins over the mockup. The spec wins over old tests that describe the class gear or the old chip rows.
- If the real exercise list gives another result than a table in the spec, stop and tell the owner. Do not change the table to make a test pass.
