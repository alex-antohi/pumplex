// engine/live/make_ref_poses.mjs: writes poses_ref.json = the Blender reference poses: rest, a barbell curl, a barbell press and a lateral raise frame (from engine/tracks), each at 0/45/90/135 degrees.
// Each entry carries the part matrices computed by the JS fk port (identical to fk.py, see out/timing.json: max error 0), which ref_render.py puts on the Blender parts.
// Run: node make_ref_poses.mjs
import fs from 'node:fs'; import path from 'node:path'; import { fileURLToPath } from 'node:url';
import { fkParts } from './live_core.mjs'; import { framePose } from './tracks_loader.mjs'; import { loadSkeleton } from './render_live.mjs';
const HERE = path.dirname(fileURLToPath(import.meta.url)), ENGINE = path.dirname(HERE), J = loadSkeleton(path.join(ENGINE, 'skeletons', 'M04.json'));
const picks = [['rest', null, 0], ['curl', 'curl_bar', 8], ['press', 'press_bar', 14], ['raise', 'raise', 12]], out = [];
for (const [nm, lift, fi] of picks) {
  const pose = lift ? framePose(JSON.parse(fs.readFileSync(path.join(ENGINE, 'tracks', lift + '_M04.json'), 'utf8')).frames[fi]) : {}, parts = fkParts(J, pose);
  for (const ang of [0, 45, 90, 135]) out.push({ name: nm, angle: ang, source: lift ? lift + '_M04 frame ' + fi : 'rest', pose, parts: Object.fromEntries(Object.entries(parts).map(([k, m]) => [k, [0, 1, 2].map((i) => [m.R[i * 3], m.R[i * 3 + 1], m.R[i * 3 + 2], m.t[i]]).concat([[0, 0, 0, 1]])])) });
}
fs.writeFileSync(path.join(HERE, 'poses_ref.json'), JSON.stringify(out)); console.log('poses_ref.json', out.length, 'poses');
