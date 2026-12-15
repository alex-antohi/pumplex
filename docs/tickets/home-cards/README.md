# Home cards tickets

Spec: [SPEC.md](SPEC.md) (D473–D493). Integration branch `home-cards`. Prototype `docs/moodboard/simplify/home-cards.html`.

Order: 01 alone; then 02, 03, 04 in parallel; then 05, 06, 07, 08, 09 one at a time.

| Ticket | Blocked by |
|---|---|
| [01 Prepare the Home code](01-prepare.md) | None (can start immediately) |
| [02 Scene window](02-scene-window.md) | 01 |
| [03 Drag engine](03-drag-engine.md) | 01 |
| [04 Remove the old edit paths](04-remove-edit-paths.md) | 01 |
| [05 Day title row, squares and cards](05-title-row-cards.md) | 02, 04 |
| [06 Day swipe](06-day-swipe.md) | 05 |
| [07 Lift and remove an exercise](07-lift-exercise.md) | 03, 06 |
| [08 Lift and remove a day](08-lift-day.md) | 07 |
| [09 Other days greyed, TODAY button](09-other-days-today.md) | 08 |
