# Are the arms the right size? Can the hands meet?

Date: 9 Dec 2026. Measuring only. No model, move or app file was changed.
Body: the base figure (M04, L16 legs + U2_F0 arms, `lifter_lightdetail_L16_U2_F0.blend`).

How sure this is:
- Sizes of our figure: measured in Blender from the meshes. Exact (1 px = 1 voxel).
- Real-body numbers: standard body-size tables and figure-drawing rules, from memory. Good to about 10 %.
- Hands-meet test: a search over arm poses with the real voxel shapes (80 000 random poses + fine tuning, per case). The search can miss the very best pose, so a gap printed here is "at most this much". Scripts are throwaway, in the scratchpad (`q1/reach.py`, `q1/reach2.py`).

## The answer, first

1. **The arms are the right length for this torso.** Elbow at the waist, wrist at the crotch: both correct. Only the fingertips are 4 px short of mid-thigh.
2. **The body is what is not human: it is very wide.** The shoulder joints are 69 px apart. On a real body of this height they would be about 29 px apart. The arms are 0.72 x a real arm, the shoulders 2.4 x real shoulders.
3. **"The hands can not meet" was too strong.** At chest height they almost meet today: gap 2.5 to 4.6 px, 0 px with the planned 3 px forward shoulder slide. What stays impossible is hands together LOW (in front of the thighs, arms straight): gap about 28 px.
4. **Moving the shoulder pivots inward does not help.** With the art unchanged the arm tears off its shoulder cap as soon as it swings sideways. It makes things worse.
5. **Recommended: arms +4 px (2 upper arm, 2 forearm), pivots stay where they are.** Hands meet at chest height with no clipping, and the fingertips land exactly at mid-thigh.

## 1. The figure, measured

World of the base file: z up, floor at -141, hair top at -5. 1 head = 25 px (hair top to chin).

| Measure | px | heads | share of height | Real body, share of height | Ours / real |
|---|---|---|---|---|---|
| Head height (width 22, depth 24) | 25 | 1.00 | 0.18 | 0.13 | 1.4 |
| Total height | 136 | 5.44 | 1 | 7.5 heads (heroic 8, game figures 5 to 6) | |
| Shoulder JOINT centres, left to right | 69 | 2.76 | 0.51 | 0.21 | 2.4 |
| Outer shoulder width (deltoid to deltoid) | 88 | 3.52 | 0.65 | 0.29 | 2.2 |
| Torso block alone at the shoulders | 50 | 2.00 | 0.37 | | |
| Chest depth (deepest, rows -46 to -53) | 27 | 1.08 | 0.20 | 0.14 | 1.4 |
| Waist width / depth | 36 / 19 | 1.44 / 0.76 | 0.26 | | |
| Hips width (shorts) | 44 | 1.76 | 0.32 | 0.20 | 1.6 |
| Upper arm thickness | 17 to 19 | 0.72 | 0.13 | 0.06 | 2.1 |
| Upper arm, shoulder joint to elbow | 17 | 0.68 | 0.125 | 0.186 | 0.67 |
| Forearm, elbow to wrist | 17 | 0.68 | 0.125 | 0.146 | 0.86 |
| Hand, wrist to fingertips (3D mesh; the 2D art says 11) | 9 | 0.36 | 0.066 | 0.108 | 0.61 |
| Arm, shoulder joint to wrist | 34 | 1.36 | 0.25 | 0.33 | 0.75 |
| Arm, shoulder joint to fingertips | 43 | 1.72 | 0.32 | 0.44 | 0.72 |
| Arm as seen, top of the deltoid to fingertips | 53 | 2.12 | 0.39 | 0.45 | 0.87 |
| Reach used by the moves, joint to fist centre | 38.5 | 1.54 | | | |
| Arm SPAN, fingertip to fingertip | 155 | 6.20 | **1.14** | 1.0 | 1.14 |
| Legs, crotch to floor | 63 | 2.52 | 0.46 | 0.47 to 0.50 | 0.95 |
| Chin to crotch | 48 | 1.92 | 0.35 | 0.37 to 0.40 | 0.9 |

Where the arm ends, against the body (the figure-drawing landmarks):

| Landmark rule | Ours | Verdict |
|---|---|---|
| Elbow at the waist | elbow z -61; the waist band is z -58 to -68, the navel dots z -59 and -61 | correct |
| Wrist at the crotch | wrist z -78; crotch z -78 | correct |
| Fingertips at mid-thigh | fingertips z -87; mid-thigh z -91 (crotch -78, knee -104.5) | 4 px short |
| Arm span = height | 155 against 136 | 14 % too WIDE, not too narrow |

Reading:
- Top to bottom the figure is a normal body with a big head: legs 46 %, chin to crotch 35 %. Close to real.
- Side to side everything is about double: shoulders 2.2 to 2.4 x, arm thickness 2.1 x, hips 1.6 x. That is the chunky style.
- The arm was fitted to the torso landmarks, and it fits. It only looks short because it hangs from shoulders that are far apart.
- The span shows it best: 155 px is more than the height. In a real body the shoulders give 20 % of the span. Here they give 45 %.
- Reach against shoulder spacing: ours 38.5 / 69 = 0.56. Real about 1.7. To get the real ratio with these shoulders the arm would be 117 px. No small fix gets there. The question is only: what must the hands be able to do.

## 2. Can the two hands meet in front of the chest?

Test: left arm (the right mirrors it). Find the pose where the hand comes closest to the middle line. The gap is the space between the two hands.
Rules of the test:
- fist centre at chest height (z -40 to -58) and in front of the chest;
- no arm voxel inside the torso, head or shorts ("strict"), or at most 1 px deep ("1 px sink");
- no arm across the middle line (it would be inside the other arm);
- joint limits: elbow 0 to 150, upper arm at most 45 degrees inward of straight ahead (clinical range). Today's check in `animate.py` allows only 20;
- shoulder lift 0 to 6 px (as today).

### Test A: hands together, any elbow position

| Case | Gap strict, 20 inward (today's limit) | Gap strict, 45 inward | Gap, 1 px sink | Gap, 1 px sink + 3 px forward shoulder slide | Arm off its shoulder cap |
|---|---|---|---|---|---|
| (a) today's rig | 3.9 px | 2.5 px | 0.5 px | 0 | 0 px |
| (b) pivots 3 px inward, art unchanged | 1.9 | 1.2 | 0 | 0 | 3.2 to 4.7 px |
| (b) pivots 6 px inward | 0 | 0 | 0 | 0 | 7 to 10 px |
| (b) pivots 9.5 px inward (at the torso edge) | 0 | 0 | 0 | 0 | 11 to 15 px |
| (c) arms +4 px | 0 | 0 | 0 | 0 | 0 px |
| (c) arms +8 px | 0 | 0 | 0 | 0 | 0 px |
| (d) pivots 6 px inward + arms +4 px | 0 | 0 | 0 | 0 | 8 to 9 px |

The pose that wins today: upper arms forward 75 to 90 degrees and 20 to 28 degrees inward, elbows high (at shoulder height), forearms folded across the chest. Fists about 5 px in front of the chest.

"Arm off its shoulder cap": in (b) the pivot is no longer on the arm's centre line. When the arm twists or swings sideways, its top end moves away from the shoulder cap. The joint ball is 7 px. More than about 3 px shows as a step or a hole. The zero gaps of (b) are bought with exactly that.

### Test B: the same, but honest poses only

Two more rules: the elbows stay BELOW the hands (a goblet hold, a rope, a close grip), and the arm may leave its shoulder cap by 3 px at most.

| Case | Gap strict | Gap, 1 px sink | Gap, 1 px sink + 3 px forward slide |
|---|---|---|---|
| (a) today's rig | 4.6 px | 1.3 px | 0 |
| (b) pivots 3 px inward | 3.3 | 0.8 | 0 |
| (b) pivots 6 px inward | 17.0 | 16.5 | 16.0 |
| (b) pivots 9.5 px inward | 28.3 | 28.1 | 28.2 |
| (c) arms +4 px | **0** | 0 | 0 |
| (d) pivots 6 px inward + arms +4 px | 13.4 | 12.7 | 12.1 |

- (b) fails once the arm must stay on its shoulder: with the pivot 6 px off the centre line, any swing or twist over about 29 degrees tears the arm off. The arm can hardly move, so the gap grows from 4.6 to 17 px.
- (c) is the only case with gap 0, no clipping, elbows down, arm on its shoulder. Pose: upper arm 55 degrees forward, 25 inward, elbow at (x 27, 14 px in front, z -53), fists at z -46.

### What stays impossible in every case: hands together LOW

Worked out from the lengths (not searched). The shoulders are 69 px apart, so the hanging fists are 71 px apart.

| Where the hands should meet | Today (reach 38.5) | Arms +4 (reach 42.5) | Needed |
|---|---|---|---|
| Band of heights where they can meet | z -28 to -60: chin to just above the navel | z -20 to -68: brow to the waist line | |
| In front of the crotch, arms straight (kettlebell deadlift, swing, narrow grip on a bar at the thighs) | gap about 28 px | gap about 18 px | reach 47.5 = arms +9 px |

So "two hands on one small thing held low" still needs the engine's reach rule: the handle is drawn wider, or the hands stay apart. That is a few lifts (kettlebell deadlift, swing, pull-through), not 40 to 60.

## 3. The real cause

| Suspect | Guilty? | Numbers |
|---|---|---|
| Arm too short | A little. | Right for the torso (elbow and wrist on their landmarks). 0.72 x a real arm against the height. 4 px short at the fingertips. |
| Shoulder joints too far apart | **Yes, the main cause.** | 69 px = 0.51 of the height. Real 0.21. But this IS the body: the chest block alone is 50 px wide. The joints can not come closer without redrawing the torso narrower. |
| Pivot in the wrong place inside the arm | No. | The pivot is on the arm's centre line, 9.5 px out from the torso side, 10 px under the deltoid top. A real joint also sits about mid-arm, inside the deltoid. Moving it inward with the art unchanged only breaks the shoulder (test B). |
| Arm, hand or deltoid too bulky | Partly. | Upper arm 17 to 19 px thick, chest 27 px deep with a round front corner at x 20 to 24. The upper arm (17 long) is shorter than half the chest depth plus its own half thickness (15 + 8 = 23). So it can never lie across the front of the chest: only the forearm crosses. A real chest is soft and the arm sinks into it. Voxels do not. The 1 px sink column shows what that costs: about 2 to 3 px of gap. |

## 4. What each choice changes to the eye, at rest

| Choice | Standing still | In motion |
|---|---|---|
| (a) keep today's rig + the planned 3 px forward shoulder slide | nothing | hands meet at the chest only with elbows high or 1 px of sink; overhead the fist centre stops at hair-top height (z -5.5) without a shrug |
| (b) pivots inward, art unchanged | nothing | arm leaves the shoulder cap by 3 to 15 px on any sideways swing; in a lateral raise the arm sits that many px higher and reaches that many px less far out. The shoulder ball must be rebuilt. |
| (c) arms +4 px (upper +2, fore +2) | elbow z -61 -> -63 (still inside the waist band -58 to -68); wrist -78 -> -82, 4 px under the crotch line; fingertips -87 -> **-91 = mid-thigh exactly**; span 155 -> 163 px | hands meet at the chest, strict; a straight arm overhead ends 4 px higher (fist centre 4 px above the hair without a shrug, 10 px with the 6 px shrug) |
| (d) both | as (c) | as (b): the shoulder breaks |

## 5. Recommendation

**(c): arms +4 px, as `make_arms.py --upper=4 --fore=2` (today is `--upper=2 --fore=0`). Leave the pivots where they are. Keep the planned 3 px forward shoulder slide.**

- It is the only case that passes the honest test with no clipping.
- It moves the fingertips onto their canon landmark. The cost is a wrist 4 px under the crotch line. The owner should see both arms side by side on one page before it is taken.
- It also gives the overhead press 4 px more height, which the press research asked for.
- It does NOT make hands meet low. For those few lifts the handle is drawn wider.
- Not recommended: moving the pivots (breaks the shoulder), or +8 px (no further gain at the chest; the fingertips would hang 4 px below mid-thigh).

One thing to do with it: `animate.py` allows the upper arm only 20 degrees inward of straight ahead. The real range is about 45. With 20, today's rig has a 3.9 px gap; arms +4 px still reach 0.
