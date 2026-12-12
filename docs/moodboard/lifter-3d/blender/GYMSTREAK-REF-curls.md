# GymStreak reference: the three curls

Analysis only. No code, no moves changed. Read with `moves.json` and `MOVES-RESEARCH.md`.
The presses and raise / shrug / upright row are in the other workers' files.

How it was measured:
- Each page has one looping demo video. Watched in the in-app browser only: paused, seeked, looked at 12 to 24 stills per loop. Nothing was downloaded or saved.
- Used for MOTION only (angles, paths, timing). The look is theirs, not ours to copy.
- One fixed camera, front three-quarter view. There is no side view. So:
  - Elbow angles and heights: by eye, about +/- 10 degrees.
  - Forward drift of the upper arm: weak, hard to see from the front. Treat as "small".
  - Times: sampled every 0.13 to 0.25 s, so about +/- 0.1 s.
- Pixel tracking was not possible (the browser blocks reading the video pixels). All numbers are eye estimates.
- Angles: 0 = arm hanging, elbow straight. Ours are from `moves.json` (`el` negative = bend).

Pages:
- https://www.gymstreak.com/exercises/barbell-bicep-curl (loop 3.23 s, one rep)
- https://www.gymstreak.com/exercises/dumbbell-bicep-curl (loop 3.47 s, one rep, both arms together)
- https://www.gymstreak.com/exercises/alternate-hammer-curl (loop 5.97 s, one rep per arm, one after the other)
- cross-body-hammer-curl: not watched.

## 1. Barbell curl (`curl_bar`)

| Key pose | Joint | Reference | Ours now | What to set |
|---|---|---|---|---|
| Start | Elbow bend | About 15-20. Never fully straight. | 26 | Keep 26 (the bar must clear the shorts). 22 if the checks allow. |
| Start | Upper arm | Hangs, a little out to the side (about 5-8) | Forward 8, out 0 | Keep. Out 3-4 only if the wider grip below is taken. |
| Start | Bar | Rests at the top of the thighs, on the shorts hem | Just in front of the shorts | Keep. |
| Top | Elbow bend | About 140-145 | 130 | Try 135. Back to 130 if the bar touches the chest. |
| Top | Bar height | Level with the shoulders, in front of the collarbone | Fist about 3 px under the shoulder joint (worked out by hand) | Matches. Check on one frame. |
| Top | Upper arm | Stays at the side. Small drift forward, not measurable from the front. | Forward 12 (4 more than the start) | Keep. |
| Top | Forearm | Near vertical, hands straight above the elbows | Not measured | Look at one front frame: fists over the elbows. |
| All | Grip | Underhand. Hands about 1.2 x shoulder width, outside the hips. | Underhand, about shoulder width | Keep. Wider is optional: 2-3 px more per side. |
| All | Wrist | Straight, in line with the forearm | Fixed | Keep. |
| All | Shoulder lift | None | 0 | Keep. |
| All | Torso, head, legs | Still. Head level, eyes a little down. Knees straight, feet hip width. | Still | Keep. |

Bar path: an arc around the elbow, from the thighs to shoulder height. Stays about a hand away from the body.

Timing, reference: rest about 0.6 s, up 1.2 s, hold 0.4 s, down 1.0 s.

| At 12 frames per rep | Rest | Up | Hold | Down |
|---|---|---|---|---|
| Reference | 2 | 5 | 1 | 4 |
| Ours now (22 ticks 2 / 6 / 2 / 11, scaled) | 1 | 3 | 1 | 6 |
| What to set | Keep ours. | | | |

The reference goes down as fast as up. The research brief asks for a slower way down. That is still the better advice, and the page text itself says "slowly".

Three most visible differences:
1. The reference curls higher: elbow 140-145 with the bar at the shoulders. Ours stops at 130.
2. The reference grip is wider than the shoulders. Ours is shoulder width.
3. The reference tempo is even (up 5, down 4). Ours has a quick rise and a long way down.

Page cues, in short: underhand grip at shoulder width. Elbows fixed. Squeeze at the top. Keep a small bend at the bottom, do not let the arms hang. Slow, no swing.

## 2. Dumbbell curl (`curl_db`)

| Key pose | Joint | Reference | Ours now | What to set |
|---|---|---|---|---|
| Start | Elbow bend | About 10-15 | 8 | Keep. |
| Start | Upper arm | Hangs, out about 10 | Forward 2, out 8 | Keep. |
| Start | Wrist | Palms face the thighs | Thumb forward | Same. Keep. |
| About 1/3 of the rise (elbow about 60) | Wrist | Already palm up. The turn is over early. | Palm up at elbow 60, the middle of the rise | Matches in angle. Optional: finish the turn at elbow 45-50. |
| Top | Elbow bend | About 115-120. Forearm about 30 above level. | 125 | Keep 125. |
| Top | Dumbbell height | Lower chest. NOT at the shoulders. | Near the shoulder | Keep ours. The page text says "near shoulder height"; the video stops short. |
| Top | Forearm, seen from the front | Angles outward about 15. Hands wider than the elbows. | Straight ahead (twist 0) | Try turning the upper arm out 10-15 at the top (`up` rz). Check the sign on one frame: the fists must move OUT. Skip it if it looks odd on our body. |
| Top | Upper arm | Stays at the side | Forward 10 | Keep. |
| All | Shoulder lift, torso, head, legs | None, still | Still | Keep. |

Hand path: each fist on its own arc around its elbow. The arcs open a little outward at the top.

Timing, reference: rest about 1.5 s, up 0.6 s, hold 0.7 s, down 0.6 s. A quick rep with a long pause at the bottom.

| At 12 frames per rep | Rest | Up | Hold | Down |
|---|---|---|---|---|
| Reference | 5 | 2 | 3 | 2 |
| Ours now | 1 | 3 | 1 | 6 |
| What to set | Keep ours. Optional: hold 2 instead of 1. | | | |

Do not copy the reference tempo: 2 frames up reads as a jerk at 12 frames, and the long rest looks like a frozen loop.

Three most visible differences:
1. The reference top is lower (lower chest, elbow about 115-120). Ours goes to the shoulder. Ours is the better form.
2. The reference forearms fan outward at the top. Ours go straight up.
3. The reference snaps up and down in 0.6 s each and waits long at the bottom. Ours is slow down, short rest.

Page cues, in short: start with straight arms, palms to the thighs. Turn the palms up early, not at the top. Upper arms stay at the sides. Stop when the forearms are near vertical. Wrists straight. Lower all the way to straight arms, under control. Faults named: swinging, elbows drifting forward, half reps, dropping the weights.

## 3. Hammer curl (`hammer`)

| Key pose | Joint | Reference | Ours now | What to set |
|---|---|---|---|---|
| All | Arms | ONE arm at a time. The other hangs still. | Both together (`mirror: true`) | Owner's choice, see below. |
| Start | Elbow bend | About 5-10 | 8 | Keep. |
| Start | Upper arm | Hangs, out about 8-10 | Forward 3, out 8 | Keep. |
| Top | Elbow bend | About 140. Forearm near vertical. | 120 | Try 128-130. Back to 120 if the dumbbell touches the shoulder. |
| Top | Hand | Just in front of the shoulder, at shoulder height. The top plate is at chin height. | Lower, about mid-chest | Follows from the elbow change. |
| Top | Upper arm | Stays at the side. No visible drift. | Forward 10 | Keep. 8 is fine too. |
| All | Wrist | Thumb up all the way. The handle stays upright. No turn. | Neutral, fixed | Matches. Keep. |
| All | Shoulder lift, torso, head, legs | None, still. No lean to the working side. | Still | Keep. |

Hand path: an arc around the elbow, straight forward and up, in line with the shoulder. It does not cross the body.

Timing, reference, per arm: up 0.8 s, hold 0.2 s, down 0.8 s. Then a rest of about 1.6 s before the other arm, and about 0.7 s after it.

| At 12 frames per rep | Rest | Up | Hold | Down |
|---|---|---|---|---|
| Reference, one arm, rest shortened | 2 | 4 | 1 | 5 |
| Ours now | 1 | 3 | 1 | 6 |
| What to set | Keep ours. | | | |

Alternating arms: what it would take.
- `mirror: false`, and keys for each arm. One loop then holds two reps, so 24 frames, not 12.
- This is a rig and sheet change, not a tuning change. It is the owner's call.
- Nearest version with no rig change: keep both arms together. That is a plain "hammer curl" and is correct form. It only differs from the page name "alternate".

Three most visible differences:
1. The reference alternates the arms. Ours lifts both at once.
2. The reference curls higher: hand at the shoulder, elbow about 140. Ours stops at 120.
3. The reference has almost no hold at the top (0.2 s) and an even up and down.

Page cues, in short: palms face the thighs. Elbow and upper arm fixed. Curl until the dumbbell is at shoulder level. Squeeze, lower slowly. Then the other side. No rocking, no momentum. Allowed variation: lift one arm while the other comes down.

## 4. What our figure cannot copy

- Arm length. Our reach is short (about 0.56 x the shoulder width before the arm fix). The reference arm is about 1.5 x. So the same elbow angle puts our fist closer to the shoulder and the chest. Always let the height of the fist decide, not the angle: bar and hammer end at shoulder height, the dumbbell curl a little under it.
- Start bend. The reference bar rests on the thighs with a 15-20 bend. Our shorts stick out, so we need about 26 to clear them. That is close enough and reads the same.
- Big head. At the top the reference bar sits under the chin with room to spare. On ours the chin is low and wide. Check that the bar and the dumbbells stay under the chin (z below -45) and off the face.
- Grip width. The reference barbell grip is about 1.2 x the shoulders. Our arms hang almost straight down, so a wider grip needs the arm to go out 3-4 degrees. Small gain, optional.
- No side view in the reference. It cannot confirm or deny our forward drift numbers (8 to 12). Those stay as the research brief set them.

## 5. Short list for the builder

| Move | Change | Sure? |
|---|---|---|
| curl_bar | Top elbow 130 to 135, if the chest stays clear | Try, checks decide |
| curl_bar | Grip 2-3 px wider per side | Optional |
| curl_db | Turn the upper arm out 10-15 at the top | Optional, check the sign |
| curl_db | Nothing else. Ours is already closer to the page text than the page video. | Sure |
| hammer | Top elbow 120 to 128-130, if the dumbbell clears the shoulder | Try, checks decide |
| hammer | Alternate the arms | Owner decides. Needs 24 frames and unmirrored keys. |
| All three | Timing: keep ours (slow way down) | Sure |
