# GymStreak reference: lateral raise, barbell shrug, upright row

Analysis only. No code, no move was changed. Motion only (angles, paths, timing), never the art.

How it was measured:
- Watched in the in-app browser. Nothing was downloaded or saved.
- Each page has one looping .webm with exactly ONE rep per loop.
- The video was paused and stepped 12 times per rep (24 for the raise). Start, middle and top were looked at enlarged.
- Shrug and row timing: a time strip of 48 samples per rep (one thin column of the video per sample), so the bar and shoulder height can be read against time.
- The camera is a little above and a little to the side. All angles are read by eye: trust them to about 10 degrees. Heights against body landmarks (chin, shoulder, chest) are much surer.
- "Ours" = `moves.json` as it was when this was written (another worker is editing it). Axes as in `MOVES-RESEARCH.md`: `up` = [forward-, out+, twist], `el` negative = bend, `lift` = shoulder up px.

Pages:
- https://www.gymstreak.com/exercises/lateral-dumbbell-raises (3.15 s per rep)
- https://www.gymstreak.com/exercises/barbell-shrug (3.41 s per rep)
- https://www.gymstreak.com/exercises/barbell-upright-row (3.21 s per rep)

## 0. One finding for all three: the reference tempo is even

- All three reference loops go up and down at the SAME speed, with a soft start and stop, a very short top hold (0.2 to 0.3 s) and a long rest at the bottom (0.6 to 1.1 s).
- That is not what the pages' own text says ("pause at the top", "lower slowly", shrug: "hold a full second"). The video is a smooth game loop, not a coached tempo.
- Our timing (fast up, hold, slow down) follows the text and the research. So: keep ours as the base. The even tempo is the fallback when the `speed_jump_ratio` check fails (it already fails for upright).

## 1. Lateral raise

Form cues on the page, in my words: feet shoulder width, dumbbells at the thighs with palms in. Body still, small fixed elbow bend, palms face down on the way up. Stop just over shoulder height. Short pause, slow way down. No swing, back straight.

| Key pose x joint | Reference | Ours (raise_20 / raise_30) | What to set |
|---|---|---|---|
| Start: where the dumbbells are | IN FRONT of the thighs, the two dumbbells almost touch in front of the hips. Arms about 10 forward, 0 out. | Beside the thighs: up (-3, 6, 0) | Our hands can not meet (short arms). Nearest: up (-10, 2, 0), dumbbells in front of each thigh. Show both starts to the owner. |
| Start: elbow | Bent about 10 to 15 | el -15 | Keep |
| Start: hand | Palms in, thumbs forward, handle points front to back | wr (0, -90) | Keep |
| Middle (45 out) | Arm stays one straight line, no extra bend, hand not ahead of the elbow | Same pose all the way | Keep |
| Top: how high | Hands AT shoulder height, the top of the dumbbell just over it. About 90 out. | 81 out | 85 to 88 if the check "fist not above shoulder" (z <= -60) still passes. 81 reads a little low next to the reference. |
| Top: how far forward | Nearly straight sideways. From the front the arm shows its full length: 0 to 15 forward. | 20 / 30 | raise_20 is the closer one. 30 is clearly too far forward. Closest of all would be 10 to 15. |
| Top: elbow | About 10, same as the start. Elbow level with the hand or a touch below the shoulder line. Hand never above the elbow. | el -15 fixed | Keep (-10 also fine) |
| Top: hand and dumbbell | Palm down, knuckles up, thumb forward and level. Handle front to back, dumbbell level. No "pouring". | wr (0, -90) fixed | Keep |
| Shoulders | Traps rise a tiny bit at the top | lift 0 | Keep 0, or try lift 1 at the top |
| Torso, head, knees | All still. Upright, knees straight, head forward. | 0 | Keep |

Timing, 12 frames per rep:

| | rest | up | hold | down |
|---|---|---|---|---|
| Reference (3.15 s) | 3.25 (0.85 s) | 4 (1.05 s) | 0.75 (0.2 s) | 4 (1.05 s) |
| Ours now | 1.6 | 3.3 | 1.6 | 5.5 |
| Set | Keep ours. If it looks rushed: up 4, hold 1, down 5, rest 2. | | | |

The 3 most visible differences:
1. Start: reference dumbbells sit in front of the hips, ours hang beside the thighs.
2. Top: reference arms go nearly straight sideways. raise_30 looks like a half front raise next to it; raise_20 is close.
3. Height and tempo: reference reaches full shoulder height (ours 81) and lowers as fast as it lifts.

## 2. Barbell shrug

Form cues on the page, in my words: stand tall, chest out, overhand grip at shoulder width. Lift the shoulders straight to the ears. Hold one second, lower slowly. No bounce, no swing. The page also says "look up slightly"; the video does NOT do it (head stays still).

| Key pose x joint | Reference | Ours | What to set |
|---|---|---|---|
| Start: arms | Hang straight down, 0 to 5 forward. The bar rests ON the upper thighs. | up (-14, 0, 0) | 14 forward is the biggest gap. Go as near to -6 as the shorts overlap check allows. |
| Start: elbow | About 5, looks straight | el -8 | Keep |
| Grip | Overhand, hands just outside the hips, about shoulder width | bar, fists x 36 (shoulder 34.5) | Keep |
| Top: shoulder height | Up about a quarter of a head (18 to 21 px on a head of about 75 px; about 3 % of body height). The neck gets visibly shorter. | lift 6 = 0.24 of our 25 px head | Keep 6. It matches by head size. |
| Top: bar | Rises exactly as much as the shoulders, straight up, slides on the thighs | Follows lift | Keep |
| Top: elbows | Do not bend more. Arms stay straight. | el -8 fixed | Keep fixed |
| Shoulder roll | None. Straight up, straight down. | None | Keep |
| Head | Does not move. No chin forward, no look up. | head 0 | Keep 0. Only the shoulders, arms and bar move; the head must not ride up with `lift`. |
| Torso, knees | Upright, no lean, knees straight | 0 | Keep |

Timing, 12 frames per rep:

| | rest | up | hold | down |
|---|---|---|---|---|
| Reference (3.41 s) | 3.75 (1.07 s) | 3.5 (1.0 s) | 1 (0.28 s) | 3.5 (1.0 s) |
| Ours now | 1.6 | 2.7 | 2.7 | 4.9 |
| Set | Keep ours: the long hold is the point of a shrug and the page text asks for it. The move is only 6 px, so a clear hold helps the eye. | | | |

The 3 most visible differences:
1. Arms: reference arms hang straight with the bar on the thighs; ours hold the bar 14 degrees out in front.
2. Tempo: reference rises slowly (1 s) and barely holds; ours snaps up and holds long.
3. Rest: reference waits about 1 s at the bottom between reps; ours starts again almost at once.

## 3. Barbell upright row

Form cues on the page, in my words: overhand grip, shoulder width. Pull the bar straight up along the body to shoulder level, elbows out to the sides. Elbows always higher than the forearms, the elbows lead. Short pause, slow way down. No lean forward or back.

Note: the text says "to shoulder level", but the VIDEO goes higher. Read the top row below with that in mind.

| Key pose x joint | Reference | Ours | What to set |
|---|---|---|---|
| Start: arms and bar | Arms nearly straight, elbows turned a little out (10 to 15). Bar on the upper thighs. | Fist (-30, -12, -96), el -30 | Good. If the start looks bent, check why el is -30 on an almost straight reach. |
| Grip width | NARROW: about 0.6 of the shoulder width, hands inside the hips, about 1.5 fists apart | x 30 of 34.5 = 0.87 | Can not be copied (our hands can not come closer). Keep x 30. |
| Middle (bar at the navel) | Elbows already out to the sides and above the wrists, at lower chest height | Similar (el -62 to -98) | Keep |
| 3/4 of the way up | Bar at the lower chest, elbows AT shoulder height, upper arms level | This is our TOP: fist z -68, elbow at shoulder height | - |
| Top: bar height | At the collarbone, a little under the chin = shoulder joint height | Fist z -68, that is 7.5 px under the shoulder joint | Reference top = z -63 to -62. See the two versions below. |
| Top: elbows | ABOVE the shoulders, at ear height. Upper arm about 30 above level. | Level with the shoulder (out 85) | Reference = elbow about z -54 to -52 |
| Top: forearms and wrists | Forearms hang down and in from the elbows, about 45 from straight down. Wrists bent, the hands hang from the bar. | wr (0, 0) | Optional: wrist bend 15 to 20 at the top |
| Top: shoulders | Clear shrug, traps bunch up (about 0.15 head) | lift 2 (0.08 head) | lift 3 to 4 |
| Bar distance from the body | Close all the way: on the shorts at the start, about half a fist off the chest at the top | y -12 to -20 | Keep. Do not let it drift further out at the top. |
| Head | Still, eyes a little down | head 0 | Keep |
| Torso, knees | Upright, no lean back, knees straight | 0 | Keep |

Two versions to show the owner (rule: show all variants):
- V-safe (now): bar to the lower chest, elbows at the shoulders. This is what the research and the page TEXT say.
- V-ref: top fist (-30, -20, -63), elbow wish about (-50, -6, -54), lift 3 to 4. This is what the page VIDEO shows. It is also close to the old top from before the research (fist at shoulder height, elbow 7 px above).
- Our chin is at z -45, so even V-ref leaves 18 px of room under the big head. Do not go higher than that.

Timing, 12 frames per rep:

| | rest | up | hold | down |
|---|---|---|---|---|
| Reference (3.21 s) | 2.25 (0.6 s) | 4.5 (1.2 s) | 0.75 (0.2 s) | 4.5 (1.2 s) |
| Ours now | 1.6 | 3.3 | 1.1 | 6 |
| Set | This move fails `speed_jump_ratio` (0.77). Try the reference shape: rest 2, up 4.5, hold 1, down 4.5. The bar height against time in the reference is close to a sine wave. | | | |

The 3 most visible differences:
1. Top height: reference pulls to the collarbone with the elbows above the shoulders; ours stops at the lower chest with level elbows.
2. Grip: reference hands are close together; ours are almost shoulder wide (rig limit, keep).
3. Shoulders and tempo: reference shrugs clearly at the top and moves evenly up and down; ours lifts 2 px and rises fast.

## 4. Where the reference can not be copied

| Thing | Why not | Nearest believable |
|---|---|---|
| Raise start with the dumbbells touching in front | Our arms are 0.56 of the shoulder width, hands can not meet | Each dumbbell in front of its own thigh |
| Narrow row grip | Same | x 30, as now |
| Row travel of 2 head heights | Our head is huge, our arms short. Thigh to collarbone is about 1.3 of our heads. | Solve the hand path to body landmarks (thigh, chest, collarbone), not to angles |
| Shrug as 3 % of body height | That would be about 3 px, too small to see | A quarter of OUR head = 6 px, as now |

Not sure about:
- Forward angle of the raise (0 to 15): read from arm length in a front view, the weakest number here.
- All bends under 15 degrees.
- The reference model's frames could not be read as pixels (the browser blocks it), so there are no measured curves, only what the stepped frames and the time strips show.
