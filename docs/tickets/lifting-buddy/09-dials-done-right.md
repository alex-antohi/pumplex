# 09 Weight dials, done right

Status: done (12 Dec 2026, branch lifting-buddy). Needs owner: no. D237, D240, D241. Source: two Fable advisor reviews of the dials on `lifting-buddy-06` (12 Dec 2026), merged by the manager.

## Why

The owner keeps the two dials, but they must feel well made. The first build reacted only to vertical drags and leaked touches into the card carousel. The quick fix (30° per notch, the dial claims the touch) works, but it still has the weak spots below.

## Layout (360 dp phone, strip inside width 316 dp)

| Part | Width |
|---|---|
| 10 kg dial | 76 dp |
| gap | 4 dp |
| total + LAST | 96 dp |
| gap | 4 dp |
| 2.5 kg dial | 76 dp |
| gap | 8 dp |
| reps slider | 52 dp |

- Strip height stays about 94 dp. The "10" / "2.5" label moves into the face, below the hub.
- Keep two dials. No nested rings and no coarse/fine mode.

## Behaviour

1. **Recognizer.** Replace `_DialDrag` (a PanGestureRecognizer) with a custom `OneSequenceGestureRecognizer` in a `RawGestureDetector`. It tracks ONE pointer only, and it accepts on pointer down (eager win). A second finger on the same dial is ignored.
2. **Hit box.** The dial owns any touch that starts in its box: the dial square plus 4 dp at each side, at full strip height (about 84 × 94 dp). Corners included, because a sweaty thumb lands sloppily. Touches outside the strip still swipe the cards.
3. **Second finger lock.** A shared `ValueNotifier<int> dialsActive`. While it is above 0, `SwipeCarousel` ignores drag ends, so a second finger on the card cannot change the page while a dial is held.
4. **Notch math.** Use a pure `NotchAccumulator`: the angle delta of each event, wrapped to (−π, π], 30° per notch, round-to-nearest with a 0.2 band (first notch at 21°, reverse at 9° back). No notch until the finger has moved 8 dp. Ignore the angle inside a 12 dp radius of the centre. Clockwise is more. No acceleration and no fling.
5. **Live hand.** The hand follows the finger between notches (notch + fraction), through a `ValueNotifier<double>` passed as `repaint:`. It does not rebuild. On release it snaps to the notch in about 60–80 ms, or at once with reduced motion.
6. **Bounds.** Refuse a notch that would go below 0 or above the top. Do not clamp: today 7.5 − 10 gives 0 and loses the 7.5. A refused notch gives no click, and one `heavyImpact` per drag at the wall. Off-grid typed values (61.5) snap to the 2.5 grid on the first dial notch.
7. **Haptics.** One haptic per pointer event, at most:
   - `lightImpact` for a 10 kg notch
   - `selectionClick` for a 2.5 kg notch
   - `mediumImpact` on a carry (7.5 → next ten, or 40 → 37.5) and on landing exactly on LAST
8. **Delta badge.** While dragging, show "+20" or "−2.5" above the total, outside the thumb. It clears on release.
9. **LAST mark.** A hollow ghost tip on each rim at LAST's notch. When the total equals LAST, the LAST line turns lime.
10. **Store cost.** One notify per notch, and save to disk on drag end only. Check that a dial turn does not set `lastMarkAt`.
11. **Paint.** A static face painter (ring, ticks, label) and a hand painter on top, each in a `RepaintBoundary`. Snap the tick ends to the device pixel grid, and use butt caps. Take the face colour from `Pal`, not `Colors.white`.
12. **Accessibility.** A slider `Semantics` with a value ("70 kilograms, step 10") plus increase and decrease.
13. **Tap.** A tap on a dial does nothing. A tap on the total opens the keypad (D101).

## Tests

- Unit tests for `NotchAccumulator`:
  - the wrap across ±180°
  - a wobble of ±0.6 notch gives 0
  - two full turns give 24
  - reverse
- Widget tests:
  - arcs that cross 9 o'clock, a path through the centre, and a start at 3 o'clock
  - a fling that starts on the dial leaves `store.selected` the same; a fling 40 dp above the strip changes it (control)
  - a corner start turns the dial and does not move the page
  - finger 1 holds a dial while finger 2 flings the card: the page stays the same
  - two fingers on one dial: only one counts
  - bounds: at 0, a back notch keeps 0; at 7.5, the big dial back keeps 7.5
- A paint test or golden of one dial at `devicePixelRatio` 3.

## Phone check (OPPO, release build, test data)

1. Change 60 to 82.5 with one thumb in under 3 s, five tries.
2. Ten sloppy turns that start on the dial edges and corners: the card never moves.
3. Ten taps on a dial: the value never changes.
4. Overshoot one notch and correct without lifting: one click back.
5. Three notches on the 10 kg dial give exactly +30.

## Build notes (12 Dec 2026, branch `lifting-buddy`)

- `lib/game/notch.dart`: `NotchAccumulator` (pure; tests in `test/notch_test.dart`). The 0.2 band is the 06 rule (a notch at 0.7 past, back at 0.7 back), so 21° and 9° hold.
- `lib/views/weight_dials.dart`: `DialRecognizer` (a `OneSequenceGestureRecognizer`): it claims every finger that lands in the box on the pointer down; only the first one turns the dial. The hit box is 84 dp wide at the strip row's 88 dp. `dialStep` gives the next weight or null (refused). The live hand is a `ValueNotifier` that repaints only the hand painter; it snaps back in 70 ms (at once with reduced motion). `DialFacePainter` and the hand painter sit in their own `RepaintBoundary`. The face is `Pal.chalk` with night ink (`Pal.on`), in both themes.
- `lib/views/carousel.dart`: `dialsActive`. A swipe that saw a held dial at any point does not count.
- `lib/store.dart`: `setSetLog` no longer sets `lastMarkAt` (a log edit is not a set mark), and it takes `persist: false`. `saveOpenSession()` saves once when the drag ends. The coming set (`setNextSetLog`) is in memory only, as before.
- Tests: `test/dial_gestures_test.dart` (fling, corner, second finger, two fingers on one dial, arcs, bounds; the first two passed before the change, the other four failed), `test/notch_test.dart`, and a "ticket 09" group in `test/weight_dials_test.dart` (haptics, badge, LAST chip and ghost, store cost, semantics, pixel-grid ticks).

Choices (the owner was not asked):

- The reps slider is 52 dp wide, so its number sits over the ruler (24 dp), not beside it. The ruler is 64 dp high (about ±2 notches show). The number's tap box is 52 x 24 dp, under 44 dp: it is only the keypad fallback; the ruler takes the taps and drags.
- An off-grid value goes to the grid in the notch's way: 61.5 + 2.5 = 62.5, 61.5 − 2.5 = 60, 61.5 + 10 = 70.
- A carry is a fine-dial notch that changes the tens (7.5 → 10, 40 → 37.5). One haptic per pointer event: medium (carry or LAST) wins over light or click.
- On LAST, the LAST line becomes a lime chip with night text (lime text alone does not read on the light theme).
- The delta badge is a night chip at the top of the total: lime for +, pink for −.
- The ghost tip is a hollow square in the dial's own colour (pink or lime) at LAST's notch.
- The top stays 999 kg (the old cap).

Phone check (OPPO LRV4L7TSW8T4BECU, 360 x 791 dp, release build, head 3a8a812). The touches were real arcs from `adb shell input motionevent` (not a human thumb), and the values were read from the UI dump after each step:

1. 60 -> 82.5 (two 10 kg notches, one 2.5 kg notch), five tries: 82.5 each time, about 0.5 s each (script speed).
2. Ten sloppy sideways drags that start on the box edges and corners of both dials: the card never moved (always SEATED BARBELL SHOULDER PRESS, 2 / 3). Each drag turned its dial.
3. Ten taps on the dials: 105 stayed 105.
4. Overshoot and correct without lifting (+65°, back to +30°): exactly one notch, 105 -> 107.5.
5. Three notches (90°) on the 10 kg dial: exactly +30 (107.5 -> 137.5).

Seen: when a hand points down (about 6 o'clock), its tip can cover the "10" / "2.5" label under the hub. Shot: `docs/moodboard/lifting-buddy/phone_t09_dials.png`.
