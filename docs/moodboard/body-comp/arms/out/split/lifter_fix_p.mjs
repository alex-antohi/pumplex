// Splits today's 50 bald bodies into 19 parts each, with pivots and hidden seam pixels, and checks that the parts
// put together at rest give back today's picture pixel for pixel. Plan: docs/moodboard/body-comp/FIX-PLAN.md, Step 1.
//   node tools/art/lifter_fix.mjs --split
// Reads  docs/moodboard/body-comp/grid/today/body.png (today's bald bodies = assets/body/index/ through lifter_looks_draw.mjs)
// Writes assets/body/parts/parts.png, parts.json, checks_parts.json (only bodies with split: true in lifter_fixes.mjs).
// Exit code 1 when a MUST check fails. No npm packages.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { decode, png } from "file:///C:/Users/Anca/source/repos/pumplex/.claude/worktrees/agent-aba9a25e1d68018a5/tools/moodboard/png.mjs";
import { cellClasses, EMPTY, INK, SKIN, SHIRT, SHORTS, SHOE } from "file:///C:/Users/Anca/source/repos/pumplex/.claude/worktrees/agent-aba9a25e1d68018a5/docs/moodboard/body-comp/measure.mjs";
import { CUT, PIVOT_ROWS, PIVOT_FIXED, PARENT, Z_ORDER, INK_ORDER, BODIES } from './lifter_fixes_p.mjs';

const HERE = "C:\\Users\\Anca\\source\\repos\\pumplex\\.claude\\worktrees\\agent-aba9a25e1d68018a5\\docs\\moodboard\\body-comp\\arms\\out\\split", ROOT = "C:\\Users\\Anca\\source\\repos\\pumplex\\.claude\\worktrees\\agent-aba9a25e1d68018a5";
const SRC = path.join(ROOT, 'docs/moodboard/body-comp/grid/today/body.png');
const OUT = "C:\\Users\\Anca\\source\\repos\\pumplex\\.claude\\worktrees\\agent-aba9a25e1d68018a5\\docs\\moodboard\\body-comp\\arms\\out\\split";
const CW = 104, CH = 128, MID = 51; // left = x <= 51
const KINDS = ['upper', 'fore', 'hand', 'thigh', 'shin', 'shoe'];
const partId = (kind, side) => (KINDS.includes(kind) ? kind + side : kind);
const PART_IDS = ['head', 'torso', 'shorts', ...KINDS.flatMap((k) => [k + 'L', k + 'R'])]; // 19, stable order
const kindOf = (id) => id.replace(/[LR]$/, '') === id ? id : id.slice(0, -1);
const sideOf = (id) => (KINDS.includes(kindOf(id)) ? id.slice(-1) : '');
const INK_RGBA = [0, 0, 0, 255];

const im = decode(fs.readFileSync(SRC));
const bodyList = [];
for (const sex of ['M', 'F']) for (let mus = 0; mus < 5; mus++) for (let fat = 0; fat < 5; fat++) bodyList.push({ name: `${sex}${fat}${mus}`, sex, fat, muscle: mus, cx: fat, cy: sex === 'M' ? mus : 5 + mus });
bodyList.sort((a, b) => (a.sex === b.sex ? a.fat - b.fat || a.muscle - b.muscle : a.sex < b.sex ? 1 : -1)); // F first? keep M first:
bodyList.sort((a, b) => (a.sex === b.sex ? 0 : a.sex === 'M' ? -1 : 1) || a.fat - b.fat || a.muscle - b.muscle);

/* ---------- labelling ---------- */
function label(b) {
  const cls = cellClasses(im.data, im.w, b.cx, b.cy);
  const lab = new Array(CW * CH).fill(null);
  const px = (k) => { const x = k % CW, y = (k / CW) | 0, i = ((b.cy * CH + y) * im.w + b.cx * CW + x) * 4; return [im.data[i], im.data[i + 1], im.data[i + 2], im.data[i + 3]]; };
  const at = (x, y) => (x < 0 || y < 0 || x >= CW || y >= CH ? EMPTY : cls[y * CW + x]);
  const armKind = (y) => (y <= CUT.elbow - 1 ? 'upper' : y < CUT.wrist ? 'fore' : 'hand');
  let firstShorts = CH; for (let k = 0; k < CW * CH; k++) if (cls[k] === SHORTS) { firstShorts = (k / CW) | 0; break; }
  const handInner = { L: -1, R: CW }; // inner x of the hand at row 83
  const info = { sideBy: 0 };
  // rows 0-31 head; the rest by colour
  for (let y = 0; y < CH; y++) {
    let cmin = CW, cmax = -1; for (let x = 0; x < CW; x++) { const c = at(x, y); if (c === SHIRT || c === SHORTS) { cmin = Math.min(cmin, x); cmax = Math.max(cmax, x); } }
    for (let x = 0; x < CW; x++) {
      const k = y * CW + x, c = cls[k]; if (c === EMPTY) continue;
      if (y <= 31) { lab[k] = 'head'; continue; }
      if (c === INK) continue;
      if (c === SKIN) {
        if (y <= 33) lab[k] = 'head';
        else if (y <= 83 && cmax >= 0 && (x < cmin || x > cmax)) lab[k] = partId(armKind(y), x < cmin ? 'L' : 'R');
        else if (y <= 83) lab[k] = y < firstShorts ? 'torso' : 'shorts'; // skin inside the cloth span
        else { /* rows 84+ in the second pass */ }
      } else if (c === SHIRT) lab[k] = 'torso';
      else if (c === SHORTS) lab[k] = 'shorts';
      else if (c === SHOE) lab[k] = partId('shoe', x <= MID ? 'L' : 'R');
    }
  }
  for (let x = 0; x < CW; x++) { const l = lab[83 * CW + x]; if (l === 'handL') handInner.L = Math.max(handInner.L, x); if (l === 'handR') handInner.R = Math.min(handInner.R, x); }
  for (let y = 84; y < CH; y++) for (let x = 0; x < CW; x++) {
    const k = y * CW + x; if (cls[k] !== SKIN || lab[k]) continue;
    const side = x <= MID ? 'L' : 'R';
    if (y <= 85 && ((side === 'L' && x <= handInner.L) || (side === 'R' && x >= handInner.R))) lab[k] = 'hand' + side;
    else lab[k] = partId(y <= CUT.knee - 1 ? 'thigh' : 'shin', side);
  }
  // relabel boxes (before ink, so ink follows them)
  for (const [x0, y0, x1, y1, part] of BODIES[b.name].relabel) for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) { const k = y * CW + x; if (cls[k] !== EMPTY && cls[k] !== INK) lab[k] = part; }
  // ink: takes the part of a non-ink neighbour (front first), else of labelled ink (repeat)
  const N4 = [[1, 0], [-1, 0], [0, 1], [0, -1]];
  const pick = (cands, x) => {
    let best = null, bi = 99;
    for (const p of cands) { const i = INK_ORDER.indexOf(kindOf(p)); if (i < bi) { bi = i; best = [p]; } else if (i === bi && !best.includes(p)) best.push(p); }
    if (best.length > 1) { const s = x <= MID ? 'L' : 'R'; const m = best.find((p) => sideOf(p) === s); return m || best[0]; }
    return best[0];
  };
  let todo = []; for (let k = 0; k < CW * CH; k++) if (cls[k] === INK && !lab[k]) todo.push(k);
  for (let pass = 0; todo.length; pass++) {
    const next = [], put = [];
    for (const k of todo) {
      const x = k % CW, y = (k / CW) | 0, cands = [];
      for (const [dx, dy] of N4) { const nx = x + dx, ny = y + dy; if (nx < 0 || ny < 0 || nx >= CW || ny >= CH) continue; const nk = ny * CW + nx; if (lab[nk] && (pass === 0 ? cls[nk] !== INK : true)) cands.push(lab[nk]); }
      if (cands.length) put.push([k, pick(cands, x)]); else next.push(k);
    }
    if (!put.length) break; // unreachable ink: stays unlabelled, P2 reports it
    for (const [k, p] of put) lab[k] = p;
    todo = next;
    if (pass === 0) { // first pass uses only non-ink neighbours; ink that had none goes on in the next pass
      // (ink with non-ink neighbours is now labelled; the rest follows from labelled ink)
    }
  }
  return { cls, lab, px, info };
}

/* ---------- parts, seams ---------- */
function build(b, L) {
  const { cls, lab, px } = L, parts = {};
  for (const id of PART_IDS) parts[id] = { id, shown: new Map(), seam: new Map() };
  for (let k = 0; k < CW * CH; k++) if (lab[k]) parts[lab[k]].shown.set(k, px(k));
  const labAt = (x, y) => (x < 0 || y < 0 || x >= CW || y >= CH ? null : lab[y * CW + x]);
  // S1
  for (const A of PART_IDS) for (const [k] of parts[A].shown) {
    if (cls[k] === INK) continue;
    const x = k % CW, y = (k / CW) | 0;
    for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) { const B = labAt(x + dx, y + dy); if (B && B !== A) { const nk = (y + dy) * CW + x + dx; if (!parts[A].shown.has(nk)) parts[A].seam.set(nk, INK_RGBA.slice()); } }
  }
  const cols = (A, row) => { const o = []; for (let x = 0; x < CW; x++) if (parts[A].shown.has(row * CW + x)) o.push(x); return o; };
  const copy = (A, B, rows, xs) => { for (const y of rows) for (const x of xs) { const k = y * CW + x; if (y < 0 || y >= CH || parts[A].shown.has(k)) continue; const src = parts[B].shown.get(k); if (src) parts[A].seam.set(k, src.slice()); } };
  const close = (A, row, xs) => { if (row < 0 || row >= CH) return; for (const x of xs) { const k = row * CW + x; if (!parts[A].shown.has(k)) parts[A].seam.set(k, INK_RGBA.slice()); } };
  // S2: joints. top part A gets 2 rows of B past the cut + closing ink row; bottom part B gets 2 rows of A above the cut + ink
  for (const s of ['L', 'R']) for (const [a, bb, cut] of [['upper', 'fore', CUT.elbow], ['fore', 'hand', CUT.wrist], ['thigh', 'shin', CUT.knee], ['shin', 'shoe', CUT.shoe]]) {
    const A = a + s, B = bb + s;
    const xa = cols(A, cut - 1), xb = cols(B, cut);
    copy(A, B, [cut, cut + 1], xa); close(A, cut + 2, xa);
    copy(B, A, [cut - 2, cut - 1], xb); close(B, cut - 3, xb);
  }
  // S3: thigh top under the hand
  for (const s of ['L', 'R']) {
    const T = 'thigh' + s, xs = cols(T, 86); if (!xs.length) continue;
    const outer = s === 'L' ? xs[0] : xs[xs.length - 1];
    for (const y of [84, 85]) for (const x of xs) {
      const k = y * CW + x; if (parts[T].shown.has(k)) continue;
      const src = parts[T].shown.get(86 * CW + x); parts[T].seam.set(k, x === outer ? INK_RGBA.slice() : src.slice());
    }
  }
  // seam pixels that are not ink and touch empty space become ink (the sides of the overlaps)
  for (const id of PART_IDS) {
    const P = parts[id], has = (k) => P.shown.has(k) || P.seam.has(k), fix = [];
    for (const [k, p] of P.seam) { if (isInkPx(p)) continue; const x = k % CW, y = (k / CW) | 0; for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) { const nx = x + dx, ny = y + dy; if (nx < 0 || ny < 0 || nx >= CW || ny >= CH || !has(ny * CW + nx)) { fix.push(k); break; } } }
    for (const k of fix) P.seam.set(k, INK_RGBA.slice());
  }
  // pivots
  for (const id of PART_IDS) {
    const kind = kindOf(id), p = parts[id];
    p.parent = PARENT[kind] ? (KINDS.includes(PARENT[kind]) ? PARENT[kind] + sideOf(id) : PARENT[kind]) : null;
    if (PIVOT_FIXED[kind]) { p.pivot = PIVOT_FIXED[kind].slice(); continue; }
    const row = PIVOT_ROWS[kind], xs = cols(id, row);
    if (xs.length) p.pivot = [xs[0] + (xs[xs.length - 1] - xs[0]) / 2, row];
    else { p.pivot = null; p.pivotNote = `no pixel in row ${row}`; }
    p.z = Z_ORDER.indexOf(kind);
  }
  for (const id of PART_IDS) parts[id].z = Z_ORDER.indexOf(kindOf(id));
  return parts;
}

/* ---------- checks ---------- */
const countComponents = (set) => {
  const seen = new Set(); let n = 0;
  for (const k of set) { if (seen.has(k)) continue; n++; const st = [k]; seen.add(k); while (st.length) { const c = st.pop(), x = c % CW, y = (c / CW) | 0; for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) { const nx = x + dx, ny = y + dy; if (nx < 0 || ny < 0 || nx >= CW || ny >= CH) continue; const nk = ny * CW + nx; if (set.has(nk) && !seen.has(nk)) { seen.add(nk); st.push(nk); } } } }
  return n;
};
const isInkPx = (p) => p[0] === 0 && p[1] === 0;
const median = (a) => { const s = [...a].sort((p, q) => p - q); return s.length ? s[s.length >> 1] : 0; };

function checks(b, L, parts) {
  const { cls, lab } = L, c = {};
  // P2
  let unl = 0; for (let k = 0; k < CW * CH; k++) if (cls[k] !== EMPTY && !lab[k]) unl++;
  const empty = PART_IDS.filter((id) => !parts[id].shown.size);
  c.P2 = { ok: unl === 0 && empty.length === 0, unlabelled: unl, emptyParts: empty };
  // P3
  const split = {}; for (const id of PART_IDS) { const n = countComponents(new Set(parts[id].shown.keys())); if (n !== 1) split[id] = n; }
  c.P3 = { ok: !Object.keys(split).length || !!BODIES[b.name].notes, pieces: split };
  // P4
  const open = {};
  for (const id of PART_IDS) {
    const all = new Map([...parts[id].seam, ...parts[id].shown]); let n = 0;
    for (const [k, p] of all) { if (isInkPx(p)) continue; const x = k % CW, y = (k / CW) | 0; for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) { const nx = x + dx, ny = y + dy; if (nx < 0 || ny < 0 || nx >= CW || ny >= CH || !all.has(ny * CW + nx)) { n++; break; } } }
    if (n) open[id] = n;
    if (process.env.DBG && id !== 'head') { const at=[]; for (const [k,p] of all){ if (isInkPx(p)) continue; const x=k%CW,y=(k/CW)|0; for (const [dx,dy] of [[1,0],[-1,0],[0,1],[0,-1]]){const nx=x+dx,ny=y+dy; if(nx<0||ny<0||nx>=CW||ny>=CH||!all.has(ny*CW+nx)){at.push(x+','+y);break;}} } if(at.length) console.log(b.name,id,at.join(' ')); }
  }
  const openNoHead = Object.keys(open).filter((id) => id !== 'head');
  c.P4 = { ok: !openNoHead.length, openPixels: open, headReportOnly: true };
  // P5
  const bad = [];
  for (const id of PART_IDS) {
    const p = parts[id]; if (!p.pivot) { bad.push(id + ': no pivot'); continue; }
    const rows = [...p.shown.keys()].map((k) => (k / CW) | 0), r0 = Math.min(...rows), r1 = Math.max(...rows), xs = [...p.shown.keys()].filter((k) => ((k / CW) | 0) === p.pivot[1]).map((k) => k % CW);
    if (p.pivot[1] < r0 || p.pivot[1] > r1) bad.push(`${id}: pivot row ${p.pivot[1]} outside rows ${r0}-${r1}`);
    else if (!xs.length || p.pivot[0] < Math.min(...xs) || p.pivot[0] > Math.max(...xs)) bad.push(`${id}: pivot x ${p.pivot[0]} outside the part in row ${p.pivot[1]}`);
  }
  c.P5 = { ok: !bad.length, problems: bad };
  // P7
  const p7 = {};
  for (const k of KINDS) {
    const Lp = parts[k + 'L'].shown, Rp = parts[k + 'R'].shown; let d = 0;
    for (const q of Lp.keys()) { const x = q % CW, y = (q / CW) | 0; if (!Rp.has(y * CW + (103 - x))) d++; }
    for (const q of Rp.keys()) { const x = q % CW, y = (q / CW) | 0; if (!Lp.has(y * CW + (103 - x))) d++; }
    p7[k] = d;
  }
  c.P7 = p7;
  // P8
  const width = (id, y0, y1) => { const w = []; for (let y = y0; y <= y1; y++) { const xs = []; for (const k of parts[id].shown.keys()) if (((k / CW) | 0) === y) xs.push(k % CW); if (xs.length) w.push(Math.max(...xs) - Math.min(...xs) + 1); } return median(w); };
  const p8 = {};
  for (const s of ['L', 'R']) p8[s] = { upper: width('upper' + s, 40, 50), fore: width('fore' + s, 60, 67), hand: width('hand' + s, 76, 82), thigh: width('thigh' + s, 86, 94) };
  c.P8 = p8;
  return c;
}

/* ---------- output files ---------- */
function layout(done) {
  // shelf packing of every part's box (shown + seam) into parts.png
  const W = 1024, rects = []; let x = 0, y = 0, rowH = 0;
  for (const { b, parts } of done) for (const id of PART_IDS) {
    const keys = [...parts[id].shown.keys(), ...parts[id].seam.keys()];
    const xs = keys.map((k) => k % CW), ys = keys.map((k) => (k / CW) | 0);
    const x0 = Math.min(...xs), y0 = Math.min(...ys), w = Math.max(...xs) - x0 + 1, h = Math.max(...ys) - y0 + 1;
    if (x + w > W) { x = 0; y += rowH + 1; rowH = 0; }
    rects.push({ body: b.name, id, x0, y0, w, h, rx: x, ry: y });
    x += w + 1; rowH = Math.max(rowH, h);
  }
  return { W, H: y + rowH, rects };
}
function write(done) {
  const { W, H, rects } = layout(done), img = new Uint8Array(W * H * 4);
  const rectOf = {}; for (const r of rects) rectOf[r.body + '/' + r.id] = r;
  for (const { b, parts } of done) for (const id of PART_IDS) {
    const r = rectOf[b.name + '/' + id];
    for (const [m, a] of [[parts[id].seam, 128], [parts[id].shown, 255]]) for (const [k, p] of m) {
      const x = k % CW, y = (k / CW) | 0, i = ((r.ry + y - r.y0) * W + r.rx + x - r.x0) * 4;
      img[i] = p[0]; img[i + 1] = p[1]; img[i + 2] = p[2]; img[i + 3] = a;
    }
  }
  const buf = png(W, H, (x, y) => { const i = (y * W + x) * 4; return [img[i], img[i + 1], img[i + 2], img[i + 3]]; });
  const json = { cell: { w: CW, h: CH }, atlas: { w: W, h: H }, order: Z_ORDER, parts: PART_IDS, bodies: {} };
  for (const { b, parts } of done) {
    const o = { cell: [b.cx, b.cy], sex: b.sex, fat: b.fat, muscle: b.muscle, pivots: {}, parts: [] };
    for (const id of PART_IDS) {
      const r = rectOf[b.name + '/' + id], p = parts[id];
      if (p.pivot) o.pivots[id] = p.pivot;
      o.parts.push({ id, w: r.w, h: r.h, x0: r.x0, y0: r.y0, rect: { x: r.rx, y: r.ry, w: r.w, h: r.h }, pivot: p.pivot, parent: p.parent, z: p.z, shown: p.shown.size, seam: p.seam.size });
    }
    json.bodies[b.name] = o;
  }
  return { buf, json, W, H };
}

/* P1 + P6 from the written files: put the parts together again */
function roundTrip(buf, json, name) {
  const dec = decode(buf), b = json.bodies[name], out = new Map();
  for (const p of [...b.parts].sort((a, c) => a.z - c.z)) for (let y = 0; y < p.rect.h; y++) for (let x = 0; x < p.rect.w; x++) {
    const i = ((p.rect.y + y) * dec.w + p.rect.x + x) * 4; if (dec.data[i + 3] !== 255) continue;
    out.set((p.y0 + y) * CW + p.x0 + x, [dec.data[i], dec.data[i + 1], dec.data[i + 2], 255]);
  }
  return out;
}
function rectChecks(buf, json, name) {
  const dec = decode(buf), b = json.bodies[name], bad = [];
  for (const p of b.parts) {
    const r = p.rect; if (r.x < 0 || r.y < 0 || r.x + r.w > dec.w || r.y + r.h > dec.h) { bad.push(p.id + ': rect outside'); continue; }
    let s = 0, g = 0; for (let y = 0; y < r.h; y++) for (let x = 0; x < r.w; x++) { const a = dec.data[((r.y + y) * dec.w + r.x + x) * 4 + 3]; if (a === 255) s++; else if (a === 128) g++; }
    if (s !== p.shown || g !== p.seam) bad.push(`${p.id}: counts ${s}/${g} vs ${p.shown}/${p.seam}`);
  }
  return bad;
}

/* ---------- main ---------- */
function run() {
  const all = bodyList.map((b) => { const L = label(b), parts = build(b, L); return { b, L, parts, c: checks(b, L, parts) }; });
  const splitBodies = all.filter((o) => BODIES[o.b.name].split);
  const w = write(splitBodies);
  // P1 for every body (in memory) and, for split bodies, from the written files
  for (const o of all) {
    let d = 0;
    const re = new Map(); for (const id of PART_IDS) for (const [k, p] of o.parts[id].shown) re.set(k, p);
    for (let k = 0; k < CW * CH; k++) { const x = k % CW, y = (k / CW) | 0, i = ((o.b.cy * CH + y) * im.w + o.b.cx * CW + x) * 4, a = im.data[i + 3], r = re.get(k); if (a ? !r || r[0] !== im.data[i] || r[1] !== im.data[i + 1] || r[2] !== im.data[i + 2] : r) d++; }
    o.c.P1 = { ok: d === 0, differ: d };
    if (BODIES[o.b.name].split) {
      const rt = roundTrip(w.buf, w.json, o.b.name); let d2 = 0;
      for (let k = 0; k < CW * CH; k++) { const x = k % CW, y = (k / CW) | 0, i = ((o.b.cy * CH + y) * im.w + o.b.cx * CW + x) * 4, a = im.data[i + 3], r = rt.get(k); if (a ? !r || r[0] !== im.data[i] || r[1] !== im.data[i + 1] || r[2] !== im.data[i + 2] : r) d2++; }
      o.c.P1.fromFiles = d2; o.c.P1.ok = d === 0 && d2 === 0;
      o.c.P6 = { problems: rectChecks(w.buf, w.json, o.b.name) };
    }
  }
  return { all, splitBodies, w };
}

if (!process.argv.includes('--split')) { console.log('usage: node tools/art/lifter_fix.mjs --split'); process.exit(0); }
const r1 = run(), r2 = run();
const jsonText = JSON.stringify(r1.w.json, null, 1), same = Buffer.compare(r1.w.buf, r2.w.buf) === 0 && jsonText === JSON.stringify(r2.w.json, null, 1);
let fail = false;
const checksOut = { bodies: {}, run: { split: r1.splitBodies.length, total: r1.all.length, deterministic: same } };
for (const o of r1.all) {
  const c = o.c; if (c.P6) c.P6.ok = c.P6.problems.length === 0 && same;
  const must = [['P1', c.P1.ok], ['P2', c.P2.ok]].concat(BODIES[o.b.name].split ? [['P3', c.P3.ok], ['P4', c.P4.ok], ['P5', c.P5.ok], ['P6', c.P6.ok]] : []);
  const failed = must.filter(([, ok]) => !ok).map(([n]) => n);
  if (failed.length) fail = true;
  checksOut.bodies[o.b.name] = { split: BODIES[o.b.name].split, mustFailed: failed, ...c };
  if (BODIES[o.b.name].split || process.argv.includes('--all') || failed.length) {
    console.log(`${o.b.name}${BODIES[o.b.name].split ? ' split' : ''}: P1 ${c.P1.differ} px differ${c.P1.fromFiles !== undefined ? ` (from files ${c.P1.fromFiles})` : ''} | P2 ${c.P2.ok ? 'ok' : `FAIL unlabelled ${c.P2.unlabelled} empty ${c.P2.emptyParts}`}` + (BODIES[o.b.name].split ? ` | P3 ${c.P3.ok ? 'ok' : 'FAIL ' + JSON.stringify(c.P3.pieces)} | P4 ${c.P4.ok ? 'ok' : 'FAIL ' + JSON.stringify(c.P4.openPixels)} | P5 ${c.P5.ok ? 'ok' : 'FAIL ' + c.P5.problems.join('; ')} | P6 ${c.P6.ok ? 'ok' : 'FAIL ' + c.P6.problems.join('; ')}` : '') + ` | head open ${c.P4.openPixels.head || 0}`);
    console.log(`   P7 mirror diff ${JSON.stringify(c.P7)}  P8 widths L ${JSON.stringify(c.P8.L)} R ${JSON.stringify(c.P8.R)}`);
  }
}
const p1all = r1.all.filter((o) => o.c.P1.ok).length, p2all = r1.all.filter((o) => o.c.P2.ok).length;
console.log(`P1 passes ${p1all}/50, P2 passes ${p2all}/50, split bodies ${r1.splitBodies.length}/50, deterministic ${same}`);
fs.mkdirSync(OUT, { recursive: true });
fs.writeFileSync(path.join(OUT, 'parts.png'), r1.w.buf);
fs.writeFileSync(path.join(OUT, 'parts.json'), jsonText + '\n');
fs.writeFileSync(path.join(OUT, 'checks_parts.json'), JSON.stringify(checksOut, null, 1) + '\n');
console.log(fail ? 'A MUST check failed.' : 'All MUST checks pass.');
process.exit(fail ? 1 : 0);
