# Spec: a bigger, louder set tap (option A)

Date: 11 Dec 2026. Source: `docs/set-logging-options.md` (option A, recommended). Decision D186 (owner chose option A, 11 Dec 2026).

## Goal

A set stays one tap on the world object. The tap is easier to hit, it answers while the finger is down, and it feels stronger. An undo gives a clear sign.

## Users and moment

One lifter, between two sets, one hand, often sweaty, phone at arm's length or on a bench. The lifter looks at the phone for 1–2 seconds.

## Rules

1. **Hit zone.** The tap zone is the object's hit box (`AreaArt.hitBox`) plus 12 art px on each side. It stays inside the scene. Its left edge is never left of the lifter's right edge (the lifter tap opens the profile, D59). It is at least 48 dp on each side (D100). Tap = one set, hold = take one back (D17), the same as now.
2. **Press-down.** While a finger is down on the zone, the object is drawn 1 art px lower. It goes back on release or cancel. This is a state, not an animation, so it also shows with reduced motion.
3. **Haptics.** A normal set: `mediumImpact`. The first set of a session and a critical set: `heavyImpact` (D94). An undo: `lightImpact`. A set past the cap (0 XP): `selectionClick` (a weaker feel for "no XP").
4. **Undo sign.** After an undo (the hold or the UNDO plate), the scene shows a grey "−1 SET" text where the set burst shows, for about 0.8 s. No burst picture, no shake, no mark pop. With reduced motion, the text shows and does not rise.
5. **No change** to XP, the weight strip (D84, D85), the stage front plates (D164), the signs (D163) or the burst of a set (D95).

## Texts

| Key | English | Romanian |
|---|---|---|
| `workout.minusOne` | −1 SET | −1 SERIE |

## Out of scope (owner decisions needed)

- A + SET plate on the stage front (option B, changes D164).
- Lifter animations per move (option C, art by the design team, D18).
- Sound (later, D187).

## Tests

- The zone is larger than the hit box, inside the scene, right of the lifter, ≥ 48 dp (unit test on every area).
- A tap near the object edge, outside the old box but inside the zone, adds a set (widget test).
- The object moves down 1 art px while the finger is down, and back after (widget test).
- An undo shows `−1 SET`; a set does not (widget test).
- The haptic kind per case (widget test with a mock platform channel).
- All old tests stay green.
