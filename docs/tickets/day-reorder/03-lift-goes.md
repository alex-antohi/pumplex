# 03: The day lift and the day grid go

**What to build:** A long press on the day name opens the DAY sheet, as a tap does. The day lift, the Day rail and the day grid are removed with their tests. The card drag on Home does not change.

**Blocked by:** 02

**Status:** not started

**Spec:** [SPEC.md](SPEC.md)

- [ ] `day_title.dart`: no `LiftHandle` on the day name (`_handle`); a long press calls the same `onName` as a tap. The name's semantics keep only the tap (the move and remove actions now live on the ORDER rows).
- [ ] Remove the day part of the lift in `lib/views/lift.dart` and `lib/views/workout.dart` (`liftIndex` for days, day trash target) and `lib/views/day_rail.dart` with the grid. Keep the card drag (D518–D522) and the card trash.
- [ ] Remove or move the tests of the day lift, the Day rail and the grid. Every behaviour that stays (order, remove, TODAY) has a test in the ORDER list.
- [ ] Update `docs/product-rules.md`: the long "A long press on the day name lifts the day" line is replaced by the ORDER list rules. In `docs/decisions.md`, mark D528–D530, D533–D536, D621–D624, D650, D655–D657 as replaced by D660–D664 (D620, D531, D532, D537, D538, D658 stay).
- [ ] `graphify.exe update .` after the code change.
- [ ] Phone check, both phones: a long press on the day name opens the DAY sheet; a sideways swipe still changes the day page.

**Common to every ticket**
- As in [01](01-order-list.md).
