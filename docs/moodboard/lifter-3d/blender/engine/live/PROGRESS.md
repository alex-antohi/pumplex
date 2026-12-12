# STEP 0.6 progress: live preview of the 3D lifter (PC side)

Files: `live_core.mjs` (pure renderer, node + browser), `render_live.mjs` (node loader + CLI), `tracks_loader.mjs`, `compare.mjs` / `compare.html`, `ref_render.py` (Blender reference + raw light dumps), `make_ref_poses.mjs`,
`export_voxels.py` (any blend -> VOX1), `TRACK.md`, `VOXELS.md`. Reference set: `poses_ref.json`, 16 frames = rest, barbell curl (frame 8), barbell press (frame 14), lateral raise (frame 12) of `engine/tracks/*_M04.json`, each at 0/45/90/135.

## Result (16 poses, M04, with cast shadows)

| view | silhouette px (all 4 poses) | colour differs (% of figure px) |
|---|---|---|
| 0 | 0 | 6.5 % |
| 45 | 1 | 5.3 % |
| 90 | 0 | 5.8 % |
| 135 | 1 | 5.4 % |

Start of the task: silhouette 13 px at 0 deg, colour 11.2 % (22 % without shadows). Target colour < 2 %: NOT reached (see below). Silhouette target reached.
Speed: node 9.7 - 11 ms per frame with shadows, 3.4 - 6.6 ms without (quiet machine); browser 12.4 ms with shadows (incl. fk + track pose), 6.9 ms without.

## What was wrong (found with Blender's own raw light / up / colour passes, `ref/dump/`)
1. SUN MAP OFF-CENTRE (the big one): the sun depth map was centred on the world origin, the body hangs 0..-153 in z, so the legs and feet fell outside the map and were never shadowed. Centred on (0, 0, -73). 11.2 % -> 7.2 %.
2. Ambient: Cycles' world light is blocked by the face's own body, so ambient = 0.2 x the share of the cosine lobe about the SMOOTH normal that stays above the plane of the FACE (table `AMBF`). Back-facing pixels now match (mean error 0.02).
3. Shadow test: a face never shadows itself (sun map stores the face id); other faces shadow when they are more than 0.8 voxel nearer to the sun (Cycles does not cast one-voxel stair shadows). Texel size 0.5 voxel.
4. Sun gain 0.78 (Blender's effective sun on these normals), found by a grid on the colour metric (amb 0.2 + sun 0.78; the look file says 0.8, a fit to 16 poses).
5. Silhouette: pixel centres exactly on a quad edge (hands, quarter turn leaves faces on half voxels) now follow the left/top fill rule, which is what Cycles hits. 13 px -> 0.
6. The old `lig.f32` diagnostic seed was of another pose (a misleading fit); replaced by the 16 dumps.

Checked and fine: the downstream tone code. Feeding Blender's own light + up passes into the live tone cut / smoothing / cleanup / DETAIL steps gives 0.41 % difference (`_oracle.mjs`, scratch). Flat colour of the hit face equals Blender's on 99.6 % of pixels. fk port error vs fk.py: 0. The up (normal Z) pass matches (mean 0.004).
Cycles' own noise (24 samples, two seeds): mean light difference 0.017, 0.5 % of pixels differ > 0.1.

## Why colour is still 5 - 6 % (stopped here, after 3 fix rounds)
The light value (before the 3-tone cut) differs from Blender by 0.057 on average (noise floor 0.017). The rest is not one number but exact-geometry effects of the real ray tracer on voxel staircases that a depth map cannot copy:
- part of the lit pixels (about 4 %) are dark in Blender with no occluder the map can see (knee band, stair corners), and pixels with an occluder 1.0 - 1.5 voxel nearer to the sun are shadowed only 63 % of the time in Blender (Cycles' shadow-ray origin offset on smooth normals, ambient occlusion from neighbouring steps);
- the 3-tone cut turns a 0.03 light error into a tone flip wherever a value sits near 0.42 / 0.84 / 0.94, and smooth areas are full of such borders.
Tried: phantom-surface origin offset (`TUNE.k`, no gain), soft shadow ramp (`bias1`, no gain), finer sun map (SM 4: 5.7 % vs 5.9 % at SM 2, slower). Next idea if it must go below 2 %: per-pixel ray march of the posed voxels (slow) or an ambient occlusion term from the depth buffer, plus fitting the shadow threshold per face-gap and sun-incidence class. Not started.

## Not done
- Gear (bar, dumbbells) is not drawn live (the track has the fist goal; see TRACK.md).
- Body switch in compare.html (M04 only; F44 / M44 voxel files are exported and render, see below).
- The phone part (not in this task).

## Export test
`blender -b -P export_voxels.py -- ../../pilot/F44_FLAT/lifter_base4_F44.blend` -> `F44_voxels.bin` 63 618 faces, 1.08 MB, 395 KB gzip; M44: 72 408 faces, 1.23 MB, 433 KB gzip. Both render with the live renderer on their engine skeletons and tracks (checked in node, no Blender reference for them).
The base4 torso is one object, exported as part `chest` (no `belly`); the ladders come from the art.json next to each blend.
