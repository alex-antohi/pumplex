# 08 New order and HISTORY button

Status: done (12 Dec 2026, branch lifting-buddy). Needs owner: no (answered 12 Dec 2026). D238, D239, D240.

## Why

The owner found the screen crowded. The big DONE button in the middle of the screen is hard to reach.

## What

- New order, top to bottom: sign strip, world with the coach bubble, the card (set rows, reps slider, weight dials), and the dialogue bar at the very bottom. DONE – YOUR TURN is the lowest and biggest button (D238).
- Remove the LAST TIME / ALL-TIME BEST box from the card (D239).
- Add a small HISTORY button to the row of small buttons: TIP, HISTORY, NEXT MOVE, ONE MORE SET, UNDO. Each button is at least 48 dp. If 5 do not fit in one row on 360 dp, use short labels (en and ro), not two rows.
- HISTORY puts a line in the bubble. The 1st tap gives last time's sets, for example "Last time: 80×8, 80×8, 77.5×7." The 2nd tap gives the all-time best, for example "Your best: 85 kilos for 6." Then it cycles. The count is kept per card. If there is no history, the line is "No history for this move yet."
- New i18n keys in en and ro: `buddy.history.last`, `buddy.history.best`, `buddy.history.none`, and the button label. Coach talk only: no jokes.
- The dials are 15–20 % larger (D240). This is done in ticket 06; check that they fit the new order.
- Keep the safe area at the bottom (gesture bar).

## Done when

- Widget tests: the bar is below the card, and DONE is the lowest widget. HISTORY tap 1 shows the last-time line, tap 2 the best line. The card has no history box.
- Phone check on the OPPO (360 × 791 dp): nothing is clipped, and DONE is reachable with the thumb.

## Build notes (12 Dec 2026, branch `lifting-buddy`)

Choices to review (the owner was not asked):

- The scene does not move (D75). The stage front with the bar moves from under the scene to the bottom of the view; the card takes the room between them. The card keeps the same height as before.
- The stage front's floor face now spans the bottom inset (the gesture bar). The bar's buttons stay above the inset.
- In the bar, the small options are on top and DONE is under them, so DONE is the lowest and biggest.
- Five small buttons fit in one row on 360 dp (about 62 dp each, gap 5 dp). So the labels stay long: TIP, HISTORY, NEXT MOVE, ONE MORE SET, UNDO (ro: SFAT, ISTORIC, URMĂTORUL, ÎNCĂ O SERIE, ANULEAZĂ). They wrap to two lines and shrink to fit, as before.
- HISTORY uses the same data the removed box had (D159): last time with the same move; the best of this variation, else the best of the variation last time was.
- When only one of the two exists, each tap says that one. With none: "No history for this move yet."
- Bodyweight moves: last time says the set count ("Last time: 3 sets."); the best says the reps ("Your best: 15 reps.").
- Sets in the line are joined with ", " and use the language's decimal mark: "Last time: 80×8, 80×8, 77.5×7."
- The `LastBestBox` widget, its helpers and the `card.lastTime` / `card.best` keys are deleted.
- New i18n keys: `dialogue.history`, `buddy.history.last`, `.lastCount`, `.best`, `.bestBw`, `.none` (en, ro).

Phone check (OPPO LRV4L7TSW8T4BECU, 360 x 791 dp, release build with the upload key, 05 merged, 06 not yet):

- Order: world, card (rows, weight, reps slider, dots), the five small buttons, DONE at the very bottom. Nothing clipped, no overlap (`docs/moodboard/lifting-buddy/phone_t08_layout.png`).
- HISTORY: tap 1 "Last time: 42×4, 32×8, 22×16.", tap 2 "Your best: 42 kilos for 4 reps.", tap 3 last time again. A 3-line TIP cue fits the bubble (`phone_t08_history.png`).
- Seen, not from 08: in the set rows, 117.5 kg shows as "117." (the 3-column rows of ticket 04 cut the number).

## Merge of 06 (dials) into `lifting-buddy`

- Ticket 05's rule wins: the strip sets the coming set; a done set changes only after a tap on its row. 06's `store.carryToNext` call and the method are removed.
- LAST under the total now names the coming set's number (it was set 1 whenever the strip showed the coming set).
- The kg and reps steppers (`_Stepper`, `_RepeatButton`) are gone: the dials and the slider replace them.
- The strip is now 88 dp, not 94 dp. The slider (82 dp) sets its height; the 94 dp came from the old steppers. The card gets the 6 dp.
- Set rows: the weight takes 3/5 of a row and the reps 2/5; both shrink to fit, so "117.5" shows whole (`test/set_rows_test.dart`).

Phone check after the 06 merge (OPPO, release build, head f8fb89f):

- The dials fit the new order: world, card, strip with dials and slider, dots, bar, DONE. Nothing clipped (`phone_t06_merged_layout.png`).
- The rows show "117.5" whole.
- A quarter turn on the fine dial: 117.5 -> 125 (3 notches). A sideways swipe that starts on the big dial: the card stays put, but the dial reads it as a turn (125 -> 95). DONE logged 95 as set 4; the coming set 5 shows 95 (`phone_t06_merged_dials.png`).
