
---

## Round 7: lift engine generalisations

Planning only, on top of rounds 5 and 6. No engine file was changed, nothing was rendered: nobody has LOOKED at any of this. Five subjects, each as rules with nothing typed per lift. Tiredness is left out (owner: later).

Prototype in `plan/arm_general/round7/` (numpy only, bundled `python.exe`, no Blender; it reads the round 6 engine snapshot and the round 6 tracks `ag.json`, so at the OLD grips):
`r7.py s1..s5` (logs `s1.log` .. `s5.log`), `r7b.py` (bent over, `s4b.log`). Body data from `pilot/<Body>/shape_report.json` (M04, F00_FLAT, M44_FLAT, M00_FLAT, F44_FLAT). Body order everywhere: M04 / F00 / M44 / M00 / F44.

### 1. Shoulder blades and traps: the engine decides

Finding first: **in a lift the shoulder block never turns today.** The rhythm exists (`fk.scapulohumeral`, `fk.apply_coupling`), but `solve.arm_pose` passes only the block's rise and its forward / back slide. The upward turn, which is what moves the traps and the blades (`trap_fk`), is 0 on every lift frame.

| Rule | What the engine does | Numbers |
|---|---|---|
| **S1 The blade turns with the arm** | Upward turn = (E - 30) / 3 once the arm is more than 30 deg from hanging (1 part blade to 2 parts arm). E = the upper arm against the chest, measured on the solved frame. Every lift, every frame. The arm keeps pointing where the solver put it (`apply_coupling` already re-expresses the shoulder angles). | turn at the top: press 45 to 49 deg, y-raise 37, raise and front raise 18, row and curl 0 to 2 |
| **S2 The block rises on the collar bone** | Rise = collar bone length x sin(10 deg x the same 0..1 ramp from 30 to 150 deg). Collar bone = the shoulder joint's distance from the body axis. One rule for carried and hanging loads: it replaces `top_px` 6 and round 6's H6 schedule (chin to head top). | top 6.0 / 3.1 / 6.9 / 3.3 / 5.8 px (today 6.0 on every body). Against H6 on the press: at most 1.9 px different mid-rep on M04, same top |
| **S3 A shrug is the same joint, driven by the lift's mover** | `mover: scapula` drives the rise to the end of the joint's range. The range becomes an angle of the collar bone (-3.3 .. 10 deg) instead of px. Rise = rhythm part + mover part, capped at the range. | shrug height 6.0 / 3.1 / 6.9 / 3.3 / 5.8 px (today 6.0 everywhere: on F00 that is a third of the collar bone) |
| **S4 Blades back under a load overhead, forward on a reach** | Carried and above the head top: back by collar bone x sin 5 deg (M04 3.0 = today's `prot_top`). Hanging or pushing forward past 60 deg of flexion: forward, `fk.scapula_protraction` as it is. | |
| **S5 Blade centre per body** | `trap_fk.BLADE_CENTRE` becomes a function of the body's blade part: 0.6 of the blade width out from the spine, 0.23 of its height under its top (`parts.blade_L.box`). | M04 gives 11.4, -43.5 (the constant: 11.5, -43.5). The constant is OUTSIDE the blade of F00 (11 px wide) and slips the blade 1.0 / 0.9 px at arm 150 on F00 / M00, 0.6 on M44 |
| **S6 Trap bunch per body** | `BUNCH` = 1.5 x trap height / 8 (`parts.trap_L.box`). The trap bone follows rise, slide and 0.4 of the turn, as now. | 1.50 / 0.75 / 1.69 / 0.75 / 1.31 px |

Per-lift inputs left: none (the shrug is known by its mover).

### 2. Head and neck: eyes forward

| Rule | What the engine does |
|---|---|
| **N1 Eyes level** | Neck = minus the chest's tilt in the world, inside the neck range, on every frame. |
| **N2 The head is part of the outline** | Round 6's path (H2) bends round the head as it is HELD (level), not as it sits on a leaning chest. The head moves out of the way only when no path clears it. On the 13 lifts that never happens. |
| **N3 No head script** | `head`, `head_fwd`, `head_from` and round 6's "8 deg forward at lockout" go. |

Numbers (round 4c posture on, default weights): left still on the chest, the head tips with the trunk by 11.0 / 7.8 / 12.3 / 8.0 / 10.1 deg on the bar press, 9.8 on the front raise, 4.9 on the bar curl, 1.5 on the row. Eyes level needs neck -3.6 .. +12.5 deg (range 45). **But the round 6 press path was planned for the still head: with the head level the bar ends 1.35 / 0.06 / 1.32 / 0.45 / 0.81 px INSIDE it.** So the order must be: posture estimate, level head, then the path. Dumbbell presses keep 2.2 to 9.9 px.

Per-lift inputs left: none.

### 3. Gear from weight

| Rule | What the engine does |
|---|---|
| **W1 Body mass** | 80 kg x the body's volume index (`shape_report.volume.index_vs_M04`). Load in kg = `weight` x body mass. |
| **W2 The gear is built from the load** | Bar: the heaviest of 20 / 10 / 5 kg that is not over the load, then plates per side, largest first: 20, 10, 5, 2.5 kg = radius 10.5, 8, 6, 4.5 px, 4, 3, 2, 2 px thick, on a 12 px sleeve. Dumbbell: head radius 3.8 x (kg / 16.8)^(1/3). Today every bar carries one 10.5 + one 8 plate, every dumbbell head is 3.8. |
| **W3 What is shown is what is lifted** | Balance (R2) and timing (T6) use the SHOWN load. |
| **W4 Gear first, then keys and path** | Key positions and clearances read the built gear's radii (dumbbell head at `hang` and `rack`, plate in the face check). |

| Body (kg) | press_bar | curl_bar, row | shrug | press_db | curl_db | raise |
|---|---|---|---|---|---|---|
| M04 (80) | 40: bar 20 + 10 | 28 -> 30: bar 20 + 5 | 80: bar 20 + 20, 10 | 2 x 17, r 3.8 | 2 x 12, r 3.4 | 2 x 6, r 2.7 |
| F00 (35) | 8 -> 10: bar 5 + 2.5 | 6 -> 5: bar 5, bare | 16 -> 15: bar 10 + 2.5 | 2 x 3, r 2.1 | 2 x 2, r 1.9 | 2 x 1, r 1.5 |
| M44 (138) | 55: bar 20 + 10, 5, 2.5 | 39 -> 40: bar 20 + 10 | 110: bar 20 + 20, 20, 5 | 2 x 23, r 4.2 | 2 x 16, r 3.7 | 2 x 9, r 3.1 |
| M00 (38) | 11 -> 10: bar 10, bare | 8 -> 10: bar 5 + 2.5 | 23 -> 25: bar 20 + 2.5 | 2 x 5, r 2.5 | 2 x 3, r 2.1 | 2 x 2, r 1.9 |
| F44 (117) | 35: bar 20 + 5, 2.5 | 24 -> 25: bar 20 + 2.5 | 70: bar 20 + 20, 5 | 2 x 15, r 3.7 | 2 x 10, r 3.2 | 2 x 6, r 2.7 |

Effect measured: the near plate hides nothing of the face at the press lockout at any size (0.60 free with or without), and 8 % at the bottom at radius 10.5. A dumbbell at twice the default weight (radius 4.8) comes 1.0 px nearer the head on an un-replanned path (F00 3.08 -> 2.10): W4 handles it.

Per-lift inputs left: none (`weight` stays the optional override of round 6).

### 4. Seated, lying and bent over: the support base

The lift says one more word: `posture` = `standing` (default) / `seated` / `lying` / `bent_over`. An incline also needs its angle: the one typed number left.

| Rule | What the engine does | Numbers |
|---|---|---|
| **B1 The bench is gear, built for the body** | Top = knee height - the thigh's underside, so the thighs are level and the shoes flat. Length = hips to head top. A back pad at the posture's angle (seated upright, lying flat). | top 27.5 / 30.1 / 22.3 / 30.1 / 22.3 px over the floor. The equipment note's one bench (18 high) is 4 to 12 px too low |
| **B2 The body hangs from what carries it** | The root of the chain is the supported part: feet (standing, bent over), hips (seated), hips and chest (lying). Parts between the root and another contact are posed to keep the contact: a seated lifter's shins are upright and the shoes flat. | |
| **B3 The balance rule becomes "the support point stays inside the support"** | Round 4c's R2 with a general range: standing = the comfort zone; seated = back of the hips to the toes; lying = the bench under the torso. If the point is inside without moving, nothing yields: a seated or lying lifter does not sway, with no switch. R4 (lean back for clearance) uses only spine parts ABOVE the last supported one: seated without a back pad the upper back, with a pad or lying nothing. | range front to back: standing 11.6 px, seated 48 to 58, lying 42 to 46 |
| **B4 Up is a direction, not the chest's axis** | Every arm rule that says up, under, hang or carried (key positions, elbow under the load, `s`, the lever of T3) uses the world's up, expressed in the chest frame. Lying: `rack` is the gear on the chest, `overhead` is straight above the shoulder = the bench lockout. No new keys. | not prototyped |
| **B5 Bent over: as far as balance and the hips allow** | The trunk hinges at the hips toward level until the support point reaches the edge of the support, the hip reaches its range (120) or the load meets the knees. Shins upright; the hips go back through the knees (30 deg at most, a coaching number). | with the default row load: 26 / 36 / 29 / 31 / 35 deg; no load: 39 / 48 / 54 / 42 / 71; knees 40: 31 to 42 |

**B5 is the weak one.** These bodies cannot hold a real bent-over row (45 deg or more) inside the standing comfort zone: the trunk and head are heavy, the legs short, the zone 11.6 px. Options the builder should measure before anyone chooses: the whole foot as the support for a braced bent-over stance, or a deeper knee.

### 5. Between reps and around the set

| Rule | What the engine does |
|---|---|
| **P1 A set is a chain of key positions** | floor -> `hang` -> the lift's start key -> the reps -> `hang` -> floor. Every link is an ordinary round 6 path between two keys with round 6 timing. Nothing is animated by hand. The floor link uses B5 (hinge and knees until the hands reach the gear; its height = its plate radius). Lying: the gear comes from uprights on the bench at 0.9 of the lockout height. |
| **P2 The settle between reps is the load coming to rest** | At the start key the rep waits 0.1 x (1 + effort) rep lengths. While it waits the hanging load pulls the blades down to the low end of S3's range x the strictness g, and they come back as the rep starts. A carried load does the same on the soft knee (R1). |
| **P3 Putting down = picking up, run backwards at the fall's pace** (1 : 1.6). | |

Numbers (`s5.log`): hang -> rack with a bar, hang -> rack and hang -> face with dumbbells, 15 runs: all inside the step limits (turn 20.8 to 24.9, fist 9.7 at most), limit excess 0, 45 to 53 px of path, 9 or 10 of 24 samples. Faults the builder must close: the bar passes 1.25 px (M04) and 0.48 px (M44) INSIDE the chest on the way up, and ends 0.69 px inside the head on M00.

Per-lift inputs left: none.

### 6. Risks

1. **The bent-over trunk angle** (B5) comes out at 26 to 36 deg. It will not read as a bent-over row.
2. **Eyes level and the bar path fight** until the path is planned round the level head (N2). That makes path and posture depend on each other; one pass each way is planned, not proven.
3. **Thin bodies change most:** shrug and overhead rise halve (3.1 px), the overhead key drops with it, the bar is a 5 kg stick with small or no plates. Body mass 35 and 38 kg is what the volume index gives; it reads light.
4. **The blade turn is new in every lift** (S1): up to 49 deg on a press. `trap_fk` was only looked at in the trap poses, never in a lift.
5. **The lockout "head through" is gone** (N3) and the press head now nods back up to 12 deg against the trunk's lean.
6. **Rounding to plates moves the load** up to 17 % on light bodies (6 -> 5 kg), and with it balance and timing.
7. **Typed numbers left, each needs its why:** collar bone 10 deg up, 3.3 down, 5 back; blade centre 0.6 / 0.23; M04 = 80 kg; the plate and bar ladder; knee 30 bent over; settle 0.1; uprights 0.9; the incline angle.
8. **Not prototyped:** B4 (up as a direction), any lying or seated solve, the floor link, P2, anything on round 5's hand or round 6's derived grips, anything rendered.
9. `shape_report.json` exists for 16 bodies only; `volume` is missing in the MEDIUM and ROUND reports. The body engine must write it for all.

### 7. Builder steps (after round 6 A12; one change each; numbers only until R7-12; tests in `tests/r7_<N>_*.py` on the 5 bodies)

| Step | Change | PASS test |
|---|---|---|
| R7-1 | `trap_fk.blade_centre(report)` and `bunch(report)` (S5, S6); the constant stays as M04's check value. | M04 within 0.2 px of 11.5, -43.5; centre inside the blade box on all 16 reports; trap poses of M04 pixel-equal |
| R7-2 | `fk.scapulohumeral(E, sk)` (S1, S2): rise from the collar bone; `joints.json` scapula range in collar-bone degrees (S3). | tops 6.0 / 3.1 / 6.9 / 3.3 / 5.8 within 0.1; M04 values equal today's at E = 0, 30, 90, 150 |
| R7-3 | `solve.arm_pose` passes the turn; the solver uses S1 to S4 in place of H6 (second pass, as H6's hanging case). | fist on the path < 1e-6; step limits pass on all lifts; press M04 differs from A11 by <= 1.9 px of block rise and nothing else; shrug height per body as S3 |
| R7-4 | Neck by N1; the path outline takes the level head (N2); head scripts removed (N3). | head tilt in the world <= 0.5 deg on every frame of every lift; gear to head >= 0.9; neck step <= 2 deg per 1/24 rep |
| R7-5 | `solve.gear_for(sk, lift, weight)` (W1, W2); `gear.make_barbell(plates)`, `make_dumbbell(radius)`; `checks.gear_samples` reads the built sizes. | the table of section 3; shown load within one plate step of the asked load; M04 press gear = bar 20 + 10 |
| R7-6 | W3, W4: balance, timing, keys and clearances read the built gear. | gear to thigh, chest, head >= today's limits at 0.5 x, 1 x and 2 x the default weight; M04 default tracks within 0.3 px of A11 |
| R7-7 | `solve.support(sk, posture)` -> root and range; `balance_posture` uses the range (B2, B3). | the standing tracks hash-equal to A11; a seated press (test-only lift): hinge, leg lean and ankle exactly 0 on every frame |
| R7-8 | The bench as gear (B1) and the seated and lying body poses. | seat tops as section 4 within 0.5 px; seated: thigh level within 2 deg, shoes flat; lying: hips, chest and head on the bench top within 0.5 px |
| R7-9 | Up as a direction in the arm rules (B4). | every standing track hash-equal; a bench press (test-only): forearm within 2 deg of the world's vertical at the bottom, fist within 1 px of straight above the shoulder at lockout, step limits pass |
| R7-10 | Bent over (B5), with the two options of risk 1 measured side by side. | support point inside the support; hip <= 120; load >= 1 px clear of the knees; the hinge printed per body; a bent-over row (test-only) inside the step limits |
| R7-11 | `rep.set_track(lift, reps)` (P1 to P3). | every link inside the speed limits; gear never inside the body (the chest and head faults of section 5 are gone); the pose is continuous at every join; the set starts and ends in the rest pose |
| R7-12 | Render, one Blender at a time, side view, M04 and F00: shrug, bar press, seated press, bench press, bent-over row, and one set of two reps with its start and end. A new page; `technique.html` is not touched. | the page loads, plays, no console errors |
| STOP | The owner judges: blades and traps, the head, the plates, the three new postures (risk 1 first), the set start and end. | |
