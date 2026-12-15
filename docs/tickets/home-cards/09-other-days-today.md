# 09: Other days greyed, TODAY button

**What to build:** Plan days other than today show greyed; a TODAY button on the day title row goes back to today (D496, D497). Owner feedback, 15 Dec 2026.

**Blocked by:** 08

**Status:** done

**Spec:** [SPEC.md](SPEC.md)

- [x] D496: on a plan day page that is not today's (`nextPlanDay`), the exercise cards show at 60% opacity, like the `original` branch (`lib/day_page.dart`, `preview`). The cards still take taps: a set can be logged there. With the first logged set the day is the workout and shows in full colour. Peek pages during a swipe follow the same rule. LAST TIME and + NEW WORKOUT are not greyed.
- [x] D497: when the open page is not today's, a TODAY button shows at the right end of the day title row (`DayTitleRow`, `lib/views/day_title.dart`). A tap slides to today's page (`DayPagerState.jump`). On today's page and during a workout it does not show. Text: en TODAY, ro AZI.
- [x] The pages stay in plan order (D485): in a 5-day plan with today on day 3, a swipe to the right shows day 2, then day 1; today is never moved to the front. Add a flow test that proves it.
- [x] Screen-reader: the TODAY button has the label "Go to today" (ro "Mergi la azi").
- [x] Write D496 and D497 into `docs/decisions.md` and `docs/product-rules.md` in the same commit (text from the two items above).

**Common to every ticket**
- [x] Tests first (tdd). Flow tests in `test/flows/` by widget key and visible text, at 360 x 780 and 360 x 791 with real insets (top about 36 dp plus a bottom inset), EN 1.0 and RO 1.6.
- [x] Old tests are moved to the new behaviour, never weakened. Run touched test files and each flow file one at a time; `flutter analyze lib test` is clean.
- [x] New texts in en and ro. No joke, tagline or flavour lines.
- [x] Reuse the app's existing buttons and the title row; no look-alikes. No new package (D26).
- [x] Tick the boxes, write a short "Built" section, merge into `home-cards` (fetch first, keep both sides' intent), rerun touched tests, push `home-cards`. Never `main`.

## Built

- **Grey** (`workout.dart`): `_dim(key)` is true for a plan day that is not `nextPlanDay`, before the first set. `_greyed` wraps each exercise card in `Opacity(0.6)` on the open page (`_card`) and in `_peek`, so peeks and the lifted day row (`_dayPage`) follow. The end block is not wrapped. Taps still work.
- **TODAY** (`day_title.dart`): `DayTitleRow(onToday:)`. Key `today-button`, a small `BrutalButton` in a `Semantics` ("Go to today"), outside the name `Expanded` (the lift handle). Text at most 1.0x so it stays small; it never grows past the 44 dp row. `_goToday` calls `DayPagerState.jump` to `nextPlanDay`. Hidden on today's page, in a workout and with no plan. New texts `day.today`, `day.goToday` (en, ro).
- **Crowded row:** with 6 or 7 squares and the button, the progress ("0/n") is hidden (RO at 1.6 left the name 0 wide). The name then shrinks to fit.
- **Tests:** new `test/flows/other_days_test.dart` (5-day plan, today d3: swipe right shows day 2 then day 1; grey 60%; button, tap, label; a tap logs a set and the workout is full colour; + NEW WORKOUT not greyed; peek greyed; EN 1.0 and RO 1.6, 360 x 780 and 791). No old test needed changes.
- **Open:** not tried on a phone or emulator. At 7 days with RO 1.6 the name is very small next to the button.
