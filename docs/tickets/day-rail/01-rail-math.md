# 01: Rail math

**What to build:** Pure functions for the **Day rail**, unit-tested, with no screen change: where each day sits in the rail, how the empty spot moves under the finger, and where the day squares window starts. They are the base for tickets 02, 03 and 06.

**Blocked by:** None (can start immediately)

**Status:** done

**Spec:** [SPEC.md](SPEC.md). Mockup: `docs/moodboard/day-strip/index.html`, demo A.

- [x] `railSlots`: for a plan of `count` days on a screen width: the place width and the x of each slot. 6 or more days: 5 places of 64 dp (on 360 dp), 6 dp gaps, 8 dp side padding (D528). 5 or fewer: all days fit, wider below 5 (D533).
- [x] `railStep`: for the slot under the finger, the spot and the count (sliding rail, 6+ days): no move over the middle slot, one place toward the side every 380 ms over an inner side slot, every 200 ms over an outer side slot; the spot stops at the first and the last place (D528, D534).
- [x] The direct rule (5 or fewer days): the place under the finger, with 8 dp of hysteresis at the line between two places (D533).
- [x] The squares window: `start = clamp(start, fill - 6, fill)` in squares, with `fill` the page position (a fraction during a swipe) (spec, D532).
- [x] Unit tests next to the existing lift math tests: 1, 2, 4, 5, 6 and 12 days; each slot; both ends; the hysteresis both ways; the window for the first, a middle and the last day.

**Common to every ticket**
- [x] Tests first (tdd). Flow tests in `test/flows/` by widget key and visible text, at 360 x 780 and 360 x 791 with real insets, EN 1.0 and RO 1.6.
- [x] The card drag does not change (D518, D519, D522): its tests pass unchanged. Old day tests move to the new behaviour, never weakened.
- [x] Run only the touched test files (repo CLAUDE.md); `flutter analyze lib test` is clean; `graphify.exe update .` after code changes.
- [x] New texts in en and ro. No joke, tagline or flavour lines, and no hint text in the rail.
- [x] Reuse the app's parts: the lift engine (`LiftList`), the trash target and its REMOVE THIS DAY? question, the store's move-day and remove-day changes, `PxIcon`. No look-alikes, no new package (D26).
- [x] `docs/product-rules.md` stays true; a new decision goes into `docs/decisions.md` and `product-rules.md` in the same commit (ask the main session for the D-number; next free D539 on 15 Dec 2026).
- [x] Work on branch `lift-feel` (or a branch from it); commit and push it. Never `main`, never the main checkout's branch `mockup/set-logging`. Tick the boxes and write a short "Built" section.

## Built

In `lib/views/lift.dart`, after the index maths: `railSlots` (with `RailSlots`), `railPeriod` (380 ms inner, 200 ms outer, none in the middle), `railStep`, `railDirect` (8 dp hysteresis) and `railWindow`. The timer itself is for ticket 03. Tests are in `test/lift_math_test.dart` (group names start with `railSlots`, `railStep`, `railDirect`, `railWindow`). Card drag code is unchanged. No new decision. Flow tests, strings and the phone check come with the screen tickets (no screen change here).
