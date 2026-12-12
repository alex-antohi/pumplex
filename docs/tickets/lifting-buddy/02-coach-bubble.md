# 02 Coach bubble and lines

Status: done (12 Dec 2026, branch claude/compassionate-mendeleev-7f6c2b). Needs owner: no. Spec rule 7. D231.

## What

- A bubble over the buddy in the world. It shows the newest coach line and keeps it until the next one.
- The i18n keys of the spec table in `en.json` and `ro.json` (Romanian written to the same meaning, no jokes).
- Lines: on card show → setPlan / setPlanBw; on DONE → myTurn, or beatLast when the set beats last time; on NEXT MOVE → nextMove; on ONE MORE SET → oneMore; on UNDO → undo; on the last card after its target → lastMove.
- A pure function picks the line from the state, for unit tests.

## Done when

- Unit tests of the line picker for each event.
- Widget test: after DONE the bubble shows the myTurn text.
- No line holds a joke or filler praise (owner rule).

## Notes (done)

- `lib/game/buddy.dart`: `buddyLine(event, ...)` is the pure line picker. It gives an i18n key and its values; `buddyTarget` gives the planned set count.
- `lib/views/coach_bubble.dart`: `coachLineFor` reads the store, `coachText` fills the text, `CoachBubble` draws it (chalk box, 3 dp ink border, hard shadow, tail at the buddy). Keys `coach-bubble`, `coach-line`.
- `workout.dart`: `_tell(e, event)` sets the line; DONE, UNDO, NEXT MOVE (`_next`) and ONE MORE SET call it. A new card says its set plan. The area hint (`_SkyHint`, `sky-hint`) is gone; the first-workout tip is now in the first set plan line.
- Tests: `test/buddy_test.dart` (each event, en/ro keys, no joke words); `test/dialogue_bar_test.dart` (the bubble after DONE, UNDO, ONE MORE SET, NEXT MOVE, last move); hint checks in `app_test`, `world_buttons_test`, `undo_test` now check the bubble.
- Test render: `docs/moodboard/lifting-buddy/app_t02_bubble_test-render.png`. Phone (OPPO LRV4L7TSW8T4BECU, test data): `app_t02_bubble_phone.png`, from left: DONE on the last card at its target, UNDO, card 1, NEXT MOVE, ONE MORE SET, DONE, UNDO. Every line showed; nothing clipped.

## Choices (made overnight, the owner may change them)

- Place: the bubble is not over the buddy's head. On the 360 dp phone the room between the signs and his head is about 40 dp, and the bubble needs 58 dp. So it hangs under the sign strip, right of the buddy, its tail down at his head. With less than 170 dp of room it spans the world over him.
- Target (no targets in the app, D52): last time's set count of the move, else 3. "Last move" comes on DONE on the last Today card once its sets reach the target. It wins over "beat last time".
- "Beat last time": only more kilos than the same set last time (the line names kilos). The same kilos and reps give `buddy.sameAsLast`. Everything else gives `buddy.myTurn`. A set of another variation of the move does not count as last time.
- Extra keys: `buddy.setOnly` ("Set {n}.") when the card has no reps yet; `buddy.firstSet` adds "Only working sets count." to the first set plan of the first workout (it was the first-workout tip under the hint); `buddy.reps.*` for "8 reps" / "8 repetări" (plurals).
- `buddy.lastMove` fills `{finish}` from the FINISH sign's word (`questDone.button`), so in Romanian it says GATA!.
- The set plan line stays up to date while it shows (a weight change re-says it). Other lines stay until the next event.
- Romanian: "Seria {n}. {kg} kg, {reps}.", "Serie bună. E rândul meu.", "{kg} kg bate cele {lastKg} kg de data trecută.", "La fel ca data trecută. La următoarea, o repetare în plus.", "Urmează: {name}.", "Am adăugat încă o serie.", "Seria {n} a fost anulată.", "Ultimul exercițiu. Apasă {finish} când termini."
- ONE MORE SET only says its line here. Ticket 04 adds the row; at the merge keep both in `onMore`.
- `workout.firstTip` and `area.*.hint` stay in the i18n files (no code reads the hint now); a later clean-up may remove them.
