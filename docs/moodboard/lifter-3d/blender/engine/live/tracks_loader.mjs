// engine/live/tracks_loader.mjs: reads the engine's stored tracks (engine/tracks/<lift>_<body>.json, see TRACK.md) and turns a frame into the joint-angle pose that fkParts takes.
// Pure (no node imports): works in the browser too. Port of solve.track_pose / solve.arm_pose.
export function parseTrack(text) { return typeof text === 'string' ? JSON.parse(text) : text; }
/** one track frame -> pose { joint_side: { axis: degrees } } for fkParts (both arms get the same values; the right side is mirrored by fkParts) */
export function framePose(f) {
  const q = f.q, w = f.wrist || [0, 0], p = { neck: { flexion_extension: f.neck || 0 } };
  for (const s of ['L', 'R']) {
    p['scapula_' + s] = { elevation_depression: q.elev, protraction_retraction: q.prot };
    p['shoulder_' + s] = { flexion_extension: q.flex, abduction_adduction: q.abd, internal_external_rotation: q.rot };
    p['elbow_' + s] = { flexion: q.elbow }; p['forearm_twist_' + s] = { pronation_supination: q.twist };
    p['wrist_' + s] = { flexion_extension: w[0], radial_ulnar_deviation: w[1] };
  }
  if (f.spine) { p.j_belt = { flexion_extension: f.spine.j_belt }; p.j_chest = { flexion_extension: f.spine.j_chest }; }       // press: the torso leans back
  if (f.lean) { const t = f.lean.translate; p.pelvis = { translate_x: t[0], translate_y: t[1], translate_z: t[2], flexion_extension: f.lean.theta }; for (const s of ['L', 'R']) p['ankle_' + s] = { dorsiflexion_plantarflexion: f.lean.theta }; }
  return p;
}
/** the pose of a track at time u in 0..1 of the rep (frames are evenly spaced, the rep loops: frame n wraps to frame 0), linear between frames */
export function trackPoseAt(track, u) {
  const n = track.frames.length, x = ((u % 1) + 1) % 1 * n, i = Math.floor(x), a = framePose(track.frames[i % n]), b = framePose(track.frames[(i + 1) % n]), k = x - i, o = {};
  for (const j of Object.keys(a)) { o[j] = {}; for (const ax of Object.keys(a[j])) o[j][ax] = a[j][ax] + (b[j][ax] - a[j][ax]) * k; }
  return o;
}
