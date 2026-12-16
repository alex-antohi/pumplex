# Swipe to log tickets

Spec: [SPEC.md](SPEC.md) (D506–D517). Integration branch `swipe-log`, cut from `mockup/set-logging` (or from main once that branch is merged). Prototype `docs/moodboard/set-logging/index.html`, option C.

Expand, migrate, contract: LOG SET keeps working until ticket 07, so the tests stay green at each step.

Order: 01; then 02; then 03 and 04 in parallel; then 05 and 06 in parallel; then 07.

| Ticket | Blocked by |
|---|---|
| [01 Swipe row and phone edge test](01-swipe-row.md) | None (can start immediately) |
| [02 Swipe to log the open set](02-swipe-to-log.md) | 01 |
| [03 Flow tests log by swipe](03-flow-tests-swipe.md) | 02 |
| [04 Other tests log by swipe](04-other-tests-swipe.md) | 02 |
| [05 DONE and delete swipes, set trash goes](05-done-delete-swipes.md) | 03, 04 |
| [06 The nudge](06-nudge.md) | 03 |
| [07 The bottom bar goes](07-bar-goes.md) | 05, 06 |
