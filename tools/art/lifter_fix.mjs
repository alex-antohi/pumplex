// Splits today's 50 bald bodies into 19 parts each, with pivots and hidden seam pixels, and checks that the parts
// put together at rest give back today's picture pixel for pixel. Plan: docs/moodboard/body-comp/FIX-PLAN.md, Step 1.
//   node tools/art/lifter_fix.mjs --split
// Reads  docs/moodboard/body-comp/grid/today/body.png (today's bald bodies = assets/body/index/ through lifter_looks_draw.mjs)
// Writes assets/body/parts/parts.png, parts.json, checks_parts.json (only bodies with split: true in lifter_fixes.mjs).
// Exit code 1 when a MUST check fails. No npm packages.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { decode, png } from '../moodboard/png.mjs';
import { cellClasses, EMPTY, INK, SKIN, SHIRT, SHORTS, SHOE } from '../../docs/moodboard/body-comp/measure.mjs';
import { CUT, PIVOT_ROWS, PIVOT_FIXED, PARENT, Z_ORDER, Z_ORDER_RULES, INK_ORDER, RULES, BODIES as BODIES_TODAY, SOURCES, RULES_NEW, BODIES_NEW } from './lifter_fixes.mjs';

const HERE = path.dirname(fileURLToPath(import.meta.url)), ROOT = path.resolve(HERE, '..', '..');
const argAt = process.argv.indexOf('--src'), SRC_NAME = argAt >= 0 ? process.argv[argAt + 1] : 'today';
if (!SOURCES[SRC_NAME]) { console.log('unknown --src ' + SRC_NAME + ' (today or new)'); process.exit(2); }
const IS_NEW = SRC_NAME === 'new', BODIES = IS_NEW ? BODIES_NEW : BODIES_TODAY;
const SRC = path.join(ROOT, SOURCES[SRC_NAME].src);
const outAt = process.argv.indexOf('--out'), OUT = path.join(ROOT, outAt >= 0 ? process.argv[outAt + 1] : SOURCES[SRC_NAME].out); // --out <dir> only for variant pages
const CW = 104, CH = 128, MID = 51; // left = x <= 51
const KINDS = ['upper', 'fore', 'hand', 'thigh', 'shin', 'shoe'];
const partId = (kind, side) => (KINDS.includes(kind) ? kind + side : kind);
const PART_IDS = ['head', 'torso', 'shorts', ...KINDS.flatMap((k) => [k + 'L', k + 'R'])]; // 19, stable order
const kindOf = (id) => id.replace(/[LR]$/, '') === id ? id : id.slice(0, -1);
const sideOf = (id) => (KINDS.includes(kindOf(id)) ? id.slice(-1) : '');
const INK_RGBA = [0, 0, 0, 255];

const im = decode(fs.readFileSync(SRC));
/* neck rule (--src new, owner: the neck was too dark): the neck skin of shade 0 gets the face's shade 1; the 1-px shadow directly under the chin stays. Applied to the source picture in memory, so the head part and rest.png both carry it. NECK_PX[name] = the changed px. */
const NECK_PX = {};
if (IS_NEW) {
  const R = RULES_NEW.neck, W0 = im.w, orig = Uint8Array.from(im.data);
  for (let cy = 0; cy < 10; cy++) for (let cx = 0; cx < 5; cx++) {
    const nm = `${cy < 5 ? 'M' : 'F'}${cx}${cy % 5}`, list = [];
    if (R.spikes) { // owner: remove the pointy outline tick beside the neck: an ink px with empty above, below and on one side (a spike tip) goes; mirrored art stays mirrored
      const at = (x, y) => (x < 0 || x >= 104 ? 0 : orig[((cy * 128 + y) * W0 + cx * 104 + x) * 4 + 3]);
      for (let y = R.spikes[0]; y <= R.spikes[1]; y++) for (let x = 0; x < 104; x++) {
        const i = ((cy * 128 + y) * W0 + cx * 104 + x) * 4;
        if (orig[i + 3] !== 255 || orig[i] !== 0 || orig[i + 1] !== 0) continue;
        if (!at(x, y - 1) && !at(x, y + 1) && (!at(x - 1, y) || !at(x + 1, y))) { im.data[i] = im.data[i + 1] = im.data[i + 2] = im.data[i + 3] = 0; list.push([x, y]); }
      }
    }
    if (R.lighten === false) { NECK_PX[nm] = list; continue; } // owner: the dark neck was better (shades as drawn)
    for (let y = R.rows[0]; y <= R.rows[1]; y++) for (let x = 0; x < 104; x++) {
      const i = ((cy * 128 + y) * W0 + cx * 104 + x) * 4;
      if (orig[i + 3] !== 255 || orig[i] !== 1) continue;
      if (R.chinLine && y === R.chinLine.row) { if (orig[i + 1] !== R.from) { im.data[i + 1] = R.from; list.push([x, y]); } continue; } // one straight, symmetric shadow row under the chin
      if (R.chinLine && y === R.chinLine.collar) { // the collar shadow dash: the union of it and its mirror, so it sits in the middle
        const m = ((cy * 128 + y) * W0 + cx * 104 + 103 - x) * 4, dark = orig[i + 1] === R.from || (orig[m + 3] === 255 && orig[m] === 1 && orig[m + 1] === R.from);
        if (dark && orig[i + 1] !== R.from) { im.data[i + 1] = R.from; list.push([x, y]); }
        continue;
      }
      if (orig[i + 1] !== R.from) continue;
      const j = i - W0 * 4; if (R.keepUnder && !(R.chinLine && y <= R.chinLine.clearTo) && orig[j + 3] === 255 && orig[j] === 1 && orig[j + 1] >= 1) continue;
      im.data[i + 1] = R.to; list.push([x, y]);
    }
    NECK_PX[nm] = list;
  }
}
/* jaw rule (--src new, owner: the jaw has a bend where the face meets the neck). RULES_NEW.jaw = a (as drawn, shipped) | b straight | c smooth | d wider neck; --jaw x only for the variant page. The side edge of rows 25-31 is rebuilt from a new profile L'[y]; outline ink closed; mirrored; skin from the old inner edge. JAW_PX[name] = changed px count. */
const JAW_PX = {};
if (IS_NEW) {
  const ja = process.argv.indexOf('--jaw'), V = ja >= 0 ? process.argv[ja + 1] : RULES_NEW.jaw, W0 = im.w;
  const isInk = (d, i) => d[i + 3] === 255 && d[i] === 0 && d[i + 1] === 0;
  const profile = (L) => { // L[y] for y = 22..32 -> new L' for the same rows
    const Lf = L[25], N = L[30], n = { ...L };
    if (V === 'b') for (let y = 26; y <= 31; y++) n[y] = y <= 28 ? Lf : N;
    if (V === 'c') for (let y = 26; y <= 31; y++) n[y] = Lf + Math.sign(N - Lf) * Math.min(Math.abs(N - Lf), y - 25);
    if (V === 'd') for (let y = 28; y <= 31; y++) n[y] = Math.min(L[y], N - 1);
    return n;
  };
  if (V !== 'a') for (let cy = 0; cy < 10; cy++) for (let cx = 0; cx < 5; cx++) {
    const nm = `${cy < 5 ? 'M' : 'F'}${cx}${cy % 5}`; let cnt = 0;
    const px = (x, y) => ((cy * 128 + y) * W0 + cx * 104 + x) * 4;
    for (const side of [0, 1]) { // 1 = mirrored: x -> 103 - x
      const X = (x) => (side ? 103 - x : x), d = im.data, o = Uint8Array.from(d);
      const L = {}, Ie = {};
      for (let y = 22; y <= 33; y++) { let x = 0; while (x < 52 && o[px(X(x), y) + 3] !== 255) x++; L[y] = x; let e = x; while (e < 52 && isInk(o, px(X(e), y))) e++; Ie[y] = e; }
      const n = profile(L);
      for (let y = 25; y <= (n[31] > L[31] ? 32 : 31); y++) { // row 32 (shoulder ledge, asymmetric on some bodies) only when row 31 is cut in and its run must reach row 32
        const e = Math.max(n[y], n[y - 1] - 1, n[y + 1] - 1), inner = [...o.slice(px(X(Ie[y]), y), px(X(Ie[y]), y) + 4)];
        const row = []; for (let x = 0; x < 52; x++) row.push([...o.slice(px(X(x), y), px(X(x), y) + 4)]);
        for (let x = 0; x < 52; x++) {
          let p;
          if (x < n[y]) p = [0, 0, 0, 0]; else if (x <= e) p = [0, 0, 0, 255]; else p = x < Ie[y] ? inner : row[x];
          if (x >= Ie[y] && x > e) p = row[x];
          const k = px(X(x), y); if (d[k] !== p[0] || d[k + 1] !== p[1] || d[k + 2] !== p[2] || d[k + 3] !== p[3]) cnt++;
          d[k] = p[0]; d[k + 1] = p[1]; d[k + 2] = p[2]; d[k + 3] = p[3];
        }
      }
    }
    JAW_PX[nm] = cnt;
  }
}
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
    const sh = IS_NEW ? y - 83 : 0; // NEW bodies: the hand corner. Row y keeps the hand only up to (inner x of the hand in row 83) - (y - 83)
    if (y <= 85 && ((side === 'L' && x <= handInner.L - sh) || (side === 'R' && x >= handInner.R + sh))) lab[k] = 'hand' + side;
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

const colsOf = (parts, A, row) => { const o = []; for (let x = 0; x < CW; x++) if (parts[A].shown.has(row * CW + x)) o.push(x); return o; };
/* ---------- seams (also used by the rules stage) ---------- */
const N4 = [[1, 0], [-1, 0], [0, 1], [0, -1]];
/**
 * Fills parts[id].seam for the ids given. S1: a non-ink pixel of A that touches a pixel of another part B gets a seam ink pixel at B's
 * position. S2: the joints (a, b, cut, side). S3 (thighs only, when thigh): the thigh's top under the hand. Then seam pixels that are
 * not ink and touch empty space become ink.
 */
function seamsFrom(parts, ids, joints, thigh, closeAll) {
  for (const id of ids) parts[id].seam = new Map();
  const owners = new Map(); // position -> ids that show a pixel there
  for (const id of Object.keys(parts)) for (const k of parts[id].shown.keys()) { if (!owners.has(k)) owners.set(k, []); owners.get(k).push(id); }
  for (const A of ids) for (const [k, p] of parts[A].shown) {
    if (isInkPx(p)) continue;
    const x = k % CW, y = (k / CW) | 0;
    for (const [dx, dy] of N4) { const nx = x + dx, ny = y + dy; if (nx < 0 || ny < 0 || nx >= CW || ny >= CH) continue; const nk = ny * CW + nx; const o = owners.get(nk); if (o && o.some((q) => q !== A) && !parts[A].shown.has(nk)) parts[A].seam.set(nk, INK_RGBA.slice()); }
  }
  const cols = (A, row) => colsOf(parts, A, row);
  const copy = (A, B, rows, xs) => { for (const y of rows) for (const x of xs) { const k = y * CW + x; if (y < 0 || y >= CH || parts[A].shown.has(k)) continue; const src = parts[B].shown.get(k); if (src) parts[A].seam.set(k, src.slice()); } };
  const close = (A, row, xs) => { if (row < 0 || row >= CH) return; for (const x of xs) { const k = row * CW + x; if (!parts[A].shown.has(k)) parts[A].seam.set(k, INK_RGBA.slice()); } };
  for (const [a, bb, cut, s] of joints) {
    const A = a + s, B = bb + s; if (!parts[A] || !parts[B]) continue;
    const xa = cols(A, cut - 1), xb = cols(B, cut);
    copy(A, B, [cut, cut + 1], xa); close(A, cut + 2, xa);
    copy(B, A, [cut - 2, cut - 1], xb); close(B, cut - 3, xb);
  }
  if (thigh) for (const s of ['L', 'R']) {
    const T = 'thigh' + s, xs = cols(T, 86); if (!xs.length) continue;
    const outer = s === 'L' ? xs[0] : xs[xs.length - 1];
    for (const y of [84, 85]) for (const x of xs) {
      const k = y * CW + x; if (parts[T].shown.has(k)) continue;
      const src = parts[T].shown.get(86 * CW + x); parts[T].seam.set(k, x === outer ? INK_RGBA.slice() : src.slice());
    }
  }
  for (const id of ids) {
    const P = parts[id], has = (k) => P.shown.has(k) || P.seam.has(k), fix = [];
    for (const [k, p] of P.seam) { if (isInkPx(p)) continue; const x = k % CW, y = (k / CW) | 0; for (const [dx, dy] of N4) { const nx = x + dx, ny = y + dy; if (nx < 0 || ny < 0 || nx >= CW || ny >= CH || !has(ny * CW + nx)) { fix.push(k); break; } } }
    for (const k of fix) P.seam.set(k, INK_RGBA.slice());
  }
  if (closeAll) for (const id of ids) { // rules stage: every non-ink pixel of the part gets hidden closing ink on each of its empty neighbours
    const P = parts[id], has = (k) => P.shown.has(k) || P.seam.has(k), add = [];
    for (const [k, p] of [...P.shown, ...P.seam]) { if (isInkPx(p)) continue; const x = k % CW, y = (k / CW) | 0; for (const [dx, dy] of N4) { const nx = x + dx, ny = y + dy; if (nx < 0 || ny < 0 || nx >= CW || ny >= CH) continue; const nk = ny * CW + nx; if (!has(nk)) add.push(nk); } }
    for (const k of add) P.seam.set(k, INK_RGBA.slice());
  }
}


/* ---------- parts, seams ---------- */
function build(b, L) {
  const { cls, lab, px } = L, parts = {};
  for (const id of PART_IDS) parts[id] = { id, shown: new Map(), seam: new Map() };
  for (let k = 0; k < CW * CH; k++) if (lab[k]) parts[lab[k]].shown.set(k, px(k));
  seamsFrom(parts, PART_IDS, ['L', 'R'].flatMap((sd) => [['upper', 'fore', CUT.elbow, sd], ['fore', 'hand', CUT.wrist, sd], ['thigh', 'shin', CUT.knee, sd], ['shin', 'shoe', CUT.shoe, sd]]), true);
  // pivots
  for (const id of PART_IDS) {
    const kind = kindOf(id), p = parts[id];
    p.parent = PARENT[kind] ? (KINDS.includes(PARENT[kind]) ? PARENT[kind] + sideOf(id) : PARENT[kind]) : null;
    if (PIVOT_FIXED[kind]) { p.pivot = PIVOT_FIXED[kind].slice(); continue; }
    const row = PIVOT_ROWS[kind], xs = colsOf(parts, id, row);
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
  c.P4 = { ok: IS_NEW ? !Object.keys(open).length : !openNoHead.length, openPixels: open, headReportOnly: !IS_NEW };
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

/* ---------- Step 1b: the clean-arm rules (FIX-PLAN.md, Step 1b) ---------- */
const K = (x, y) => y * CW + x;
const mirrorK = (k) => K(103 - (k % CW), (k / CW) | 0);
const isArmId = (id) => /^(upper|fore|hand)[LR]$/.test(id);
const ARM_KINDS = ['upper', 'fore', 'hand'];
const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
const cp = (p) => p.slice();
const cpMap = (m) => new Map([...m].map(([k, p]) => [k, cp(p)]));
const mirrorMap = (m) => { const o = new Map(); for (const [k, p] of m) o.set(mirrorK(k), cp(p)); return o; };
const rowXs = (m, y, ink = false) => { const xs = []; for (const [k, p] of m) if (((k / CW) | 0) === y && (ink || !isInkPx(p))) xs.push(k % CW); return xs; };
const PART_IDS_R = [...PART_IDS, 'capL', 'capR'];
const JOINTS = ['L', 'R'].flatMap((sd) => [['upper', 'fore', CUT.elbow, sd], ['fore', 'hand', CUT.wrist, sd], ['thigh', 'shin', CUT.knee, sd], ['shin', 'shoe', CUT.shoe, sd]]);
const ARM_JOINTS = ['L', 'R'].flatMap((sd) => [['upper', 'fore', CUT.elbow, sd], ['fore', 'hand', CUT.wrist, sd]]);

/** Raise the straight left arm 90 degrees about the shoulder pivot; cut its base to the round of the cap; the cap (a skin disc, torso half). Keys are 'x,y' (may be outside the cell). */
function raiseLeft(straight, px, py, wTop, M = 28) {
  const rot = new Map(), ca = Math.cos(-Math.PI / 2), sa = Math.sin(-Math.PI / 2);
  for (let Y = -M; Y < CH + M; Y++) for (let X = -M; X < CW + M; X++) {
    const u = X + 0.5 - (px + 0.5), v = Y + 0.5 - (py + 0.5), sx = Math.floor(u * ca - v * sa + px + 0.5), sy = Math.floor(u * sa + v * ca + py + 0.5);
    const q = straight.get(K(sx, sy)); if (q && sx >= 0 && sx < CW && sy >= 0 && sy < CH) rot.set(X + ',' + Y, q);
  }
  const R0 = (wTop + 2) / 2, pxi = Math.floor(px), inDisc = (x, y) => (x + 0.5 - px - 0.5) ** 2 + (y + 0.5 - py - 0.5) ** 2 <= R0 * R0 + 0.01;
  for (const key of [...rot.keys()]) { const [x, y] = key.split(',').map(Number); if (x > pxi && !inDisc(x, y)) rot.delete(key); }
  const cap = new Map();
  for (let y = Math.floor(py - R0) - 1; y <= Math.ceil(py + R0) + 1; y++) for (let x = pxi; x <= Math.ceil(px + R0) + 1; x++) {
    if (!inDisc(x, y)) continue;
    const edge = N4.some(([dx, dy]) => !inDisc(x + dx, y + dy) && !(x + dx < pxi));
    let col = null; for (let xx = pxi - 1; xx > pxi - 12 && !col; xx--) { const q = rot.get(xx + ',' + y); if (q && !isInkPx(q)) col = q; }
    cap.set(x + ',' + y, edge ? cp(INK_RGBA) : (col ? cp(col) : [1, 2, 0, 255]));
  }
  return { rot, cap };
}
/** The raised picture: body parts (no arms) + both raised arms + both caps. Key 'x,y'. */
function raisedPicture(nonArm, rot, cap) {
  const out = new Map();
  for (const [k, p] of nonArm) out.set((k % CW) + ',' + ((k / CW) | 0), p);
  for (const m of [rot, cap]) for (const [key, p] of m) { const [x, y] = key.split(',').map(Number); out.set(key, p); out.set((103 - x) + ',' + y, p); }
  return out;
}

function rulesStage(b, base) {
  const ent = BODIES[b.name], Rl = RULES, rep = { name: b.name, notes: [] }, ov = ent.arm || {};
  const P = {};
  for (const id of PART_IDS) P[id] = { id, shown: cpMap(base[id].shown), seam: new Map(), pivot: null, parent: base[id].parent };
  const tdy = {}; for (const kd of ARM_KINDS) tdy[kd] = base[kd + 'L'].shown;
  const baseBody = new Map(); for (const id of PART_IDS) if (!isArmId(id)) for (const [k, p] of base[id].shown) baseBody.set(k, p);

  /* rule M: torso and shorts symmetric (the side kept: ent.mirror) */
  const symm = (part, master) => {
    const m = part.shown, rows = {};
    for (let y = Rl.mirrorRows[0]; y <= Rl.mirrorRows[1]; y++) { const xs = rowXs(m, y); if (xs.length) rows[y] = [Math.min(...xs), Math.max(...xs)]; }
    const out = new Map(m); let ch = 0;
    for (const ys of Object.keys(rows)) {
      const y = +ys, [mn, mx] = rows[y];
      if (master === 'left') { const nm = 103 - mn; if (mx > nm) { for (let x = nm + 1; x <= mx; x++) if (out.delete(K(x, y))) ch++; } else for (let x = mx + 1; x <= nm; x++) { out.set(K(x, y), cp(m.get(K(mx, y)))); ch++; } }
      else { const nm = 103 - mx; if (mn < nm) { for (let x = mn; x < nm; x++) if (out.delete(K(x, y))) ch++; } else for (let x = nm; x < mn; x++) { out.set(K(x, y), cp(m.get(K(mn, y)))); ch++; } }
    }
    return { out, ch };
  };
  const keep = ent.mirror === 'right' ? 'right' : 'left', mir = {};
  for (const id of ['torso', 'shorts']) { const a = symm(P[id], 'left'), c = symm(P[id], 'right'), pick = keep === 'left' ? a : c; mir[id] = { left: a.ch, right: c.ch }; P[id].shown = pick.out; }
  /* rule S (straight sides): the shorts' side edge never bumps out and back in: an edge px is moved in to the smaller of the largest edge above and the largest edge below (a hip lump); a flare that only goes out stays */
  { const rows = []; for (let y = Rl.armTop; y <= 83; y++) { const xs = rowXs(P.shorts.shown, y); if (xs.length) rows.push([y, Math.min(...xs)]); }
    const A = [], B = []; let mx = -Infinity; for (const [, e] of rows) { mx = Math.max(mx, e); A.push(mx); } mx = -Infinity; for (let i = rows.length - 1; i >= 0; i--) { mx = Math.max(mx, rows[i][1]); B[i] = mx; }
    rep.sideBumpPx = 0;
    rows.forEach(([y, e], i) => { const t = Math.max(e, Math.min(A[i], B[i])); for (let x = e; x < t; x++) { if (P.shorts.shown.delete(K(x, y))) rep.sideBumpPx++; if (P.shorts.shown.delete(K(103 - x, y))) rep.sideBumpPx++; } }); }
  rep.earsPx = 0; // ink of torso / shorts (rows 34 and below) that no longer touches any cloth pixel of its part: the shoulder 'ears' of today's art, cut off by the mirror; the ring below closes the edge again
  for (const id of ['torso', 'shorts']) for (const [k, p] of [...P[id].shown]) { if (!isInkPx(p) || ((k / CW) | 0) < Rl.armTop) continue; const x = k % CW, y = (k / CW) | 0; const q = N4.some(([dx, dy]) => { const o = P[id].shown.get(K(x + dx, y + dy)); return o && !isInkPx(o); }); if (!q) { P[id].shown.delete(k); rep.earsPx++; } }
  rep.mirror = { kept: keep, torso: mir.torso[keep], shorts: mir.shorts[keep], px: mir.torso[keep] + mir.shorts[keep], bothSides: mir };

  /* thighs' hidden top (seam S3 of the split, rows 84-85) not covered by a body part */
  const nonArm = new Map(); for (const id of PART_IDS) if (!isArmId(id)) for (const [k, p] of P[id].shown) nonArm.set(k, p);
  const thighTop = { L: new Map(), R: new Map() };
  for (const s of ['L', 'R']) for (const [k, p] of base['thigh' + s].seam) { const y = (k / CW) | 0; if ((y === 84 || y === 85) && !nonArm.has(k)) thighTop[s].set(k, cp(p)); }

  /* rule H: the shorts' hem flares to cover the thigh */
  const shortsRows = [...P.shorts.shown].filter(([, p]) => !isInkPx(p)).map(([k]) => (k / CW) | 0);
  const lastShorts = shortsRows.length ? Math.max(...shortsRows) : 83;
  const sEdge = (y) => { const xs = rowXs(P.shorts.shown, y); return xs.length ? Math.min(...xs) : Infinity; };
  let Tg = Infinity;
  for (const m of [P.thighL.shown, thighTop.L]) for (const [k, p] of m) { const x = k % CW, y = (k / CW) | 0; if (x <= 51 && y >= 84 && y <= 87 && !isInkPx(p)) Tg = Math.min(Tg, x); }
  const Sl = sEdge(lastShorts), d = ent.hem !== null ? ent.hem : Sl - Tg;
  rep.hem = { d: Math.max(0, d), thighEdge: Tg, shortsEdgeBefore: Sl, rows: 0, pxAdded: 0, slopePer2Rows: 0 };
  if (d > 0) {
    const n0 = clamp(Rl.hemRowsPerPx * d, Rl.hemClamp[0], Rl.hemClamp[1]); let y0 = lastShorts - n0; while (sEdge(y0) === Infinity) y0++; // the flare starts on the first shorts row when the window reaches above them
    const n = lastShorts - y0, S0b = sEdge(y0), target = Sl - d, added = new Map(), edges = [];
    for (let y = y0 + 1; y <= lastShorts; y++) {
      const S0 = sEdge(y), e = Math.min(S0, Math.round(S0b + (target - S0b) * (y - y0) / n)); edges.push(e);
      for (let x = e; x < S0; x++) { added.set(K(x, y), cp(P.shorts.shown.get(K(S0, y)))); added.set(K(103 - x, y), cp(P.shorts.shown.get(K(103 - S0, y)))); }
    }
    for (const [k, p] of added) P.shorts.shown.set(k, p);
    rep.hem.rows = n; rep.hem.pxAdded = added.size;
    let sl = 0; for (let i = 2; i < edges.length; i++) sl = Math.max(sl, edges[i - 2] - edges[i]); rep.hem.slopePer2Rows = sl;
  }

  /* rule T: closed ink ring on torso, shorts and the thighs' outer top */
  const body = new Map(nonArm); for (const [k, p] of P.shorts.shown) body.set(k, p);
  for (const s of ['L', 'R']) for (const [k, p] of thighTop[s]) body.set(k, p);
  let thEdge = Infinity; for (const [k, p] of [...P.thighL.shown, ...thighTop.L]) { const y = (k / CW) | 0; if (y >= Rl.ringThigh.y0 && y <= Rl.ringThigh.y1 && !isInkPx(p)) thEdge = Math.min(thEdge, k % CW); }
  const ringDx = Math.min(Rl.ringThigh.minDx, 51.5 - thEdge - 2); // the thigh's outer columns (today's M30: x <= 31)
  const ring = new Map(), ringOwner = new Map();
  for (const id of ['torso', 'shorts', 'thighL', 'thighR']) {
    const isTh = id.startsWith('thigh'), src = isTh ? new Map([...P[id].shown, ...thighTop[id.slice(-1)]]) : P[id].shown;
    for (const [k, p] of src) {
      if (isInkPx(p)) continue; const x = k % CW, y = (k / CW) | 0;
      if (y < Rl.armTop || y > (isTh ? Rl.ringThigh.y1 : 83)) continue; if (isTh && (y < Rl.ringThigh.y0 || Math.abs(x - 51.5) < ringDx)) continue;
      for (const [dx, dy] of N4) { const nk = K(x + dx, y + dy); if (!body.has(nk) && !ring.has(nk)) { ring.set(nk, cp(INK_RGBA)); ringOwner.set(nk, id); } }
    }
  }
  for (const [k, p] of ring) P[ringOwner.get(k)].shown.set(k, cp(p));
  for (const s of ['L', 'R']) for (const [k, p] of thighTop[s]) if (!P['thigh' + s].shown.has(k)) P['thigh' + s].shown.set(k, cp(p));
  rep.ringPx = ring.size;

  /* the cloth edges, per row (left = x small) */
  const E = {}, ER = {}, S = {};
  for (let y = Rl.armTop; y <= 83; y++) {
    const t = rowXs(P.torso.shown, y), s = rowXs(P.shorts.shown, y);
    if (t.length) { E[y] = Math.min(...t); ER[y] = Math.max(...t); }
    if (s.length) S[y] = Math.min(...s);
  }
  const lim = (y) => { let m = Infinity; if (E[y] !== undefined) m = Math.min(m, E[y] - 1, 103 - ER[y] - 1); if (S[y] !== undefined) m = Math.min(m, S[y] - 1); return m; };

  /* today's arm */
  const skinRowT = (y) => { const o = []; for (const kd of ARM_KINDS) for (const [k, p] of tdy[kd]) if (((k / CW) | 0) === y && !isInkPx(p)) o.push([k % CW, p[1]]); return o.sort((a, c) => a[0] - c[0]); };
  const outerToday = (y) => { let m = Infinity; for (const [k] of tdy.upper) if (((k / CW) | 0) === y) m = Math.min(m, k % CW); return m; };
  const med = (a) => { const s = [...a].sort((p, q) => p - q); return s.length ? s[s.length >> 1] : 0; };
  const range = (a, z) => { const o = []; for (let y = a; y <= z; y++) o.push(y); return o; };
  const w0 = med(range(...Rl.w0Rows).map((y) => skinRowT(y).length));
  const hand0 = med(range(...Rl.hand0Rows).map((y) => rowXs(tdy.hand, y).length));
  const handEnd = Math.max(...[...tdy.hand].filter(([, p]) => !isInkPx(p)).map(([k]) => (k / CW) | 0));
  let wTop = ent.arm && ent.arm.w ? ent.arm.w[0] : Math.max(Rl.wFloor, w0 - 1);
  const T = wTop >= Rl.taperFrom ? clamp(wTop - (hand0 - 1), Rl.taperClamp[0], Rl.taperClamp[1]) : 0, trows = T ? [...Rl.taperRows[T]] : [];
  const wBody = (y) => wTop - trows.filter((r) => y >= r).length;
  const wElbow = wBody(Rl.elbow), wWrist = wBody(Rl.wrist - 1), wHand = T ? Math.min(wWrist + 1, wElbow) : wWrist;
  const wAt = (y) => (y >= Rl.wrist ? wHand : wBody(y));
  const pivot = Math.max(Rl.pivotMin, 33 + Math.ceil((wTop + 2) / 2));
  let I0 = Infinity; for (let y = Rl.armTop; y <= pivot + Rl.pivotLookDown; y++) I0 = Math.min(I0, lim(y));
  rep.arm = { w0, wTop, T, hand0, handEnd, pivotRow: pivot, I0, widths: { top: wTop, elbow: wElbow, wrist: wWrist, hand: wHand }, taperRows: trows };

  /* rule R: the rest pose */
  const iUp = (y, t) => (y < pivot ? I0 : I0 - Math.round((y - pivot) * t));
  const okT = (t) => { for (let y = pivot; y <= Rl.elbow; y++) { const l = lim(y); if (l !== Infinity && iUp(y, t) > l) return false; } return true; };
  let t = 0; while (!okT(t) && t < 2) t += Rl.tStep;
  if (ov.t !== undefined) t = ov.t;
  rep.turnFound = +(Math.atan(t) * 180 / Math.PI).toFixed(1); rep.smallTurn = ov.t === undefined && t > 0 && rep.turnFound < Rl.straightBelowDeg;
  if (rep.smallTurn) t = 0; // small turns become STRAIGHT
  rep.t = +t.toFixed(3); rep.degrees = +(Math.atan(t) * 180 / Math.PI).toFixed(1);
  rep.class = t > 0 ? 'turn' : 'straight';
  const I = {};
  for (let y = Rl.armTop; y <= Rl.elbow; y++) I[y] = iUp(y, t);
  let yw = Rl.elbow; for (let y = pivot; y <= 83; y++) if (lim(y) <= lim(yw)) yw = y; // the widest belly row (smallest lim)
  rep.widestBellyRow = yw;
  const Bd = {}; Bd[84] = Infinity; Bd[yw + 1] = Infinity; for (let y = Math.min(83, yw); y >= Rl.elbow; y--) Bd[y] = Math.min(lim(y), Bd[y + 1] + ((y + 1) % 2 === 1 ? 1 : 0)); for (let y = yw + 1; y <= 83; y++) Bd[y] = lim(y); // below it the arm never steps out
  const inCap = ov.foreIn !== undefined ? I[Rl.elbow] + ov.foreIn : Infinity;
  for (let y = Rl.elbow + 1; y <= 83; y++) I[y] = y > yw ? Math.min(I[y - 1] + (y % 2 === 1 ? 1 : 0), Bd[y]) : Math.min(Math.min(I[y - 1] + (y % 2 === 1 ? 1 : 0), Bd[y]), Math.max(inCap, I[y - 1] - 1));
  const hangs = t === 0 && (ov.t === undefined); // STRAIGHT and V: the whole arm hangs as one straight vertical shape, no following of the waist
  if (hangs) for (let y = Rl.elbow + 1; y <= 83; y++) I[y] = I0;
  for (let y = 84; y <= handEnd; y++) I[y] = I[83];
  rep.I = I; rep.hangs = hangs;
  if (!hangs) { // taper rows move to the nearest row where the pose already steps, so the outer edge gets no one-row tick
    const used = new Set(); trows.forEach((r, i) => { for (const off of [0, 1, -1, 2, -2, 3, -3]) { const y = r + off; if (y <= pivot || y >= Rl.wrist || (y < Rl.elbow) !== (r < Rl.elbow) || used.has(y)) continue; const ok = y < Rl.elbow ? I[y] - I[y - 1] === -1 : I[y] === I[y - 1]; if (ok) { trows[i] = y; used.add(y); break; } } });
    rep.arm.taperRows = trows; }
  if (rep.class === 'straight') { let wi = 0; for (let y = 45; y <= 83; y++) { const l = lim(y); if (l !== Infinity) wi = Math.max(wi, l - I0); } rep.class = wi >= 3 ? 'V' : 'straight'; rep.waistIn = wi; }

  /* the clean arm (left): rest and straight */
  const shades = (y) => { for (let yy = y; yy >= Rl.armTop; yy--) { const s = skinRowT(yy); if (s.length >= 3) return s.map((q) => q[1]).slice(0, -1); } return [3, 3, 2, 2, 1, 1]; };
  const profileOf = (w, bs, clean) => {
    const n = bs.length, h = Math.min(2, n), hd = bs.slice(0, h), tl = bs.slice(Math.max(h, n - 2)), mid = bs.slice(h, n - tl.length);
    if (clean) { while (mid.length > 1 && mid[0] === hd[hd.length - 1]) mid.shift(); while (mid.length > 1 && mid[mid.length - 1] === tl[0]) mid.pop(); } // a lit or dark column that only belongs to the band next to it is not part of the middle
    const m = Math.max(0, w - hd.length - tl.length), o = [...hd];
    for (let i = 0; i < m; i++) o.push(mid.length ? mid[Math.floor(i * mid.length / m)] : hd[hd.length - 1]);
    return [...o, ...tl].slice(0, w);
  };
  const makeArm = (Iof, snap, Iin) => {
    const m = new Map(), put = (x, y, p) => m.set(K(x, y), p); let prevO = null;
    for (let y = Rl.armTop; y <= handEnd; y++) {
      let Iy = Iof(y), O, w;
      if (y < pivot) { Iy = Math.min(Iy, lim(y)); O = outerToday(y); w = Iy - O - 1; } else { w = wAt(y); O = Iy - w - 1; }
      if (snap && y > yw && y > pivot && prevO !== null && O < prevO) { O = prevO; w = Iy - O - 1; } // below the widest belly row the outer edge never steps out (the hand is then as wide as the wrist)
      prevO = O;
      if (Iin && y >= pivot) { Iy = Iin(y); w = Iy - O - 1; }
      else if (snap && y > Rl.armTop) { const g = lim(y) - Iy; if (g >= Rl.snapGaps[0] && g <= Rl.snapGaps[1]) { Iy = lim(y); w = Iy - O - 1; } }
      if (y === Rl.armTop) { for (let x = O; x <= Iy; x++) put(x, y, cp(INK_RGBA)); continue; }
      if (y === handEnd) { for (let x = O + 1; x <= Iy - 1; x++) put(x, y, cp(INK_RGBA)); continue; }
      put(O, y, cp(INK_RGBA)); put(Iy, y, cp(INK_RGBA));
      const prof = profileOf(Math.min(w, wAt(Math.max(y, pivot)) + 1), shades(y), snap), tt = new Map(skinRowT(y));
      for (let x = O + 1; x <= Iy - 1; x++) { const col = y < pivot - 1 && tt.has(x) ? tt.get(x) : prof[Math.min(prof.length - 1, Math.max(0, x - O - 1))]; put(x, y, [1, col, 0, 255]); }
    }
    return m;
  };
  // inner edge of the turned arm: snapped onto the ring where the gap is 1-2 px, then a median over 5 rows takes out dents and one-row widenings, then snapped again
  const Iin = {}; if (!hangs) { const sn = (y, v) => { const g = lim(y) - v; return g >= Rl.snapGaps[0] && g <= Rl.snapGaps[1] ? lim(y) : v; }; const a = {}; for (let y = pivot; y <= 83; y++) a[y] = sn(y, I[y]);
    for (let y = pivot; y <= 83; y++) { const w5 = []; for (let d = -2; d <= 2; d++) { const yy = clamp(y + d, pivot, 83); w5.push(a[yy]); } w5.sort((p, q) => p - q); Iin[y] = sn(y, Math.min(lim(y), Math.max(I[y], w5[2]))); }
    for (let y = 84; y <= handEnd; y++) Iin[y] = I[83]; }
  const armRest = makeArm((y) => I[y], !hangs, hangs ? null : (y) => Iin[y]), armStraight = makeArm(() => I0, false);
  rep.clippedPx = 0;
  if (hangs) for (const [k, p] of [...armRest]) { const q = P.torso.shown.get(k) || P.shorts.shown.get(k); if (q && !(isInkPx(q) && isInkPx(p))) { armRest.delete(k); rep.clippedPx++; } } // the belly is drawn in front of the arm where they overlap
  const splitArm = (m) => { const o = { upper: new Map(), fore: new Map(), hand: new Map() }; for (const [k, p] of m) { const y = (k / CW) | 0; o[y < Rl.elbow ? 'upper' : y < Rl.wrist ? 'fore' : 'hand'].set(k, p); } return o; };
  const sr = splitArm(armRest), ss = splitArm(armStraight);
  for (const kd of ARM_KINDS) { P[kd + 'L'].shown = sr[kd]; P[kd + 'R'].shown = mirrorMap(sr[kd]); }
  for (const s of ['L', 'R']) for (const [k, p] of base['upper' + s].shown) if (((k / CW) | 0) < Rl.armTop) P['upper' + s].shown.set(k, cp(p)); // today's shoulder corner ink above the arm top stays (rows 0-33 are not touched)
  const Ps = {}; for (const kd of ARM_KINDS) { Ps[kd + 'L'] = { shown: ss[kd], seam: new Map() }; Ps[kd + 'R'] = { shown: mirrorMap(ss[kd]), seam: new Map() }; }

  /* rule C: the cap, and the straight arm raised */
  const pxv = (I0 + (I0 - wTop - 1)) / 2, pyv = pivot;
  const { rot, cap } = raiseLeft(armStraight, pxv, pyv, wTop);
  const capL = new Map(); for (const [key, p] of cap) { const [x, y] = key.split(',').map(Number); if (x >= 0 && x < CW) capL.set(K(x, y), p); }
  P.capL = { id: 'capL', shown: new Map(), seam: capL, parent: 'torso' }; P.capR = { id: 'capR', shown: new Map(), seam: mirrorMap(capL), parent: 'torso' };

  /* seams, pivots, z */
  seamsFrom(P, PART_IDS.filter((id) => id !== 'head'), JOINTS, true, true);
  seamsFrom(P, ['head'], [], false);
  seamsFrom(Ps, Object.keys(Ps), ARM_JOINTS, false, true);
  P.capL.seam = capL; P.capR.seam = mirrorMap(capL);
  for (const id of PART_IDS_R) {
    const kind = id.startsWith('cap') ? 'cap' : kindOf(id), p = P[id];
    p.z = Z_ORDER_RULES.indexOf(kind);
    if (kind === 'cap') { p.pivot = [id === 'capL' ? pxv : 103 - pxv, pyv]; continue; }
    if (PIVOT_FIXED[kind]) { p.pivot = PIVOT_FIXED[kind].slice(); continue; }
    const row = kind === 'upper' ? pivot : PIVOT_ROWS[kind];
    if (kind === 'upper') { p.pivot = [id === 'upperL' ? pxv : 103 - pxv, pivot]; continue; }
    const xs = colsOf(P, id, row); p.pivot = xs.length ? [xs[0] + (xs[xs.length - 1] - xs[0]) / 2, row] : null;
  }
  for (const id of Object.keys(Ps)) { const kind = kindOf(id), row = kind === 'upper' ? pivot : PIVOT_ROWS[kind]; if (kind === 'upper') { Ps[id].pivot = [id === 'upperL' ? pxv : 103 - pxv, pivot]; continue; } const xs = colsOf(Ps, id, row); Ps[id].pivot = xs.length ? [xs[0] + (xs[xs.length - 1] - xs[0]) / 2, row] : null; }

  /* the rest picture, back to front */
  const rest = new Map();
  for (const id of [...PART_IDS_R].sort((a, c) => P[a].z - P[c].z)) for (const [k, p] of P[id].shown) rest.set(k, p);
  const nonArmFinal = new Map(); for (const id of PART_IDS) if (!isArmId(id)) for (const [k, p] of P[id].shown) nonArmFinal.set(k, p);
  const raised = raisedPicture(nonArmFinal, rot, cap);
  return { P, Ps, pxv, rest, rep, lim, E, ER, S, tdy, baseBody, raised, rot, cap, nonArmFinal, handEnd, pivot, wTop, wElbow, wHand, Bd, thighTop };
}

const todayMap = (b) => { const m = new Map(); for (let k = 0; k < CW * CH; k++) { const x = k % CW, y = (k / CW) | 0, i = ((b.cy * CH + y) * im.w + b.cx * CW + x) * 4; if (im.data[i + 3]) m.set(k, [im.data[i], im.data[i + 1], im.data[i + 2], 255]); } return m; };
const samePx = (a, c) => (!a && !c) || (a && c && a[0] === c[0] && a[1] === c[1] && a[2] === c[2]);
const openCount = (shown, seam, tag, skip) => {
  const all = new Map([...seam, ...shown]); let n = 0;
  for (const [k, p] of all) { if (isInkPx(p)) continue; const x = k % CW, y = (k / CW) | 0; for (const [dx, dy] of N4) { const nx = x + dx, ny = y + dy; if (skip && skip(nx, ny)) continue; if (nx < 0 || ny < 0 || nx >= CW || ny >= CH || !all.has(ny * CW + nx)) { n++; break; } } }
  return n;
};
let TRIAL = null; // the approved trial atlas (arms/out/arms.png), read when it exists
const trialAtlas = () => { if (TRIAL === null) { const f = path.join(ROOT, 'docs/moodboard/body-comp/arms/out/arms.png'); TRIAL = fs.existsSync(f) ? decode(fs.readFileSync(f)) : false; } return TRIAL; };

function rulesChecks(b, res, base) {
  const { P, Ps, rest, rep, lim, handEnd, pivot } = res, Rl = RULES, c = {}, tdy = todayMap(b);
  // R-2: px differ from today
  const diff = [], outline = [];
  const keys = new Set([...rest.keys(), ...tdy.keys()]);
  for (const k of keys) { const a = rest.get(k), t = tdy.get(k); if (!samePx(a, t)) { diff.push(k); if (!a !== !t) outline.push(k); } }
  const byRows = { '34-45': 0, '46-58': 0, '59-75': 0, '76-86': 0, other: 0 }, outRows = { '34-45': 0, '46-58': 0, '59-75': 0, '76-86': 0, other: 0 };
  const band = (y) => (y >= 34 && y <= 45 ? '34-45' : y >= 46 && y <= 58 ? '46-58' : y >= 59 && y <= 75 ? '59-75' : y >= 76 && y <= 86 ? '76-86' : 'other');
  for (const k of diff) byRows[band((k / CW) | 0)]++; for (const k of outline) outRows[band((k / CW) | 0)]++;
  const w0 = rep.arm.w0, lim0 = Rl.limits.find((l) => w0 <= l.maxW0), ex = Rl.limitExceptions[b.name] || {};
  const behind = rep.hangs ? rep.clippedPx : 0; // a hanging arm cut off behind the belly: the px it hides count against today's arm, not against the limit
  const limAll = (ex.all || lim0.all) + behind, limOut = (ex.outline || lim0.outline) + behind;
  let fixedRows = 0; for (const k of diff) { const y = (k / CW) | 0; if (Rl.rowsMustBeSame.some(([a, z]) => y >= a && y <= z)) fixedRows++; }
  c.R2 = { ok: diff.length <= limAll && outline.length <= limOut && fixedRows === 0, differ: diff.length, limit: limAll, outline: outline.length, outlineLimit: limOut, byRows, outlineByRows: outRows, rowsOutsideArea: fixedRows, w0 };
  // R-3: symmetry
  let asym = 0;
  for (const id of ['torso', 'shorts']) { const xs = new Set(); for (const [k, p] of P[id].shown) if (!isInkPx(p) && ((k / CW) | 0) >= 34 && ((k / CW) | 0) <= 83) xs.add(k); for (const k of xs) if (!xs.has(mirrorK(k))) asym++; }
  let armAsym = 0; for (const kd of ARM_KINDS) { const L = P[kd + 'L'].shown, R = P[kd + 'R'].shown, low = (k) => ((k / CW) | 0) >= Rl.armTop; for (const [k, p] of L) if (low(k) && !samePx(p, R.get(mirrorK(k)))) armAsym++; for (const k of R.keys()) if (low(k) && !L.has(mirrorK(k))) armAsym++; const SL = Ps[kd + 'L'].shown, SR = Ps[kd + 'R'].shown; for (const [k, p] of SL) if (!samePx(p, SR.get(mirrorK(k)))) armAsym++; }
  for (const [k, p] of P.capL.seam) if (!samePx(p, P.capR.seam.get(mirrorK(k)))) armAsym++;
  c.R3 = { ok: asym === 0 && armAsym === 0, cloth: asym, arms: armAsym };
  // R-4: closed outlines
  const open = {};
  const pxi = Math.floor(res.pxv);
  for (const id of PART_IDS_R) { if (id === 'head') continue; const n = openCount(P[id].shown, P[id].seam, b.name + ' ' + id, id === 'capL' ? (nx) => nx < pxi : id === 'capR' ? (nx) => nx > 103 - pxi : null); if (n) open[id] = n; }
  const openS = {}; for (const id of Object.keys(Ps)) { const n = openCount(Ps[id].shown, Ps[id].seam, b.name + ' ' + id + ' straight'); if (n) openS[id + ' straight'] = n; }
  c.R4 = { ok: !Object.keys(open).length && !Object.keys(openS).length, open: { ...open, ...openS }, headOpen: openCount(P.head.shown, P.head.seam) };
  // R-5: the arm never covers cloth
  let cover = 0; for (const s of ['L', 'R']) for (const kd of ARM_KINDS) for (const k of P[kd + s].shown.keys()) { for (const id of ['torso', 'shorts']) { const q = P[id].shown.get(k); if (q && !isInkPx(q)) cover++; } }
  c.R5 = { ok: cover === 0, px: cover };
  // R-6: gaps (from the rest picture)
  const armL = new Map(); for (const kd of ARM_KINDS) for (const [k, p] of P[kd + 'L'].shown) armL.set(k, p);
  const gaps = {}, bad = [], todayGaps = {}; let maxGap = 0, todayMax = 0;
  const todayArm = new Map(); for (const kd of ARM_KINDS) for (const [k, p] of base[kd + 'L'].shown) todayArm.set(k, p);
  const limT = (y) => { const t = rowXs(base.torso.shown, y), s = rowXs(base.shorts.shown, y); let m = Infinity; if (t.length) m = Math.min(m, Math.min(...t) - 1, 103 - Math.max(...t) - 1); if (s.length) m = Math.min(m, Math.min(...s) - 1); return m; };
  for (let y = Rl.armTop + 1; y <= 83; y++) {
    const xs = rowXs(armL, y, true), l = lim(y); if (!xs.length || l === Infinity) continue;
    const g = l - Math.max(...xs); gaps[y] = g; maxGap = Math.max(maxGap, g); if (g >= 1 && g <= 2) bad.push(y);
    const xt = rowXs(todayArm, y), lt = limT(y); if (xt.length && lt !== Infinity) { todayGaps[y] = lt - Math.max(...xt); todayMax = Math.max(todayMax, todayGaps[y]); }
  }
  const pockets = []; { let run = []; for (let y = Rl.armTop + 1; y <= 83; y++) { const g = gaps[y]; if (g !== undefined && g >= 3) run.push(y); else { if (run.length && run.length < Rl.pocketRows && g === 0 && gaps[run[0] - 1] === 0) pockets.push([run[0], run[run.length - 1], Math.max(...run.map((q) => gaps[q]))]); run = []; } } }
  const gapRows = Object.entries(gaps).filter(([, g]) => g > 0).map(([y, g]) => y + ':' + g).join(' ');
  c.R6 = { ok: (rep.hangs || bad.length === 0) && maxGap <= Rl.maxGap, hangs: rep.hangs, gapRows, rowsWithGap1or2: bad, widestGap: maxGap, todayWidestGap: todayMax, pockets, gaps };
  // R-7: pose
  const I = rep.I; let foreBad = 0; for (let y = Rl.elbow + 2; y <= 83; y++) if (Math.abs(I[y] - I[y - 2]) > 1) foreBad++;
  const O = {}; for (let y = Rl.armTop; y <= handEnd; y++) { const xs = rowXs(armL, y, true); if (xs.length) O[y] = Math.min(...xs); }
  let outerBad = 0, ticks = 0; const tickRows = []; for (let y = pivot + 1; y < handEnd; y++) if (Math.abs(O[y] - O[y - 1]) > 1) outerBad++; for (let y = pivot + 1; y < handEnd - 1; y++) if (O[y - 1] === O[y + 1] && O[y] !== O[y - 1]) { ticks++; tickRows.push(y); }
  const planned = [...rep.arm.taperRows, Rl.wrist], plannedTicks = tickRows.filter((y) => planned.some((r) => y === r || y === r - 1)), freeTicks = ticks - plannedTicks.length; // a tick next to a taper row or the wrist is the rule's own 1 px step (the approved M30 has them): reported, not failed
  c.R7 = { ok: rep.t <= Rl.tMax && foreBad === 0 && outerBad === 0 && freeTicks === 0, t: rep.t, foreRowsOver: foreBad, outerStepsOver1: outerBad, outerTicks: freeTicks, plannedTicks: plannedTicks.length, tickRows, taperRows: rep.arm.taperRows, outerAt: Object.fromEntries(tickRows.flatMap((y) => [y - 1, y, y + 1]).map((y) => [y, O[y]])) };
  // R-8: hem
  const thighEdge = (s) => { const xs = []; for (let y = 84; y <= 87; y++) xs.push(...rowXs(P['thigh' + s].shown, y)); return s === 'L' ? Math.min(...xs) : Math.max(...xs); };
  const shortsRowsNI = [...P.shorts.shown].filter(([, p]) => !isInkPx(p)).map(([k]) => (k / CW) | 0), ls = Math.max(...shortsRowsNI), sx = rowXs(P.shorts.shown, ls);
  const tl = thighEdge('L'), tr = thighEdge('R'), hemOkL = Math.min(...sx) <= tl, hemOkR = Math.max(...sx) >= 103 - tl; // the right thigh is measured as the mirror of the left (today's right thigh can be 1 px wider: reported, not checked)
  let thChanged = 0; for (const s of ['L', 'R']) for (const [k, p] of base['thigh' + s].shown) if (!samePx(P['thigh' + s].shown.get(k), p)) thChanged++;
  c.R8 = { ok: hemOkL && hemOkR && thChanged === 0, hemLeft: Math.min(...sx), thighLeft: tl, hemRight: Math.max(...sx), thighRight: tr, rightThighOutPx: Math.max(0, tr - Math.max(...sx)), thighPxChanged: thChanged, slopePer2Rows: rep.hem.slopePer2Rows, steep: rep.hem.slopePer2Rows > 1 };
  // R-9: raised arms
  const rz = res.raised, M = 28, W2 = CW + 2 * M, H2 = CH + M, key = (x, y) => (y) * W2 + x + M;
  const occ = new Uint8Array(W2 * (H2 + 1)); for (const k of rz.keys()) { const [x, y] = k.split(',').map(Number); if (x >= -M && x < CW + M && y >= 0 && y <= H2) occ[key(x, y)] = 1; }
  const has = (x, y) => x >= -M && x < CW + M && y >= 0 && y <= H2 && occ[key(x, y)];
  let touch = 0; for (const [k, p] of rz) { const [x, y] = k.split(',').map(Number); if (isInkPx(p) || y < 34 || y > 90) continue; for (const [dx, dy] of N4) if (!has(x + dx, y + dy)) { touch++; break; } }
  const seen = new Uint8Array(W2 * (H2 + 1)), st = [[-M, 0]]; while (st.length) { const [x, y] = st.pop(); if (x < -M || x >= CW + M || y < 0 || y > H2 || seen[key(x, y)] || occ[key(x, y)]) continue; seen[key(x, y)] = 1; st.push([x + 1, y], [x - 1, y], [x, y + 1], [x, y - 1]); }
  let pocket = 0; for (let y = 34; y <= 100; y++) for (let x = -M; x < CW + M; x++) if (!occ[key(x, y)] && !seen[key(x, y)]) { pocket++; }
  const headKeys = new Set(P.head.shown.keys()); let capHead = 0; for (const [kk] of res.cap) { const [x, y] = kk.split(',').map(Number); if (x >= 0 && x < CW && headKeys.has(K(x, y))) capHead++; }
  let topRow = Infinity; for (const m of [res.rot, res.cap]) for (const kk of m.keys()) topRow = Math.min(topRow, +kk.split(',')[1]);
  c.R9 = { ok: touch === 0 && pocket === 0 && capHead === 0 && topRow >= Rl.armTop, pixelsTouchingEmpty: touch, closedPocketPx: pocket, capOnHead: capHead, armTopRow: topRow };
  // R-10: widths
  const wRow = (id, a, z) => med2(range2(a, z).map((y) => rowXs(P[id].shown, y).length));
  c.R10 = { ok: rep.arm.wTop >= Rl.wFloor && res.wHand <= res.wElbow, wTop: rep.arm.wTop, widthsNow: { upper: wRow('upperL', 40, 50), fore: wRow('foreL', 60, 67), hand: wRow('handL', 76, 82) }, widthsToday: { upper: wRowB(base.upperL, 40, 50), fore: wRowB(base.foreL, 60, 67), hand: wRowB(base.handL, 76, 82) } };
  // R-12
  const lastArmRow = Math.max(...[...armL.keys()].map((k) => (k / CW) | 0));
  c.R12 = { ok: lastArmRow === handEnd, handEnd: lastArmRow, today: handEnd };
  // R-11: the approved trial (M30, F30)
  c.R11 = trialCompare(b, res);
  return c;
}
const range2 = (a, z) => { const o = []; for (let y = a; y <= z; y++) o.push(y); return o; };
const med2 = (a) => { const s = [...a].sort((p, q) => p - q); return s.length ? s[s.length >> 1] : 0; };
const wRowB = (part, a, z) => med2(range2(a, z).map((y) => rowXs(part.shown, y).length));

function trialCompare(b, res) {
  const at = trialAtlas(), row = { M30: 0, F30: 1 }[b.name]; if (!at || row === undefined) return { ok: true, skipped: true };
  const AW = 160, MX = 28, cell = (view, x, y) => { const X = view * AW + MX + x, Y = row * CH + y; if (X < view * AW || X >= (view + 1) * AW || y < 0 || y >= CH) return null; const i = (Y * at.w + X) * 4; return at.data[i + 3] ? [at.data[i], at.data[i + 1]] : null; };
  const cmp = (mine, view, x0, x1, yEnd = CH - 1) => {
    let occ = 0, ink = 0, shade = 0, shadeRows = new Set();
    for (let y = RULES.armTop; y <= yEnd; y++) for (let x = x0; x < x1; x++) { // rows 0-33 are today's (R-2); the trial dropped 2-3 px of shoulder ink there
      const a = mine(x, y), t = cell(view, x, y); if (!a !== !t) { occ++; continue; } if (!a) continue;
      const ai = a[0] === 0 && a[1] === 0, ti = t[0] === 0 && t[1] === 0; if (ai !== ti) ink++; else if (!ai && (a[0] !== t[0] || a[1] !== t[1])) { shade++; shadeRows.add(y); }
    }
    return { occupancy: occ, ink, shade, shadeRows: [...shadeRows].sort((p, q) => p - q) };
  };
  const rest = cmp((x, y) => { const p = res.rest.get(K(x, y)); return p ? p : null; }, 0, 0, CW, res.rep.hangs ? 0 : res.rep.widestBellyRow); // owner change after the first look: below the widest belly row the arm never steps out, so the rest view is compared down to that row only
  const rz = res.raised, raised = cmp((x, y) => rz.get(x + ',' + y) || null, 1, -MX, CW + MX);
  return { ok: rest.occupancy === 0 && rest.ink === 0 && raised.occupancy === 0 && raised.ink === 0, rest, raised };
}

/* ---------- output files ---------- */
/** An item is one stored picture: a part at rest, or (variant 'straight') an arm part as stored for the other poses. */
const itemsOfSplit = (parts) => PART_IDS.map((id) => ({ key: id, id, variant: 'rest', shown: parts[id].shown, seam: parts[id].seam, pivot: parts[id].pivot, parent: parts[id].parent, z: parts[id].z }));
const itemsOfRules = (res) => [
  ...PART_IDS_R.map((id) => ({ key: id, id, variant: 'rest', shown: res.P[id].shown, seam: res.P[id].seam, pivot: res.P[id].pivot, parent: res.P[id].parent, z: res.P[id].z })),
  ...Object.keys(res.Ps).map((id) => ({ key: id + ':straight', id, variant: 'straight', shown: res.Ps[id].shown, seam: res.Ps[id].seam, pivot: res.Ps[id].pivot })),
];
function layout(done) {
  // shelf packing of every item's box (shown + seam) into parts.png
  const W = 1024, rects = []; let x = 0, y = 0, rowH = 0;
  for (const { b, items } of done) for (const it of items) {
    const keys = [...it.shown.keys(), ...it.seam.keys()];
    const xs = keys.map((k) => k % CW), ys = keys.map((k) => (k / CW) | 0);
    const x0 = Math.min(...xs), y0 = Math.min(...ys), w = Math.max(...xs) - x0 + 1, h = Math.max(...ys) - y0 + 1;
    if (x + w > W) { x = 0; y += rowH + 1; rowH = 0; }
    rects.push({ body: b.name, key: it.key, x0, y0, w, h, rx: x, ry: y });
    x += w + 1; rowH = Math.max(rowH, h);
  }
  return { W, H: y + rowH, rects };
}
function write(done) {
  const { W, H, rects } = layout(done), img = new Uint8Array(W * H * 4);
  const rectOf = {}; for (const r of rects) rectOf[r.body + '/' + r.key] = r;
  for (const { b, items } of done) for (const it of items) {
    const r = rectOf[b.name + '/' + it.key];
    for (const [m, a] of [[it.seam, 128], [it.shown, 255]]) for (const [k, p] of m) {
      const x = k % CW, y = (k / CW) | 0, i = ((r.ry + y - r.y0) * W + r.rx + x - r.x0) * 4;
      img[i] = p[0]; img[i + 1] = p[1]; img[i + 2] = p[2]; img[i + 3] = a;
    }
  }
  const buf = png(W, H, (x, y) => { const i = (y * W + x) * 4; return [img[i], img[i + 1], img[i + 2], img[i + 3]]; });
  const json = { cell: { w: CW, h: CH }, atlas: { w: W, h: H }, order: Z_ORDER, parts: PART_IDS, bodies: {} };
  if (done.some((d) => d.rest) && !IS_NEW) { json.orderRules = Z_ORDER_RULES; json.partsRules = PART_IDS_R; }
  for (const { b, items, rest, hidden } of done) {
    const o = { cell: [b.cx, b.cy], sex: b.sex, fat: b.fat, muscle: b.muscle, pivots: {}, parts: [] };
    if (rest) o.rest = rest;
    if (hidden) o.hidden = hidden;
    for (const it of items) {
      const r = rectOf[b.name + '/' + it.key], e = { id: it.id, w: r.w, h: r.h, x0: r.x0, y0: r.y0, rect: { x: r.rx, y: r.ry, w: r.w, h: r.h }, pivot: it.pivot, parent: it.parent, z: it.z, shown: it.shown.size, seam: it.seam.size };
      if (it.variant === 'straight') { const pe = o.parts.find((q) => q.id === it.id); pe.straight = { x0: r.x0, y0: r.y0, w: r.w, h: r.h, rect: e.rect, pivot: it.pivot, shown: e.shown, seam: e.seam }; continue; }
      if (it.pivot) o.pivots[it.id] = it.pivot;
      o.parts.push(e);
    }
    json.bodies[b.name] = o;
  }
  return { buf, json, W, H };
}

/* P1 + P6 from the written files: put the parts together again */
const DEC_CACHE = new WeakMap(); // the same parts.png buffer is read back once per body: decode it once
const decodeOnce = (buf) => { let d = DEC_CACHE.get(buf); if (!d) { d = decode(buf); DEC_CACHE.set(buf, d); } return d; };
function roundTrip(buf, json, name) {
  const dec = decodeOnce(buf), b = json.bodies[name], out = new Map();
  for (const p of [...b.parts].sort((a, c) => a.z - c.z)) for (let y = 0; y < p.rect.h; y++) for (let x = 0; x < p.rect.w; x++) {
    const i = ((p.rect.y + y) * dec.w + p.rect.x + x) * 4; if (dec.data[i + 3] !== 255) continue;
    out.set((p.y0 + y) * CW + p.x0 + x, [dec.data[i], dec.data[i + 1], dec.data[i + 2], 255]);
  }
  return out;
}
function rectChecks(buf, json, name) {
  const dec = decodeOnce(buf), b = json.bodies[name], bad = [];
  for (const p of b.parts) {
    for (const [r, shown, seam, id] of [[p.rect, p.shown, p.seam, p.id], ...(p.straight ? [[p.straight.rect, p.straight.shown, p.straight.seam, p.id + ' straight']] : [])]) {
      if (r.x < 0 || r.y < 0 || r.x + r.w > dec.w || r.y + r.h > dec.h) { bad.push(id + ': rect outside'); continue; }
      let s = 0, g = 0; for (let y = 0; y < r.h; y++) for (let x = 0; x < r.w; x++) { const a = dec.data[((r.y + y) * dec.w + r.x + x) * 4 + 3]; if (a === 255) s++; else if (a === 128) g++; }
      if (s !== shown || g !== seam) bad.push(`${id}: counts ${s}/${g} vs ${shown}/${seam}`);
    }
  }
  return bad;
}
function restAtlas(done) { // rest.png: the new rest picture of every done body, same cells as grid/today/body.png
  const img = new Uint8Array(im.w * im.h * 4);
  for (const { b, rest } of done) if (rest) for (const [k, p] of rest) { const x = k % CW, y = (k / CW) | 0, i = ((b.cy * CH + y) * im.w + b.cx * CW + x) * 4; img[i] = p[0]; img[i + 1] = p[1]; img[i + 2] = p[2]; img[i + 3] = 255; }
  return png(im.w, im.h, (x, y) => { const i = (y * im.w + x) * 4; return [img[i], img[i + 1], img[i + 2], img[i + 3]]; });
}

/* ---------- NEW bodies (--src new --split --hidden): hidden pixels, pivots, caps. Plan: docs/moodboard/body-comp/NEW-PLAN.md, Step N1 ---------- */
const kindZ = (id) => Z_ORDER_RULES.indexOf(id.startsWith('cap') ? 'cap' : kindOf(id));
/** N-6 touching pixels: non-ink pixels (rows 34-90) of a raised picture with an empty 4-neighbour. Returns [x, y, dx, dy]. */
function touchingOf(raised, M) {
  const W2 = CW + 2 * M, H2 = CH + M, key = (x, y) => y * W2 + x + M, occ = new Uint8Array(W2 * (H2 + 1));
  for (const k of raised.keys()) { const [x, y] = k.split(',').map(Number); if (x >= -M && x < CW + M && y >= 0 && y <= H2) occ[key(x, y)] = 1; }
  const has = (x, y) => x >= -M && x < CW + M && y >= 0 && y <= H2 && occ[key(x, y)], out = [];
  for (const [k, p] of raised) { const [x, y] = k.split(',').map(Number); if (isInkPx(p) || y < 34 || y > 90) continue; for (const [dx, dy] of N4) if (!has(x + dx, y + dy)) { out.push([x, y, dx, dy]); break; } }
  return out;
}
function hiddenStage(b, base) {
  const ent = BODIES[b.name], Rn = RULES_NEW, M = Rn.raiseMargin, P = {}, rep = {};
  for (const id of PART_IDS) P[id] = { id, shown: cpMap(base[id].shown), seam: new Map(), pivot: null, parent: base[id].parent };
  const owner = new Map(); for (const id of PART_IDS) for (const k of base[id].shown.keys()) owner.set(k, id);
  /* arm numbers */
  const armTop = Math.min(...[...P.upperL.shown.keys()].map((k) => (k / CW) | 0));
  const wTop = median(range2(...Rn.w0Rows).map((y) => rowXs(P.upperL.shown, y).length));
  const pivotRow = Math.max(Rn.pivotMin, armTop + Math.ceil((wTop + 2) / 2));
  rep.armTop = armTop; rep.wTop = wTop; rep.pivotRow = pivotRow;
  /* the other seams: S1-S3 and closing ink on every open side (the shown pixels are not touched) */
  seamsFrom(P, PART_IDS.filter((id) => id !== 'head'), JOINTS, true, true);
  seamsFrom(P, ['head'], [], false);
  /* hem: the shorts' hem is at least as wide as the thigh (owner, 2026-12-05: at rest too) */
  const lastShorts = Math.max(...[...P.shorts.shown].filter(([, p]) => !isInkPx(p)).map(([k]) => (k / CW) | 0));
  const sEdge = (y) => { const xs = rowXs(P.shorts.shown, y); return xs.length ? Math.min(...xs) : Infinity; };
  let Tg = Infinity; for (let y = 86; y <= 87; y++) for (const x of rowXs(P.thighL.shown, y)) if (x <= MID) Tg = Math.min(Tg, x);
  const Sl = sEdge(lastShorts), dAuto = Math.max(0, Sl - Tg), d = ent.hem !== null ? ent.hem : dAuto;
  rep.hem = d; rep.hemAuto = dAuto; rep.lastShorts = lastShorts; rep.thighEdge = Tg; rep.shortsEdgeBefore = Sl;
  const flare = new Map(), flareShown = new Set(); // flare: every added pixel; flareShown: those that show at rest (nothing in front of them)
  if (d > 0) {
    const n0 = ent.hip ? clamp(Rn.hipRowsPerPx * d, Rn.hipClamp[0], Rn.hipClamp[1]) : clamp(Rn.hemRowsPerPx * d, Rn.hemClamp[0], Rn.hemClamp[1]); let y0 = lastShorts - n0; while (sEdge(y0) === Infinity) y0++;
    const n = lastShorts - y0, S0b = sEdge(y0), target = Sl - d;
    for (let y = y0 + 1; y <= lastShorts; y++) {
      const S0 = sEdge(y), e = Math.min(S0, Math.round(S0b + (target - S0b) * (y - y0) / n));
      for (let x = e; x < S0; x++) for (const [kx, sx] of [[x, S0], [103 - x, 103 - S0]]) flare.set(K(kx, y), cp(P.shorts.shown.get(K(sx, y))));
    }
    rep.hemRows = n; rep.hemPx = flare.size;
    for (const k of flare.keys()) { const o = owner.get(k); if (!o || kindZ(o) < kindZ('shorts')) flareShown.add(k); } // empty, or a part behind the shorts
    for (const [k, p] of flare) { if (flareShown.has(k)) P.shorts.shown.set(k, cp(p)); else P.shorts.seam.set(k, cp(p)); } // behind an arm, torso or head: hidden
  } else { rep.hemRows = 0; rep.hemPx = 0; }
  rep.hemRestPx = flareShown.size;
  rep.hip = !!ent.hip;
  { const Q = P.shorts, has = (k) => Q.shown.has(k) || Q.seam.has(k), add = []; // the flare gets its closing ink too
    for (const [k, p] of [...Q.shown, ...Q.seam]) { if (isInkPx(p)) continue; const x = k % CW, y = (k / CW) | 0; for (const [dx, dy] of N4) { const nx = x + dx, ny = y + dy; if (nx < 0 || ny < 0 || nx >= CW || ny >= CH) continue; const nk = ny * CW + nx; if (!has(nk)) add.push(nk); } }
    for (const k of add) Q.seam.set(k, cp(INK_RGBA)); }
  /* waist rule (owner, after N1.1): the side edge of torso + shorts (+ the hip flare) widens smoothly, at most 1 px per 2.5 rows, never steps back in. Only hidden pixels are added (a pixel that would show at rest is skipped and counted), copies of the edge pixel (outline ink). Measured for every body; changes the parts only with waist: true. */
  { const W0 = ent.waistFrom || Rn.waistRows[0], W1 = Rn.waistRows[1], WRPP = ent.waistRowsPerPx || Rn.waistRowsPerPx, isIn = (m, y) => rowXs(m, y).filter((x) => x <= MID);
    const E = {}; for (let y = W0; y <= W1; y++) { const xs = [...isIn(P.torso.shown, y), ...isIn(P.shorts.shown, y), ...[...flare.keys()].filter((k) => ((k / CW) | 0) === y && (k % CW) <= MID).map((k) => k % CW)]; if (xs.length) E[y] = Math.min(...xs); }
    const T = {}; let run = Infinity; for (let y = W0; y <= W1; y++) { if (E[y] === undefined) continue; let t = E[y]; for (let y2 = y; y2 <= W1; y2++) if (E[y2] !== undefined) t = Math.min(t, E[y2] + Math.round((y2 - y) / WRPP)); run = Math.min(run, t); T[y] = run; }
    let drop = 0, dropRow = 0; for (let y = W0 + 1; y <= W1; y++) if (E[y] !== undefined && E[y - 1] !== undefined && E[y - 1] - E[y] > drop) { drop = E[y - 1] - E[y]; dropRow = y; }
    let need = 0; for (const y of Object.keys(T)) need += Math.max(0, E[y] - T[y]);
    rep.waistNeed = need; rep.waistDrop = drop; rep.waistDropRow = dropRow; rep.waistAdded = 0; rep.waistRest = 0; rep.waistWant = []; rep.waistSkipped = 0;
    if (ent.waist === 'rest') { /* the line shows at rest: the new edge px are outline ink, the px between the new edge and the old edge are cloth, the old edge ink and any ink that ends up inside the body become cloth. Every changed px is in flare (the N-1 allow list). */
      const part = (y) => (P.torso.shown.has(K(E[y], y)) ? 'torso' : 'shorts'), body = (k) => P.torso.shown.has(k) || P.shorts.shown.has(k), partOf = (k) => (P.torso.shown.has(k) ? 'torso' : P.shorts.shown.has(k) ? 'shorts' : null);
      const cloth = (y, x0) => { for (let x = x0 + 1; x < x0 + 8; x++) { const p = P.torso.shown.get(K(x, y)) || P.shorts.shown.get(K(x, y)); if (p && !isInkPx(p)) return p; } return null; };
      const setPx = (pt, k, p) => { for (const kk of [k, mirrorK(k)]) { P[pt].seam.delete(kk); P[pt].shown.set(kk, cp(p)); flare.set(kk, cp(p)); flareShown.add(kk); rep.waistRest++; } };
      const todo = []; for (const ys of Object.keys(T)) { const y = +ys; if (T[y] >= E[y]) continue; const pt = part(y), c = cloth(y, E[y]); if (!c) continue;
        for (let x = T[y]; x < E[y]; x++) { rep.waistWant.push([x, y]); todo.push([pt, K(x, y), x === T[y] ? INK_RGBA : c]); }
        if (isInkPx((P[pt].shown.get(K(E[y], y)) || [0, 0, 0, 0]))) todo.push([pt, K(E[y], y), c]); }
      const have = new Set(); for (const [pt, k, p] of todo) { if (have.has(k)) continue; have.add(k); if (P[pt].seam.has(k)) P[pt].seam.delete(k); setPx(pt, k, p); rep.waistAdded++; }
      for (let y = W0; y <= W1; y++) for (let x = (T[y] === undefined ? 99 : T[y]) + 1; x <= MID; x++) { const k = K(x, y), pt = partOf(k); if (!pt || !isInkPx(P[pt].shown.get(k))) continue; if (x > E[y] + 3) break; if (N4.every(([dx, dy]) => body(K(x + dx, y + dy))) && cloth(y, x)) { setPx(pt, k, cloth(y, x)); rep.waistAdded++; } }
    }
    if (ent.waist === 'rest') for (const id of ['torso', 'shorts']) { const Q = P[id], has = (k) => Q.shown.has(k) || Q.seam.has(k), add = []; // closing ink for the new edge
      for (const [k, p] of [...Q.shown, ...Q.seam]) { if (isInkPx(p)) continue; const x = k % CW, y = (k / CW) | 0; for (const [dx, dy] of N4) { const nx = x + dx, ny = y + dy; if (nx < 0 || ny < 0 || nx >= CW || ny >= CH) continue; const nk = ny * CW + nx; if (!has(nk)) add.push(nk); } }
      for (const k of add) Q.seam.set(k, cp(INK_RGBA)); }
    if (ent.waist && ent.waist !== 'rest') for (const ys of Object.keys(T)) { const y = +ys; if (T[y] >= E[y]) continue;
      for (let x = T[y]; x < E[y]; x++) rep.waistWant.push([x, y]); const ek = K(E[y], y), part = P.torso.shown.has(ek) ? 'torso' : 'shorts', src = P.torso.shown.has(ek) ? P.torso.shown.get(ek) : (P.shorts.shown.get(ek) || flare.get(ek));
      for (let x = T[y]; x < E[y]; x++) for (const [kx] of [[x], [103 - x]]) { const k = K(kx, y), o = owner.get(k); const vis = !o || kindZ(o) < kindZ(part); if (vis && ent.waist !== 'rest') { rep.waistSkipped++; continue; } if (P[part].shown.has(k) || P[part].seam.has(k)) continue; if (vis) { P[part].shown.set(k, cp(src)); flare.set(k, cp(src)); flareShown.add(k); rep.waistRest++; } else P[part].seam.set(k, cp(src)); rep.waistAdded++; } } }
  /* shoulder pivot: middle between the arm's outer ink column and its inner closing column in the pivot row */
  const rowAll = (id, y) => { const xs = []; for (const m of [P[id].shown, P[id].seam]) for (const k of m.keys()) if (((k / CW) | 0) === y) xs.push(k % CW); return xs; };
  const outerX = Math.min(...rowXs(P.upperL.shown, pivotRow, true)), innerX = Math.max(...rowAll('upperL', pivotRow)), pxv = (outerX + innerX) / 2, pyv = pivotRow;
  rep.pivotX = pxv; rep.pivotOuter = outerX; rep.pivotInner = innerX;
  /* notch rule (owner, after N1.1): a raised arm pixel with an empty neighbour (a one-px notch in the outer edge) gets that neighbour filled with hidden outline ink of the arm part, found by turning the empty raised pixel back to the straight arm. Mirrored. */
  rep.notchFill = [];
  { const nonArm0 = new Map(); for (const id of PART_IDS) if (!isArmId(id)) { for (const [k, p] of P[id].seam) nonArm0.set(k, p); } for (const id of PART_IDS) if (!isArmId(id)) for (const [k, p] of P[id].shown) nonArm0.set(k, p);
    const ca = Math.cos(-Math.PI / 2), sa = Math.sin(-Math.PI / 2);
    for (let it = 0; it < 8; it++) {
      const st = new Map(); for (const kd of ARM_KINDS) for (const m of [P[kd + 'L'].seam, P[kd + 'L'].shown]) for (const [k, p] of m) st.set(k, p);
      const { rot, cap } = raiseLeft(st, pxv, pyv, wTop, M), left = touchingOf(raisedPicture(nonArm0, rot, cap), M).filter((t) => t[0] < 52); let added = 0;
      for (const [x, y, dx, dy] of left) {
        const nx = x + dx, ny = y + dy, u = nx + 0.5 - (pxv + 0.5), v = ny + 0.5 - (pyv + 0.5), sx = Math.floor(u * ca - v * sa + pxv + 0.5), sy = Math.floor(u * sa + v * ca + pyv + 0.5);
        if (sx < 0 || sx >= CW || sy < 0 || sy >= CH || st.has(K(sx, sy))) continue;
        const kd = sy < Rn.elbow ? 'upper' : sy < Rn.wrist ? 'fore' : 'hand';
        P[kd + 'L'].seam.set(K(sx, sy), cp(INK_RGBA)); P[kd + 'R'].seam.set(K(103 - sx, sy), cp(INK_RGBA)); rep.notchFill.push([kd, sx, sy]); added++;
      }
      if (!added) break;
    } }
  /* caps from the raised arm (shown + hidden pixels of the three arm parts; shown wins) */
  const straight = new Map(); for (const kd of ARM_KINDS) for (const m of [P[kd + 'L'].seam, P[kd + 'L'].shown]) for (const [k, p] of m) straight.set(k, p);
  const { rot, cap } = raiseLeft(straight, pxv, pyv, wTop, M);
  const capL = new Map(); for (const [key, p] of cap) { const [x, y] = key.split(',').map(Number); if (x >= 0 && x < CW) capL.set(K(x, y), p); }
  P.capL = { id: 'capL', shown: new Map(), seam: capL, pivot: [pxv, pyv], parent: 'torso' }; P.capR = { id: 'capR', shown: new Map(), seam: mirrorMap(capL), pivot: [103 - pxv, pyv], parent: 'torso' };
  /* pivots and z */
  for (const id of PART_IDS_R) {
    const kind = id.startsWith('cap') ? 'cap' : kindOf(id), p = P[id]; p.z = Z_ORDER_RULES.indexOf(kind);
    if (kind === 'cap') continue;
    if (PIVOT_FIXED[kind]) { p.pivot = PIVOT_FIXED[kind].slice(); continue; }
    if (kind === 'upper') { p.pivot = [id === 'upperL' ? pxv : 103 - pxv, pivotRow]; continue; }
    const row = PIVOT_ROWS[kind], xs = colsOf(P, id, row); p.pivot = xs.length ? [xs[0] + (xs[xs.length - 1] - xs[0]) / 2, row] : null;
  }
  /* the pictures */
  const comp = new Map(); for (const id of [...PART_IDS_R].sort((a, c) => P[a].z - P[c].z)) for (const [k, p] of P[id].shown) comp.set(k, p);
  const nonArm = new Map(); for (const id of PART_IDS) if (!isArmId(id)) { for (const [k, p] of P[id].seam) nonArm.set(k, p); }
  for (const id of PART_IDS) if (!isArmId(id)) for (const [k, p] of P[id].shown) nonArm.set(k, p);
  const raised = raisedPicture(nonArm, rot, cap);
  const handEnd = Math.max(...[...straight.keys()].map((k) => (k / CW) | 0));
  return { P, rep, comp, flare, flareShown, rot, cap, raised, pxv, pyv, wTop, armTop, pivotRow, M, handEnd, straight, nonArm };
}
const pivotProblems = (P) => {
  const bad = [];
  for (const id of PART_IDS) {
    const p = P[id]; if (!p.pivot) { bad.push(id + ': no pivot'); continue; }
    const ks = [...p.shown.keys()], rows = ks.map((k) => (k / CW) | 0), r0 = Math.min(...rows), r1 = Math.max(...rows), xs = ks.filter((k) => ((k / CW) | 0) === p.pivot[1]).map((k) => k % CW);
    if (p.pivot[1] < r0 || p.pivot[1] > r1) bad.push(`${id}: pivot row ${p.pivot[1]} outside rows ${r0}-${r1}`);
    else if (!xs.length || p.pivot[0] < Math.min(...xs) || p.pivot[0] > Math.max(...xs)) bad.push(`${id}: pivot x ${p.pivot[0]} outside the part in row ${p.pivot[1]}`);
  }
  return bad;
};
function hiddenChecks(b, o) {
  const { h, c } = o, { P, rep } = h, Rn = RULES_NEW, M = h.M, n = {}, newPic = todayMap(b); // todayMap reads the source picture = the NEW picture here
  /* N-1 rest: the shown pixels in z order = the NEW picture; only the hem flare may differ */
  const diff = []; for (const k of new Set([...h.comp.keys(), ...newPic.keys()])) if (!samePx(h.comp.get(k), newPic.get(k))) diff.push(k);
  const outside = diff.filter((k) => !h.flare.has(k));
  n.N1 = { ok: outside.length === 0, neckPx: (NECK_PX[b.name] || []).length, jawPx: JAW_PX[b.name] || 0, differ: outside.length, hemPxChangedAtRest: diff.length - outside.length, restChanged: diff.filter((k) => h.flare.has(k)).map((k) => [k % CW, (k / CW) | 0]), fromFiles: null };
  /* N-2 split */
  const pieces = {}; for (const id of PART_IDS) { const k = countComponents(new Set(P[id].shown.keys())); if (k !== 1) pieces[id] = k; }
  const open = {}, pxi = Math.floor(h.pxv);
  for (const id of PART_IDS_R) { const k = openCount(P[id].shown, P[id].seam, '', id === 'capL' ? (nx) => nx < pxi : id === 'capR' ? (nx) => nx > 103 - pxi : null); if (k) open[id] = k; }
  const pp = pivotProblems(P);
  n.N2 = { ok: c.P2.ok && !Object.keys(pieces).length && !Object.keys(open).length && !pp.length, P2: c.P2.ok, P3pieces: pieces, P4open: open, headOpen: open.head || 0, P5: pp, P6: null };
  /* N-3 symmetry */
  const shape = {}; let asym = 0;
  for (const k of KINDS) { const d2 = c.P7[k]; shape[k] = d2; asym += d2; }
  for (const id of ['torso', 'shorts', 'head']) { let d2 = 0; for (const k of P[id].shown.keys()) if (!P[id].shown.has(mirrorK(k))) d2++; shape[id] = d2; asym += d2; if (process.env.DBG && d2) console.log(b.name, id, [...P[id].shown.keys()].filter((k) => !P[id].shown.has(mirrorK(k))).map((k) => (k % CW) + ',' + ((k / CW) | 0)).join(' ')); }
  let capAsym = 0; for (const [k, p] of P.capL.seam) if (!samePx(p, P.capR.seam.get(mirrorK(k)))) capAsym++; for (const k of P.capR.seam.keys()) if (!P.capL.seam.has(mirrorK(k))) capAsym++;
  shape.caps = capAsym; asym += capAsym;
  n.N3 = { ok: asym === 0, shape };
  /* N-4 hand corner */
  const handRows = [...P.handL.shown.keys()].map((k) => (k / CW) | 0), last = Math.max(...handRows);
  const lastInk = [...P.handL.shown].filter(([k]) => ((k / CW) | 0) === last).every(([, p]) => isInkPx(p));
  const inn = (y) => { const xs = rowXs(P.handL.shown, y); return xs.length ? Math.max(...xs) : null; };
  const i83 = inn(83), i84 = inn(84);
  n.N4 = { ok: lastInk && (i84 === null || i84 < i83), lastRow: last, lastRowInkOnly: lastInk, inner83: i83, inner84: i84 };
  /* N-5 hem */
  const sx = rowXs(new Map([...P.shorts.shown, ...P.shorts.seam]), rep.lastShorts), shL = Math.min(...sx), shR = Math.max(...sx);
  let thChanged = 0; for (const s of ['L', 'R']) { const a = P['thigh' + s].shown, bb = o.parts['thigh' + s].shown; if (a.size !== bb.size) thChanged++; for (const [k, p] of a) if (!samePx(bb.get(k), p)) thChanged++; }
  n.N5 = { ok: shL <= rep.thighEdge && shR >= 103 - rep.thighEdge && thChanged === 0, hemLeft: shL, thighLeft: rep.thighEdge, hem: rep.hem, hemPx: rep.hemPx, hemRestPx: rep.hemRestPx, thighPxChanged: thChanged };
  /* N-6 raise 90 */
  const W2 = CW + 2 * M, H2 = CH + M, key = (x, y) => y * W2 + x + M, occ = new Uint8Array(W2 * (H2 + 1));
  for (const k of h.raised.keys()) { const [x, y] = k.split(',').map(Number); if (x >= -M && x < CW + M && y >= 0 && y <= H2) occ[key(x, y)] = 1; }
  const has = (x, y) => x >= -M && x < CW + M && y >= 0 && y <= H2 && occ[key(x, y)];
  let touch = 0; const touchList = []; for (const [k, p] of h.raised) { const [x, y] = k.split(",").map(Number); if (isInkPx(p) || y < 34 || y > 90) continue; for (const [dx, dy] of N4) if (!has(x + dx, y + dy)) { touch++; touchList.push([x, y, dx, dy]); break; } }
  const seen = new Uint8Array(W2 * (H2 + 1)), st = [[-M, 0]]; while (st.length) { const [x, y] = st.pop(); if (x < -M || x >= CW + M || y < 0 || y > H2 || seen[key(x, y)] || occ[key(x, y)]) continue; seen[key(x, y)] = 1; st.push([x + 1, y], [x - 1, y], [x, y + 1], [x, y - 1]); }
  let pocket = 0; for (let y = 34; y <= 100; y++) for (let x = -M; x < CW + M; x++) if (!occ[key(x, y)] && !seen[key(x, y)]) pocket++;
  const headKeys = new Set(P.head.shown.keys()); let capHead = 0; for (const kk of h.cap.keys()) { const [x, y] = kk.split(',').map(Number); if (x >= 0 && x < CW && headKeys.has(K(x, y))) capHead++; }
  let topRow = Infinity, minX = Infinity; for (const m of [h.rot, h.cap]) for (const kk of m.keys()) { const [x, y] = kk.split(',').map(Number); topRow = Math.min(topRow, y); minX = Math.min(minX, x); }
  n.N6 = { notchFill: rep.notchFill.length, touchPx: touchList, ok: touch === 0 && pocket === 0 && capHead === 0 && topRow >= h.armTop, pixelsTouchingEmpty: touch, closedPocketPx: pocket, capOnHead: capHead, armTopRow: topRow, raisedLeftX: minX, upTipRow: h.pyv - (h.handEnd - h.pyv) };
  /* N-8 report (the owner's old taste rules, measured, nothing acted on) */
  const wRow = (id, a, z) => median(range2(a, z).map((y) => rowXs(P[id].shown, y).length));
  const armL = new Map(); for (const kd of ARM_KINDS) for (const [k, p] of P[kd + 'L'].shown) armL.set(k, p);
  const lim = (y) => { const t = rowXs(P.torso.shown, y), s = rowXs(P.shorts.shown, y); let m = Infinity; if (t.length) m = Math.min(m, Math.min(...t) - 1); if (s.length) m = Math.min(m, Math.min(...s) - 1); return m; };
  let widest = 0, gapRows = 0, gap1 = 0; const O = {}, Ix = {};
  for (let y = 34 + 1; y <= 83; y++) { const xs = rowXs(armL, y, true); if (!xs.length) continue; O[y] = Math.min(...xs); Ix[y] = Math.max(...xs); const l = lim(y); if (l === Infinity) continue; const g = l - Ix[y]; if (g > 0) gapRows++; if (g === 1) gap1++; widest = Math.max(widest, g); }
  let ticks = 0; for (let y = 60; y < 83; y++) if (O[y - 1] !== undefined && O[y - 1] === O[y + 1] && O[y] !== O[y - 1]) ticks++;
  let outerOut = 0, innerOut = 0; for (let y = 60; y <= 83; y++) { outerOut = Math.max(outerOut, O[59] - O[y]); innerOut = Math.max(innerOut, Math.abs(Ix[y] - Ix[59])); }
  const wW = wRow('foreL', 70, 75), wH = wRow('handL', 76, 82);
  n.N8 = { widths: { top: wTopOf(P), elbow: wRow('upperL', 52, 58), wrist: wW, hand: wH }, handWiderThanWristPx: Math.max(0, wH - wW), outerStepOutPx: outerOut, innerStepPx: innerOut, gapRows, widestGap: widest, gapRows1px: gap1, outerTicks: ticks, thighWiderThanHemPx: rep.hemAuto };
  return n;
}
const wTopOf = (P) => median(range2(...RULES_NEW.w0Rows).map((y) => rowXs(P.upperL.shown, y).length));

function raisedAtlas(done) { // raised.png: the raised picture of every written body, (CW + 2 M) wide, CH high, one body under the other
  const M = RULES_NEW.raiseMargin, W = CW + 2 * M, H = done.length * CH, img = new Uint8Array(W * H * 4), at = {};
  done.forEach(({ b, h }, i) => { at[b.name] = { x: 0, y: i * CH, w: W, h: CH, m: M }; for (const [key, p] of h.raised) { const [x, y] = key.split(',').map(Number); if (y < 0 || y >= CH || x < -M || x >= CW + M) continue; const j = ((i * CH + y) * W + x + M) * 4; img[j] = p[0]; img[j + 1] = p[1]; img[j + 2] = p[2]; img[j + 3] = 255; } });
  return { buf: png(W, H, (x, y) => { const j = (y * W + x) * 4; return [img[j], img[j + 1], img[j + 2], img[j + 3]]; }), at };
}

function restAtlasNew(ds) { // rest.png: the NEW source picture with the cells of the written bodies replaced by their rest composite (h.comp: waist line / hem flare); same size and format as body.png
  const img = Uint8Array.from(im.data);
  for (const { b, h } of ds) for (let y = 0; y < CH; y++) for (let x = 0; x < CW; x++) { const i = ((b.cy * CH + y) * im.w + b.cx * CW + x) * 4, p = h.comp.get(y * CW + x); if (p) { img[i] = p[0]; img[i + 1] = p[1]; img[i + 2] = p[2]; img[i + 3] = 255; } else { img[i] = img[i + 1] = img[i + 2] = img[i + 3] = 0; } }
  return png(im.w, im.h, (x, y) => { const i = (y * im.w + x) * 4; return [img[i], img[i + 1], img[i + 2], img[i + 3]]; });
}
function hiddenRun() {
  const all = bodyList.map((b) => { const L = label(b), parts = build(b, L), c = checks(b, L, parts), o = { b, L, parts, c }; o.h = hiddenStage(b, parts); o.n = hiddenChecks(b, o); return o; });
  const ds = all.filter((o) => BODIES[o.b.name].split && BODIES[o.b.name].hidden);
  const done = ds.map((o) => ({ b: o.b, h: o.h, items: PART_IDS_R.map((id) => ({ key: id, id, variant: 'rest', shown: o.h.P[id].shown, seam: o.h.P[id].seam, pivot: o.h.P[id].pivot, parent: o.h.P[id].parent, z: o.h.P[id].z })), rest: true, hidden: { wTop: o.h.wTop, armTop: o.h.armTop, pivotRow: o.h.pivotRow, pivotX: o.h.pxv, hem: o.h.rep.hem, hemRows: o.h.rep.hemRows, hemPx: o.h.rep.hemPx, hemRestPx: o.h.rep.hemRestPx } }));
  const w = write(done);
  w.json.orderRules = Z_ORDER_RULES; w.json.partsRules = PART_IDS_R; w.json.frame = RULES_NEW.frameMargin;
  const ra = raisedAtlas(done); for (const d of done) w.json.bodies[d.b.name].raised = ra.at[d.b.name];
  for (const o of ds) { // from the written files
    const rt = roundTrip(w.buf, w.json, o.b.name), np = todayMap(o.b); let d2 = 0;
    for (const k of new Set([...rt.keys(), ...np.keys()])) if (!samePx(rt.get(k), np.get(k)) && !o.h.flare.has(k)) d2++;
    o.n.N1.fromFiles = d2; const bad = rectChecks(w.buf, w.json, o.b.name); o.n.N2.P6 = bad;
  }
  return { all, ds, done, w, ra, restPng: restAtlasNew(ds) };
}

function hiddenMain() {
  if (process.argv.includes('--rules')) { console.log('--rules does not work with --src new: the NEW bodies have no clean-arm rules (NEW-PLAN.md, decision 3). Use --split --hidden.'); process.exit(2); }
  if (!process.argv.includes('--split') || !process.argv.includes('--hidden')) { console.log('usage: node tools/art/lifter_fix.mjs --src new --split --hidden [--all]'); process.exit(0); }
  const r1 = hiddenRun(), r2 = hiddenRun();
  const jsonText = JSON.stringify(r1.w.json, null, 1), same = Buffer.compare(r1.w.buf, r2.w.buf) === 0 && jsonText === JSON.stringify(r2.w.json, null, 1) && Buffer.compare(r1.ra.buf, r2.ra.buf) === 0 && Buffer.compare(r1.restPng, r2.restPng) === 0;
  const listAll = process.argv.includes('--all'), checksOut = { run: { src: 'new', bodies: r1.ds.length, total: r1.all.length, deterministic: same }, bodies: {} }, hiddenOut = { run: checksOut.run, forecast: {}, bodies: {} };
  const MUSTS = ['N1', 'N2', 'N3', 'N4', 'N5', 'N6'], tally = Object.fromEntries(MUSTS.map((m) => [m, []]));
  let fail = false; const frame = { left: 0, up: 0, rowsMin: 1e9 };
  for (const o of r1.all) {
    const n = o.n, written = r1.ds.includes(o);
    if (written) { n.N1.ok = n.N1.ok && n.N1.fromFiles === 0 && same; n.N2.ok = n.N2.ok && n.N2.P6.length === 0 && same; }
    const failed = MUSTS.filter((m) => !n[m].ok); for (const m of failed) tally[m].push(o.b.name);
    if (written && failed.length) fail = true;
    frame.left = Math.max(frame.left, -n.N6.raisedLeftX); frame.rowsMin = Math.min(frame.rowsMin, n.N6.upTipRow);
    const rec = { written, mustFailed: failed, ...n, hidden: o.h.rep };
    (written ? hiddenOut.bodies : hiddenOut.forecast)[o.b.name] = rec;
    checksOut.bodies[o.b.name] = { split: written, ...o.c };
    if (written || listAll) {
      const mk = (m) => (n[m].ok ? 'ok' : 'FAIL');
      console.log(`${o.b.name}${written ? ' (written)' : ' (forecast)'}: N-1 rest ${mk('N1')} (${n.N1.differ} px differ from NEW${n.N1.fromFiles !== null ? `, files ${n.N1.fromFiles}` : ''}; hem px changed at rest ${n.N1.hemPxChangedAtRest}) | N-2 split ${mk('N2')} (head open ${n.N2.headOpen}) | N-3 symmetry ${mk('N3')} | N-4 hand corner ${mk('N4')} | N-5 hem ${mk('N5')} (hem ${n.N5.hem} px, ${n.N5.hemPx} px added, ${n.N5.hemRestPx} show at rest) | N-6 raise 90 ${mk('N6')} (touching empty ${n.N6.pixelsTouchingEmpty}, pocket ${n.N6.closedPocketPx}, cap on head ${n.N6.capOnHead}, top row ${n.N6.armTopRow}, left x ${n.N6.raisedLeftX})`);
      if (written || failed.length) console.log(`   wTop ${o.h.wTop}, armTop ${o.h.armTop}, pivot row ${o.h.pivotRow} x ${o.h.pxv} | N-8 ${JSON.stringify(n.N8)}`);
      for (const m of failed) console.log(`      ${m} detail: ${JSON.stringify(n[m])}`);
    }
  }
  console.log(`forecast, bodies failing each MUST (of ${r1.all.length}): ` + MUSTS.map((m) => `${m} ${tally[m].length}${tally[m].length ? ' [' + tally[m].join(' ') + ']' : ''}`).join(' | '));
  console.log(`frame: widest raised arm leaves the cell by ${frame.left} px at the side; straight-up arm tip row (min) ${frame.rowsMin}; raiseMargin ${RULES_NEW.raiseMargin}; deterministic ${same}`);
  fs.mkdirSync(OUT, { recursive: true });
  fs.writeFileSync(path.join(OUT, 'parts.png'), r1.w.buf);
  fs.writeFileSync(path.join(OUT, 'parts.json'), jsonText + '\n');
  fs.writeFileSync(path.join(OUT, 'raised.png'), r1.ra.buf);
  fs.writeFileSync(path.join(OUT, 'rest.png'), r1.restPng);
  fs.writeFileSync(path.join(OUT, 'checks_parts.json'), JSON.stringify(checksOut, null, 1) + '\n');
  fs.writeFileSync(path.join(OUT, 'checks_hidden.json'), JSON.stringify(hiddenOut, null, 1) + '\n');
  console.log(fail ? 'A MUST check failed.' : 'All MUST checks pass for the written bodies.');
  process.exit(fail ? 1 : 0);
}

/* ---------- main ---------- */
const WITH_RULES = process.argv.includes('--rules');
function run() {
  const all = bodyList.map((b) => {
    const L = label(b), parts = build(b, L), o = { b, L, parts, c: checks(b, L, parts) };
    if (WITH_RULES) { o.res = rulesStage(b, parts); o.rc = rulesChecks(b, o.res, parts); }
    return o;
  });
  const splitBodies = all.filter((o) => BODIES[o.b.name].split);
  const isRules = (o) => WITH_RULES && BODIES[o.b.name].split && BODIES[o.b.name].rules;
  const done = splitBodies.map((o) => (isRules(o)
    ? { b: o.b, items: itemsOfRules(o.res), rest: { class: o.res.rep.class, t: o.res.rep.t, degrees: o.res.rep.degrees, pivotRow: o.res.pivot, widths: o.res.rep.arm.widths, foreIn: Math.max(...Object.keys(o.res.rep.I).filter((y) => y >= 59).map((y) => o.res.rep.I[y] - o.res.rep.I[59])), hem: o.res.rep.hem.d, mirrorPx: o.res.rep.mirror.px, handEnd: o.res.handEnd, pxDiffer: o.rc.R2.differ } }
    : { b: o.b, items: itemsOfSplit(o.parts) }));
  const w = write(done);
  // P1 for every body (in memory) and, for split bodies, from the written files
  for (const o of all) {
    let d = 0;
    const re = new Map(); for (const id of PART_IDS) for (const [k, p] of o.parts[id].shown) re.set(k, p);
    for (let k = 0; k < CW * CH; k++) { const x = k % CW, y = (k / CW) | 0, i = ((o.b.cy * CH + y) * im.w + o.b.cx * CW + x) * 4, a = im.data[i + 3], r = re.get(k); if (a ? !r || r[0] !== im.data[i] || r[1] !== im.data[i + 1] || r[2] !== im.data[i + 2] : r) d++; }
    o.c.P1 = { ok: d === 0, differ: d };
    if (BODIES[o.b.name].split) {
      if (!isRules(o)) {
        const rt = roundTrip(w.buf, w.json, o.b.name); let d2 = 0;
        for (let k = 0; k < CW * CH; k++) { const x = k % CW, y = (k / CW) | 0, i = ((o.b.cy * CH + y) * im.w + o.b.cx * CW + x) * 4, a = im.data[i + 3], r = rt.get(k); if (a ? !r || r[0] !== im.data[i] || r[1] !== im.data[i + 1] || r[2] !== im.data[i + 2] : r) d2++; }
        o.c.P1.fromFiles = d2; o.c.P1.ok = d === 0 && d2 === 0;
      } else { // R-1: the stored parts at rest give the new rest picture
        const rt = roundTrip(w.buf, w.json, o.b.name); let d2 = 0;
        for (const k of new Set([...rt.keys(), ...o.res.rest.keys()])) if (!samePx(rt.get(k), o.res.rest.get(k))) d2++;
        o.rc.R1 = { ok: d2 === 0, differ: d2 };
      }
      o.c.P6 = { problems: rectChecks(w.buf, w.json, o.b.name) };
    }
  }
  return { all, splitBodies, done, w, restPng: WITH_RULES ? restAtlas(done.map((d) => ({ b: d.b, rest: d.rest && all.find((o) => o.b.name === d.b.name).res.rest }))) : null };
}

if (IS_NEW) hiddenMain();
if (!process.argv.includes('--split')) { console.log('usage: node tools/art/lifter_fix.mjs --split [--rules] [--all]'); process.exit(0); }
const r1 = run(), r2 = run();
const jsonText = JSON.stringify(r1.w.json, null, 1), same = Buffer.compare(r1.w.buf, r2.w.buf) === 0 && jsonText === JSON.stringify(r2.w.json, null, 1) && (!WITH_RULES || Buffer.compare(r1.restPng, r2.restPng) === 0);
let fail = false;
const checksOut = { bodies: {}, run: { split: r1.splitBodies.length, total: r1.all.length, deterministic: same } };
const rulesOut = { run: { rules: 0, total: r1.all.length, deterministic: same }, bodies: {}, forecast: {} };
const MUSTS = ['R1', 'R2', 'R3', 'R4', 'R5', 'R6', 'R7', 'R8', 'R9', 'R10', 'R11', 'R12'];
const pct = (a) => a.join('/');
for (const o of r1.all) {
  const c = o.c; if (c.P6) c.P6.ok = c.P6.problems.length === 0 && same;
  const ent = BODIES[o.b.name], isR = WITH_RULES && ent.split && ent.rules;
  const must = [['P1', c.P1.ok], ['P2', c.P2.ok]].concat(ent.split ? [['P3', c.P3.ok], ['P4', c.P4.ok], ['P5', c.P5.ok], ['P6', c.P6.ok]] : []);
  if (isR) { o.rc.R1.ok = o.rc.R1.ok && same; for (const m of MUSTS) must.push([m, o.rc[m].ok]); }
  const failed = must.filter(([, ok]) => !ok).map(([n]) => n);
  if (failed.length) fail = true;
  checksOut.bodies[o.b.name] = { split: ent.split, mustFailed: isR ? failed.filter((n) => !n.startsWith('R')) : failed, ...c };
  if (WITH_RULES) {
    const rc = o.rc, rp = o.res.rep;
    const sum = { class: rp.class, smallTurn: rp.smallTurn, turnFound: rp.turnFound, t: rp.t, degrees: rp.degrees, widths: rp.arm.widths, hem: rp.hem.d, mirrorPx: rp.mirror.px, differ: rc.R2.differ, limit: rc.R2.limit, outline: rc.R2.outline, outlineLimit: rc.R2.outlineLimit, failed: MUSTS.filter((m) => rc[m] && !rc[m].ok) };
    if (isR) { rulesOut.run.rules++; rulesOut.bodies[o.b.name] = { ...sum, mustFailed: failed.filter((n) => n.startsWith('R')), checks: rc, arm: { ...rp.arm, I: undefined }, mirror: rp.mirror, hem: rp.hem, ringPx: rp.ringPx, overrides: ent.arm || ent.hem !== null || ent.mirror !== 'left' ? { arm: ent.arm, hem: ent.hem, mirror: ent.mirror } : null }; } else rulesOut.forecast[o.b.name] = sum;
  }
  if (ent.split || process.argv.includes('--all') || failed.length) {
    console.log(`${o.b.name}${ent.split ? ' split' : ''}: P1 ${c.P1.differ} px differ${c.P1.fromFiles !== undefined ? ` (from files ${c.P1.fromFiles})` : ''} | P2 ${c.P2.ok ? 'ok' : `FAIL unlabelled ${c.P2.unlabelled} empty ${c.P2.emptyParts}`}` + (ent.split ? ` | P3 ${c.P3.ok ? 'ok' : 'FAIL ' + JSON.stringify(c.P3.pieces)} | P4 ${c.P4.ok ? 'ok' : 'FAIL ' + JSON.stringify(c.P4.openPixels)} | P5 ${c.P5.ok ? 'ok' : 'FAIL ' + c.P5.problems.join('; ')} | P6 ${c.P6.ok ? 'ok' : 'FAIL ' + c.P6.problems.join('; ')}` : '') + ` | head open ${c.P4.openPixels.head || 0}`);
    console.log(`   P7 mirror diff ${JSON.stringify(c.P7)}  P8 widths L ${JSON.stringify(c.P8.L)} R ${JSON.stringify(c.P8.R)}`);
  }
  if (WITH_RULES && (isR || process.argv.includes('--all'))) {
    const rc = o.rc, rp = o.res.rep, mk = (m) => (rc[m] ? (rc[m].ok ? 'ok' : 'FAIL') : '-');
    console.log(`   ${isR ? 'RULES' : 'forecast'} ${rp.class} ${rp.degrees} deg (t ${rp.t}) | widths ${rp.arm.widths.top}/${rp.arm.widths.elbow}/${rp.arm.widths.wrist}/hand ${rp.arm.widths.hand} (today ${rp.arm.w0}) | hem ${rp.hem.d} px | mirror ${rp.mirror.px} px | differ ${rc.R2.differ} of ${rc.R2.limit} (rows ${pct(Object.values(rc.R2.byRows))}), outline ${rc.R2.outline} of ${rc.R2.outlineLimit} | ${MUSTS.map((m) => m.replace('R', 'R-') + ' ' + mk(m)).join('  ')}`);
    for (const m of MUSTS) if (rc[m] && !rc[m].ok) { const { gaps, ...rest } = rc[m]; console.log(`      ${m} detail: ${JSON.stringify(rest)}`); }
    if (rc.R11 && !rc.R11.skipped) console.log(`      R-11 trial: rest ${JSON.stringify({ ...rc.R11.rest, shadeRows: rc.R11.rest.shadeRows.length + ' rows' })} raised ${JSON.stringify({ ...rc.R11.raised, shadeRows: rc.R11.raised.shadeRows.length + ' rows' })}`);
    console.log(`      R-6 pockets ${JSON.stringify(rc.R6.pockets)} widest gap ${rc.R6.widestGap} (today ${rc.R6.todayWidestGap}) | R-8 ${JSON.stringify({ steep: rc.R8.steep, slope: rc.R8.slopePer2Rows })} | R-10 ${JSON.stringify(rc.R10.widthsNow)} today ${JSON.stringify(rc.R10.widthsToday)} | head open ${rc.R4.headOpen}`);
  }
}
const p1all = r1.all.filter((o) => o.c.P1.ok).length, p2all = r1.all.filter((o) => o.c.P2.ok).length;
console.log(`P1 passes ${p1all}/50, P2 passes ${p2all}/50, split bodies ${r1.splitBodies.length}/50, deterministic ${same}`);
fs.mkdirSync(OUT, { recursive: true });
fs.writeFileSync(path.join(OUT, 'parts.png'), r1.w.buf);
fs.writeFileSync(path.join(OUT, 'parts.json'), jsonText + '\n');
fs.writeFileSync(path.join(OUT, 'checks_parts.json'), JSON.stringify(checksOut, null, 1) + '\n');
if (WITH_RULES) {
  fs.writeFileSync(path.join(OUT, 'rest.png'), r1.restPng);
  fs.writeFileSync(path.join(OUT, 'checks_rules.json'), JSON.stringify(rulesOut, (k, v) => (v === undefined ? undefined : v), 1) + '\n');
  console.log(`rules done for ${rulesOut.run.rules} bodies: ${Object.keys(rulesOut.bodies).join(' ')}`);
}
console.log(fail ? 'A MUST check failed.' : 'All MUST checks pass.');
process.exit(fail ? 1 : 0);
