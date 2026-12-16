# 02: Drag a day in the ORDER list

**What to build:** A long press on a row in ORDER lifts it with the held-card look; the other rows slide; the list scrolls at its edges while a row is held; the drop sets the order.

**Blocked by:** 01

**Status:** not started

**Spec:** [SPEC.md](SPEC.md)

- [x] The ORDER list is a `ReorderableListView` (or `SliverReorderableList`) with `ReorderableDelayedDragStartListener` on each row (the trash is not a drag start). No new package (D26).
- [x] The held row has the held-card look through `proxyDecorator`: pink 3 dp border, 1.03 size, the hard shadow, no tilt (D518 style). Its place in the list is an empty spot.
- [x] The drop calls `LogStore.moveDayTo`. The open day stays open. The day squares on Home show the new order.
- [x] The place numbers and the TODAY tag stay with the place, not with the held row (D620).
- [x] While a row is held, the list scrolls at its top and bottom edges (the list's own auto-scroll). The held row stays inside the list: never cut by the screen edge or the bottom inset.
- [x] With 1 plan day there is no drag.
- [x] Reduced motion (`MediaQuery.disableAnimationsOf`): no slide; the drop changes the order at once.
- [x] Write D661 into `docs/decisions.md` and `docs/product-rules.md` in the same commit.
- [x] Phone check, both phones, `com.alex.pumplex` only: 7 and 15 days, a drag to the bottom edge of the list, a drag onto TODAY's place.

**Common to every ticket**
- As in [01](01-order-list.md).
