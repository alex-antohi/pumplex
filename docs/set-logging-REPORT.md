# Set logging: report

Date: 11 Dec 2026. Branch: `claude/set-logging-b264c3` (not pushed, no PR, `main` not touched).

## What I decided

- **Option A: a bigger, louder tap.** It is the small option of `docs/set-logging-options.md`. It fixes missed taps, the thin feel and the silent undo. It changes no decision in `docs/decisions.md`.
- **No sound.** D41 removed sound. The brief asked for sound, but D41 wins. Sound is an owner question.
- **No new button.** A + SET plate (option B) changes D164, which the owner approved on 3 Dec 2026. I did not build it.
- **No lifter animation per move.** Option C needs new pixel art. D18 gives art to the design team.
- Proposed decision rows are drafts in section 5 of the options doc (D186–D188). I did not edit `docs/decisions.md`.

## What I built (tickets 01–04)

| Ticket | Change | Code |
|---|---|---|
| 01 | The tap zone is the object's hit box plus 12 art px on each side, inside the scene, never over the lifter. On Rustbelt it goes from 44 × 60 dp to 92 × 106 dp (at scale 2). | `hitZone` in `lib/views/area_scene.dart` |
| 02 | The object sinks 1 art px while a finger is down (at once, also with reduced motion). | `_down` and a `Listener` in `AreaScene` |
| 03 | Haptics: a normal set medium, the first set of a session and a critical set heavy (D94), past the cap a selection click, an undo light. The critical haptic moved from `main.dart` into `setHaptic`, so a set gives one haptic. | `setHaptic`, `playSetHaptic`; `_hit`, `_undo` in `lib/views/workout.dart` |
| 04 | An undo (the hold or the UNDO plate) shows a grey −1 SET (RO: −1 SERIE) for 0.8 s. An undo at 0 sets does nothing. | `undoRun`, `undoText` in `AreaScene`; key `workout.minusOne` |

Commits: `c67085e` (docs), `703a323` (code and tests).

## Test results

- `flutter analyze`: no issues.
- `flutter test`: 487 passed, 14 skipped (the same skips as before), 0 failed.
- New tests: `test/set_tap_test.dart` (10 tests: the zone on all 5 areas, a tap outside the old box, the press-down, the haptic rule, the haptics on the phone channel, the −1 SET sign).
- Not checked: on a real phone. Haptic strength differs per phone; please feel it once.

## Open questions for the owner (most important first)

1. **A second set button (option B, ticket 05)?** A lime + SET plate in the middle of the stage front, in the thumb zone. It changes D164. If yes: merge the set count into it, or a second row of plates?
2. **Sound (ticket 07)?** D41 says no sound. Do you want one short sound on a set only, off by default? It needs a package (D26).
3. **Lifter animations per move pattern (option C, ticket 06)?** About 13 patterns × 2 bodies of art. And is a bigger burst on the third set in a row too close to the removed streak (D34)?
4. **Accept draft D186?** It writes down what I built (the zone, the press-down, the haptics, −1 SET), so later work keeps it.
5. **Haptic feel.** Is medium for every set too strong for a long workout? The light haptic is one line to put back (`setHaptic`).

## Docs

- Options and self-grill: `docs/set-logging-options.md`
- Spec and tickets: `docs/tickets/set-logging/` (`SPEC.md`, `README.md`, 01–07)
