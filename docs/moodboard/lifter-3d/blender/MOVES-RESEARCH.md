# Lift moves: research brief

Research only. No code, no animation was changed. A Sonnet worker applies section 4.
Read with: `moves.json`, `gen_moves.py`, `frames_moves/checks.json`.

How sure this is:
- Coaching facts: read from the sources at the end. Most are coaching sites, not lab papers. Where sources disagree, it says so.
- Rig numbers (px): worked out by hand from `gen_moves.py`, the joint files and four rendered frames. They were NOT run through the solver. Treat every px value as "try this first, then let `animate.py` checks decide".

## 1. The one big finding: our arms are short

| Fact (art px, torso frame) | Value | From |
|---|---|---|
| Shoulder joint | x 34.5, z -60.5 | torso_joints.json |
| Arm reach, shoulder to fist centre | 38.5 (17 upper + 17 fore + 4.5 fist) | arms_joints, GRIP |
| Chin bottom / hair top | z -45 / z -20 | proportions.json (rows 29 and 4) |
| Face front | about y -13 | measured on press_bar/a090_06.png |
| Shorts front | about y -10 | measured on curl_bar/a090_00.png |
| Highest fist, arm straight up, no shrug | z -22 | -60.5 + 38.5 |

- A real arm is about 1.6 x the shoulder width. Ours is 0.56 x (38.5 / 69).
- So a straight arm ends 2 px BELOW the hair top. A bar can not sit over the head without a shoulder lift.
- The hands can not meet in front of the chest. A narrow upright row grip is impossible.
- Result: mocap angles would put the hands in wrong places. We must keep solving the HAND PATH (as press and upright already do) and only borrow the shape and timing from real lifts.

## 2. What the real lifts look like

Angles are for a real person. 0 = arm hanging, elbow straight.

| Move | Start | End (top) | Path, grip | Torso, head, legs | Do NOT show |
|---|---|---|---|---|---|
| Barbell curl | Elbow almost straight (5-10 bend). Bar on the thighs. | Elbow 130-140. Upper arm drifts 5-15 forward, no more. | Arc around the elbow. Underhand, shoulder width. | Still. Knees soft. Chest up. | Elbows swinging far forward. Leaning back. Half reps. Dropping the bar. |
| Dumbbell curl | Arms hang, palms face the thighs or forward. | Same as bar. Palms up (supinated). | Each fist on its own arc. Wrist turns out in the first half. | Still. | Same as bar. Elbows flaring out. |
| Hammer curl | Arms hang, thumbs forward. | Elbow 125-135. Thumb points at the shoulder. | Neutral grip all the way. No wrist turn. | Still. | Wrist turning. Swinging. |
| Overhead press, bar | Bar on the front of the shoulders, under the chin. Grip just outside the shoulders. Forearms vertical. Elbows a little in front of the bar. | Elbows locked. Bar over the shoulder joint and mid-foot. Shoulders shrugged up. | Close to a vertical line near the face. The body moves around the bar. Overhand, thumbs round. | Start: small lean back from the hips, chin pulled back. After the bar passes the forehead: head and chest come forward "through". Glutes and legs tight, knees locked. | Knee dip (that is a push press). Big back arch. Bar far in front at the top. Half reps. Head craned forward. |
| Dumbbell press | Dumbbells at jaw-ear height, just outside the shoulders. Elbows under the wrists, 20-30 in front of straight sideways. | Arms straight, dumbbells over the shoulders. They move in a little, do not touch. | Up and slightly in. Overhand or half-turned. | Spine neutral. No lean back. | Leaning back (turns into an incline press). Elbows behind the body. Clanging the weights. Stopping half way. |
| Lateral raise | Dumbbells at the sides, elbows bent 10-20, fixed. | Arms at shoulder height, not higher. 15-30 in front of straight sideways (scapular plane). | Wide arc. Thumbs forward or level. Elbow never under the wrist. | Still. Tiny forward lean is fine. | Shrugging. Hands above the elbows. Going above the shoulders. Swinging. Pinky up ("pouring"). |
| Barbell shrug | Arms straight, bar on the thighs, overhand, just outside the thighs. | Shoulders straight up to the ears. Elbows still straight. | Straight up, straight down. | Head neutral. Short hold at the top. | Rolling the shoulders. Bending the elbows. Chin poking forward. Bouncing. |
| Upright row | Arms straight, bar on the thighs, overhand. | Bar at the lower chest. Elbows at shoulder height, above the wrists. | Bar slides up close to the body. Elbows lead, out to the sides. | Still, no lean back. Shoulders rise a little with the bar. | Bar to the chin. Elbows far above the shoulders. Very narrow grip. Swinging. |

Where sources disagree:
- Upright row height. Healthline and the Schoenfeld 2011 paper (via Wikipedia): stop at chest, elbows at shoulder height. NSCA manual excerpt: elbows level or slightly above. We take the safe one.
- Upright row grip. Shoulder width (Healthline, NSCA) to wider (Les Mills). Wide is safer. Our rig forces wide anyway.
- Press path. StrongLifts says a vertical line. Others describe a small backward curve at the top. Both end with the bar over the shoulders.
- Shrug lean. One source wants a forward lean, another says no lean. We keep it upright.

Tempo:
- Studies: reps from 0.5 to 8 s grow muscle about the same. A slower way down with a faster way up is the usual advice (Wilk review, Schoenfeld meta-analysis).
- Coaching: about 1 s up, short hold, 2 s down. Shrug and raise: hold the top. Press: short reset at the bottom, no bounce.
- Our loop now: up 7 ticks, hold 3, down 7 (of 22). Up and down are equal. Real reps are not.

## 3. Open motion data

| Source | Has our moves? | Format | Licence | Use in a paid app? | Retarget effort |
|---|---|---|---|---|---|
| Fit3D (AIFit) | 47 exercises: barbell, dumbbell, warm-up. Exact list not on the page. | SMPL-X / GHUM meshes, 25-joint skeletons, 50 fps | Research only. "any use for commercial purposes, is prohibited" | NO (paid licence by email only) | Medium |
| FLAG3D | 60 fitness actions, list not shown | SMPL, skeleton, raw mocap | Signed agreement, research only, signer must be a professor | NO | Medium |
| AMASS | General motion, little gym | SMPL | Non-commercial research | NO | Medium |
| Bandai Namco motion set | No lifts | BVH | CC BY-NC-ND | NO | - |
| M3GYM, ALEX-GYM-1, EC3D | Gym video sets | Keypoints, meshes | Not found; paper sets, likely research only | Not confirmed | High |
| CMU mocap | General motion. No barbell lifts found (not fully checked). | ASF/AMC, BVH conversions | Free, also in commercial products. Do not resell the data itself. Credit asked. | YES | Medium, but nothing to take |
| Mixamo | Some gym clips (seen in the past, not re-checked now) | FBX | Royalty free for commercial work. Raw files may not be passed on. Needs an Adobe login. | YES, baked into our own frames | Medium. The owner must log in and download. |
| Rokoko free library | About 150 moves, lifts not confirmed | FBX / BVH | Commercial use allowed (check current terms) | Probably | Medium |
| free-exercise-db | 800+ exercises, each with start and end PHOTOS and steps. No motion. | JSON + images | Unlicense (public domain) | YES, no credit needed | None: reference only |
| wger exercise list | Text and images | JSON | CC-BY-SA per item | Yes with credit and share-alike | Reference only |

Recommendation: keep hand-keyed angles. Do not import motion data.
- Every set that truly has our lifts is research-only.
- The legal sets do not have barbell lifts.
- Our body is far from human (section 1). Copied angles would miss the bar. We would re-solve the hand path anyway.
- We render 12 frames per rep. Two good key poses plus the path are all the data we use.
- Best legal reference: free-exercise-db (public domain start/end photos). Use it to check each key pose by eye. If the owner ever wants real motion for a later move, Mixamo is the legal route and she downloads it herself.

## 4. What to change, move by move

Axes as in `gen_moves.py`: `up` = [rx forward-, ry out+, rz twist], `el` negative = bend, `lift` = shoulder up px, `head` negative = back. Fist targets are (x, y, z) of the LEFT fist, y negative = in front.

### 4a. Timing (all moves)

`LOOP` is one global now. Make it a per-move argument. Ticks of 22:

| Move | rest | up | hold top | down | a, b, c, d |
|---|---|---|---|---|---|
| Now (all) | 4 | 7 | 3 | 7 | 4, 11, 14, 21 |
| Curls (3) | 2 | 6 | 2 | 11 | 2, 8, 10, 21 |
| Presses (2) | 3 | 6 | 3 | 9 | 3, 9, 12, 21 |
| Lateral raise | 2 | 6 | 3 | 10 | 2, 8, 11, 21 |
| Shrug | 2 | 5 | 5 | 9 | 2, 7, 12, 21 |
| Upright row | 2 | 6 | 2 | 11 | 2, 8, 10, 21 |

Note: `speed_jump_ratio (<0.7)` already fails for press_bar (0.87), upright (0.77), press_db (0.70). A faster rise can make it worse. If it does, use up 7 and take the tick from the rest.

### 4b. Angles and paths

| Move | Now | Change to | Why |
|---|---|---|---|
| curl_bar | up (-4,0,0) fixed. el -45 to -125. | Start: up (-6,0,0), el -22. Top: up (-12,0,0), el -130. | Start is half bent now, the rep looks like a half curl. Real start is nearly straight. Small forward drift at the top is natural. |
| | | If the bar touches the shorts at the start (shorts front is about y -10): el -26. If it touches the chest at the top: el -125. | Checks decide. |
| | Rule "elbow_drift_px <= 2" | Allow <= 4. | The 8 degree drift moves the elbow about 2.4 px. |
| curl_db | up (-2,8,0) fixed. el -8 to -118. wr underhand all the way. | Start: up (-2,8,0), el -8, wr rz -90 (thumb forward). By half of the rise: wr rz -180. Top: up (-10,8,0), el -125, wr rz -180. | The wrist turn is what makes a dumbbell curl differ from the bar curl. |
| | | Write -180, not 180, so the hand turns 90 the short way. Look at one frame: the thumb must turn OUT. If it turns in, the sign is wrong. | 180 and -180 are the same pose but not the same turn. |
| hammer | up (-8,8,0) fixed. el -8 to -112. | Start: up (-3,8,0), el -8. Top: up (-10,8,0), el -120 (keep -112 if the dumbbell hits the shoulder). wr stays -90. | Same small drift. No wrist turn: that is the point of the move. |
| raise | Start up (0,0,0). Top up (-30,84,0). el -10. | Start: up (-3,6,0), el -15. Top: up (-20,84,0), el -15. lift stays 0. | Dumbbells start beside the thighs, not on them. 20 forward is inside the real 15-30 range and shows a longer arm from the front. Show both 20 and 30 to the owner. |
| | | Check at the top: fist not above the elbow, fist not above shoulder height (z <= -60). | Two main faults. |
| shrug | gear db. lift 0 to 4. Arms (0,0,0). | gear bar, overhand, fists x 36. Arms: up (-6,0,0), el -8, fixed (bar clear of the shorts). lift 0 to 6. | The owner's list says barbell shrug. 4 px is hard to see; a real shrug is about a quarter of a head, that is 6 px here. |
| | head 0 | Keep 0. Elbow angle must not change. | Faults: chin forward, bent elbows, rolling. |
| | | If the owner wants to keep the dumbbell shrug too: same, gear db, up (0,4,0), wr neutral. | |
| press_bar | Fist A (-38,-19,-54), B (-38,-19,-30). Top elbow -26. lift 0. Head back 12 and it STAYS back at the top. | See 4c. | At the top the bar is at eye level in front of the face, elbows bent. It is a half press. |
| press_db | Fist A (-39,-10,-54), el -143. B (-39,-8,-30), el -60. lift 0. | A (-47,-7,-46), elbow wish (-50,-5,-66). Mid (-43,-5,-36). B (-37,-2,-22.5). lift 0 to 4 over the top half. Top elbow about -8. head 0. | Now the start is folded at the collar and the top stops with the elbow bent 60. Real: start at jaw height with elbows under the wrists, end straight over the shoulders. No bar crosses the head, so the hands can go straight up. |
| | Rule "forearm tilt at top" 7.5 | Aim <= 5. Add rule: top elbow bend <= 12. | Lockout. |
| upright | Fist A (-30,-22,-86), B (-30,-22,-60). Start elbow -38. Top fist AT shoulder height, elbow 7 px above. | A (-30,-12,-96). Mid (-30,-16,-82). B (-30,-20,-68). lift 0 to 2. Elbow wish at the top (-50,-6,-58). | Start: arms nearly straight, bar on the thighs. Top: bar at the lower chest, elbows at shoulder height, not above. Bar stays close to the body. |
| | Rule "elbow above hand >= 0" | Keep. Add: elbow z at the top between -63 and -56. | Elbows lead, but stop at the shoulders. |
| | x 30 | Keep. Do not go narrower. | Our short arms can not do a narrow grip, and wide is the safe one. |
| | Start pose is up (-118,151,47) | After the change, print the pose. If rx or ry is beyond 120 at the START, the solver took a twisted branch: seed from the rest pose (`first='rest'`). | The start is a plain hanging arm. It should be small numbers. |

### 4c. Barbell press: two versions, render both

Why two: with straight arms the bar reaches z -22 only. The hair top is z -20. The face front is y -13.

| | V1 "front lockout" | V2 "head through" (closer to real) |
|---|---|---|
| Start A | (-38,-17,-54) | same |
| Mid | (-38,-17,-38) | (-38,-17,-36) at 60 % of the rise |
| Top B (solver target) | (-38,-15,-25.5) | (-38,-5,-22.5) |
| lift | 0 to 6, ramp over the top half | 0 to 6, same |
| Real bar height at the top | z -19.5, at the hairline, in front | z -16.5, over the head |
| Head | back 12 while the bar is between chin and brow, back to 0 by the top | back 14 until the bar is above z -24, then to 0 (try +3 forward) in the last 3 frames |
| Top elbow | about -8 | about -8 |
| Risk | Side view: arms lean 23 forward | The bar may brush the hair: `gear_overlap_faces` must stay 0 |

- Take V2 if the overlap check is clean. Else lift 7. Else B y -8. Else V1.
- In both: the head must NOT stay back at the top. Tie the head to the bar HEIGHT, not to the rise progress.
- `path_move` needs a new `lift_top` argument (like `head_top`) and a per-waypoint time.
- New rules for checks: top elbow bend <= 12; bar z at the top >= -20; head tilt at the top within 3 of zero.
- Legs: nothing moves. That is correct for a strict press.
- If neither version looks like "overhead" to the owner: the only other fix is longer arms (+4 px), a proportions question for her.

## 5. Later moves: what the rig needs first

Today a key holds only: arm angles, `lift`, `head`. The torso and legs never move.

| Move | Key facts | New things the rig needs |
|---|---|---|
| Squat | Hips and knees bend together. Thighs to parallel. Torso leans 30-45 forward, back straight. Bar stays over mid-foot. Heels down. | Root drop (z). Hip, knee, ankle angles with the feet pinned (leg IK). Torso lean about the hips. Arms and head must follow the torso. |
| Deadlift | Bar starts on the floor over mid-foot. Hips higher than knees. Back straight, arms straight. Knees then hips open. Stand tall, no lean back. | Same as squat. Bar path is a straight vertical line. Plates need a floor height. |
| Bench press | Lying on a bench. Bar from over the shoulders down to the lower chest and back, a slight slant. Elbows 45-70 from the body. Shoulder blades pulled back. | A lying root pose and a bench. Side view matters most. Shoulder forward/back slide. |
| Bent-over row | Torso 30-45 above flat, knees soft. Bar to the lower ribs. Elbows go back past the body. Shoulder blades squeeze. | Torso lean. Shoulder back slide (retraction), a second axis next to `lift`. |
| Lunge | One long step. Both knees near 90. Torso upright. Back knee near the floor. | Legs no longer mirrored (`mirror: false` per leg). Root drop and step. |

- Do first: (1) parent head and arms to the torso so one "lean" angle moves all, (2) leg IK with pinned feet and a root drop, (3) shoulder slide forward/back.
- Our legs are short too (38 px). A real squat depth will look small. Expect to exaggerate the root drop.

## 6. Sources

Coaching and science:
- Overhead press guide (stance, grip, bar path, lockout, faults): https://stronglifts.com/overhead-press/
- Overhead press, body moves around the bar: https://us.humankinetics.com/blogs/excerpt/what-is-the-overhead-press
- Overhead press, head back then neutral: https://www.healthline.com/health/overhead-press-muscles
- Press start position and bar path: https://breakingmuscle.com/fitness/troubleshoot-your-overhead-press
- Bench and overhead press link-chain study (abstract only seen): https://pmc.ncbi.nlm.nih.gov/articles/PMC12372072
- Dumbbell shoulder press: https://barbend.com/dumbbell-shoulder-press/ and https://www.masterclass.com/articles/dumbbell-overhead-press-guide
- Barbell curl, NASM library: https://www.nasm.org/resource-center/exercise-library/barbell-bicep-curl
- Curl mechanics and faults: https://fitnessvolt.com/biceps-curl-mechanics/ and https://builtwithscience.com/fitness-tips/fix-bicep-curls-mistakes
- Lateral raise (scapular plane, elbow bend, height): https://www.gymshark.com/blog/article/how-to-do-lateral-raises and https://experiencelife.lifetime.life/article/break-it-down-the-lateral-raise/
- Lateral raise EMG study: https://pmc.ncbi.nlm.nih.gov/articles/PMC7503819
- Barbell shrug (straight up, no roll, hold): https://educ.jmu.edu/~strength/CSCCA/CSCCa_ex_tech_Barbell_Shrug.htm and https://www.hevyapp.com/exercises/shrug-barbell/
- Upright row (height, grip, impingement; cites Schoenfeld 2011): https://en.wikipedia.org/wiki/Upright_row
- Upright row: https://www.healthline.com/health/fitness-exercise/upright-row and https://www.lesmills.com/fit-planet/fitness/upright-rows and https://us.humankinetics.com/blogs/excerpt/upright-row
- Tempo review: https://pmc.ncbi.nlm.nih.gov/articles/PMC8310485/
- Rep duration meta-analysis: https://pubmed.ncbi.nlm.nih.gov/25601394/
- Squat and deadlift angles in powerlifters: https://pubmed.ncbi.nlm.nih.gov/19910816/
- Squat kinematics review: https://pubmed.ncbi.nlm.nih.gov/20182386/
- Bench press bar path: https://www.strongerbyscience.com/bench-press-bar-path/

Data and licences:
- Fit3D: https://fit3d.imar.ro/fit3d and licence https://fit3d.imar.ro/legal
- FLAG3D: https://andytang15.github.io/FLAG3D/ and licence https://andytang15.github.io/FLAG3D/License_FLAG3D.pdf
- AMASS licence: https://amass.is.tue.mpg.de/license.html
- M3GYM: https://openaccess.thecvf.com/content/CVPR2025/html/Xu_M3GYM_A_Large-Scale_Multimodal_Multi-view_Multi-person_Pose_Dataset_for_Fitness_CVPR_2025_paper.html
- EC3D: https://arxiv.org/pdf/2208.03257
- CMU mocap: https://mocap.cs.cmu.edu/ and terms as quoted at https://paperswithcode.com/dataset/cmu-motion-capture
- Bandai Namco set: https://www.cgchannel.com/2022/05/download-3000-free-mocap-moves-from-bandai-namco-research/
- Mixamo FAQ: https://helpx.adobe.com/creative-cloud/faq/mixamo-faq.html
- Rokoko free library: https://www.cgchannel.com/2020/03/get-150-free-mocap-moves-from-rokokos-motion-library
- free-exercise-db (Unlicense): https://github.com/yuhonas/free-exercise-db
- wger exercises: https://github.com/wger-project/wger and https://github.com/exercemus/exercises

Not verified, be careful:
- The CMU and Mixamo terms pages could not be opened directly (certificate error, 403). Their terms come from quotes on other pages.
- "Mixamo has gym clips" and "CMU has no barbell lifts" are not confirmed.
- The Schoenfeld upright row paper was only seen through Wikipedia.
