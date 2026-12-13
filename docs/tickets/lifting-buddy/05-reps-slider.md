# 05 Vertical reps slider

Status: done (12 Dec 2026, branch lifting-buddy-05). Needs owner: no. Spec rule 9. D236.

## What

- A vertical slider on the card, 1 rep per notch (range 1–30), snaps on release, haptic `selectionClick` per notch.
- A ghost mark at last time's reps. The value is the reps of the next DONE.
- Replaces the reps stepper in `lib/views/set_log.dart`. Shows on bodyweight moves too.
- Notches big enough for a thumb (the mockup's 7 px is too small: use at least 12 dp per notch, or a shorter visible range that scrolls).

## Done when

- Widget test: a drag of 3 notches up changes reps by +3; DONE logs that value.

## Notes (done)

- `lib/views/reps_slider.dart`: `RepsSlider` (keys `log-reps`, `log-reps-value`, `log-reps-slider`), 1–30, 14 dp per notch, a ruler under a fixed sky marker, a pink ghost mark, one `selectionClick` per notch passed, snaps on release. Semantics: a slider with increase / decrease.
- `lib/views/set_log.dart`: the reps `_Stepper` is replaced by `RepsSlider` (one block). The strip now sets the coming set (see the merge note).
- Tests: `test/reps_slider_test.dart` (7). Updated: set_log, card_gestures, card_rows, a11y_text.
- Test render: `docs/moodboard/lifting-buddy/app_t05_reps-slider_test-render.png`.
- Phone check (OPPO LRV4L7TSW8T4BECU, release build with the upload key, `adb install -r`): on the curl card (5 sets), `input swipe` up 56 dp gave 10 → 14 reps; DONE logged 10 × 14 as set 6; a swipe down 28 dp gave 12. The ghost mark showed at 10. Nothing clipped. A second run showed the coming row (row 9, pink frame) on a fresh install. Then the phone went to the home screen, another session installed its ticket 06 build, and the USB link dropped. My last DONE / ONE MORE SET taps of that run may have landed on the home screen. That run is not counted. Shots: `build/phone/t05_*.png` in this worktree (not in git).

## Choices (owner asleep; change any of them)

- The value is the reps of the next DONE (the ticket). So the whole strip now sets the **coming set**, also the weight stepper; before, after a set it fixed the set just done (D85). To fix a done set, tap its row on the card (a pink frame); a second tap lets it go. One rule for weight and reps, so they never point at two different sets.
- The card always shows a row for the coming set (as in the mockup), also past the target; ONE MORE SET adds one row past that.
- 14 dp per notch; the window is 82 dp high (about ±3 notches) and scrolls. A drag starts only past the 18 dp touch slop, so a tap over the marker adds 1 rep and a tap under it takes 1 off.
- The ruler starts from the set's reps, else last time's, else 8. The range is 1–30; the keypad (a tap on the number, D101) still takes any value up to 999, and a drag then clamps it to 30.
- Ghost mark: last time's reps of the same set (set k of the last day of this variation), else its last set.

## Merge note (for ticket 06 and the integration session)

- `set_log.dart`: I changed only the reps `Expanded(child: …)` block (the `_Stepper(id: 'reps' …)` became `RepsSlider(…)`), the header comment, `LogStrip.editedSet` (it now returns `int?`, null = the coming set) and the lines that pick the set (`picked` / `coming` / `at`, and `ghost`). The weight `_Stepper` block is untouched. Ticket 06 will need the same "coming set" rule for "DONE logs the total": keep the version here, and put the dials in the weight block.
- `workout.dart`: `_editingOf` (a picked done row, newest too) and the card's `edit:` / `onTapDone:` lines (a second tap lets go).
- `set_rows.dart` / `store.dart` (ticket 04 code): the coming row (`done.length + 1`) and `addPlannedSet` (`setsToday + 1`).
