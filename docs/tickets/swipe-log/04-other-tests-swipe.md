# 04: Other tests log by swipe

**What to build:** The tests outside the flow folder log sets by a swipe too. Behaviour does not change; only the tests move. Runs beside ticket 03 (different files).

**Blocked by:** 02

**Status:** done

**Spec:** [SPEC.md](SPEC.md)

- [x] Each test file outside `test/flows/` that logs through the bar key moves to a swipe on the open set (about 22 files). A small shared helper for them is fine.
- [x] Taps of the bar key for DONE stay until ticket 05; tests of the bar widget itself stay until ticket 07.
- [x] The bursts test that checks the LEVEL card against LOG SET also checks it against the open set (D411).
- [x] Every touched file passes.

**Common to every ticket**
- [x] Tests first (tdd). Flow tests in `test/flows/` by widget key and visible text, at 360 x 780 and 360 x 791 with real insets (top about 36 dp plus a bottom inset), EN 1.0 and RO 1.6.
- [x] Old tests are moved to the new behaviour, never weakened. Run touched test files and each flow file one at a time; `flutter analyze lib test` is clean.
- [x] New texts in en and ro. No joke, tagline or flavour lines (owner, 29 Nov 2026).
- [x] Reuse the existing handlers: the LOG SET path, DONE and the set delete in the workout screen. No new package (D26). No `Dismissible` (it commits on a fling).
- [x] `docs/product-rules.md` stays true; any new decision goes into `docs/decisions.md` and `product-rules.md` in the same commit (ask the main session for the D-number).
- [x] Tick the boxes, write a short "Built" section, merge into `swipe-log` (fetch first, keep both sides' intent), rerun touched tests, push `swipe-log`. Never `main`.

## Built (16 Dec 2026)

- New helper `test/swipe_log.dart`: `swipeLog(t, {settle})` = `setReps` + `swipeOpenSet` (from `test/flows/support.dart`, by import). `settle: false` lifts the finger with no frames after, so burst timings stay as they were after a tap.
- 21 files moved from the bar key to the swipe: app, card_plan_day, card_rows, day_pages, dialogue_bar, home_finish, home_first_set, hub_bar, number_inputs, quest_cards, quest_done, rules_bursts, set_tap, setup, shots, sound, today_card, today_look, today, workout_layout, world_buttons. Files with a local `_tap`/`_press` got a `_log` helper; the key no longer sets the reps there.
- card_rows "past the target LOG SET is off": 3 swipes, then no open set to swipe (was: a 4th tap on the off bar).
- rules_bursts (D411): the LEVEL burst does not overlap the open set; in the RO 1.6 test only when the open set is in view.
- Left for later tickets: files that call `logSet(t)` from `test/flows/support.dart` (card_fits, day_pages, phone_bugs, phone_bugs_r2-r4, plan) follow ticket 03's helper. The bar's own tests (layout rects, on/off, the tap on an off bar in hub_bar) stay until 07. No DONE tap through the bar key was left outside `test/flows/`.
- No `lib/` change, no new decision.
