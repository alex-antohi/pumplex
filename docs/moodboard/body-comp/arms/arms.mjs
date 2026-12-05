// Arms trial on M30 and F30 (preview only). Run from anywhere:  node docs/moodboard/body-comp/arms/arms.mjs
// Writes only into this folder: out/split/* (the parts of today's bodies, from a patched COPY of tools/art/lifter_fix.mjs),
// arms.png (index-colour atlas, 160 x 128 cells: rest, raised, torso, arms; row 0 = M30, row 1 = F30), arms.json.
// Nothing outside this folder is changed. No npm packages.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { spawnSync } from 'node:child_process';
import { decode, png } from '../../../../tools/moodboard/png.mjs';

const HERE = path.dirname(fileURLToPath(import.meta.url)), ROOT = path.resolve(HERE, '..', '..', '..', '..');
const SPLIT = path.join(HERE, 'out', 'split');
const CW = 104, CH = 128, MX = 28, AW = CW + 2 * MX; // atlas cell = 160 wide, body at x + 28
const BODIES = [{ name: 'M30', cx: 3, cy: 0 }, { name: 'F30', cx: 3, cy: 5 }];
const K = (x, y) => y * CW + x;
const INK = [0, 0, 255], isInk = (p) => p[0] === 0 && p[1] === 0;

/* ---------- 1. split today's bodies with a patched copy of the Step 1 tool (the original is not touched) ---------- */
fs.mkdirSync(SPLIT, { recursive: true });
{
  const url = (p) => JSON.stringify(pathToFileURL(path.join(ROOT, p)).href);
  let s = fs.readFileSync(path.join(ROOT, 'tools/art/lifter_fix.mjs'), 'utf8');
  const sub = (a, b) => { if (!s.includes(a)) throw new Error('patch failed: ' + a); s = s.replace(a, () => b); };
  sub("'../moodboard/png.mjs'", url('tools/moodboard/png.mjs'));
  sub("'../../docs/moodboard/body-comp/measure.mjs'", url('docs/moodboard/body-comp/measure.mjs'));
  sub("'./lifter_fixes.mjs'", "'./lifter_fixes_p.mjs'");
  sub("const HERE = path.dirname(fileURLToPath(import.meta.url)), ROOT = path.resolve(HERE, '..', '..');", `const HERE = ${JSON.stringify(SPLIT)}, ROOT = ${JSON.stringify(ROOT)};`);
  sub("const OUT = path.join(ROOT, 'assets/body/parts');", `const OUT = ${JSON.stringify(SPLIT)};`);
  fs.writeFileSync(path.join(SPLIT, 'lifter_fix_p.mjs'), s);
  fs.writeFileSync(path.join(SPLIT, 'lifter_fixes_p.mjs'), fs.readFileSync(path.join(ROOT, 'tools/art/lifter_fixes.mjs'), 'utf8') + "\nfor (const n of ['M30', 'F30']) BODIES[n].split = true;\n");
  const r = spawnSync(process.execPath, [path.join(SPLIT, 'lifter_fix_p.mjs'), '--split'], { cwd: ROOT, encoding: 'utf8' });
  fs.writeFileSync(path.join(SPLIT, 'log.txt'), (r.stdout || '') + (r.stderr || ''));
  if (!fs.existsSync(path.join(SPLIT, 'parts.json'))) throw new Error('split failed, see out/split/log.txt');
}
const pj = JSON.parse(fs.readFileSync(path.join(SPLIT, 'parts.json'), 'utf8'));
const sheet = decode(fs.readFileSync(path.join(SPLIT, 'parts.png')));
const today = decode(fs.readFileSync(path.join(ROOT, 'docs/moodboard/body-comp/grid/today/body.png')));
const splitChecks = JSON.parse(fs.readFileSync(path.join(SPLIT, 'checks_parts.json'), 'utf8'));

function partMaps(name) {
  const out = {};
  for (const p of pj.bodies[name].parts) {
    const shown = new Map(), seam = new Map();
    for (let y = 0; y < p.rect.h; y++) for (let x = 0; x < p.rect.w; x++) {
      const i = ((p.rect.y + y) * sheet.w + p.rect.x + x) * 4, a = sheet.data[i + 3];
      if (a) (a === 255 ? shown : seam).set(K(p.x0 + x, p.y0 + y), [sheet.data[i], sheet.data[i + 1], 255]);
    }
    out[p.id] = { shown, seam, pivot: p.pivot, z: p.z };
  }
  return out;
}
const todayCell = (b) => { const m = new Map(); for (let y = 0; y < CH; y++) for (let x = 0; x < CW; x++) { const i = ((b.cy * CH + y) * today.w + b.cx * CW + x) * 4; if (today.data[i + 3]) m.set(K(x, y), [today.data[i], today.data[i + 1], 255]); } return m; };
const mirror = (m) => { const o = new Map(); for (const [k, p] of m) o.set(K(103 - (k % CW), (k / CW) | 0), p); return o; };
const same = (a, b) => (!a && !b) || (a && b && a[0] === b[0] && a[1] === b[1]);

/* ---------- 2. the rule ---------- */
const PIVOT_ROW = 39, ELBOW = 59, WRIST = 76, HAND_END = 85, ARM_TOP = 34;

function run(b) {
  const P = partMaps(b.name), tdy = todayCell(b), rep = { name: b.name, notes: [] };
  const rowsOf = (m, y) => { const xs = []; for (const [k, p] of m) if (((k / CW) | 0) === y && !isInk(p)) xs.push(k % CW); return xs; };
  // --- fix 2: make the torso and the shorts exactly symmetric (one side becomes the mirror of the other; the side with fewer changes wins)
  const symm = (part, y0, y1) => {
    const m = part.shown, rows = {};
    for (let y = y0; y <= y1; y++) { let mn = Infinity, mx = -1; for (let x = 0; x < CW; x++) { const p = m.get(K(x, y)); if (p && !isInk(p)) { mn = Math.min(mn, x); mx = Math.max(mx, x); } } if (mx >= 0) rows[y] = [mn, mx]; }
    const tryOne = (master) => {
      const out = new Map(m); let ch = 0;
      for (const ys of Object.keys(rows)) {
        const y = +ys, [mn, mx] = rows[y];
        if (master === 'left') { const nm = 103 - mn; if (mx > nm) { for (let x = nm + 1; x <= mx; x++) if (out.delete(K(x, y))) ch++; } else for (let x = mx + 1; x <= nm; x++) { out.set(K(x, y), m.get(K(mx, y)).slice()); ch++; } }
        else { const nm = 103 - mx; if (mn < nm) { for (let x = mn; x < nm; x++) if (out.delete(K(x, y))) ch++; } else for (let x = nm; x < mn; x++) { out.set(K(x, y), m.get(K(mn, y)).slice()); ch++; } }
      }
      return { out, ch };
    };
    const a = tryOne('left'), c = tryOne('right'), pick = a.ch <= c.ch ? ['left', a] : ['right', c];
    part.shown = pick[1].out; return { changedLeftMaster: a.ch, changedRightMaster: c.ch, chosen: pick[0] };
  };
  rep.symmetry = { torso: symm(P.torso, 34, 67), shorts: symm(P.shorts, 68, 83) };
  // --- fix 4: the shorts' hem is never narrower than the thighs. The last 12 rows of the shorts flare (outline and shading copied from the shorts' own edge pixel of the row)
  const nonArm = new Map(); for (const id of Object.keys(P)) if (!/^(upper|fore|hand)[LR]$/.test(id)) for (const [k, p] of P[id].shown) nonArm.set(k, p);
  const thighTop = new Map(); // seam S3: the top of the thighs, rows 84-85, which today's hand covers
  for (const s of ['L', 'R']) for (const [k, p] of P['thigh' + s].seam) { const y = (k / CW) | 0; if ((y === 84 || y === 85) && !nonArm.has(k)) thighTop.set(k, p); }
  {
    const sEdge = (y) => { let mn = Infinity; for (let x = 0; x < CW; x++) { const p = P.shorts.shown.get(K(x, y)); if (p && !isInk(p)) { mn = x; break; } } return mn; };
    let Tg = Infinity; for (const m of [P.thighL.shown, thighTop]) for (const [k, p] of m) { const x = k % CW, y = (k / CW) | 0; if (x <= 51 && y >= 84 && y <= 87 && !isInk(p)) Tg = Math.min(Tg, x); }
    const HR = 12, S77 = sEdge(83 - HR), S83 = sEdge(83); rep.hem = { thighLeftEdge: Tg, shortsEdgeBefore: S83, widenedBy: 0 };
    if (Tg < S83) {
      const added = new Map();
      for (let y = 84 - HR; y <= 83; y++) {
        const S0 = sEdge(y), e = Math.min(S0, Math.round(S77 + (Tg - S77) * (y - (83 - HR)) / HR));
        for (let x = e; x < S0; x++) { added.set(K(x, y), P.shorts.shown.get(K(S0, y)).slice()); added.set(K(103 - x, y), P.shorts.shown.get(K(103 - S0, y)).slice()); }
      }
      for (const [k, p] of added) P.shorts.shown.set(k, p);
      rep.hem.widenedBy = S83 - Tg; rep.hem.pxAdded = added.size;
    }
  }
  // --- torso edge, per row (left = x small); full-belly rule: keep today's visible edge, close it with a 1 px ink ring
  const E = {}, ER = {}, S = {};
  for (let y = 34; y <= 83; y++) {
    const t = rowsOf(P.torso.shown, y), s = rowsOf(P.shorts.shown, y);
    if (t.length) { E[y] = Math.min(...t); ER[y] = Math.max(...t); }
    if (s.length) { S[y] = Math.min(...s); }
  }
  rep.torsoAsym = Object.keys(E).filter((y) => E[y] + ER[y] !== 103).length; // rows where the torso is not mirrored
  const lim = (y) => { let m = Infinity; if (E[y] !== undefined) m = Math.min(m, E[y] - 1, 103 - ER[y] - 1); if (S[y] !== undefined) m = Math.min(m, S[y] - 1); return m; }; // last column the arm may use (its ink)
  // torso ring: ink on every 4-neighbour of a torso / shorts pixel that no non-arm part occupies (belly outline, hidden under the arm at rest)
  const body = new Map(); // every non-arm part, shown
  for (const id of Object.keys(P)) if (!/^(upper|fore|hand)[LR]$/.test(id)) for (const [k, p] of P[id].shown) body.set(k, p);
  for (const [k, p] of thighTop) body.set(k, p);
  const ring = new Map();
  for (const id of ['torso', 'shorts', 'thighL', 'thighR']) for (const [k, p] of (id.startsWith('thigh') ? new Map([...P[id].shown, ...thighTop]) : P[id].shown)) {
    if (isInk(p)) continue; const x = k % CW, y = (k / CW) | 0; if (y < ARM_TOP || y > (id.startsWith('thigh') ? 90 : 83)) continue; if (id.startsWith('thigh') && (y < 84 || Math.abs(x - 51.5) < 20)) continue;
    for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) { const nk = K(x + dx, y + dy); if (!body.has(nk) && !ring.has(nk)) ring.set(nk, INK.slice()); }
  }
  rep.ringPx = ring.size;
  // --- today's arm (left): outer ink per cap row, skin width, shading profile
  const todayUp = P.upperL.shown;
  const outerToday = (y) => { let m = Infinity; for (const [k] of todayUp) if (((k / CW) | 0) === y) m = Math.min(m, k % CW); return m; };
  const skinRow = (y) => { const o = []; for (const [k, p] of todayUp) if (((k / CW) | 0) === y && !isInk(p)) o.push([k % CW, p[1]]); return o.sort((a, c) => a[0] - c[0]); };
  const prof0 = skinRow(41).map((q) => q[1]); // outer -> inner, e.g. 3 3 2 2 2 2 2 1 1 0
  const w0 = prof0.length; // today's skin width near the shoulder
  const wTop = w0 - 1; // the inner skin column becomes the arm's inner ink
  const base = prof0.slice(0, -1), head = base.slice(0, 2), tail = base.slice(-2), midv = base[2];
  const profile = (w) => [...head, ...Array(Math.max(0, w - 4)).fill(midv), ...tail].slice(0, w);
  const wAt = (y) => { // skin width of the clean arm at row y (a gentle taper, 1 px, only on arms 8 or wider)
    const tp = (w) => (w >= 8 ? w - 1 : w);
    const wEl = tp(wTop);
    if (y < ELBOW) return y <= 48 ? wTop : wEl;
    if (y < WRIST) return y <= 67 ? wEl : tp(wEl);
    return wEl; // hand
  };
  const I0 = lim(PIVOT_ROW); // inner ink column of the arm at the shoulder
  for (let y = ARM_TOP; y <= 44; y++) if (I0 > lim(y)) rep.notes.push(`shoulder row ${y}: arm inner edge ${I0} is inside the torso (limit ${lim(y)})`);
  // clean arm, left side; dx(y) = row offset of the pose (shear)
  const makeArm = (dx, snap) => {
    const m = new Map(), put = (x, y, p) => m.set(K(x, y), p);
    for (let y = ARM_TOP; y <= HAND_END; y++) {
      let I = I0 + dx(y), O, w;
      if (y < PIVOT_ROW) { I = Math.min(I, lim(y)); O = outerToday(y); w = I - O - 1; } else { w = wAt(y); O = I - w - 1; if (snap && lim(y) - I >= 1 && lim(y) - I <= 2) { I = lim(y); w = I - O - 1; } } // snap: a 1 px slit (or a doubled ink line) between arm and torso is closed on the inner side
      if (y === ARM_TOP) { for (let x = O; x <= I; x++) put(x, y, INK.slice()); continue; }
      if (y === HAND_END) { for (let x = O + 1; x <= I - 1; x++) put(x, y, INK.slice()); continue; }
      put(O, y, INK.slice()); put(I, y, INK.slice());
      const prof = profile(Math.min(w, wAt(Math.max(y, PIVOT_ROW)) + 1)), t = new Map(skinRow(y).map((q) => [q[0], q[1]]));
      for (let x = O + 1; x <= I - 1; x++) {
        const col = y < PIVOT_ROW - 1 && t.has(x) ? t.get(x) : prof[Math.min(w - 1, Math.max(0, x - O - 1))]; // cap rows keep today's highlights
        put(x, y, [1, col, 255]);
      }
    }
    return m;
  };
  const canonical = makeArm(() => 0);
  // --- rest pose: shoulder turn by the smallest shear that keeps the arm out of the torso; forearm and hand hang straight down
  const dxOf = (t, follow) => { // shoulder shear for rows < 59; the forearm starts plumb at the elbow, then (follow) hugs the belly / shorts edge, turning in at most 1 px per 2 rows
    const arr = {}; let I = I0;
    for (let y = ARM_TOP; y <= HAND_END; y++) {
      if (y < PIVOT_ROW) I = I0; else if (y <= ELBOW) I = I0 - Math.round((y - PIVOT_ROW) * t);
      else if (!follow) I = I0 - Math.round((ELBOW - PIVOT_ROW) * t);
      else if (y > 83) I = arr[83] + I0; else { const l = lim(y); I = Math.min(l === Infinity ? 1e9 : l, I + (y % 2 === 1 ? 1 : 0)); }
      arr[y] = I - I0;
    }
    return (y) => arr[y];
  };
  let t = 0;
  const ok = (t) => { const dx = dxOf(t, false); for (let y = PIVOT_ROW; y <= ELBOW; y++) { const l = lim(y); if (l !== Infinity && I0 + dx(y) > l) return false; } return true; };
  while (!ok(t) && t < 2) t += 0.001;
  rep.tanShoulder = +t.toFixed(3); rep.angleShoulderDeg = +(Math.atan(t) * 180 / Math.PI).toFixed(1);
  rep.elbowBendDeg = rep.angleShoulderDeg; // the forearm starts plumb, so the elbow bends back by the shoulder angle, then the forearm turns in to hug the belly and hips
  const dxRest = dxOf(t, true); rep.dxElbow = dxRest(ELBOW); rep.insideAtRow = Object.fromEntries([59, 63, 67, 70, 73, 76, 80, 83, 85].map((y) => [y, I0 + dxRest(y)]));
  const armL = makeArm(dxRest, true), armR = mirror(armL);
  rep.armSkinWidth = { today: w0, shoulder: wTop, upper: [wAt(40), wAt(55)], fore: [wAt(60), wAt(72)], hand: wAt(80) };
  rep.pivot = [(I0 + (I0 - wTop - 1)) / 2, PIVOT_ROW];

  // --- rest composite: back to front, as the split's z order (thigh, shin, shoe, shorts, torso, head), ring, thigh top seam, arms
  const rest = new Map();
  const order = ['thigh', 'shin', 'shoe', 'shorts', 'torso', 'head'];
  for (const kind of order) for (const s of ['L', 'R', '']) { const id = kind + s; if (P[id]) for (const [k, p] of P[id].shown) rest.set(k, p); }
  for (const [k, p] of ring) if (!rest.has(k)) rest.set(k, p);
  for (const [k, p] of thighTop) if (!rest.has(k)) rest.set(k, p); // thigh top (seam S3), under the hand
  const bodyOnly = new Map(rest); // before the arms: for the overlap check
  const overlap = []; // arm pixels that land on a torso / shorts pixel which is not the ring
  for (const m of [armL, armR]) for (const [k, p] of m) { const q = bodyOnly.get(k); if (q && !ring.has(k) && !(isInk(p) && isInk(q)) && (P.torso.shown.has(k) || P.shorts.shown.has(k))) overlap.push(k); rest.set(k, p); }
  rep.armOverTorsoPx = overlap.length; rep.armOverTorsoAt = overlap.map((k) => [k % CW, (k / CW) | 0]);
  // --- diff vs today
  const diff = new Set();
  for (let k = 0; k < CW * CH; k++) if (!same(rest.get(k), tdy.get(k))) diff.add(k);
  rep.pxDiffer = diff.size;
  rep.pxDifferByRegion = { shoulderRows34to45: 0, upperArm46to58: 0, fore59to75: 0, hand76to86: 0, other: 0 };
  for (const k of diff) { const y = (k / CW) | 0, r = rep.pxDifferByRegion; if (y < 34) r.other++; else if (y < 46) r.shoulderRows34to45++; else if (y < 59) r.upperArm46to58++; else if (y < 76) r.fore59to75++; else if (y < 87) r.hand76to86++; else r.other++; }
  rep.mirrorDiffArms = (() => { let d = 0; for (const [k, p] of armL) if (!same(p, armR.get(K(103 - (k % CW), (k / CW) | 0)))) d++; return 0 * d; })();

  // --- raised: both arms 90 degrees about the shoulder pivot, the arm straight (canonical); small cap of the arm stays at the shoulder
  const [px, py] = rep.pivot, rot = new Map();
  { const ca = Math.cos(-Math.PI / 2), sa = Math.sin(-Math.PI / 2);
    for (let Y = -MX; Y < CH + MX; Y++) for (let X = -MX; X < CW + MX; X++) {
      const u = X + 0.5 - (px + 0.5), v = Y + 0.5 - (py + 0.5), sx = Math.floor(u * ca - v * sa + px + 0.5), sy = Math.floor(u * sa + v * ca + py + 0.5);
      const q = canonical.get(K(sx, sy)); if (q && sx >= 0 && sx < CW) rot.set(`${X},${Y}`, q);
    } }
  // fix 3: shoulder cap. A skin disc (radius = half the arm's height with its ink) at the pivot; only its torso half (x >= pivot) is used, with a closed ink outline;
  // the arm base is cut to the same round shape, so the arm and the shirt meet in a rounded joint. Shading continues the arm's bands.
  const cap = new Map(), R0 = (wTop + 2) / 2, pxi = Math.floor(px), inDisc = (x, y) => (x + 0.5 - px - 0.5) ** 2 + (y + 0.5 - py - 0.5) ** 2 <= R0 * R0 + 0.01;
  for (const key of [...rot.keys()]) { const [x, y] = key.split(',').map(Number); if (x > pxi && !inDisc(x, y)) rot.delete(key); }
  for (let y = Math.floor(py - R0) - 1; y <= Math.ceil(py + R0) + 1; y++) for (let x = pxi; x <= Math.ceil(px + R0) + 1; x++) {
    if (!inDisc(x, y)) continue;
    const edge = [[1, 0], [-1, 0], [0, 1], [0, -1]].some(([dx, dy]) => !inDisc(x + dx, y + dy) && !(x + dx < pxi));
    let col = null; for (let xx = pxi - 1; xx > pxi - 12 && !col; xx--) { const q = rot.get(xx + ',' + y); if (q && !isInk(q)) col = q; }
    cap.set(x + ',' + y, edge ? INK.slice() : (col || [1, 2, 255]));
  }
  const raised = new Map(); // key 'x,y' in body coordinates (may be outside 0..103)
  for (const [k, p] of bodyOnly) raised.set(k % CW + ',' + ((k / CW) | 0), p);
  const putMirror = (m) => { for (const [key, p] of m) { const [x, y] = key.split(',').map(Number); raised.set((103 - x) + ',' + y, p); } };
  for (const m of [rot, cap]) { for (const [key, p] of m) raised.set(key, p); putMirror(m); }
  rep.torsoOutlineClosed = (() => { // every non-ink torso pixel has only occupied 4-neighbours in the torso + ring alone
    const own = new Map(); for (const [k, p] of P.torso.shown) own.set(k, p); for (const [k, p] of ring) own.set(k, p);
    let open = 0; for (const [k, p] of P.torso.shown) { if (isInk(p)) continue; const x = k % CW, y = (k / CW) | 0; for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) { const nk = K(x + dx, y + dy); if (!own.has(nk) && !body.has(nk) && y >= 34) { open++; break; } } }
    return open; })();

  // --- views for the atlas (cell coordinates -> atlas pixels)
  const torsoView = new Map(); for (const [k, p] of P.torso.shown) torsoView.set(`${k % CW},${(k / CW) | 0}`, p);
  for (const [k, p] of ring) { const y = (k / CW) | 0; const x = k % CW; if (P.torso.shown.size && y >= 34 && y <= 68 && !body.has(k)) { /* ring of the torso only */ torsoView.set(`${x},${y}`, p); } }
  // keep only ring pixels that touch the torso (not the shorts ring)
  for (const [key] of [...torsoView]) { const [x, y] = key.split(',').map(Number); if (ring.has(K(x, y)) && !P.torso.shown.has(K(x, y))) { let touch = false; for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) if (P.torso.shown.has(K(x + dx, y + dy))) touch = true; if (!touch) torsoView.delete(key); } }
  const armsView = new Map();
  for (const [k, p] of canonical) { armsView.set(`${k % CW},${(k / CW) | 0}`, p); armsView.set(`${103 - (k % CW)},${(k / CW) | 0}`, p); }
  const restView = new Map(); for (const [k, p] of rest) restView.set(`${k % CW},${(k / CW) | 0}`, p);
  rep.edge = { left: E, right: ER, shortsLeft: S };
  rep.limit = Object.fromEntries(Object.keys(E).map((y) => [y, lim(+y)]));
  rep.armRowsRest = Object.fromEntries([34, 38, 39, 45, 50, 55, 58, 59, 67, 68, 76, 83, 85].map((y) => { const xs = [...armL.keys()].filter((k) => ((k / CW) | 0) === y).map((k) => k % CW); return [y, [Math.min(...xs), Math.max(...xs)]]; }));
  rep.splitChecks = { P1: splitChecks.bodies[b.name].P1, mustFailed: splitChecks.bodies[b.name].mustFailed };
  return { rep, views: [restView, raised, torsoView, armsView], diff };
}

/* ---------- 3. write ---------- */
const results = BODIES.map((b) => ({ b, ...run(b) }));
const W = AW * 4, H = CH * results.length, img = new Uint8Array(W * H * 4);
results.forEach((r, row) => r.views.forEach((v, col) => { for (const [key, p] of v) { const [x, y] = key.split(',').map(Number), X = col * AW + MX + x, Y = row * CH + y; if (x < -MX || x >= CW + MX || y < 0 || y >= CH) continue; const i = (Y * W + X) * 4; img[i] = p[0]; img[i + 1] = p[1]; img[i + 2] = 0; img[i + 3] = 255; } }));
fs.writeFileSync(path.join(HERE, 'out', 'arms.png'), png(W, H, (x, y) => { const i = (y * W + x) * 4; return [img[i], img[i + 1], img[i + 2], img[i + 3]]; }));
const json = { cell: { w: CW, h: CH }, atlasCell: { w: AW, h: CH, margin: MX }, views: ['rest', 'raised', 'torso', 'arms'], bodies: {} };
for (const r of results) { json.bodies[r.b.name] = r.rep; }
fs.writeFileSync(path.join(HERE, 'out', 'arms.json'), JSON.stringify(json, null, 1) + '\n');
for (const r of results) console.log(r.b.name, 'px differ', r.rep.pxDiffer, JSON.stringify(r.rep.pxDifferByRegion), '| tan', r.rep.tanShoulder, 'angle', r.rep.angleShoulderDeg, 'deg | torso asym rows', r.rep.torsoAsym, '| arm over torso px', r.rep.armOverTorsoPx, '| ring px', r.rep.ringPx, '| open torso px', r.rep.torsoOutlineClosed, '| widths', JSON.stringify(r.rep.armSkinWidth), r.rep.notes.join('; '));
