# GymStreak reference: the two presses

Analysis only. No code, no move was changed. Used for MOTION only (angles, paths, timing), never for the art.
Read with: `moves.json` (press_bar_v1, press_bar_v2, press_db), `gen_moves.py`, `MOVES-RESEARCH.md` section 4.

Pages watched (in the browser only, nothing saved):
- https://www.gymstreak.com/exercises/standing-barbell-shoulder-press (loop 2.948 s, one rep)
- https://www.gymstreak.com/exercises/standing-dumbbell-shoulder-press (loop 3.108 s, one rep)
- The seated dumbbell page was not needed.

## How sure this is

- Method: video paused, stepped every 1/12 of the loop, plus extra steps near the start and the top, and three large views (start, middle, top) per move.
- The camera is fixed, in front of the figure, a little to one side and a little above. So HEIGHT and WIDTH are measured (about +-5 %). DEPTH (how far in front of the face) can NOT be measured. Where a depth is given it is a guess from how short a limb looks, and it says "guess".
- Sizes are given in the model's own units: H = head height (chin to top of head), S = shoulder width (joint to joint). Ours: H = 25 px, S = 69 px.
- All "what to set" px values are worked out by hand, in the OLD frame of `gen_moves.py` (shoulder at z -60). They were not run through the solver. Try them, then let the checks decide.
- The reference is an app demo, not a coaching video: the body is a statue (no lean, no head move, no leg move). That is a simplification on their side, but it is what the owner asked to follow.

## The limit we can not copy

| | Reference | Ours | 
|---|---|---|
| Arm length (shoulder to fist) | about 1.3 to 1.5 S | 0.59 S (40.5 px with the +2 fix) |
| Head height | 0.6 S | 0.36 S, but the head is much bigger next to the arm: arm = 1.6 H (reference about 2.3 H) |
| Bar / dumbbell above the top of the head at lockout | 0.7 H (bar), 1.0 H (dumbbells) | 0.03 H (V1), 0.15 H (V2), 0.08 H (dumbbells) |
| Travel of the hands, bottom to top | about 1.9 H | about 1.5 H (38 px) |

So the reference top can never be reached. What we can copy: the SHAPE of the path seen from the front, where the elbows go, the grip width, the still body, and the timing.

## 1. Barbell press (standing)

### Key poses

| Key pose | Joint | Reference | Ours now (V1 / V2) | What to set |
|---|---|---|---|---|
| Start (bottom) | Bar height | Between chin and shoulder joints: 0.26 H under the chin | z -54: 0.36 H under the chin | Keep z -54. |
| | Grip width | 1.6 S between the hand centres (1.3 x the outer shoulders). Clearly wide. | x 38: 1.10 S | Try x 43 (1.25 S). Wider costs height: x 46 loses 1.5 px, x 55 loses 5.5 px. |
| | Upper arm | 30 down-and-out from vertical (front view). Elbows a little forward (guess 20 to 30). | rx -29, ry 22 | Fine. Move the elbow wish out with the grip: about (-46, -6, -72). |
| | Elbow | Folded hard, about 150 bend. Elbow below the hand. | el -121 | Fine (our forearm is short; more bend puts the bar in the chest). |
| | Forearm | Vertical (4 off). | About vertical | Keep vertical after the grip change. |
| | Wrist | Straight, overhand, knuckles up. | wr 0, overhand | Keep. |
| Middle (bar at the brow, 45 % of the rise) | Upper arm | Nearly horizontal, OUT to the sides (75 out; guess 30 to 40 in front of straight sideways). Elbows are the widest point of the figure. | rx -120, ry 16: the arm goes FORWARD, elbows in front of the chest | Elbows out: mid elbow wish about (-52, -9, -58). `path_move` has one elbow wish for the whole move; it needs one per waypoint. |
| | Elbow | About 90 | el -56 (V1), -35 (V2): already nearly straight | Follows from the elbow wish. Aim 80 to 95 at the middle. |
| | Forearm | Leans IN about 19 (elbow outside the hand) | Leans forward | Follows. |
| | Hands | Same x as at the start: the bar goes straight up in the front view | Same x | Keep. |
| Top (lockout) | Elbow | Straight (0 to 5) | el -12 / -13 | Fine. Rule "top elbow bend <= 12" stays. |
| | Arms | A narrow V: 12 out from vertical, because the grip is wide | Vertical, parallel | x 43 gives the same 12 V (hand-computed). |
| | Bar height | 0.7 H above the head | z -19.3 (hairline, in front) / z -16.2 (over the head) | V2 height. With x 43 the highest reachable is about z -15.2, so -16.2 still fits. |
| | Bar depth | Arms look full length, so about vertical: bar over the head or just in front (guess) | V1: arms lean 23 forward. V2: bar over the head. | V2. |
| | Shoulders | Rise about 0.1 H (small) | lift 6 px = 0.24 H | Keep 6: we need it for the height. It is bigger than the reference; accept. |
| Whole rep | Head | Does NOT move. No tilt back, no "through". The bar passes in front of the face. | Back 12 (V1) or 14 (V2) while the bar passes; V2 ends 3 forward | Smaller: try back 6 and no forward 3. Only as much as `gear_overlap_faces` needs. If 0 passes, use 0. |
| | Torso | Upright, still | Still | Keep. |
| | Hips, knees | Straight, still. Feet shoulder width. | Still | Keep. |

### Bar path

- Reference, front view: a straight vertical line for both hands. The bar rises in front of the face (it covers the brow at the middle), then ends above the head with the arms about vertical.
- Ours V1: vertical, ends in front at the hairline. Ours V2: vertical to z -21, then back 12 px over the head.
- Closer one: **V2** for where the bar ends (above the head, arms upright, reads as "overhead" from the front). V1 is closer only in "the head stays still". Nearest believable version: V2 end point + wider grip + elbows out at the middle + a much smaller head tilt.

### Timing

| | Rest at the bottom | Up | Hold at the top | Down |
|---|---|---|---|---|
| Reference, seconds | 0.8 (0.65 before the rise + 0.15 after the fall) | 1.0 | 0.2 (only a soft turn) | 0.95 |
| Reference, at 12 frames per rep | 3 | 4 | 1 | 4 |
| Ours now, at 12 frames (ticks 3, 9, 12, 21 of 22) | 2.2 | 3.3 | 1.6 | 4.9 |
| To match, ticks of 22 (a, b, c, d) | 5, 12, 14, 21 | | | |

- Reference bar height by frame (0 = bottom, 100 = top), 12 frames: 0, 0, 0, 16, 44, 73, 89, 100, 89, 69, 40, 7. Smooth ease in and out, up and down are mirror images.
- Our rise is faster than the reference and our fall slower. The research note says a fast rise fails `speed_jump_ratio`; the reference rise (7 ticks) helps that check.

### The 3 most visible differences (barbell)

1. Elbows: the reference pushes them OUT to the sides (upper arms horizontal at the middle). Ours go forward in front of the chest.
2. Grip: the reference is wide (1.6 S), arms end in a V. Ours is shoulder width, arms parallel.
3. Head and tempo: the reference head never moves and up = down. Ours tilts 12 to 14 back and the fall is 1.5 x the rise.

## 2. Dumbbell press (standing)

### Key poses

| Key pose | Joint | Reference | Ours now | What to set |
|---|---|---|---|---|
| Start (bottom) | Hand height | Jaw to ear level (0.2 H above the chin) | z -46: at the chin | Fine. See the elbow row. |
| | Hand width | 1.5 S between the hand centres | x 47: 1.36 S | Fine. |
| | Upper arm | 36 down-and-out from vertical. Elbows low, a little forward (guess 20). | Elbow wish (-50, -5, -66): about 70 out, nearly a "goalpost" already | Can not copy both (low elbow AND hand at the jaw): our forearm is too short. Middle way: A (-48, -7, -49), elbow wish (-50, -5, -71), about 55 out. Hands just under the chin. |
| | Elbow | About 140 bend, elbow under the wrist | el -115 | Follows. |
| | Forearm | Vertical | About vertical | Keep vertical. |
| | Wrist, grip | Straight. Palms forward. The two handles lie on one line, like a broken bar. | Overhand (palms forward) | Keep. |
| Middle (hands at the top of the head, 37 % of the rise) | Upper arm | Horizontal, straight out to the sides (90) | ry 98 to 138 | Fine. |
| | Elbow | 90: the "goalpost" | el -95 to -55 | Fine. |
| | Hand width | 1.9 S: the hands moved OUT by 0.2 S from the start | Mid (-43, -5, -34): the hands move IN from the start | Waypoints: (-51, -6, -38) at 35 % of the rise, (-45, -4, -27) at 70 %. Out first, then in. |
| Top (lockout) | Elbow | Straight | el -16 | Fine. Rule "top elbow bend <= 12" is close; lift may fix it. |
| | Arms | Vertical, hands exactly over the shoulders (1.0 S) | x 37: 1.07 S | Keep. |
| | Dumbbells | Nearly touch (small gap), level, no clang | Check on the render | Inner plates must not overlap. If they do, x 38 or 39. |
| | Height | 1.0 H above the head | z -18: 0.08 H above the head | Keep (at our limit). |
| | Shoulders | No clear rise | lift 4 | Keep 4 (needed for the height). |
| Whole rep | Head | Still | 0 | Keep. |
| | Torso | Upright, still. No lean back. | Still | Keep. |
| | Hips, knees | Straight, still. Feet shoulder width. | Still | Keep. |

### Hand path

- Reference, front view: an ARC that bulges outward. Width between the hands: 1.5 S (start), 1.9 S (at 20 to 40 % of the rise), 1.6 S (75 %), 1.2 S (90 %), 1.0 S (top). The way down is the same arc backwards.
- Why: the elbow swings on a circle round the shoulder (36 to 90 to 180 from vertical) while the forearm stays vertical until the upper arm is horizontal; only then does the elbow open.
- Ours: a straight slant from x 47 in to x 37. It reads as "push in", not as "open then close".
- Depth: not measurable. Arms look full length at the top, so about over the shoulders (guess). Our y -7 to -2 fits.

### Timing

| | Rest at the bottom | Up | Hold at the top | Down |
|---|---|---|---|---|
| Reference, seconds | 0.55 (0.3 before + 0.25 after) | 1.2 | 0.15 (a turn, not a real stop) | 1.15 |
| Reference, at 12 frames per rep | 2 | 5 | 1 (short) | 4 |
| Ours now, at 12 frames (ticks 3, 9, 12, 21 of 22) | 2.2 | 3.3 | 1.6 | 4.9 |
| To match, ticks of 22 (a, b, c, d) | 2, 11, 12, 20 | | | |

- Reference hand height by frame (0 to 100), 12 frames: 0, 0, 18, 37, 74, 91, 100, 93, 71, 34, 7, 0.
- The height is slow while the elbows swing out (frames 2 to 3), then fast (frame 4). That slow-then-fast step is part of the look.

### The 3 most visible differences (dumbbells)

1. Path: the reference hands go out, then up and in (an arc). Ours go straight in.
2. Start: the reference elbows are low and tucked (36), so the elbows travel a long way. Ours start already wide (70), so the upper arm moves little.
3. Tempo: the reference rise is long (5 of 12) with almost no top hold. Ours rises in 3.3 and holds 1.6.

## 3. What the pages say (in our own words)

- Both: feet shoulder width, stand tall. No swinging or bouncing of the body. Slow, controlled reps.
- Barbell: palms forward, grip wider than the shoulders, bar at shoulder level with a right angle at the elbow. Press straight up to locked arms. Breathe in on the way down, short pause at shoulder level, breathe out on the way up.
- Dumbbells: dumbbells at shoulder level, palms forward. Press until the arms are fully straight. Short pause, then back to the start.
- The text counts the lockout as the "start" of the barbell rep; the video starts at the bottom. We keep the bottom start.

## 4. Open points for the builder (Sonnet)

- `path_move`: an elbow wish per waypoint (barbell middle needs elbows out).
- Per-move timing already exists; the two presses now want different ticks (5, 12, 14, 21 and 2, 11, 12, 20).
- Barbell head tilt: lower it step by step (14, 6, 0) and keep the smallest that passes `gear_overlap_faces`.
- The coaching sources in MOVES-RESEARCH.md say "head back, then through" and "down slower than up". GymStreak shows neither. This file follows GymStreak, as the owner asked. If she prefers the coached look, keep the old timing and head, and take only the grip, elbows and dumbbell arc from here.
