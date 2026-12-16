# Day order list tickets

Spec: [SPEC.md](SPEC.md) (proposed D660–D664). Prototype `docs/moodboard/day-reorder/index.html`, option B (owner pick, 16 Dec 2026).

Expand, migrate, contract: the day lift keeps working until ticket 03, so the tests stay green at each step.

Order: 01, then 02, then 03.

| Ticket | Blocked by |
|---|---|
| [01 ORDER list in the DAY sheet (tap only)](01-order-list.md) | None (can start immediately) |
| [02 Drag a day in the ORDER list](02-drag-in-list.md) | 01 |
| [03 The day lift and the day grid go](03-lift-goes.md) | 02 |
