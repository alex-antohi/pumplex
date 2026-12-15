# 06: Day swipe

**What to build:** The day pages follow the finger (D482, D485).

**Blocked by:** 05

**Status:** built

**Spec:** [SPEC.md](SPEC.md)

- [x] The pages follow the finger; release snaps to the page more than half in view, or one page on after a fast flick.
- [x] No wrap-around: a pull past the first day or + NEW WORKOUT bounces back.
- [x] Pages follow the plan order, then + NEW WORKOUT; the Home opens on today's page; today stays the day after the last trained one (D124).
- [x] A day opens only when the swipe settles; a half swipe keeps the draft. Neighbour pages take no taps.
- [x] The lock from the first set to SAVE or DISCARD stays (D448). A sideways slip on a held +/- button does not drag the page.
- [x] The title row's name slides with its page; the squares stay.

**Common to every ticket**
- [x] Tests first (tdd). Flow tests in `test/flows/` by widget key and visible text, at 360 x 780 and 360 x 791 with real insets (top about 36 dp plus a bottom inset), EN 1.0 and RO 1.6.
- [x] Old tests are moved to the new behaviour, never weakened. Run touched test files and each flow file one at a time; `flutter analyze lib test` is clean.
- [x] New texts in en and ro. No joke, tagline or flavour lines. On-screen word REMOVE (D414).
- [x] Reuse: `showChalkSheet`, the DAY sheet, `PxIcon('trash')`, the shared confirm dialog. No new package (D26).
- [x] `docs/product-rules.md` stays true; any new decision goes into `docs/decisions.md` and `product-rules.md` in the same commit (ask the main session for the D-number).
- [x] Tick the boxes, write a short "Built" section, merge into `home-cards` (fetch first, keep both sides' intent), rerun touched tests, push `home-cards`. Never `main`.

## Built

**Pager** (`lib/views/day_pager.dart`): `DayPager` is now a `PageView`, with its own snap physics (`pageSnapping: false`) on bounce physics: the page more than half in view, or one page on after a flick; the two ends bounce; no wrap-around. The page of the open day is the live list (key `exercise-list`, same children as before). The pages beside it are peeks (`peek:`, built by `_peek` in `workout.dart` from `store.cardsOf`), inside `IgnorePointer` and `ExcludeSemantics`. At rest only the open page is built, so no key is doubled.
- A day opens only when the swipe settles (`ScrollEndNotification`, then `openCard`). A half swipe and a fall back open nothing: the draft stays.
- `pagesOf(store)`: all `dayPages` before the first set, only the open page in a workout (no scroll). `DayPagerState.jump(i)` (square tap) animates 240 ms, then opens. A new set of pages gets a new page view (keyed by its pages) that starts on the open one.
- Held button: `StepButton.held` is true while a +/- button repeats. The pager is locked then, so a sideways slip does not drag the page.
- Reduced motion (D486): the page follows the finger and settles at once (`_StillPhysics`); the square tap jumps.
- `ExerciseCard` got `ids:` for the counter of a peek card.

**Order** (D485): `store.dayPages` is the plan order, then + NEW WORKOUT (it was today's first, wrapping). The Home opens on today's page (`nextPlanDay`, unchanged: the day after the last trained one in plan order, so a day move or delete can change it). Unnamed days take their name from their place (`planDayLabel`, unchanged).

**Title row**: `DayTitleRow(position:)` takes the place of the pages (`ValueNotifier` in the Workout view). While the pages move, the names of the two pages in view slide with them in a clip; the squares stay. At rest it is the same single name (keys `day-title`, `day-progress`).

**Tests:** new `test/flows/day_swipe_test.dart` (EN 1.0 and RO 1.6, 360 x 780 and 360 x 791 with insets: follow, fall back, snap by position, flick, ends, order and today after a move or delete, neighbour pages take no tap, lock, held button, reduced motion). `test/day_pages_test.dart` and `test/flows/plan_test.dart` moved to the new order and the ends (the wrap-around tests are gone; a full plan reaches + NEW WORKOUT by swiping past the last day).

**Open**
- Not tried on a phone or emulator. The finger feel (bounce, snap speed) is only tested with the test gestures.
- A peek page shows its cards as they open, with no set rows of the open day, and its progress is `0/n`.
- A new page view is made when the pages change (a day added, removed or moved; a workout begins or ends): the list of the open day starts at the top then.
