---
title: Body engine spec
aliases: [spec, bodygen spec]
type: analysis
created: 2026-12-13
updated: 2026-12-13
tags: [body-engine, spec]
sources: [grill_2026-12-13.md]
---

# SPEC: bodygen, the body engine (13 Dec 2026)

Sources: owner answers `../../raw/grill_2026-12-13.md` (binding). Earlier work read and judged: `docs/moodboard/lifter-3d/blender/pilot/GENERATOR.md` (section 10 most of all), `pilot/generator/*.py`, `fits.json`.
Numbers in this page marked "probe" come from a read-only run over the two ANSUR II files on 13 Dec (not saved in the repo; T1 reproduces them).

## 1. What it is

One command makes ONE body from five inputs. Real proportions, no game style. Output: a measurements json (source of truth), then a smooth closed mesh and a skeleton, then two renders.

## 2. Inputs

| Input | Values | Meaning |
|---|---|---|
| `sex` | M, F | which ANSUR II fit is used |
| `height` | 1..5 | 150, 160, 170, 180, 190 cm, floor to top of head, same for both sexes |
| `muscle` | 0..4 | fat-free mass index (FFMI, kg of lean mass / m2). M: 17, 19, 21, 23, 25. F: 14, 15.5, 17, 18.5, 20 |
| `fat` | 0..4 | body fat %. M: 10, 16.25, 22.5, 28.75, 35. F: 18, 24.75, 31.5, 38.25, 45 |
| `exag` | 0.0..1.0 | 0 = natural, 1 = superhero. Muscle only |

Body code: `<sex><muscle><fat>_h<height>_e<exag x 100, 3 digits>`, e.g. `M44_h3_e000`, `F44_h3_e100`. Short code on the page: `M44`, `M44 max`.

## 3. Outputs

Code folder: `docs/moodboard/lifter-3d/bodygen/`. All lengths in json are mm. Blender units are metres. Axes: X to the body's left side of the picture (mirror plane X = 0), body faces -Y, Z up, floor Z = 0.

| File | What | Made by |
|---|---|---|
| `bodygen/fits.json` | per sex: for every measure `a, b, c` of `measure / stature = a + b x FMI + c x FFMI`, sex means, data ranges | `fit_ansur.py` |
| `bodygen/params.json` | step tables of section 2, constants of section 4 (one place, no number hidden in code) | hand written (T2) |
| `bodygen/out/<code>/body.json` | SOURCE OF TRUTH: inputs, derived (FFMI, FMI, BMI, H_eff, inside-data flag), landmarks, sections, joints, flags | `model.py` |
| `bodygen/out/<code>/tubes.npz` | closed lofted tubes per chain (verts, quads), before the union | `tubes.py` |
| `bodygen/out/<code>/body.blend` | object `body` (one smooth closed mesh) + armature `rig` | `blend_body.py` (Blender) |
| `bodygen/out/<code>/mesh.npz` | final mesh verts + triangles (for checks and for the later voxelizer, no Blender needed) | `blend_body.py` |
| `bodygen/out/<code>/front.png`, `side.png` | grey mannequin, 800 x 1200 | `render_bodies.py` (Blender) |
| `bodygen/out/checks.json`, `checks.md` | the check table of section 6 | `check_model.py`, `check_mesh.py` |
| `bodygen/check.html` | the owner's check page: the 10 bodies, front + side | T8 |

`body.json` section record: `{name, chain, z, cx, cy, b, front, back, n, girth, girth_target}` (`b` = full breadth, `front` / `back` = reach in front of / behind the body line, `n` = superellipse exponent). Joint record: `{name, parent, x, y, z}`.

## 4. The model

### 4.1 Data bridge (the data has no fat % and no muscle level)

1. Per ANSUR subject, body fat % is estimated with the US DoD tape equation (Hodgdon and Beckett), all in cm:
   - M: `BF = 495 / (1.0324 - 0.19077 log10(waist - neck) + 0.15456 log10(stature)) - 450`
   - F: `BF = 495 / (1.29579 - 0.35004 log10(waist + hip - neck) + 0.22100 log10(stature)) - 450`
   - waist = `waistcircumference`, neck = `neckcircumference`, hip = `buttockcircumference`.
2. Per subject: `BMI = weight / stature^2`, `FMI = BMI x BF`, `FFMI = BMI x (1 - BF)`.
3. Per sex, per measure: least squares `measure / stature = a + b x FMI + c x FFMI`.
4. Clamp, for breadths, depths and girths only: if `c < 0`, refit with FMI alone (`c = 0`); if `b < 0`, refit with FFMI alone. Muscle and fat never shrink a section. (Probe: needed for the female waist and hip breadth, where the tape equation leaks into the fit.)
5. Landmark heights and segment lengths: sex mean of `measure / stature` (no FMI / FFMI term).

Probe result, so the builder knows what "right" looks like (M, mm at 170 cm, codes = muscle, fat):

| Measure | M00 | M40 | M04 | M44 | M44 max |
|---|---|---|---|---|---|
| waist girth | 732 | 767 | 1021 | 1192 | 1192 |
| chest girth | 858 | 1007 | 1004 | 1222 | 1419 |
| biceps girth (flexed) | 276 | 379 | 297 | 410 | 560 |
| thigh girth | 491 | 610 | 574 | 732 | 895 |
| shoulders across (bideltoid) | 432 | 501 | 471 | 558 | 655 |
| BMI | 18.9 | 27.8 | 26.2 | 38.5 | |

Female (same columns F00, F40, F04, F44, F44 max): waist 708, 749, 971, 1125, 1125; chest 834, 942, 1014, 1199, 1319; biceps 253, 329, 314, 416, 515; thigh 533, 612, 660, 793, 882; BMI 17.1, 24.4, 25.5, 36.4.
Fat goes to the waist, muscle to arms, shoulders and legs, and the male waist does not move with muscle. That is the wanted behaviour and it comes from the data, not from a hand table.

### 4.2 From inputs to FMI and FFMI

- `FFMI_nat = step table[muscle]`, `BF = step table[fat]`, `FMI = FFMI_nat x BF / (1 - BF)`.
- Exaggeration: `FFMI_x = FFMI_0 + (FFMI_nat - FFMI_0) x (1 + 1.5 x exag)`. `FFMI_0` = the muscle 0 value. At muscle 0 nothing changes. At exag 1 the muscle gain is x 2.5 (M4: FFMI 37, F4: 29).
- Muscle sections use `FFMI_x`: shoulders across, chest, upper arm, forearm, thigh, calf, buttock depth, neck.
- Frame sections use `FFMI_nat` always: waist, hip breadth, biacromial, knee, ankle, elbow, wrist, hand, and all heights. So a superhero keeps a normal waist and normal joints.
- `FMI` always comes from `FFMI_nat`, so exaggeration adds no fat.

### 4.3 Height

- `H` = 1500 .. 1900 mm, floor to top of head.
- Head, foot and ankle height are constants per sex (ANSUR sex means), the same on all 5 heights:

| | M | F |
|---|---|---|
| head breadth / length / height (mm) | 154 / 200 / 232 | 148 / 190 / 219 |
| foot length / breadth, ankle height | 271 / 102 / 73 | 246 / 93 / 63 |
| head stack = neck base (cervicale) to top of head | 239 | 233 |

  Head height = `tragiontopofhead + 0.82 x mentonsellionlength` (means). No fat or muscle term on the skull (probe: r2 under 0.07).
- Everything between ankle and neck base scales together: `H_eff = (H - ankle_height - head_stack) / (r_cervicale - r_ankle)`. Every other length, breadth, depth and girth = its ratio x `H_eff`. Landmark `z = ankle_height + (r - r_ankle) x H_eff`.
- At the sex mean stature `H_eff` = stature (the fits are reproduced). Probe: M 150 cm -> 1445, 170 -> 1688, 190 -> 1931. Heads per height: M 6.5 (150) to 8.2 (190).
- Same muscle and fat step = same body shape at every height (owner answer 3). Hands scale with the body.

### 4.4 Sections (24 kinds, 4 chains)

Start from `SEC` in `pilot/generator/ansur.py` (same ANSUR columns and the same in-between shares), with these changes:

| Chain | Sections, bottom to top (or shoulder to hand) | Change vs `SEC` |
|---|---|---|
| leg (x2) | ankle, calf, knee, thigh_low, thigh_mid, thigh_high, thigh_top (hidden end at trochanter height, inside the pelvis) | knee = 0.88 x calf breadth. Calf at 0.72 x tibial height |
| trunk + head | crotch cap (20 mm under crotch height), hips (buttock height), waist, rib10, chest, axilla, shoulder, neck_base, neck, jaw, head_wide, crown cap | iliac dropped (same height as waist). New: axilla (`axillaheight`; chest breadth, 0.92 x chest depth), neck_base (`neckcircumferencebase / pi` at cervicale height), head sections from the constants of 4.3 (jaw 0.75 x breadth at 0.2 of head height, widest at 0.6, closed at the top) |
| arm (x2) | cap (closed, at acromion height), deltoid, biceps, elbow, forearm, wrist, hand, fingertip cap | hand: `handbreadth` wide, 0.33 x that thick, `handlength` long (a mitten) |
| foot (x2) | heel, under-ankle, ball, toe cap (a chain along Y, not Z) | foot constants of 4.3; height at the ankle = ankle height |

Section shape: a superellipse ring of 48 points, `|x / (b/2)|^n + |y / reach|^n = 1`, with its own reach in front and behind.

- Trunk sections with a measured girth (waist, hips): `b` and depth come from the breadth and depth fits; `n` is solved (bisection, 2.0 to 3.5) so the ring's perimeter equals the fitted girth. Hips: if `n` reaches 3.5 and the ring is still short, the depth (`buttockdepth`, a muscle column) grows until it fits; `hipbreadth` stays (frame). Chest (amended 13 Dec, B15): depth and girth from the fits, `n` = 3.0, breadth solved; the caliper `chestbreadth` is the ribcage (the tape goes over the lats) and is a fit check only; the solved breadth is used for `chest` and `axilla`, `rib10` keeps the caliper breadth.
- Other trunk sections: `n = 2.4`. Limbs, neck, head: `n = 2.0`, depth / breadth from the constants in `SEC`, scaled so the perimeter equals the fitted girth.
- Upper thigh rule: `thigh_high` and `thigh_mid` breadth is at most half the hip breadth (thighs meet on the midline, they do not cross). The depth takes the rest of the girth, up to depth / breadth 1.35. Past that (amended 13 Dec, B16): solve `n` from 2.0 to 3.0, then scale breadth and depth together at `n` 3.0 (only the max bodies reach this). `thigh_top` keeps `b` <= half the hip breadth and has no girth target.
- Front share of the depth (lean -> obese, straight line over the fat step), from GENERATOR.md 3 and 10.5 rank 4 and 7: chest .58 -> .62 (F +.04), axilla .55, rib10 .55 -> .65, waist .55 -> .70, hips .40 -> .42, thighs .52, knee .55, calf .38, ankle .45, neck and head .50. Belly and chest forward, buttock and calf back. These are anatomy constants, not data; they sit in `params.json`.
- Between sections: monotone cubic (reuse `pchip` from `pilot/generator/gen_body.py`), one ring every 10 mm.
- **Round 2 (14 Dec, section data; params in `params.json`, key "model")**:
  - Chest: breadth limit `b_lim = 2 x shoulder x + 0.25 x biceps b` (`chest_b_over_arm`; was minus 0.5; raise to 0.5 only if the girth shortfall stays over 2 % natural or 5 % max). Breadth is solved up to `b_lim`, then the ladder of round 1 (depth up to 1.25 x, then `n` up to 3.3). The grown chest depth goes into `axilla` and `rib10` (they inherit it); axilla `n` = chest `n` - 0.2.
  - Hips: `n` solved only up to `hips_n_max` = 2.9 (was 3.5), then the depth grows. `thigh_top`: `b` always capped at half the hip breadth - leg gap - 3 mm.
  - Joints on max bodies: elbow, knee, wrist and ankle girth = natural x (1 + 0.5 x (adjacent muscle girth / natural - 1)) (`joint_follow`); knee follows calf and lower thigh, elbow biceps and forearm, wrist the forearm, ankle the calf. No change at exag 0.
  - Neck: `b` at most 0.95 x head breadth, the depth solved to keep the girth. Jaw `b` = max(0.75 x head breadth, neck `b`).
  - Head sections (fractions of head height / breadth / length): jaw .2 / .75 / .8, head_wide .6 / 1 / 1, **head_upper .76 / .92 / .92 (new)**, head_top .88 / .71 / .71, crown .97 / .39 / .39.
  - Hand: thickness 0.40 x breadth (was 0.33); fingertip 0.7 x breadth, 0.8 x thickness. Shoulder: arm cap 0.65 x deltoid, deltoid height 0.22 x upper arm, arm top dome at most 0.25 x cap `b`.
- **Round 3 (14 Dec, section data and limiter; params.json "model", "tubes", "fuse")**:
  - Axilla front share 0.58 -> 0.62 (female +0.04 like the chest); `axilla_d_chest` 0.92 -> 0.97 (tuned 0.94 to 1.0 only); `chest_n` 3.0 -> 2.7 (`chest_n_max` stays 3.3).
  - Hips are built before the legs: `thigh_top.back` = hips back - 3 mm (scaled with H_eff), so the trunk does not stand out behind the thigh as a plate. `thigh_top` carries no girth.
  - Neck: after the breadth cap, depth <= 0.5 x (neck_base depth + jaw depth), then `n` solved from 2.0 up to `neck_n_max` = 2.8, then the girth flag (M44 max flags -1.2 %).
  - Rings: 96 points (was 48), ring step 5 mm (was 10), fuse samples 2 x 2 per quad (was 3 x 3).
  - **Envelope limiter** (`tubes.py`, `limit_convex`): on a 1 mm z grid, env_back = max(trunk back, leg back), same for front; half breadth of the trunk from the axilla to neck_base. Each is rolled under by a ball of R = `tubes.limit_convex_mm` (grey opening, structure sqrt(R^2 - t^2) - R, edges padded with the nearest value). Every value = min(own, opened) for trunk crotch..neck_base (back, front, breadth from the axilla) and leg above thigh_mid (back, front). Not arms, head, knee, ankle, leg breadth. The shave at every section is printed; gate: shave <= 0.8 x the C6 limit (gate 5 of `tubes.py`).

### 4.5 Pose and placement

- Hip joint: `x = +-0.05 x H_eff`, `z` = trochanter height. Knee and ankle joints straight under it. Leg ring centre `cx(z) = max(joint x, b(z) / 2)`: fat pushes the flesh out, not the bones.
- Shoulder joint: `x = +-(biacromial / 2 - 0.02 x H_eff)`, `z` = acromion height - 0.025 x H_eff. Elbow and wrist down the arm by `acromionradialelength` and `radialestylionlength`.
- Arms hang, turned out sideways. **Round 2:** the whole arm chain turns as ONE rigid piece about the shoulder joint, by the smallest angle in 12 to 24 deg (1 deg steps) that leaves 15 mm between every ring from the elbow down (forearm, hand) and the trunk or thigh; the upper arm may touch or enter the lats. The angle is written in `body.json` (`rest_abduction_deg`), with `arm_touch_z` = the lowest height at which a turned arm ring is within 5 mm of the trunk.
- Trunk joints: pelvis (trochanter height, x 0), j_belt (waist height), j_chest (tenth rib height), neck (cervicale height), head (top of head - `tragiontopofhead`).
- Joint names are the lift engine's: `pelvis, j_belt, j_chest, neck, head, shoulder_L/R, elbow_L/R, wrist_L/R, hip_L/R, knee_L/R, ankle_L/R`.

### 4.6 Mesh and skeleton (Blender, headless)

1. `tubes.py` (numpy, no Blender): each chain becomes one closed tube (rings + end caps). Tubes overlap at the crotch, shoulders and ankles.
1b. **Round 2:** `fuse.py` (numpy, scipy, scikit-image, no Blender): per tube a signed distance on a 4 mm grid (each quad sampled 3 x 3 with its normal, nearest sample by k-d tree; `d = (p - q) . n` within 30 mm, else sign x `|p - q|`; only inside the tube's bbox + 80 mm; x >= 0 computed, the grid mirrored). The tubes are joined by the polynomial smooth-min: arm to trunk `k` = 0.30 x biceps `b`, full from the axilla down to 30 % of the axilla-to-elbow drop, falling linearly to 0 at 60 %; leg to trunk `k` = 0.25 x thigh_high `b` x clip(x / thigh_high cx, 0, 1) (0 on the midline, so the thigh gap survives; the two legs only meet as a plain minimum); foot to leg `k` = 0.30 x ankle `b`. Marching cubes gives one closed surface, `fused.npz`.
2. `blend_body.py`: import `fused.npz` (round 1: the tubes), voxel remesh at 4 mm (round 1: 5 mm), smooth (Smooth modifier, factor 0.5, 4 repeats), mirror with bisect on X (exact symmetry), shade smooth. Save `body.blend` and `mesh.npz`.
3. Armature `rig`: one bone per joint of 4.5, head = joint, tail = child joint. No skin weights tonight (the render is the rest pose).

### 4.7 Render

Cycles, CPU, 32 samples, one grey material (base 0.6, rough 0.6), one sun + soft world light, white background. Orthographic camera, the SAME scale and floor line for all frames (2.1 m tall view) so bodies compare by eye. Front (camera on -Y) and side (camera on +X). All bodies in ONE Blender run.

## 5. Decisions

Local ids (B = bodygen). Owner decisions are in `../../raw/grill_2026-12-13.md`; these are the technical ones. To be copied into `docs/decisions.md` with D numbers when the owner accepts the result.

| Id | Decision | Why |
|---|---|---|
| B1 | Fat step = body fat %, bridged by estimating each ANSUR subject's fat % with the DoD tape equation | The data has neck, waist, hip and stature for every subject; that equation was made for this population |
| B2 | Muscle step = FFMI target (M 17 to 25, F 14 to 20) | FFMI is the standard height-free measure of lean mass; 25 is the known natural ceiling for men; M 17 to 25 lies inside the data (1 % to 97 %) |
| B3 | Every measure is fitted on FMI and FFMI together (two terms), not on BMI | BMI cannot tell a lifter from a fat man; the probe shows the two-term fit sends fat to the waist and muscle to the limbs, with r2 equal or better than BMI |
| B4 | Negative slopes are clamped to 0 and refitted | Muscle or fat never makes a section smaller; removes the one visible artefact of B1 (female waist) |
| B5 | Exaggeration multiplies the muscle gain by up to 2.5, on muscle sections only; waist, joints, hands, head stay natural | Owner answers 10 and 14; big muscle on a normal frame is what reads as superhero; no new data needed |
| B6 | Height: head, foot, ankle height fixed per sex; all the rest scales by one factor `H_eff` | Owner answers 2, 3, 9; adult head size hardly changes with stature |
| B7 | Landmark heights are sex means, no fat or muscle term | Bones do not move with fat; keeps the skeleton identical across the 25 shapes of one height |
| B8 | Section = superellipse with front and back reach; girth-matched (`n` solved on the trunk, scale on limbs) | Breadth, depth and girth all equal the data; one simple shape rule |
| B9 | Mesh = closed lofted tubes, then voxel remesh union, smooth, mirror | Simple and robust: no hand topology at crotch or armpit; always closed; a voxel-made surface voxelizes cleanly later at any size |
| B10 | Skeleton tonight = joints json + armature bones, no skin weights | The render is a rest pose; auto weights on a remeshed body is a known time sink |
| B11 | New folder `docs/moodboard/lifter-3d/bodygen/`, not an extension of `pilot/generator/` | The old code is in game px with style factors (KB 1.65, today's heights, art heads, voxel parts) in every step; the new one is mm and style-free. Reused: the ANSUR loader, `SEC`, `pchip`. The ANSUR csv files are read in place, not copied |
| B12 | Units: json mm, Blender metres, Z up, floor 0, faces -Y | Real sizes are the point; matches Blender's front view |
| B13 | Render with Cycles CPU, fixed ortho scale | Works headless on any machine (already used by `light_render.py`); same scale makes fat and muscle comparable |
| B14 | Not used: BMI = 20 + 7 x fat (old), today's art steps, KB / KD, the heights table of GENERATOR.md 2, art heads | Owner answer 7: correct proportions, no fixing of the art bodies |
| B15 (amended round 2, 14 Dec) | Chest: girth and depth from the fits, n 3.0, breadth solved up to `2 x shoulder x + 0.25 x biceps b` (arm sinks into the lats; was minus 0.5), then depth to 1.25 x, then n to 3.3; the grown depth goes to axilla and rib10. Hips: `n` up to 2.9 (was 3.5), then the depth grows. An exaggerated chest may end up to 5 % short of its girth (natural 2 %), made up by width | The fitted male chest girth is 94 to 103 % of 2 x (breadth + depth), so no ring fits the caliper breadth; T2 found rings 4 to 16 % short (Fable advisor, 13 Dec) |
| B16 | Upper thigh ladder: depth to 1.35, then n to 3.0, then scale at n 3.0 | The cap also missed natural thighs by 3 %; max thighs were 11 to 21 % short (Fable advisor, 13 Dec) |

## 6. Checks (what proves "correct proportions")

All printed in `out/checks.md`, one row per body, PASS / FAIL per check.

| Id | Check | Pass when |
|---|---|---|
| C1 | Fit sanity: the model at the sex mean FMI, FFMI and stature | every measure within 0.5 % of the ANSUR sex mean |
| C2 | Ring vs data: perimeter of the rings at chest, waist, hips, thigh, calf, biceps, forearm, neck | within 2 % of the fitted girth (flagged sections excepted, listed) |
| C3 | Landmarks: knee, crotch, waist, chest, acromion, neck base height / `H_eff` | within 0.5 % of the ANSUR ratio; total height = H within 2 mm |
| C4 | Steps: over the 5 fat steps waist, hip and thigh girth rise; over the 5 muscle steps biceps, shoulders, thigh, calf and chest rise; over exag 0 -> 1 the waist does not change | strictly rising / equal, both sexes |
| C5 | Height rule: across the 5 heights head and foot sizes are equal; all body ratios (`measure / H_eff`) are equal | exact (1e-6) |
| C6 | Mesh vs sections: breadth and depth of the final mesh at each trunk and leg section (cut exactly at the section's z, within its x window; amended 13 Dec: the first 10 mm band measured the slope on tapering sections) | within 3 % or 4 mm |
| C7 | Closed and whole: every edge has exactly 2 faces, one connected piece, volume > 0 | exact |
| C8 | Symmetry: for every vertex a vertex at the mirrored place | within 0.1 mm |
| C9 | Mass: mesh volume x density (`1 / (BF / 0.90 + (1 - BF) / 1.10)` kg per litre) against `BMI x H_eff^2`, natural bodies only | within 10 % = PASS, else WARN (reported, does not block) |
| C10 | Inside the data: FMI and FFMI inside the 1 % to 99 % range of that sex | reported as `inside` / `extrapolated` and shown on the page (no fail) |
| C11 (round 2, amended round 3) | Shelf gate: the front silhouette and the side silhouette (only vertices with `abs(x) < 0.6 x shoulder x`, round 3: or under the crotch where the nearest tube vertex is not an arm) as 4 mm bitmaps (closing, fill holes, gaussian sigma 1 px, contour at 0.5), resampled at 24 mm chords (4 phases of the grid); turning angle between consecutive chords | at most 35 deg convex, 60 deg concave. Fixed exemptions only: below the wrist, below ankle + 30 mm, the crotch notch (abs x < thigh_high cx, z < hips), the armpit cusp (round 3: front, concave only, `arm_touch_z` - 25 - 25 <= z <= axilla + 10 and -15 <= abs x - trunk b / 2 <= 30, at most one 40 mm cluster per side), under the chin (round 3: side, front edge, concave, neck - 15 <= z <= jaw + 15, limit 100 deg). Never tuned to pass new bodies |
| Web (round 2) | Arm and trunk: lowest height at which the mesh joins them (`fuse.json`) is at most 25 mm under `arm_touch_z` (body.json: lowest turned arm ring within 5 mm of the trunk); hard: from the elbow joint down to the fingertip the gap between the arm outline and the other outlines is at least 10 mm | replaces "web at most 40 mm under the axilla" |

Probe ranges for C10: M FMI 1.6 to 13.3, FFMI 17.4 to 25.9; F FMI 4.1 to 18.3, FFMI 14.0 to 18.3. So M00 to M44 are inside or at the edge; F4x (FFMI 20) and both max bodies are extrapolated.

## 7. Tonight's render set

Height step 3 (170 cm): M00, M40, M04, M44, F00, F40, F04, F44 at exag 0, plus M44 and F44 at exag 1. 10 bodies, 20 pictures, one page `docs/moodboard/lifter-3d/bodygen/check.html` (code = sex, muscle, fat).

## 8. Out of scope

- Pixel art / voxelizing (ticket marked LATER).
- Outfits, palettes, hair, faces, hands with fingers.
- Skin weights, poses, the lift engine's skeleton json format, game integration.
- The other 4 heights and the other 42 shapes as renders (the engine makes them on demand; nobody renders them tonight).
- Muscle definition (pec line, abs, separate delts): the mesh carries sizes, not surface detail.
- Any change to `pilot/`, the art bodies, or `docs/decisions.md`.

## 9. Known limits (said plainly)

- The tape equation has an error of about 3 to 4 fat points per person, and for women it reads a few points high here (ANSUR has the navel waist, the equation wants the narrowest waist). Effect: a female fat step looks a little leaner than its label. One constant in `params.json` can correct it later.
- "Untrained" keeps FFMI fixed while fat rises. Real obese people carry extra lean mass; in this model that body is muscle step 1 or 2 with fat 4.
- Frame breadths (biacromial) rise a little with the muscle step, because big frames carry more lean mass in the data.
- Exaggerated bodies are straight-line extensions far past any measured person.
- One smooth bust for women; a simple egg head with no chin overhang.

## 10. Open questions for the owner

1. Superhero size: max exaggeration is set to 2.5 x the muscle gain (M44 max: biceps 56 cm, shoulders 65 cm across at 170 cm). After seeing the two max renders: bigger, smaller, or right?
2. Muscle 0 and 4 anchors (M 17 and 25, F 14 and 20 FFMI) are my reading of "untrained" and "strong natural lifter". After seeing the renders: is muscle 0 too thin or muscle 4 too small / too big?
3. Feet: answer 2 says "shoes stay the same size". The spec keeps the bare foot the same size on all heights. Confirm that is what was meant (a real 190 cm person has longer feet than a 150 cm person).
4. Arms in the render: turned out just enough to clear the body (more on fat bodies). Fine, or a fixed A-pose angle for all?

## Related

- [[tickets]]: the build of this spec
- [[body-engine-inputs]]: the inputs
- [[muscle-exaggeration]]: the exaggeration model
- [[ansur-ii]]: the data
- [[grill-2026-12-13]]: the owner's answers
- [[state]]: what existed before
