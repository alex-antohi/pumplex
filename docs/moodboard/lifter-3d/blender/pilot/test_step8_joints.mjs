// pilot/test_step8_joints.mjs: STEP 8 joints test (no Blender): joint_world of <dir>/lifter_base4_<B>_joints.json vs engine/skeletons/<B>.json joints (X, Y, Z), tolerance 0.5 px. Prints the exceptions. Usage: node pilot/test_step8_joints.mjs
import fs from 'fs';
const MAP = { j_hips: 'pelvis', j_belt: 'j_belt', j_chest: 'j_chest', j_arms: 'arms_root', shoulder_L: 'shoulder_L', fore_L: 'elbow_L', hand_L: 'wrist_L', hip_L: 'hip_L', hip_R: 'hip_R', knee_L: 'knee_L', knee_R: 'knee_R', ankle_L: 'ankle_L', ankle_R: 'ankle_R', shin_L: 'knee_L' };
let all = true;
for (const b of ['M00', 'F00', 'M44', 'F44', 'M40', 'F40', 'F04']) for (const v of ['FLAT']) {
  const J = JSON.parse(fs.readFileSync(`pilot/${b}_${v}/lifter_base4_${b}_joints.json`)).joint_world, S = JSON.parse(fs.readFileSync(`engine/skeletons/${b}.json`)).joints, ex = []; let mx = 0;
  for (const [k, s] of Object.entries(MAP)) { const d = [0, 1, 2].map(i => Math.abs(J[k][i] - S[s][i])), m = Math.max(...d); mx = Math.max(mx, m); if (m > 0.5) ex.push(`${k} ${J[k]} vs ${s} ${S[s]}`); }
  const ok = ex.length === 0; all = all && ok; console.log(`STEP8 joints ${b}_${v}: max diff ${mx.toFixed(3)}${ex.length ? ' EXCEPTIONS ' + ex.join('; ') : ''} ${ok ? 'PASS' : 'FAIL'}`);
}
console.log(all ? 'JOINTS ALL PASS' : 'JOINTS SOME FAIL');
