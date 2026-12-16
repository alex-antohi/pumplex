# Report: swipe-log-05 (DONE and delete swipes, the set trash goes)

- **Train:** C
- **Branch and commit:** `claude/swipe-log-05-80a0dc`: code `93e23878`, REMOVE word fix (D635) after it (pushed; see the branch tip). Base: `swipe-log` 28bd7d73.
- **Checks:** touched test files pass, each run alone: test/flows/swipe_log_test, logged_sets_test, home_test, owner_rules_test, phone_r1_test, xp_test, other_days_test, finish_test; test/app_test, card_rows_test, dialogue_bar_test, number_inputs_test, rules_bursts_test, semantics_labels_test, set_tap_test, sound_test, world_buttons_test, day_pages_test, home_first_set_test, today_card_test, trash_test, swipe_row_test, a11y_text_test. `flutter analyze lib test`: clean. The full suite was not run.

## What changed

- `lib/views/set_rows.dart`: `SetLadder.onTrash` and the set trash are gone (key `set-trash`, text `card.trash`). New `onDelete` and `onDone`. Every logged row is a `SwipeRow` with its own key (exercise and set):
  - closed: left = delete (pink, REMOVE, D635). It does not move right. A tap still opens it (D445).
  - open for edit: right = DONE (sky blue, DONE ✓), left = delete.
  - screen-reader actions: "Remove set", plus "Done" when open (D516).
  - The copies of the list (held card, peek, Day rail) pass no `onDelete`, so they do not swipe (D621).
- `lib/views/exercise_card.dart`: passes `onDelete` and `onDone`. The copies in `workout.dart` lose their empty `onTrash`.
- `lib/views/workout.dart`: `_plainCard` wires `onDelete` to the existing `_delete` and `onDone` to the existing `_done`. No new handler: no question, −1 SET, sound, light haptic, XP counted again, draft again (D446, D428, D457, D459).
- `lib/views/swipe_row.dart`: a bug fix. A held + button can close an edited set while the finger is still down. The drag recognizer then cancelled during dispose and read the size of an inactive element. Now a cancel on an inactive row acts on nothing.
- `assets/i18n/en.json`, `ro.json`: new `swipe.done` (DONE ✓ / GATA ✓), `a11y.done` (Done / Gata), `a11y.removeSet` (Remove set / Scoate seria). The word under a row swiped left reuses `today.removeYes` (REMOVE / SCOATE). `card.trash` removed.
- Tests: in `test/flows/support.dart`, `tapDone` became `swipeDone` (a swipe right on the open set), and `trashSet` became `deleteSet` (a swipe left on the row, closed or open). New helpers `setSwipe` and `swipeRow`. `logged_sets_test` is rewritten (with its Romanian 1.6 fit test at 360 x 780 and 360 x 791). A new ticket-05 group in `swipe_log_test` covers stories 22-38 and 51, plus the Romanian actions. Ten other files moved from the trash to the swipe.
- Review fixes (train C): `dayPoint` in support.dart now avoids every swipe row (the logged rows too), so `day_swipe_test` 'from the first set the pages do not follow the finger' slides off the rows. New test there: after the first set, a left swipe on a closed logged row removes it and keeps the day. Comment fixes in set_rows.dart and workout.dart.
- The bar's DONE button stays until ticket 07 (it removes the bar).

## Decision rows (the orchestrator adds them)

| D | Decision | Date | Source |
|---|---|---|---|
| D635 | **A set swiped left shows REMOVE.** D414 is kept: REMOVE for sets, exercises and days; DELETE only for the character. D509's DELETE word under a set swiped left becomes REMOVE (RO: SCOATE, the app's existing `today.removeYes`). The screen-reader action is "Remove set" (RO: "Scoate seria"). | 16 Dec 2026 | Owner, via the orchestrator (train C). **Changes D509** (the word only). |

product-rules.md line to change (line 84, D509/D511):
`- A swipe to the left is the only way to delete a set. It works on a logged row, closed or open for edit: pink REMOVE shows under it, past half the row width the set goes with no question, earlier it springs back. There is no trash on a set. (D509, D511, D446, D635)`

The line "Delete words: REMOVE for sets, exercises and days. DELETE only for the character. ..." (D414) stays as it is.

## Phone steps (the orchestrator runs them)

Use the OPPO release build (test data). Home shows the day's list with the open set on the first card.

1. On Home, set the reps on the open set if it has none. Swipe the open set right past half: the set logs (ticket 02). Log a second set the same way.
2. Tap the first lime row: it opens with its dials. There is no trash icon at the left under the number.
3. Swipe that open row right slowly, to about a third: blue shows under it with DONE ✓ at the left. Let go: it springs back and stays open.
4. Swipe it right past half and let go: it closes. The set count is still 2, no XP burst, and the row that was open before opens again.
5. Tap the first lime row again. Swipe it left to about a third: pink with REMOVE at the right. Let go: it springs back. Swipe it left past half: the set goes, with the grey −1 SET sign, the delete sound and a light haptic. The count is 1.
6. Without tapping, swipe the closed lime row left past half: it goes too. Swipe a closed lime row right: it does not move.
7. Delete the only set of the workout: FINISH hides, and the workout is a draft again.
8. Long press an exercise title to lift the card: the trash target still shows at the top right (D478). Drop it back in place.
9. Menu → LANGUAGE → RO. Repeat steps 3 and 5: GATA ✓ and SCOATE show and fit.
10. Optional: with TalkBack, a lime row has the action "Remove set". An open one also has "Done".

## Feel risks (what the owner should try)

- **The ✓ glyph.** Anton has no ✓, so the phone's fallback font draws it, as in the day title "2/5 ✓". It can look thinner or off-baseline beside DONE.
- **Delete with no UNDO** (D446) is now one gesture on any lime row, also on a closed one. A sideways slip while scrolling the list could delete a set. The commit needs half the row width (about 165 dp), and a vertical drag is not claimed. Try fast scrolling over the lime rows.
- **Two light taps on delete.** The tick at half (D513) and the delete haptic are both a light impact, so a delete gives two light taps close together.
- **Sky blue vs lime.** DONE shows sky blue under an edited row that is lime. Check that the blue reads as "close", not "log".
- **Right on a closed lime row does nothing.** Some users may expect it to open the row or do DONE.

## Open questions

- None. D635 was settled by the owner: REMOVE.
