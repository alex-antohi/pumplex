# Decision constraints for the Buddy hub

Asset of ticket [Decision constraints](01-decision-constraints.md). Read on 13 Dec 2026 from `docs/decisions.md` (D1-D241), `docs/tickets/lifting-buddy/SPEC.md` and `screenmap/flowchart.md` (1 Dec; decisions from D163 on win where they differ).

**KEEP** = the design must follow it. **CHANGE** = the design breaks it; the owner decides in the named ticket.

## HOME and quest cards

| D | Rule | What it limits | |
|---|---|---|---|
| D49 | "No hub screen": the app opens on the workout; no TRAIN / KEEP GOING card. | The Buddy hub must stay the workout scene, not a new screen. | KEEP (the hub is a state of the workout scene) |
| D49, D148, D152, D181 | HOME is swipeable cards (NEXT UP, OR days, LAST TIME AGAIN, FREE WORKOUT, picked moves); each card has its own START WORKOUT. | A bar START needs a rule for which day it starts and where the move lists go. | CHANGE → Buddy hub on HOME |
| D124, D130 | START is one tap; the label is START WORKOUT (RO ÎNCEPE ANTRENAMENTUL). | One tap stays; a bare "START" is a text change. | KEEP tap, CHANGE label → Buddy hub on HOME |
| D147, D185, D172, D174 | With no plan, HOME shows FREE WORKOUT (ADD EXERCISE) and MAKE A PLAN. | The bar needs a no-plan state. | KEEP |
| D149, D167, D133 | One plan screen for every entry; EDIT PLAN on a card opens that card's day. | EDIT PLAN in the bar has no card: it needs a day rule. | CHANGE → Buddy hub on HOME |
| D143, D144, D145, D171, D179, D152 | CHALK rules; a one-off pick on HOME does not start a workout. | NEW WORKOUT → `showChalkSheet` follows them. | KEEP |
| D132, D163 | While picking, the world is grey and the strip says WHAT'S TODAY?. | The bubble must not repeat or fight it. | KEEP |
| D148, D198 | LAST TIME AGAIN card stays; the LAST TIME recap card is gone. | A bubble must not become a recap card again. | KEEP |

## Flows and taps

| D | Rule | What it limits | |
|---|---|---|---|
| D150, D151, D193 | FINISH and CANCEL confirm; FINISH with 0 sets saves nothing. | Results only after a FINISH with sets. | KEEP |
| D127, D140 | KEEP CHANGES / SAVE AS A PLAN DAY? sheet follows FINISH. | It still shows when Today differs from the plan. | KEEP |
| D59, D61, D105, D161 | Past sessions live in the profile. | SEE SESSION and HISTORY open that carousel. | KEEP |
| D4, D5, D34, D123 | No calendar, rest days or streak; missing days punish nothing. | No "overdue", "missed" or "streak" words. | KEEP |

## World taps

| D | Rule | What it limits | |
|---|---|---|---|
| D12, D49, D59, D220 | A tap on the lifter or the level bar opens the profile. | A buddy tap for TIP or HISTORY collides. | CHANGE → World touches |
| D229, D186 | A world tap no longer logs; hold-to-undo is gone. | TIP or HISTORY taps fit. | KEEP |

## After FINISH

| D | Rule | What it limits | |
|---|---|---|---|
| D156, D140 | After FINISH and the confirm, HOME is "workout not started". | A results state is a new state in between. | CHANGE → After FINISH |
| D74, D135 | WORKOUT COMPLETE! has no remark lines. | Results stay free of jokes. | KEEP |
| D2, D84, D239 | D2: no PRs, no stat tables. D84 allows weight and reps; D239 added ALL-TIME BEST. | PRs in the bubble need an owner call. | CHANGE → After FINISH |
| D160 | XP: +50 for the first set; 0 XP from set 11 of a move. | Numbers in the bubble follow it. | KEEP |

## Dialogue bar

| D | Rule | What it limits | |
|---|---|---|---|
| D228, D229, D232 | Big button "DONE – YOUR TURN"; haptics and sound on it. | Rename to LOG SET. | CHANGE → Active workout bar |
| D230 | TIP, NEXT MOVE, ONE MORE SET, UNDO always on screen. | Moving any out changes it. | CHANGE → Active workout bar |
| D239 | HISTORY in the bar: last time, then all-time best. | Moving HISTORY to a buddy tap changes it. | CHANGE → Active workout bar |
| D163, D164, D191, D238 | Order world, card, bar; UNDO and set count plates under the scene; EDIT pencil in the title row. | UNDO is in two places: pick one home per button. | KEEP (clarify) |
| D7, D232 | No clock or counter; the buddy's animation never blocks a tap. | SEE SESSION is not a counter. | KEEP |

## Exercise card

| D | Rule | What it limits | |
|---|---|---|---|
| D100, D134, D164 | Dots: 24 x 44 dp tap area; a tap jumps to that card. | "2 / 6" removes jump-by-tap. | CHANGE → Exercise card layout |
| D75, D164, D189, D191 | Title row: name plus pencil, no chips. | "2 / 6" must fit there. | KEEP |
| D235, D236 | Rows set, kg, ×, reps; ghost rows; a tap on a done row edits it. | Hold-to-edit replaces tap-to-edit. | CHANGE → Exercise card layout |
| D4, D136, D151 | Every delete asks first (undo exempt). | Hold-remove needs a confirm. | KEEP |
| D84, D111, D235 | Set k carries last time's set k. | Tap a ghost row to copy fits. | KEEP |
| D236, D237, D241 | Reps slider and 76 dp weight dials set the coming set. | The big current row holds them. | KEEP |

## Text and sizes

| D | Rule | What it limits | |
|---|---|---|---|
| D231 | Bubble: coach talk about the lift; no jokes or filler praise; en and ro. | HOME and results lines follow it. | KEEP |
| D134 | "No new remark texts anywhere." | A HOME greeting would be a new remark. | CHANGE (owner) → Buddy hub on HOME |
| D234 | Tip cues per movement pattern; the owner approves them. | Bubble tips follow it. | KEEP |
| D100, D120 | Targets ≥ 44 dp (spec: 48); check at 360 x 790 dp, text scale 1.6, Romanian. | Bubble, small row and big button must fit. | KEEP |
| D186 | Medium haptic per set; heavy for the first set and a critical. | Haptics move to LOG SET. | KEEP |
| D23 | View changes animate. | HOME → workout → results animate. | KEEP |
