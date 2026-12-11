# TRACK: what the live renderer reads

The renderer plays the engine's STORED tracks directly: `engine/tracks/<lift>_<body>.json` (written by `engine/run_lifts.py`, one per lift and body, e.g. `curl_bar_M04.json`).
No conversion step. The loader is `tracks_loader.mjs` (pure JS, node and browser), a port of `solve.track_pose` / `solve.arm_pose`.

## File

```
{ "lift": "curl_bar", "body": "M04", "fpr": 24,            // fpr: frames per rep (24)
  "frames": [ { "t": 0.0, "u": 0.0,                         // t: seconds-style frame time (i / fpr), u: lift progress 0..1
               "q": { "flex","abd","rot","elbow","twist","elev","prot" },   // ONE arm, degrees; the right arm mirrors the left
               "neck": 0.0,                                 // neck flexion
               "wrist": [flexion, radial_ulnar],            // optional, default [0, 0]
               "spine": { "j_belt": -4, "j_chest": -4 },    // optional (presses): the torso leans back
               "lean": { "theta": 0, "translate": [x,y,z] },// optional (presses): the whole body leans about the ankles
               "fist": [x,y,z], ... } ],                    // gear goal, other solver numbers: ignored by the renderer
  "report", "checks", ... }                                 // ignored
```

Frame -> joint angles (what `framePose(frame)` returns, both sides `_L` / `_R` get the same values; `fkParts` mirrors the right side):

| track field | joint . axis |
|---|---|
| q.elev, q.prot | scapula.elevation_depression, scapula.protraction_retraction |
| q.flex, q.abd, q.rot | shoulder.flexion_extension, abduction_adduction, internal_external_rotation |
| q.elbow | elbow.flexion |
| q.twist | forearm_twist.pronation_supination |
| wrist[0], wrist[1] | wrist.flexion_extension, wrist.radial_ulnar_deviation |
| neck | neck.flexion_extension |
| spine.j_belt / j_chest | j_belt / j_chest .flexion_extension |
| lean | pelvis.translate_x/y/z + flexion_extension = theta; ankle_L/R.dorsiflexion_plantarflexion = theta |

Angles are final values (limits already applied by the solver), so `fkParts` applies none.

## Use

```js
import { framePose, trackPoseAt } from './tracks_loader.mjs';
import { fkParts, makeRenderer, decodeVoxels, parseSkeleton } from './live_core.mjs';
const track = JSON.parse(await (await fetch('../tracks/press_bar_M04.json')).text());
const parts = fkParts(J, trackPoseAt(track, u));      // u: 0..1 of the rep, linear between frames, wraps
const rgba = R.render(parts, turnDegrees, true);      // 160 x 160 RGBA bytes (reused buffer)
```

Other bodies: the skeleton is `engine/skeletons/<body>.json`, tracks `<lift>_<body>.json`, voxels from `export_voxels.py` (VOXELS.md).

## Not in a track

The gear (bar, dumbbells) is not drawn by the live renderer yet: the track has the fist goal (`fist`, left hand; the right mirrors x) for a later gear pass.

## The older compact format (LTK1)

`tracks/*.track` (+ `.track.json`), made by `py_side.py` from the OLD `moves.json` rig: a 12-frame, int16 (x64) channel table, 61 and 211 bytes. Kept as a size study (`track_sizes.json`);
the engine tracks above are 24 frames of 7 + a few numbers per frame. A compact binary form of THESE (24 frames x ~10 int16 = about 500 B) is easy to add when the phone needs it.
