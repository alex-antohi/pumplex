// engine/live/live_core.mjs: the LIGHT + DETAILS lifter drawn live from joint angles. PURE code (no node imports): runs in node and in the browser as the same ES module.
//   voxel faces (VOX1, see VOXELS.md) -> pose with the fk.py maths -> quads to triangles, z-buffer at pixel size -> per pixel light -> the 3-tone cut of light_render.py -> DETAIL marks one step -> 1 px outline.

// ------------------------------------------------------------------------------------------------ 1. the voxel file (VOXELS.md)
/** bytes (ArrayBuffer or Uint8Array) of a VOX1 file + its json (palette is inside the bin; the json gives the look constants and the part -> fk part names) */
export function decodeVoxels(bytes, meta) {
  const u8 = bytes instanceof Uint8Array ? bytes : new Uint8Array(bytes), dv = new DataView(u8.buffer, u8.byteOffset, u8.byteLength), asc = (o, n) => String.fromCharCode(...u8.subarray(o, o + n)).replace(/\0+$/, '');
  if (asc(0, 4) !== 'VOX1') throw new Error('not VOX1');
  const np = dv.getUint16(4, true), npal = dv.getUint16(6, true); let o = 8;
  const palette = []; for (let i = 0; i < npal; i++) { palette.push([u8[o], u8[o + 1], u8[o + 2]]); o += 3; }
  const parts = []; let total = 0;
  for (let i = 0; i < np; i++) { const name = asc(o, 16), origin = [dv.getFloat32(o + 16, true), dv.getFloat32(o + 20, true), dv.getFloat32(o + 24, true)], n = dv.getUint32(o + 28, true); o += 32; parts.push({ name, origin, n, base: total }); total += n; }
  const take = (cnt, Cls) => { const a = new Cls(u8.buffer.slice(u8.byteOffset + o, u8.byteOffset + o + cnt)); o += cnt; return a; };   // structure of arrays, part after part
  for (const key of ['ix', 'iy', 'iz', 'dir', 'col']) for (const p of parts) p[key] = take(p.n, Uint8Array);
  for (const p of parts) p.nrm = take(p.n * 12, Int8Array);                                  // 4 corners x (x, y, z), x127
  for (const p of parts) p.fk = meta.parts.find((q) => q.name === p.name).fk_part;
  return { parts, palette, total, look: meta.look };
}
export function parseSkeleton(json) { return json.joints; }
// ------------------------------------------------------------------------------------------------ 2. fk (port of engine/fk.py; no limits: tracks hold final values)
// a transform = { R: [9 numbers, row major], t: [3] };  point' = R point + t
export const I3 = () => [1, 0, 0, 0, 1, 0, 0, 0, 1];
const mm = (A, B) => { const C = new Array(9); for (let i = 0; i < 3; i++) for (let j = 0; j < 3; j++) C[i * 3 + j] = A[i * 3] * B[j] + A[i * 3 + 1] * B[3 + j] + A[i * 3 + 2] * B[6 + j]; return C; };
const mv = (A, v) => [A[0] * v[0] + A[1] * v[1] + A[2] * v[2], A[3] * v[0] + A[4] * v[1] + A[5] * v[2], A[6] * v[0] + A[7] * v[1] + A[8] * v[2]];
const rx = (a) => { const c = Math.cos(a), s = Math.sin(a); return [1, 0, 0, 0, c, -s, 0, s, c]; };
const ry = (a) => { const c = Math.cos(a), s = Math.sin(a); return [c, 0, s, 0, 1, 0, -s, 0, c]; };
const rz = (a) => { const c = Math.cos(a), s = Math.sin(a); return [c, -s, 0, s, c, 0, 0, 0, 1]; };
const rotAxis = (u, a) => { const l = Math.hypot(u[0], u[1], u[2]); const x = u[0] / l, y = u[1] / l, z = u[2] / l, c = Math.cos(a), s = Math.sin(a), k = 1 - c;
  return [c + x * x * k, x * y * k - z * s, x * z * k + y * s, y * x * k + z * s, c + y * y * k, y * z * k - x * s, z * x * k - y * s, z * y * k + x * s, c + z * z * k]; };
const mirrorR = (R) => [R[0], -R[1], -R[2], -R[3], R[4], R[5], -R[6], R[7], R[8]];      // S R S, S = diag(-1, 1, 1)
const piv = (R, p, t = [0, 0, 0]) => { const Rp = mv(R, p); return { R, t: [p[0] - Rp[0] + t[0], p[1] - Rp[1] + t[1], p[2] - Rp[2] + t[2]] }; };
const comp = (A, B) => { const t = mv(A.R, B.t); return { R: mm(A.R, B.R), t: [t[0] + A.t[0], t[1] + A.t[1], t[2] + A.t[2]] }; };
const D = Math.PI / 180, ROLL0 = -90;
/** pose: { 'shoulder_L': {flexion_extension: deg, ...}, ... } (missing = 0). Returns { partName: transform } for rest-world -> posed-world, part names as fk.py. */
export function fkParts(J, pose) {
  const G = (j, a) => (pose[j] && pose[j][a]) || 0, g = (j, a) => G(j, a) * D;
  const spine = (j) => mm(mm(rx(g(j, 'flexion_extension')), ry(g(j, 'side_bend'))), rz(-g(j, 'twist')));
  const M = {};
  M.pelvis = piv(spine('pelvis'), J.pelvis, [G('pelvis', 'translate_x'), G('pelvis', 'translate_y'), G('pelvis', 'translate_z')]);
  M.j_belt = comp(M.pelvis, piv(spine('j_belt'), J.j_belt)); M.j_chest = comp(M.j_belt, piv(spine('j_chest'), J.j_chest)); M.neck = comp(M.j_chest, piv(spine('neck'), J.neck));
  const parts = { head: M.neck, chest: M.j_chest, belly: M.j_belt, pelvis: M.pelvis };
  for (const s of ['L', 'R']) {
    const cj = s === 'L' ? (R) => R : mirrorR, sg = s === 'L' ? (v) => v : (v) => [-v[0], v[1], v[2]], n = (b) => b + '_' + s;
    const sc = n('scapula'), sh = n('shoulder'), el = n('elbow'), ft = n('forearm_twist'), wr = n('wrist'), hp = n('hip'), kn = n('knee'), an = n('ankle');
    M[sc] = comp(M.j_chest, piv(cj(ry(g(sc, 'upward_rotation'))), J[sc], [0, -G(sc, 'protraction_retraction'), G(sc, 'elevation_depression')]));
    M[sh] = comp(M[sc], piv(cj(mm(mm(ry(g(sh, 'abduction_adduction')), rx(-g(sh, 'flexion_extension'))), rz(g(sh, 'internal_external_rotation')))), J[sh]));
    M[el] = comp(M[sh], piv(cj(rx(-g(el, 'flexion'))), J[el]));
    const p = G(ft, 'pronation_supination'), bone = sg([J[wr][0] - J[el][0], J[wr][1] - J[el][1], J[wr][2] - J[el][2]]);
    M[ft] = comp(M[el], piv(cj(rotAxis(bone, -(p / 2) * D)), J[el]));
    M[wr] = comp(M[el], piv(cj(mm(mm(rz((ROLL0 - p) * D), ry(g(wr, 'radial_ulnar_deviation'))), rx(g(wr, 'flexion_extension')))), J[wr]));
    M[hp] = comp(M.pelvis, piv(cj(mm(mm(ry(g(hp, 'abduction_adduction')), rx(-g(hp, 'flexion_extension'))), rz(g(hp, 'internal_external_rotation')))), J[hp]));
    M[kn] = comp(M[hp], piv(cj(rx(g(kn, 'flexion'))), J[kn])); M[an] = comp(M[kn], piv(cj(rx(-g(an, 'dorsiflexion_plantarflexion'))), J[an]));
    Object.assign(parts, { ['shoulder_cap_' + s]: M[sc], ['upper_arm_' + s]: M[sh], ['forearm_' + s]: M[ft], ['hand_' + s]: M[wr], ['thigh_' + s]: M[hp], ['shin_' + s]: M[kn], ['shoe_' + s]: M[an] });
  }
  return parts;
}
// ------------------------------------------------------------------------------------------------ 4. the renderer
const W = 160, H = 160, X0 = -80, ZTOP = 7;           // world x -80..80 -> columns, world z 7..-153 -> rows (the Blender camera of render_lifter.py)
export function makeRenderer(vox) {
  const { parts, palette, look } = vox, N = W * H, SM = TUNE.sm, SMW = 200 * SM, SUNR = 100, CEN = [0, 0, -73];          // sun depth map: 200 x 200 voxels at 2 texels per voxel
  const L = (() => { const l = look.light_dir, n = Math.hypot(...l); return l.map((v) => v / n); })();
  const U = (() => { const u = [L[1], -L[0], 0]; const n = Math.hypot(u[0], u[1]); return [u[0] / n, u[1] / n, 0]; })();         // sun frame: U = Z x L normalised, V = L x U
  const V = [L[1] * U[2] - L[2] * U[1], L[2] * U[0] - L[0] * U[2], L[0] * U[1] - L[1] * U[0]];
  const OU = SUNR - (U[0] * CEN[0] + U[1] * CEN[1] + U[2] * CEN[2]), OV = SUNR - (V[0] * CEN[0] + V[1] * CEN[1] + V[2] * CEN[2]);       // the sun map is centred on the body (world 0, 0, -73), not on the origin
  // ladders: palette index -> (material ri, ladder step k); ramps
  const lad = look.ladders.map((l) => l.ladder), midK = look.ladders.map((l) => l.mid), toneIdx = look.ladders.map((l) => l.tone_idx);
  const palRi = new Int8Array(palette.length).fill(-1), palK = new Int8Array(palette.length).fill(-1);
  palette.forEach((c, i) => look.ladders.forEach((l, ri) => l.ladder.forEach((lc, k) => { if (lc[0] === c[0] && lc[1] === c[1] && lc[2] === c[2]) { palRi[i] = ri; palK[i] = k; } })));
  const ink = look.ink, TH = look.thresh, UPMIN = look.up_min;
  // frame buffers (allocated once)
  const zb = new Float32Array(N), fid = new Int32Array(N), prt = new Uint8Array(N), tri = new Uint8Array(N), bw1 = new Float32Array(N), bw2 = new Float32Array(N);
  const lig = new Float32Array(N), up = new Float32Array(N), lig2 = new Float32Array(N), up2 = new Float32Array(N), ri = new Int8Array(N), dk = new Int8Array(N), T = new Int8Array(N), T0 = new Int8Array(N), ci = new Uint8Array(N), sunOk = new Uint8Array(N);
  const smap = new Float32Array(SMW * SMW), sid = new Int32Array(SMW * SMW); const out = new Uint8Array(N * 4); const stats = { faces: 0, tris: 0, pix: 0, shFaces: 0, shTris: 0 };
  const posed = parts.map(() => ({ R: I3(), t: [0, 0, 0] }));

  // one triangle into the camera z-buffer; coordinates already in pixel space (sx, sy), depth d (smaller = nearer)
  function triCam(x0, y0, d0, x1, y1, d1, x2, y2, d2, p, f, tr) {
    const area = (x1 - x0) * (y2 - y0) - (x2 - x0) * (y1 - y0); if (area > -1e-9 && area < 1e-9) return;
    const inv = 1 / area; let ax = Math.min(x0, x1, x2), bx = Math.max(x0, x1, x2), ay = Math.min(y0, y1, y2), by = Math.max(y0, y1, y2);
    let ix0 = Math.ceil(ax - 0.5), ix1 = Math.floor(bx - 0.5), iy0 = Math.ceil(ay - 0.5), iy1 = Math.floor(by - 0.5); if (ix0 < 0) ix0 = 0; if (iy0 < 0) iy0 = 0; if (ix1 > W - 1) ix1 = W - 1; if (iy1 > H - 1) iy1 = H - 1;
    stats.tris++;
    const g1x = (y2 - y0) * inv, g1y = -(x2 - x0) * inv, g2x = -(y1 - y0) * inv, g2y = (x1 - x0) * inv, g0x = -g1x - g2x, g0y = -g1y - g2y;       // directions the weights grow = into the triangle
    const own0 = g0x > 1e-12 || (g0x >= -1e-12 && g0y > 0), own1 = g1x > 1e-12 || (g1x >= -1e-12 && g1y > 0), own2 = g2x > 1e-12 || (g2x >= -1e-12 && g2y > 0);
    for (let y = iy0; y <= iy1; y++) for (let x = ix0; x <= ix1; x++) {
      const px = x + 0.5 - x0, py = y + 0.5 - y0; const w1 = (px * (y2 - y0) - (x2 - x0) * py) * inv, w2 = ((x1 - x0) * py - px * (y1 - y0)) * inv, w0 = 1 - w1 - w2; stats.pix++;
      if (w0 < -1e-7 || w1 < -1e-7 || w2 < -1e-7) continue;
      if ((w0 < 1e-7 && !own0) || (w1 < 1e-7 && !own1) || (w2 < 1e-7 && !own2)) continue;      // a pixel centre exactly on an edge belongs to the triangle that has that edge as its LEFT or TOP edge (Cycles' pixel hits)
      const z = w0 * d0 + w1 * d1 + w2 * d2, k = y * W + x; if (z < zb[k]) { zb[k] = z; fid[k] = f; prt[k] = p; tri[k] = tr; bw1[k] = w1; bw2[k] = w2; }
    }
  }
  function triSun(x0, y0, d0, x1, y1, d1, x2, y2, d2, id) {
    const area = (x1 - x0) * (y2 - y0) - (x2 - x0) * (y1 - y0); if (area > -1e-9 && area < 1e-9) return; const inv = 1 / area; stats.shTris++;
    let ix0 = Math.ceil(Math.min(x0, x1, x2) - 0.5), ix1 = Math.floor(Math.max(x0, x1, x2) - 0.5), iy0 = Math.ceil(Math.min(y0, y1, y2) - 0.5), iy1 = Math.floor(Math.max(y0, y1, y2) - 0.5);
    if (ix0 < 0) ix0 = 0; if (iy0 < 0) iy0 = 0; if (ix1 > SMW - 1) ix1 = SMW - 1; if (iy1 > SMW - 1) iy1 = SMW - 1;
    for (let y = iy0; y <= iy1; y++) for (let x = ix0; x <= ix1; x++) {
      const px = x + 0.5 - x0, py = y + 0.5 - y0; const w1 = (px * (y2 - y0) - (x2 - x0) * py) * inv, w2 = ((x1 - x0) * py - px * (y1 - y0)) * inv, w0 = 1 - w1 - w2;
      if (w0 < -1e-7 || w1 < -1e-7 || w2 < -1e-7) continue;
      const d = w0 * d0 + w1 * d1 + w2 * d2, k = y * SMW + x; if (d > smap[k]) { smap[k] = d; sid[k] = id; }        // sun depth: larger = nearer the sun
    }
  }
  const TA = [[1, 2], [0, 2], [0, 1]];       // tangent axes (a, b) of a face whose plane axis is A
  function render(partMats, turnDeg, shadows) {
    const Rt = rz(turnDeg * D); stats.faces = stats.tris = stats.pix = stats.shFaces = stats.shTris = 0;
    parts.forEach((p, i) => { const M = partMats[p.fk]; posed[i].R = mm(Rt, M.R); const tt = mv(Rt, M.t); posed[i].t = tt; });
    zb.fill(Infinity); fid.fill(-1);
    // --- camera pass: only faces looking at the camera (-Y side); screen x = world x - X0, screen y = ZTOP - world z, depth = world y
    for (let pi = 0; pi < parts.length; pi++) {
      const p = parts[pi], R = posed[pi].R, t = posed[pi].t, o = p.origin;
      for (let f = 0; f < p.n; f++) {
        const d = p.dir[f], A = (d & 7) >> 1, sgn = (d & 1) ? -1 : 1;
        if (R[3 + A] * sgn >= -1e-9) continue;            // geometric normal . view: facing away
        stats.faces++;
        const ax = TA[A][0], bx = TA[A][1], lo = [p.ix[f], p.iy[f], p.iz[f]];
        const bx0 = o[0] + lo[0], by0 = o[1] + lo[1], bz0 = o[2] + lo[2];
        const X = R[0] * bx0 + R[1] * by0 + R[2] * bz0 + t[0], Y = R[3] * bx0 + R[4] * by0 + R[5] * bz0 + t[1], Z = R[6] * bx0 + R[7] * by0 + R[8] * bz0 + t[2];
        const ex = R[ax], ey = R[3 + ax], ez = R[6 + ax], fx = R[bx], fy = R[3 + bx], fz = R[6 + bx];
        const sx0 = X - X0, sy0 = ZTOP - Z, sx1 = sx0 + ex, sy1 = sy0 - ez, sx2 = sx1 + fx, sy2 = sy1 - fz, sx3 = sx0 + fx, sy3 = sy0 - fz;
        const dy0 = Y, dy1 = Y + ey, dy2 = dy1 + fy, dy3 = Y + fy, g = p.base + f;
        triCam(sx0, sy0, dy0, sx1, sy1, dy1, sx2, sy2, dy2, pi, g, 0); triCam(sx0, sy0, dy0, sx2, sy2, dy2, sx3, sy3, dy3, pi, g, 1);
      }
    }
    // --- sun depth map (faces looking at the sun only; the others are self shadowed)
    if (shadows) {
      smap.fill(-1e9);
      for (let pi = 0; pi < parts.length; pi++) {
        const p = parts[pi], R = posed[pi].R, t = posed[pi].t, o = p.origin;
        const RU = [U[0] * R[0] + U[1] * R[3] + U[2] * R[6], U[0] * R[1] + U[1] * R[4] + U[2] * R[7], U[0] * R[2] + U[1] * R[5] + U[2] * R[8]];      // sun-frame rows . R
        const RV = [V[0] * R[0] + V[1] * R[3] + V[2] * R[6], V[0] * R[1] + V[1] * R[4] + V[2] * R[7], V[0] * R[2] + V[1] * R[5] + V[2] * R[8]];
        const RL = [L[0] * R[0] + L[1] * R[3] + L[2] * R[6], L[0] * R[1] + L[1] * R[4] + L[2] * R[7], L[0] * R[2] + L[1] * R[5] + L[2] * R[8]];
        const tu = U[0] * t[0] + U[1] * t[1] + U[2] * t[2] + OU, tv = V[0] * t[0] + V[1] * t[1] + V[2] * t[2] + OV, tl = L[0] * t[0] + L[1] * t[1] + L[2] * t[2];
        for (let f = 0; f < p.n; f++) {
          const d = p.dir[f], A = (d & 7) >> 1, sgn = (d & 1) ? -1 : 1;
          if (RL[A] * sgn <= 1e-9) continue; stats.shFaces++;
          const ax = TA[A][0], bx = TA[A][1], x = o[0] + p.ix[f], y = o[1] + p.iy[f], z = o[2] + p.iz[f];
          const u0 = (RU[0] * x + RU[1] * y + RU[2] * z + tu) * SM, v0 = (RV[0] * x + RV[1] * y + RV[2] * z + tv) * SM, l0 = RL[0] * x + RL[1] * y + RL[2] * z + tl;
          const du1 = RU[ax] * SM, dv1 = RV[ax] * SM, dl1 = RL[ax], du2 = RU[bx] * SM, dv2 = RV[bx] * SM, dl2 = RL[bx];
          const u1 = u0 + du1, v1 = v0 + dv1, l1 = l0 + dl1, u2 = u1 + du2, v2 = v1 + dv2, l2 = l1 + dl2, u3 = u0 + du2, v3 = v0 + dv2, l3 = l0 + dl2;
          triSun(u0, v0, l0, u1, v1, l1, u2, v2, l2, p.base + f); triSun(u0, v0, l0, u2, v2, l2, u3, v3, l3, p.base + f);
        }
      }
    }
    // --- resolve: colour code, normal, light value, 'up' value per covered pixel
    ri.fill(-1); dk.fill(-1); T.fill(-1); lig.fill(0); up.fill(0);
    for (let k = 0; k < N; k++) {
      const f = fid[k]; if (f < 0) continue; const pi = prt[k], p = parts[pi], R = posed[pi].R, t = posed[pi].t, i = f - p.base, d = p.dir[i], A = (d & 7) >> 1, sgn = (d & 1) ? -1 : 1;
      const w1 = bw1[k], w2 = bw2[k], w0 = 1 - w1 - w2, c1 = tri[k] ? 2 : 1, c2 = tri[k] ? 3 : 2, nr = p.nrm, b = i * 12;
      const nx0 = w0 * nr[b] + w1 * nr[b + c1 * 3] + w2 * nr[b + c2 * 3], ny0 = w0 * nr[b + 1] + w1 * nr[b + c1 * 3 + 1] + w2 * nr[b + c2 * 3 + 1], nz0 = w0 * nr[b + 2] + w1 * nr[b + c1 * 3 + 2] + w2 * nr[b + c2 * 3 + 2];
      let nx = R[0] * nx0 + R[1] * ny0 + R[2] * nz0, ny = R[3] * nx0 + R[4] * ny0 + R[5] * nz0, nz = R[6] * nx0 + R[7] * ny0 + R[8] * nz0; const nl = Math.hypot(nx, ny, nz) || 1; nx /= nl; ny /= nl; nz /= nl;
      let diff = nx * L[0] + ny * L[1] + nz * L[2]; if (diff < 0) diff = 0;
      if (shadows) {
        // world position of the pixel: corner 0 + w1 * (c1 - c0) + w2 * (c2 - c0); edges ea = R[:, a], eb = R[:, b]
        const ax = TA[A][0], bx = TA[A][1], o = p.origin, X = o[0] + p.ix[i], Y = o[1] + p.iy[i], Z = o[2] + p.iz[i];
        const ea0 = R[ax], ea1 = R[3 + ax], ea2 = R[6 + ax], eb0 = R[bx], eb1 = R[3 + bx], eb2 = R[6 + bx];
        // tri 0: c1 = +ea, c2 = +ea+eb;  tri 1: c1 = +ea+eb, c2 = +eb
        const ca = tri[k] ? w1 : w1 + w2, cb = tri[k] ? w1 + w2 : w2;     // weights along ea and eb
        const b0x = R[0] * X + R[1] * Y + R[2] * Z + t[0], b0y = R[3] * X + R[4] * Y + R[5] * Z + t[1], b0z = R[6] * X + R[7] * Y + R[8] * Z + t[2];
        let wx = b0x + ca * ea0 + cb * eb0, wy = b0y + ca * ea1 + cb * eb1, wz = b0z + ca * ea2 + cb * eb2;
        if (TUNE.k > 0) {          // Cycles moves the shadow ray origin onto the smooth ('phantom') surface of the vertex normals: P' = P - sum w_j ((P - V_j) . N_j) N_j
          let ox = 0, oy = 0, oz = 0;
          for (let q = 0; q < 3; q++) { const cj = q === 0 ? 0 : q === 1 ? c1 : c2, wj = q === 0 ? w0 : q === 1 ? w1 : w2, ia = (cj === 1 || cj === 2) ? 1 : 0, ib = (cj === 2 || cj === 3) ? 1 : 0;
            const vx = b0x + ia * ea0 + ib * eb0, vy = b0y + ia * ea1 + ib * eb1, vz = b0z + ia * ea2 + ib * eb2, mx = nr[b + cj * 3], my = nr[b + cj * 3 + 1], mz = nr[b + cj * 3 + 2];
            let qx = R[0] * mx + R[1] * my + R[2] * mz, qy = R[3] * mx + R[4] * my + R[5] * mz, qz = R[6] * mx + R[7] * my + R[8] * mz; const ql = Math.hypot(qx, qy, qz) || 1; qx /= ql; qy /= ql; qz /= ql;
            const d = (wx - vx) * qx + (wy - vy) * qy + (wz - vz) * qz; ox -= wj * d * qx; oy -= wj * d * qy; oz -= wj * d * qz; }
          wx += TUNE.k * ox; wy += TUNE.k * oy; wz += TUNE.k * oz; }
        let vis = 0;
        const cg = (R[A] * L[0] + R[3 + A] * L[1] + R[6 + A] * L[2]) * sgn; if (R_DEBUG.on) (R_DEBUG.cg ??= new Float32Array(N))[k] = cg;
        if (cg > 1e-9) {          // the face looks at the sun
          const su = (U[0] * wx + U[1] * wy + U[2] * wz + OU) * SM, sv = (V[0] * wx + V[1] * wy + V[2] * wz + OV) * SM, sd = L[0] * wx + L[1] * wy + L[2] * wz;
          const tx = Math.floor(su), ty = Math.floor(sv); vis = 1; if (tx >= 0 && ty >= 0 && tx < SMW && ty < SMW) { const m = ty * SMW + tx; const gp = sid[m] === f ? 0 : smap[m] - sd; vis = gp <= TUNE.bias ? 1 : gp >= TUNE.bias1 ? 0 : (TUNE.bias1 - gp) / (TUNE.bias1 - TUNE.bias); if (R_DEBUG.on) (R_DEBUG.gap ??= new Float32Array(N))[k] = sid[m] === f ? 0 : smap[m] - sd; }       // the face itself never shadows itself (no acne); other faces by depth
        }
        diff *= vis;
      }
      const cph = nx * R[A] * sgn + ny * R[3 + A] * sgn + nz * R[6 + A] * sgn, ai = Math.round((cph < -1 ? -1 : cph > 1 ? 1 : cph) * 128 + 128); const am = TUNE.amb * (TUNE.aof ? AMBF[ai] : 1); lig[k] = am + TUNE.sun * diff; if (R_DEBUG.on) { (R_DEBUG.dif ??= new Float32Array(N))[k] = diff; (R_DEBUG.amb ??= new Float32Array(N))[k] = am; (R_DEBUG.cph ??= new Float32Array(N))[k] = cph; (R_DEBUG.ax ??= new Int8Array(N))[k] = A * 2 + (sgn < 0 ? 1 : 0); } up[k] = nz < 0 ? 0 : nz > 1 ? 1 : nz; const c = p.col[i]; ci[k] = c; ri[k] = palRi[c]; dk[k] = (palRi[c] >= 0 && palK[c] !== midK[palRi[c]]) ? palK[c] : -1;
    }
    if (R_DEBUG.inject) { lig.set(R_DEBUG.inject.lig); up.set(R_DEBUG.inject.up); }      // test hook: feed Blender's own light / up passes
    if (R_DEBUG.on) { R_DEBUG.lig = lig.slice(); R_DEBUG.up = up.slice(); R_DEBUG.fid = fid.slice(); R_DEBUG.ri = ri.slice(); }
    // --- smooth the light over the same material, 2 passes of a 3 x 3 mean (light_render._smooth)
    for (let pass = 0; pass < 2; pass++) {
      for (const [a, b] of [[lig, lig2], [up, up2]]) {
        for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) { const k = y * W + x, r = ri[k]; if (r < 0) { b[k] = 0; continue; }
          let s = 0, c = 0; for (let dy = -1; dy <= 1; dy++) { const yy = y + dy; if (yy < 0 || yy >= H) continue; for (let dx = -1; dx <= 1; dx++) { const xx = x + dx; if (xx < 0 || xx >= W) continue; const kk = yy * W + xx; if (ri[kk] === r) { s += a[kk]; c++; } } }
          b[k] = s / c; }
        a.set(b);
      }
    }
    // --- 3 tones + highlight, then the cleanup (a pixel whose 4 neighbours of one material share one other tone takes it)
    for (let k = 0; k < N; k++) { if (ri[k] < 0) continue; const v = lig[k]; let t = (v >= TH[0] ? 1 : 0) + (v >= TH[1] ? 1 : 0); if (v >= TH[2] && up[k] >= UPMIN) t = 3; T[k] = t; }
    for (let pass = 0; pass < 2; pass++) {
      T0.set(T);
      for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) { const k = y * W + x; if (T0[k] < 0) continue; let n = 0, first = -1, same = true;
        for (let q = 0; q < 4; q++) { const yy = y + (q === 0 ? 1 : q === 1 ? -1 : 0), xx = x + (q === 2 ? 1 : q === 3 ? -1 : 0); if (yy < 0 || yy >= H || xx < 0 || xx >= W) continue; const kk = yy * W + xx;
          if (ri[kk] === ri[k] && T0[kk] >= 0) { if (n === 0) first = T0[kk]; else if (T0[kk] !== first) same = false; n++; } }
        if (n >= 3 && same && first !== T0[k]) T[k] = first; }
    }
    // --- colours: ramp tone, or the DETAIL mark one step off its drawn tone; every other colour (ink, eyes, strap ...) kept
    out.fill(0);
    for (let k = 0; k < N; k++) {
      if (fid[k] < 0) continue; const r = ri[k]; let c;
      if (r < 0) c = palette[ci[k]];
      else { const t = T[k], ld = lad[r]; if (dk[k] < 0) c = ld[toneIdx[r][t]]; else { let k2 = t === 0 ? dk[k] - 1 : t === 3 ? dk[k] + 1 : dk[k]; if (t === 0) k2 = Math.min(k2, toneIdx[r][0]); c = ld[Math.max(0, Math.min(ld.length - 1, k2))]; } }
      out[k * 4] = c[0]; out[k * 4 + 1] = c[1]; out[k * 4 + 2] = c[2]; out[k * 4 + 3] = 255;
    }
    for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {                                    // 1 px outline: transparent pixels touching a body pixel (4 neighbours)
      const k = y * W + x; if (fid[k] >= 0) continue;
      if ((y > 0 && fid[k - W] >= 0) || (y < H - 1 && fid[k + W] >= 0) || (x > 0 && fid[k - 1] >= 0) || (x < W - 1 && fid[k + 1] >= 0)) { out[k * 4] = ink[0]; out[k * 4 + 1] = ink[1]; out[k * 4 + 2] = ink[2]; out[k * 4 + 3] = 255; }
    }
    return out;
  }
  return { render, stats, W, H };
}
// ambient seen through the geometric plane: Cycles' world light is blocked by the face's own body, so a cosine lobe about the SMOOTH normal is clipped by the plane of the FACE.
// AMBF[(cos phi) * 128 + 128] = share of that lobe left, phi = angle between smooth and face normal (numeric integral, built once)
export const AMBF = (() => { const t = new Float32Array(257), N = 90; for (let i = 0; i <= 256; i++) { const c = (i - 128) / 128, sp = Math.sqrt(Math.max(0, 1 - c * c)); let a = 0, tot = 0;
  for (let u = 0; u < N; u++) { const th = (u + 0.5) / N * Math.PI / 2, ct = Math.cos(th), w = ct * Math.sin(th); for (let v = 0; v < 2 * N; v++) { const ps = (v + 0.5) / N * Math.PI; tot += w; if (Math.sin(th) * Math.cos(ps) * sp + ct * c > 0) a += w; } } t[i] = a / tot; } return t; })();
export const R_DEBUG = { on: false };
export const TUNE = { amb: 0.2, sun: 0.78, bias: 0.8, bias1: 0.8, k: 0, tie: 1, slope: 0, aof: 1, sm: 2 };     // light strengths; the look file says 0.2 / 0.8; 0.78 fitted, see PROGRESS.md
export function setBias(b) { TUNE.bias = b; }

