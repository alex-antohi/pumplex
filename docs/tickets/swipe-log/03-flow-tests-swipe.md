# 03: Flow tests log by swipe

**What to build:** The flow tests log sets the way the lifter now does: by a swipe. Behaviour does not change; only the tests move.

**Blocked by:** 02

**Status:** done

**Spec:** [SPEC.md](SPEC.md)

- [x] The shared `logSet()` helper scrolls the open set into view, drags it right about 60% of its width, then settles.
- [x] Each flow file that logs through the bar key moves to the helper (about 10 files). Taps of the bar key for DONE stay until ticket 05.
- [x] Tests that logged a row out of view change: a swipe needs the row in view (D506 drops that path).
- [x] Every flow file passes when run alone.

**Common to every ticket**
- [x] Tests first (tdd). Flow tests in `test/flows/` by widget key and visible text, at 360 x 780 and 360 x 791 with real insets (top about 36 dp plus a bottom inset), EN 1.0 and RO 1.6.
- [x] Old tests are moved to the new behaviour, never weakened. Run touched test files and each flow file one at a time; `flutter analyze lib test` is clean.
- [x] New texts in en and ro. No joke, tagline or flavour lines (owner, 29 Nov 2026).
- [x] Reuse the existing handlers: the LOG SET path, DONE and the set delete in the workout screen. No new package (D26). No `Dismissible` (it commits on a fling).
- [x] `docs/product-rules.md` stays true; any new decision goes into `docs/decisions.md` and `product-rules.md` in the same commit (ask the main session for the D-number).
- [x] Tick the boxes, write a short "Built" section, merge into `swipe-log` (fetch first, keep both sides' intent), rerun touched tests, push `swipe-log`. Never `main`.

## Built (16 Dec 2026)

- `logSet(t, {settle})` in `test/flows/support.dart`: the reps first when the open row shows '—', then `swipeOpenSet` (60% of the row width, scrolled into view first), the lift, and [settle] frames of 50 ms (default 20; 4, 2 or 0 where a test looks at a burst as it starts). It fails when no open set has a swipe row, so a test can no longer "log" with nothing open.
- `tapDone(t)`: the bar's DONE (an edit, or a logged set opened again). It stays until ticket 05.
- Moved to `logSet`: home, owner_rules, phone_r4, setup and xp (they tapped `dialogue-done` to log). Moved to `tapDone`: the DONE taps in home and logged_sets.
- Bar taps that stay until 07: the "LOG SET is off" checks with no open row (home, other_days), and ticket 02's own file `swipe_log_test.dart`.
- Changed tests:
  - home "an open row scrolled out of view comes back to be swiped": a swipe needs the row in view (D506), so `logSet` scrolls it back.
  - home "the scene and the lifter never move" and phone_r1 "FINISH shows whole": they logged 3 and 6 times, but with D505 only 2 rows open; the extra bar taps did nothing. They now log while a row is open.
  - phone_r1 `squats()`: another day opens no row until a tap (D501); the test taps squat's row before the swipe.
  - phone_r1 "a deleted set line follows a language change": it failed before this ticket too (with the bar). The second set is bench's (D505), so the counts after the trash are squat 0, bench 1.
  - owner_rules "an old set with no reps": a swipe on the '—' row logs nothing.
- No new decision; no `lib/` change.
