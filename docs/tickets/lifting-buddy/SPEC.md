# Spec: the lifting buddy

Date: 12 Dec 2026. Decisions D228–D237. Mockup: `docs/moodboard/lifting-buddy/index.html`.

## Goal

The character you created is your lifting buddy on the workout screen. You talk to him with a dialogue bar. "DONE – YOUR TURN" logs your set, and he does his set while you rest. The card under the world only shows the numbers.

## Users and moment

One lifter, between two sets, one hand, often sweaty. The lifter looks at the phone for 1–2 seconds. A set must stay one tap.

## Screen, top to bottom

1. Sign strip: EXIT and FINISH (D163, no change).
2. World: the buddy at his station, a coach bubble over him (D231).
3. Dialogue bar, always on screen, in the thumb zone (D229, D230):
   - DONE – YOUR TURN: full width, biggest and brightest.
   - TIP, NEXT MOVE, ONE MORE SET, UNDO: one row of smaller buttons, each at least 48 dp.
4. Exercise card (D235): name, LAST TIME / ALL-TIME BEST box, set rows, reps slider (D236), weight dials (D237). Sideways swipe between cards (D66).

## Rules

1. **DONE** calls the existing `store.addSet` with the current reps and weight. Haptics and the set sound stay as today (D94, D188). The world object tap and hold do nothing for sets any more (D229).
2. **UNDO** calls the existing undo. It does nothing at 0 sets.
3. **NEXT MOVE** moves the carousel to the next card. On the last card it is disabled.
4. **ONE MORE SET** adds one ghost row past the target. It logs nothing and gives no XP.
5. **TIP** puts one cue for the card's movement pattern in the bubble (D234). Repeated taps step through the cues.
6. **Buddy turn** (D232): after DONE he plays the lift animation once, then idles. No clock. Any tap during the animation works at once.
7. **Bubble** (D231): coach lines only. It shows the last line until a new one comes. Lines come from i18n keys with values filled in.
8. **Rows**: done rows are filled; planned rows are ghost rows with the planned or last-time values in grey. No ticks.
9. **Reps slider**: vertical, snaps 1 rep per notch, ghost mark at last time's reps.
10. **Weight dials**: left 10 kg per notch, right 2.5 kg per notch (0 / 2.5 / 5 / 7.5). Total shows big between them, LAST under it. Drag turns a dial; a tap does not.
11. Bodyweight moves (no weight strip today, D84): no weight dials; the reps slider still shows.

## Coach lines (first set, en; ro to be written)

| Key | English |
|---|---|
| `buddy.setPlan` | Set {n}. {kg} kilos for {reps}. |
| `buddy.setPlanBw` | Set {n}. {reps} reps. |
| `buddy.myTurn` | Good set. My turn. |
| `buddy.beatLast` | That {kg} beat last time's {lastKg}. |
| `buddy.sameAsLast` | Same as last time. Next one, one more rep. |
| `buddy.nextMove` | Next up: {name}. |
| `buddy.oneMore` | One more set added. |
| `buddy.undo` | Set {n} taken back. |
| `buddy.lastMove` | Last move. FINISH when you are done. |

## Owner answers (12 Dec 2026)

- Keypad (D101) stays as a fallback: a tap on the weight total opens it.
- The buddy shows only your numbers, not a weight of his own (default; not asked).
- Generic lift: reuse the existing squat frames (docs/moodboard/animation) for v1.
- Tips: Claude drafts and builds them; the owner reviews the texts afterwards.
- Work runs overnight on a local branch chain, one commit per ticket; push is allowed, the owner merges.

## Out of scope

- Animations per movement pattern (later, D233).
- The 3D lifter (proposal only).
- Rest timer (D7).
