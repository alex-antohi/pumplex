# Why the overhead press looked wonky (4 Dec 2026)

I measured the old code tick by tick on all 50 bodies. Frames were rendered and diffed in pairs (N against N+1), and the
rig's numbers were logged per tick: bar row, upper-arm length, joint angles, flip state, arm pixels, and grip point
against the hand. The default body is `[2,2]`. "Rows" are index pixels; 1 art px = 2 index px.

The owner later said the motion is acceptable and that the body shapes come first. The fixes below are finished, and
all checks pass.

## Findings, worst first

1. **The upper arm telescoped.** (Every up and down tick, both arms.) Its drawn length per tick on `[2,2]` was
   21 21 21 21 21 | **16** 17 21 **24** 24 24 24 24 | 21 21 17 17 16 | 21. On `[0,0]` it was 20, then **13**, then 18 and
   22. It changed by up to **8 px in one tick**, and the arm's pixel count by up to 18.7 %.
   Why: the F4 rule in `pose()` set `Lu = hypot(grip, elbow row)`, with the elbow straight under the hand. With a
   fixed grip, that length dips to the grip width (14 px) when the elbow passes shoulder height, then grows past the
   natural length at the lockout. Only 5 bar heights were sampled, so the length jumped instead of sliding.
2. **The descent stuttered.** (Ticks 13 to 18.) The bar went push ×2, brow ×2, then chin: step 6, stop, 6, stop,
   **18**, 9. That is two stops in mid-air on every body (100 stalls over 50 bodies). Going up, the steps were 9, 18, 6, 6.
   Why: the `TIMING` table only had key poses and held two of them for 2 ticks. There were no in-betweens.
3. **The two arms flipped on different ticks.** The light-side flip (F6) mirrors a part's texture. On the right upper
   arm it fired at 45 degrees, between the dip and chin (tick 4 to 5). On the left it fired at 135 degrees, between
   brow and push (tick 6 to 7). Each arm's texture popped once, a few ticks apart. Over 50 bodies that is 178 flips,
   and in 372 body-ticks the two arms were in different flip states.
   Why: `rotPart()` flipped at a different angle per side to keep the light up, and a flip is an instant swap.
4. **The elbow seam came and went on a small step.** (Brow to push.) The forearm contour (bend >= 40 degrees)
   switched off on a 6-row bar step, so a dark line vanished from an arm that had barely moved.
5. **The fist rode up the bar at lockout on wide grips.** On `[4,3]`, `[3,4]` and `[4,4]` the fist top sat 6, 7 and
   then **9** rows over the bar. Why: the forearm was placed from the elbow with rounded `Lf*sin/cos`, and the grip
   point is not on the part's pivot column, so the tilted forearm shifted the hand.
6. **The 18-row jump past the face.** (Chin to brow.) This is by design: the bar may never cover the visor or the
   mouth. Next to steps of 9 and 6, though, it read as a glitch.
7. **The shoulder cap boiled.** (Small.) It was re-rasterised at half the arm angle. It added 24 to 89 px, and that
   count went back and forth by up to 10 px within one run.
8. **Crumbs and spurs.** (Small.) RotSprite left 1 to 3 px bits on the ragged arm edge, and light dots boxed in by the
   seam ink near the elbow. They appear and disappear between nearby angles.

These were fine: the head, torso and legs never changed except in the dip (0 px), the bar was always level, the hands
stayed on one row, and no new colours appeared.

## Fixed (all in `press.mjs`, `check.mjs` and `index.html`)

- **W1 Light without a flip.** Each part keeps one orientation for the whole rep: the upper arm and cap as cut, the
  forearm always flipped. Where a turn puts the lit edge away from the light, the skin tones slide toward the mirrored
  pattern in quarter steps (`lightMix`, `relight`). They use the same ramp columns, so no new colours. The steps come
  from a per-row table, so the light moves at most a quarter step a tick (half a step on the face tick).
- **W2 One upper-arm length per body.** `cruise()` picks one length that keeps the forearm within 8 degrees of upright
  over the visited rows. `lengthTable()` then keeps neighbouring rows within 2 px (4 px on the face tick). The lockout
  reach is a hard floor, so the arm grows to full reach over the last ticks. Old lengths on `[2,2]`: 21 16 17 21 24.
  New: 19 19 19 18 | 19 20 22 24.
- **W3 Timing.** Ticks went from 19 to **22** (2.2 s), with in-betweens written as `"a>b"` entries in `TIMING`. Bar rows
  on `[2,2]`: up 37 → 35 32 28 | 10 5 1 −2; down 1 5 10 | 28 32 35 → dip. The steps are 2 3 4 [18] 5 4 3 going up and
  3 4 5 [18] 4 3 2 going down: slow-fast-slow both ways, with no stops between the rack and the lockout.
  New exports: `ticks(R)`, `poseAt(R, row)`, `barRow`, `tickLabel`, `SEAM`.
- **W4 Grip point on the hand.** The forearm is now placed so that the middle of its grip row lands on the hand
  (`gripOffset`). It stays within 1 px all rep (it was 3).
- **W5 Seam threshold 90 degrees.** The seam now only comes and goes on the face tick.
- **W6 Cap as a disc.** The cap is a disc with radius equal to the arm's half width, centred on the shoulder pivot
  (`CAP_R`). It still rounds the shoulder and no longer boils: max change 9 px a tick, max back-and-forth 6 px.
- **W7 Cleanup.** Spur tips are trimmed twice, crumbs of 6 px or less are dropped, and a skin pixel boxed in by ink
  turns to ink.
- The light-mix (W1) step was briefly wrong for the flipped forearm while I worked on it. It is fixed: the forearm is
  lit on the left as before.

Nothing was reverted. `check.mjs` gained checks 10 to 19, which cover every tick of the rep and wrap from the last tick
to the first. Run it with `-v` for per-body numbers, or `-f` to list every failure. Check 7 now covers every tick with
the bar at or below the push row.

| check | old code | now |
|---|---|---|
| 10 arm length steady (≤2 px a tick, ≤12 % pixels) | FAIL 500 (max step 8 px, 18.7 %) | ok (2 px, 10.9 %) |
| 11 bar path monotonic, no stalls | FAIL 100 | ok |
| 12 bar spacing slow-fast-slow, ≤10 px off the face | ok | ok |
| 13 grip point fixed on the hand | FAIL 6 (3 px) | ok (1 px) |
| 14 left/right in step (flip state, elbow gap) | FAIL 372 | ok |
| 15 head/torso/legs still | ok | ok |
| 16 flips and seam only on the face tick | FAIL 274 (178 flips) | ok (0 flips) |
| 17 colours < 45 | ok (42) | ok (42) |
| 18 cap steady, 19 light gentle | not measurable | ok |
| 1–9 (older checks) | ok | ok |

Outputs were regenerated with `make.mjs`. `frames/` now holds 22 PNGs (`press_00` to `press_21`). `index.html` reads
the new timing, labels in-between ticks with "·", and its notes are updated. The page loads with `window.__ready` set
and no errors from this page.

## Still not right

- The 18-row face jump is still one tick, and the upper arm swings about 50 degrees on it. The only cure is a tick
  with the bar on the face, which the visor rule forbids.
- On narrow grips (female rows, `[1,5]`, `[2,5]`) the upper arm still has to shorten from about 20 to 13 px over the
  lift. It is now spread at most 2 px a tick, but the forearm leans close to the 10-degree limit.
- The source art is not symmetric. On thin bodies the left forearm is 2 px wider, so the left and right arm pixel
  counts differ by about 4 to 12 %. That gap is constant over the rep, so it does not move.
- The shoulder-cap check passes exactly at its 6 px limit, so it is fragile if the radius changes. `OPTS.cap = false`
  turns the cap off.
- Unfolding the arm from brow to lockout still changes up to 10.9 % of the arm's pixels in one tick. That is real
  motion, but it is the busiest non-face tick.
- Nothing here addresses the body shapes, which the owner wants fixed first.
