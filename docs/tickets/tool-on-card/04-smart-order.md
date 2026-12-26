# 04: Smart order

**What to build:** The list starts with up to 5 cards for movements that the day does not have. After Bench Press, the next visit starts with Shoulder Press, Dip, Lateral Raise, Fly and Plank. A complete day and a first day show the usual list.

**Blocked by:** 03

**Status:** built

**Spec:** [SPEC.md](SPEC.md), part 4 and 7. Mockup: `docs/moodboard/smart-rows/tool-on-card.html`.

- [x] The missing movements are fixed when the sheet opens, with the existing day kind rule and only the first 8 patterns of that kind. An empty page uses the core patterns that the other plan days do not have.
- [x] The lead cards follow spec part 4: the most common card for each missing pattern that matches the lit chips, rank 60 or better, no tool that the lifter left, at most 5.
- [x] A test on the real exercise list holds each row of the table in spec part 4.
- [x] A complete leg day (Squat, Romanian Deadlift, Lunge, Calf Raise, Leg Curl, Crunch) has no lead cards.
- [x] An add moves no card. The sheet keeps the order in its own state, because it draws again at each change of the store. A tool name can change.
- [x] A chip makes the lead cards again from the same missing movements. A new visit makes a new order.
- [x] No card is lost or doubled, with each chip.
- [x] The lead cards look like the other cards: no label and no colour. (The lime in the mockup is only an aid.)

**Common to every ticket** (see [README.md](README.md))
- [x] Tests first. An old test that describes the old behaviour moves with this ticket. Do not weaken other tests.
- [x] 360 dp, both languages, text size 1.0 and 1.6: nothing is cut and nothing overflows.
- [x] Only the touched test files run and pass. `flutter analyze lib test` is clean.
- [x] The boxes are ticked and a short "Built" section says what changed and what is not checked.

## Built

- `SmartOrder` in `lib/game/picker.dart` gives the missing movements, the lead cards and the card order.
  It has no store and no UI.
- The sheet makes it when it opens, from the memory, the page and the other plan days of that moment.
- The real exercise list gives each row of the table in spec part 4.
- The lead cards are the usual card widget, so they have no label and no colour.
- `store.chalkCards` is the common order only. The app no longer calls it; tests use it.
- No old test had to move.
- Nothing new is saved.

**Not checked:**

- No check on a phone and no TalkBack check (ticket 06).
- The full test suite did not run. The test files that open ADD EXERCISE ran.
