# 09: Other days greyed, TODAY button

**What to build:** Plan days other than today show greyed; a TODAY button on the day title row goes back to today (D496, D497). Owner feedback, 15 Dec 2026.

**Blocked by:** 08

**Status:** ready-for-agent

**Spec:** [SPEC.md](SPEC.md)

- [ ] D496: on a plan day page that is not today's (`nextPlanDay`), the exercise cards show at 60% opacity, like the `original` branch (`lib/day_page.dart`, `preview`). The cards still take taps: a set can be logged there. With the first logged set the day is the workout and shows in full colour. Peek pages during a swipe follow the same rule. LAST TIME and + NEW WORKOUT are not greyed.
- [ ] D497: when the open page is not today's, a TODAY button shows at the right end of the day title row (`DayTitleRow`, `lib/views/day_title.dart`). A tap slides to today's page (`DayPagerState.jump`). On today's page and during a workout it does not show. Text: en TODAY, ro AZI.
- [ ] The pages stay in plan order (D485): in a 5-day plan with today on day 3, a swipe to the right shows day 2, then day 1; today is never moved to the front. Add a flow test that proves it.
- [ ] Screen-reader: the TODAY button has the label "Go to today" (ro "Mergi la azi").
- [ ] Write D496 and D497 into `docs/decisions.md` and `docs/product-rules.md` in the same commit (text from the two items above).

**Common to every ticket**
- [ ] Tests first (tdd). Flow tests in `test/flows/` by widget key and visible text, at 360 x 780 and 360 x 791 with real insets (top about 36 dp plus a bottom inset), EN 1.0 and RO 1.6.
- [ ] Old tests are moved to the new behaviour, never weakened. Run touched test files and each flow file one at a time; `flutter analyze lib test` is clean.
- [ ] New texts in en and ro. No joke, tagline or flavour lines.
- [ ] Reuse the app's existing buttons and the title row; no look-alikes. No new package (D26).
- [ ] Tick the boxes, write a short "Built" section, merge into `home-cards` (fetch first, keep both sides' intent), rerun touched tests, push `home-cards`. Never `main`.
