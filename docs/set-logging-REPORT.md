# Set logging: report

Date: 11 Dec 2026. Branch: `claude/set-logging-b264c3` (not pushed, no PR, `main` not touched).

## What I decided

- **Option A: a bigger, louder tap.** It is the small option of `docs/set-logging-options.md`. It fixes missed taps, the thin feel and the silent undo. It changes no decision in `docs/decisions.md`.
- **No sound yet.** D41 removed sound. **Update:** the owner wants sound later (D187 changes D41). Nothing is built for it yet.
- **No new button.** A + SET plate (option B) changes D164, which the owner approved on 3 Dec 2026. I did not build it.
- **No lifter animation per move.** Option C needs new pixel art. D18 gives art to the design team.
- **Update, 11 Dec 2026:** the owner chose option A. It is now D186 in `docs/decisions.md`. D187 records that sound comes later.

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

Answered on 11 Dec 2026: option A is chosen (D186); B and C are not chosen; sound comes later (D187).

1. **Sound details (ticket 07).** Which package, on or off by default, and which moments besides the set tap?
2. **Haptic feel.** Is medium for every set too strong for a long workout? The light haptic is one line to put back (`setHaptic`).

## Docs

- Options and self-grill: `docs/set-logging-options.md`
- Spec and tickets: `docs/tickets/set-logging/` (`SPEC.md`, `README.md`, 01–07)
