---
title: Body engine tickets
aliases: [tickets, bodygen tickets]
type: analysis
created: 2026-12-13
updated: 2026-12-13
tags: [body-engine, tickets]
sources: [grill_2026-12-13.md]
---

# TICKETS: bodygen (13 Dec 2026)

Spec: [spec.md](spec.md). Deadline for T1 to T8: today 23:59.

Rules for every builder:
- Code folder: `docs/moodboard/lifter-3d/bodygen/` (new). Do not edit `pilot/`.
- Python outside Blender: `uv run --with numpy --with scipy python <script>` (owner's rule: `uv run python`, never `python` or `py -3`; uv is at `%LOCALAPPDATA%\Microsoft\WinGet\Links\uv.exe`). Blender scripts: `blender.exe -b -P <script> -- <args>` (Blender in `%LOCALAPPDATA%\Programs\Blender`).
- ONE Blender process at a time. Tickets marked "Blender" must not run side by side.
- No number hidden in code: constants go in `params.json`.
- No commits. No `dart format`. Short report: PASS / FAIL per done-when line.
- ANSUR files are read in place: `docs/moodboard/lifter-3d/blender/pilot/shape_plan/balance/ansur/ANSUR_II_{MALE,FEMALE}_Public.csv`.

## Order and parallel work

| Wave | Tickets | Note |
|---|---|---|
| 1 | T1, T7a | side by side (T7a needs no data) |
| 2 | T2 | needs T1 |
| 3 | T3, T4 | side by side, both need T2 |
| 4 | T5 | Blender; needs T3 |
| 5 | T6, T7b | T6 has no Blender and may run while T7b renders |
| 6 | T8 | needs T6 and T7b |
| later | T9, T10, T11, T12 | only on the owner's OK |

## T1. Fits from ANSUR II

- Goal: the two-term fits of spec 4.1.
- Files: `bodygen/ansur.py` (loader and `SEC` ported from `pilot/generator/ansur.py`, plus the tape equation and the spec 4.4 changes), `bodygen/fit_ansur.py`, `bodygen/fits.json`.
- Content of `fits.json`, per sex: `n`; per measure `a, b, c, r2, clamped`; sex means of every height ratio, of the head, foot and ankle constants; 1 % and 99 % of FMI and FFMI; mean FMI, FFMI, stature. Measures: every raw column the sections need (all of `SEC`, plus `chestcircumference`, `waistcircumference`, `buttockcircumference`, `neckcircumferencebase`, `axillaheight`, `trochanterionheight`, `handbreadth`, `handlength`, `headbreadth`, `headlength`, `tragiontopofhead`, `mentonsellionlength`, `footlength`, `footbreadthhorizontal`, `tenthribheight`).
- Done when: `python fit_ansur.py` exits 0 and prints
  1. M: n 4082, mean FMI 6.23, FFMI 21.46; F: n 1986, mean FMI 9.45, FFMI 16.05 (within 0.02);
  2. M waist girth fit `a 0.3891, b 0.02357, c 0` (clamped) and M biceps `a 0.0344, b 0.00173, c 0.00740` (within 2 in the last digit);
  3. no fit of a breadth, depth or girth has a negative `b` or `c`.
- Size: S. Depends on: none.

## T2. Model: inputs to body.json

- Goal: spec 4.2 to 4.5. One body's measurements, sections, landmarks, joints.
- Files: `bodygen/params.json`, `bodygen/model.py` (`make(sex, height, muscle, fat, exag) -> dict`, and a CLI: `python model.py M 3 4 4 1.0` writes `out/<code>/body.json`).
- Done when:
  1. `python model.py M 3 0 0 0` etc. write the json for the 10 bodies of spec 7;
  2. girth targets at 170 cm equal the spec 4.1 table within 1 % (M waist 732 / 767 / 1021 / 1192, M biceps 276 / 379 / 297 / 410 / 560 max, F thigh 533 / 612 / 660 / 793 / 882 max);
  3. top of head `z` = 1700 within 2 mm; M `H_eff` = 1688 within 2;
  4. M44 and M44 max have the same waist, wrist, ankle, hip breadth and all landmark heights;
  5. every section has `b`, `front`, `back`, `n` > 0 and `rest_abduction_deg` is between 8 and 45.
- Size: M. Depends on: T1.

## T3. Tubes: body.json to closed tubes

- Goal: spec 4.6 step 1. Rings every 10 mm (pchip), 48 points, end caps, arms turned out by `rest_abduction_deg`, feet along Y.
- Files: `bodygen/tubes.py` (CLI: `python tubes.py <code>` writes `out/<code>/tubes.npz`; keys per chain: `<chain>_v`, `<chain>_q`).
- Done when, for the 10 bodies:
  1. every tube is closed (each edge in exactly 2 faces), checked in the script and printed;
  2. left and right tubes are mirror images (max difference 1e-6);
  3. lowest vertex z is 0 within 1 mm, highest is 1700 within 2 mm;
  4. no left-leg vertex has x on the right side of 0 (thighs touch, do not cross).
- Size: M. Depends on: T2. Parallel with T4.

## T4. Model checks (no Blender)

- Goal: checks C1 to C5 and C10 of spec 6.
- Files: `bodygen/check_model.py` (writes the model half of `out/checks.json` and `out/checks.md`; exit 1 on any FAIL).
- It runs the model itself for: the 10 bodies; all 5 fat steps and all 5 muscle steps per sex (C4); all 5 heights for M22 and F22 (C5); the sex mean body (C1).
- Done when: `python check_model.py` exits 0 and `checks.md` has one row per body with C1 to C5 PASS and the C10 label. A FAIL that is a real model fault goes back to T2 with the row quoted; do not loosen a tolerance.
- Size: S. Depends on: T2. Parallel with T3.

## T5. Blender: tubes to one smooth body + rig (Blender)

- Goal: spec 4.6 steps 2 and 3.
- Files: `bodygen/blend_body.py` (`blender -b -P blend_body.py -- <code>[,<code>...]`; writes `out/<code>/body.blend` and `mesh.npz` with `v` in mm and `t` triangles).
- Steps: factory empty scene; build mesh objects from `tubes.npz` (mm to m); join; voxel remesh 5 mm; smooth; mirror with bisect on X and merge; shade smooth; armature `rig` from the joints of `body.json`.
- Done when, for the 10 bodies in one Blender run:
  1. `mesh.npz` exists, one connected piece, every edge in exactly 2 faces (counted in the script, printed);
  2. waist breadth of the mesh (vertices within 5 mm of the waist z) is within 3 % of `body.json`; if not, lower the smoothing and say the final numbers in `params.json`;
  3. `rig` has 17 bones, bone heads equal the joints (0.1 mm);
  4. run time printed; target under 5 minutes for the 10.
- Size: M. Depends on: T3.

## T6. Mesh checks (no Blender)

- Goal: checks C6 to C9 of spec 6, from `mesh.npz` + `body.json`.
- Files: `bodygen/check_mesh.py` (adds its columns to `out/checks.json` and `checks.md`; exit 1 on a FAIL of C6, C7 or C8; C9 only warns).
- Done when: `python check_mesh.py` exits 0 for the 10 bodies and `checks.md` shows C6 to C9 per body, with the measured mass, the target mass and their ratio.
- Size: S. Depends on: T5. Parallel with T7b.

## T7. Render

- T7a (no Blender needed to write it): `bodygen/render_bodies.py` per spec 4.7 (`blender -b -P render_bodies.py -- <code>[,<code>...]`; opens each `body.blend`, renders `front.png` and `side.png`, 800 x 1200, same ortho scale 2.1 m, floor line at the same pixel row). Size: S. Depends on: none. Parallel with T1.
- T7b (Blender): run it on the 10 bodies in ONE Blender run. Depends on: T5, T7a.
- Done when:
  1. 20 png files exist, 800 x 1200;
  2. in every front picture the body's lowest pixel row is the same row (within 2 px) and the top of the head is the same row (all are 170 cm);
  3. the builder LOOKS at M00 front, M44 side, F44 max front (read the png) and reports: one whole body, no holes, no spikes, arms free of the trunk, feet on the floor, head not fused to the shoulders;
  4. run time printed; target under 10 minutes.
- Size: S + S.

## T8. Check page

- Goal: the owner's page for tonight.
- Files: `docs/moodboard/lifter-3d/bodygen/check.html` (plain html, no build step, pictures by relative path `out/<code>/front.png`).
- Layout: two rows (M, F), five columns: 00, 40, 04, 44, 44 max; each cell shows front and side, the short code, the plain words (e.g. "muscle 4, fat 0"), FFMI, fat %, BMI, weight in kg, and the C10 label. Under the grid: the `checks.md` table and the 4 open questions of spec 10 with a mark and a note field per body and per question (kept in `localStorage`, same pattern as `pilot/generator/bodies.html`; a rebuild must not lose marks).
- Done when: the page opens from the file system, all 20 pictures load (0 broken images, checked by listing the `img` paths against the disk), marks survive a reload.
- Size: S. Depends on: T6, T7b.

## LATER (not tonight; each needs the owner's OK)

### T9. Voxelize (LATER)

- Goal: pixel art from the smooth mesh: fill a grid at any cell size from `mesh.npz` (inside test per cell, no Blender), then the pixel views.
- Files: `bodygen/voxelize.py`.
- Done when: at 12 mm cells (about 142 px for 170 cm) the voxel body is one piece, mirror exact, and its front outline is within 1 cell of the mesh's outline.
- Size: M. Depends on: T5 and the owner's OK on the bodies.

### T10. Skin weights and a pose test (LATER)

- Bind `body` to `rig`, bend elbow, knee, hip, shoulder by 90 deg, no tearing. Size: M. Depends on: T5.

### T11. Lift engine skeleton export (LATER)

- Write `body.json` joints in the engine's `skeletons/<Body>.json` format; `fk.load_skeleton` loads it unchanged. Size: S. Depends on: T2.

### T12. Tuning round after the owner's look (LATER)

- Apply the answers to spec 10 (exaggeration size, muscle anchors, feet, arm angle) in `params.json` only; rerun T4 to T8. Size: S.

## Related

- [[spec]]: what the tickets build
- [[body-engine-inputs]]: the inputs the engine takes
