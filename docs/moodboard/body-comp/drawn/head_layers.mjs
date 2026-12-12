/* PUMPLEX drawn bodies: repair the head layers so they fit the new heads (mockup, docs/moodboard/body-comp/DRAWN.md).
 *
 *   node docs/moodboard/body-comp/drawn/head_layers.mjs
 *
 * For each of the 14 layer files in assets/body/lifter/ (hair_*.png, hair_long_back.png, face_*.png) writes
 * drawn/out/<same name>.png (520 x 1440, only the 8 drawn cells filled) and drawn/out/head_layers.json with the checks.
 * The rules are in heads.mjs: every layer is the male cell of the same fat and muscle (all 144 rows) with the same
 * column operation as that body's head (narrow / widen, no neck operation); female layers also get the row op (short);
 * female face layers are clipped to the female jaw. Run drawn.mjs first (out/body.png, out/palette.png).
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { png, decode } from '../../../../tools/moodboard/png.mjs';
import { HEADS, LAYER_NAMES, CW, LH, TOP, AW, ROOT, netOp, opGrid, headGrid, sourceHead, layerGrid, sourceLayer, extent, isSkin, red, green,
  shortRows, LIP_COL, BLUSH_COL, LIP_HEX, BLUSH_HEX, LIPS } from './heads.mjs';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const OUT = path.join(HERE, 'out');
const KEYS = Object.keys(HEADS);
const isBack = (n) => n === 'hair_long_back';
const HAIR = LAYER_NAMES.filter((n) => n.startsWith('hair_') && !isBack(n)), FACE = LAYER_NAMES.filter((n) => n.startsWith('face_'));

/* head (rows 0-33) and layer (144 rows) on one canvas in layer rows; back hair goes behind the head */
export function compose(head, layer, back) {
  const c = Array.from({ length: LH }, () => new Array(CW).fill(-1));
  const putHead = () => head.forEach((row, y) => row.forEach((v, x) => { if (v !== -1) c[y + TOP][x] = v; }));
  const putLayer = () => layer.forEach((row, y) => row.forEach((v, x) => { if (v !== -1) c[y][x] = v; }));
  if (back) { putLayer(); putHead(); } else { putHead(); putLayer(); }
  return c;
}
const width = (row) => { const e = extent(row); return e ? e[1] - e[0] + 1 : 0; };
const maxW = (g, a, b) => { let m = 0; for (let y = a; y <= b; y++) m = Math.max(m, width(g[y])); return m; };
const topRow = (g) => g.findIndex((r) => extent(r));

/* colour maths for the contrast table (CIE Lab, delta E 76) */
const hexRGB = (h) => [1, 3, 5].map((i) => parseInt(h.slice(i, i + 2), 16));
const lin = (c) => { c /= 255; return c <= 0.04045 ? c / 12.92 : ((c + 0.055) / 1.055) ** 2.4; };
const lab = ([r, g, b]) => { const R = lin(r), G = lin(g), B = lin(b), f = (t) => (t > 0.008856 ? Math.cbrt(t) : 7.787 * t + 16 / 116);
  const X = (0.4124 * R + 0.3576 * G + 0.1805 * B) / 0.95047, Y = 0.2126 * R + 0.7152 * G + 0.0722 * B, Z = (0.0193 * R + 0.1192 * G + 0.9505 * B) / 1.08883; return [116 * f(Y) - 16, 500 * (f(X) - f(Y)), 200 * (f(Y) - f(Z))]; };
const dE = (a, b) => { const p = lab(a), q = lab(b); return Math.hypot(p[0] - q[0], p[1] - q[1], p[2] - q[2]); };
const SKIN_NAMES = ['porcelain', 'fair', 'light', 'tan', 'olive', 'deep', 'brown', 'ebony'];

function integrity(g) {   // symmetry about x = 51.5 and closed outline of one head
  let asym = 0, open = 0; const where = [];
  for (let y = 0; y <= 31; y++) for (let x = 0; x < CW; x++) {
    if ((g[y][x] !== -1) !== (g[y][CW - 1 - x] !== -1)) asym++;
    if (isSkin(g[y][x])) {
      const nb = [[x - 1, y], [x + 1, y], [x, y - 1], ...(y < 31 ? [[x, y + 1]] : [])];   // below row 31 is the collar / shirt
      if (nb.some(([a, b]) => a < 0 || a >= CW || b < 0 || g[b][a] === -1)) { open++; where.push([x, y]); }
    }
  }
  return { asym, open, at: where.slice(0, 6) };
}

function main() {
  fs.mkdirSync(OUT, { recursive: true });
  const heads = {}, checks = { symmetry: {}, closedOutline: {}, widths: {}, margins: {}, fit: {}, overhang: {}, bald: {}, dropped: {}, lostByRowOp: {}, clipped: {}, built: {}, lips: {}, lipCovered: {}, contrast: {} };
  for (const k of KEYS) { const info = {}; heads[k] = headGrid(k, info); checks.built[k] = { op: netOp(HEADS[k]) ?? 'none', neck: HEADS[k].neck, short: HEADS[k].short, dropped: info.dropped, jawInked: info.inked ?? 0 }; }

  /* a: widths. b: symmetry, closed outline  */
  for (const k of KEYS) {
    const g = heads[k];
    checks.widths[k] = { head: maxW(g, 4, 16), jowl: maxW(g, 19, 27), topRow: topRow(g), rows: 30 - topRow(g), neck30: width(g[30]), neck31: width(g[31]) };
  }
  for (const k of KEYS) { const r = integrity(heads[k]); checks.symmetry[k] = r.asym; checks.closedOutline[k] = { openSkin: r.open, at: r.at }; }
  // smallest per-row margin female vs male of the same corner (rows 6-29 that both have)
  for (const c of ['00', '04', '40', '44']) {
    const m = heads['M' + c], f = heads['F' + c]; let best = 99, at = -1;
    for (let y = 6; y <= 29; y++) { const wm = width(m[y]), wf = width(f[y]); if (!wm || !wf) continue; if (wm - wf < best) { best = wm - wf; at = y; } }
    checks.margins[c] = { min: best, row: at };
  }

  /* layers: build, fit (c), overhang (d), bald */
  const outLayers = {};
  for (const name of LAYER_NAMES) {
    outLayers[name] = {};
    for (const k of KEYS) {
      const info = {}, lg = layerGrid(k, name, heads[k], info);
      outLayers[name][k] = lg;
      (checks.dropped[name] ??= {})[k] = info.dropped.length;
      (checks.lostByRowOp[name] ??= {})[k] = info.lostShort;
      (checks.clipped[name] ??= {})[k] = info.clipped;
      // c: fit by construction. new composite = ops of the male source composite (column op, then the row op for F)
      const op = netOp(HEADS[k]), back = isBack(name), h = HEADS[k];
      const ops = (g, top = 0) => { const o = opGrid(g, op, undefined, top); return h.short ? shortRows(o, top) : o; };
      const expect = ops(compose(sourceHead(k), sourceLayer(k, name), back), TOP);
      const bandsOf = (head) => {
        const got = compose(head, lg, back), bands = { above20: 0, rows20to25: 0, rows26to29: 0, rows30to33: 0 };
        for (let y = 0; y < TOP + 34; y++) {
          const by = y - TOP, band = by < 20 ? 'above20' : by <= 25 ? 'rows20to25' : by <= 29 ? 'rows26to29' : 'rows30to33';
          for (let x = 0; x < CW; x++) if (expect[y][x] !== got[y][x]) bands[band]++;
        }
        return bands;
      };
      (checks.fit[name] ??= {})[k] = bandsOf(heads[k]);
      // d: beard past the female jaw (face layers, body rows 26-29)
      if (h.sex === 'F' && name.startsWith('face_')) {
        let n = 0;
        for (let y = 26; y <= 29; y++) { const e = extent(heads[k][y]); for (let x = 0; x < CW; x++) if (lg[y + TOP][x] !== -1 && (x < e[0] || x > e[1])) n++; }
        (checks.overhang[name] ??= {})[k] = n;
      }
      // skin of body rows 4-14 not under any hair pixel
      if (HAIR.includes(name)) {
        const bald = (head, layer) => { let n = 0; for (let y = 4; y <= 14; y++) for (let x = 0; x < CW; x++) if (isSkin(head[y][x]) && layer[y + TOP][x] === -1) n++; return n; };
        const before = bald(sourceHead(k), sourceLayer(k, name)), after = bald(heads[k], lg), expected = bald(ops(sourceHead(k)), h.short ? shortRows(opGrid(sourceLayer(k, name), op, undefined, TOP), TOP) : opGrid(sourceLayer(k, name), op, undefined, TOP));
        (checks.bald[name] ??= {})[k] = { before, after, expectedFromOps: expected };
      }
    }
  }

  /* e: lips in out/body.png  and the face layers that cover them */
  const bodyPng = decode(fs.readFileSync(path.join(OUT, 'body.png')));
  for (const k of KEYS.filter((q) => q[0] === 'F')) {
    const [cx, cy] = HEADS[k].cell; let n = 0;
    for (const y of LIPS.rows) for (let x = LIPS.x0; x <= LIPS.x1; x++) { const i = ((cy * 128 + y) * bodyPng.w + cx * CW + x) * 4; if (bodyPng.data[i + 3] && bodyPng.data[i] === 0 && bodyPng.data[i + 1] === LIP_COL) n++; }
    checks.lips[k] = n;
    for (const name of LAYER_NAMES) {
      let c = 0; for (const y of LIPS.rows) for (let x = LIPS.x0; x <= LIPS.x1; x++) if (outLayers[name][k][y + TOP][x] !== -1) c++;
      if (c) (checks.lipCovered[name] ??= {})[k] = c;
    }
  }

  /* f: contrast, lip and blush colour vs skin tones 1, 2, 3 of the 8 skin rows (assets palette) */
  const pal = decode(fs.readFileSync(path.join(ROOT, 'assets/body/lifter/palette.png')));
  const px = (r, c) => [0, 1, 2].map((k) => pal.data[(r * pal.w + c) * 4 + k]);
  for (const [nm, hx] of [['lip', LIP_HEX], ['blush', BLUSH_HEX]]) {
    checks.contrast[nm] = { hex: hx, rows: SKIN_NAMES.map((s, i) => ({ skin: s, row: i + 1, dE_tone1_2_3: [1, 2, 3].map((t) => +dE(hexRGB(hx), px(i + 1, t)).toFixed(1)) })) };
  }

  /* write the 14 files */
  for (const name of LAYER_NAMES) {
    const img = new Uint32Array(AW * 10 * LH);
    for (const k of KEYS) {
      const [cx, cy] = HEADS[k].cell, g = outLayers[name][k];
      for (let y = 0; y < LH; y++) for (let x = 0; x < CW; x++) if (g[y][x] !== -1) img[(cy * LH + y) * AW + cx * CW + x] = g[y][x];
    }
    fs.writeFileSync(path.join(OUT, `${name}.png`), png(AW, 10 * LH, (x, y) => { const v = img[y * AW + x]; return [v >>> 24, (v >>> 16) & 255, (v >>> 8) & 255, v & 255]; }));
  }

  /* verdicts and the tables */
  const pass = {};
  const exp = { M00: [24, 24], M04: [24, 24], M40: [24, 28], M44: [24, 28], F00: [20, 20], F04: [20, 20], F40: [20, 24], F44: [20, 24] };
  const expNeck = { M00: 16, M40: 20, F00: 12, F40: 16 };
  pass.widths = KEYS.every((k) => { const w = checks.widths[k]; return w.head === exp[k][0] && w.jowl === exp[k][1] && (k[0] === 'M' || w.topRow === 6) && (expNeck[k] === undefined || w.neck30 === expNeck[k] && w.neck31 === expNeck[k]); });
  pass.margin4 = Object.values(checks.margins).every((m) => m.min >= 4);
  pass.symmetry = KEYS.every((k) => checks.symmetry[k] === 0);
  pass.closedOutline = KEYS.every((k) => checks.closedOutline[k].openSkin === 0);
  pass.fitAbove20 = LAYER_NAMES.every((n) => KEYS.every((k) => checks.fit[n][k].above20 === 0));
  pass.overhang = Object.values(checks.overhang).every((o) => Object.values(o).every((v) => v === 0));
  pass.bald = HAIR.every((n) => KEYS.every((k) => checks.bald[n][k].after === checks.bald[n][k].expectedFromOps));
  pass.lips = Object.values(checks.lips).every((v) => v === 8);
  const droppedTotal = LAYER_NAMES.reduce((s, n) => s + KEYS.reduce((t, k) => t + checks.dropped[n][k], 0), 0);
  pass.noPixelsDropped = droppedTotal === 0;
  checks.pass = pass;
  fs.writeFileSync(path.join(OUT, 'head_layers.json'), JSON.stringify({ heads: HEADS, lipCol: LIP_COL, blushCol: BLUSH_COL, checks }, null, 1));

  console.log(`head_layers: 14 layer files ->`, path.relative(ROOT, OUT).replace(/\\/g, '/'));
  console.log('\na. key  op      neck short head(4-16)  jowl(19-27)  topRow rows  neck30 neck31  jawInked');
  for (const k of KEYS) { const w = checks.widths[k], b = checks.built[k]; console.log('  ', k.padEnd(4), String(b.op).padEnd(7), String(b.neck).padEnd(4), String(b.short).padEnd(5), String(w.head).padEnd(11), String(w.jowl).padEnd(12), String(w.topRow).padEnd(6), String(w.rows).padEnd(5), String(w.neck30).padEnd(6), String(w.neck31).padEnd(7), b.jawInked); }
  console.log('\n   smallest per-row margin (male width - female width, rows 6-29 both have), per corner: value @ row');
  console.log('  ', ['00', '04', '40', '44'].map((c) => `${c}: ${checks.margins[c].min} @ ${checks.margins[c].row}`).join('   '));
  console.log('\nb. symmetry (asymmetric px) / open skin px, M00 M04 M40 M44 F00 F04 F40 F44');
  console.log('  ', KEYS.map((k) => `${checks.symmetry[k]}/${checks.closedOutline[k].openSkin}`).join('  '));
  console.log('\nc. fit mismatches (new composite vs ops of the male source composite), per layer: rows<20 / 20-25 / 26-29 / 30-33, summed over M bodies and F bodies');
  for (const n of LAYER_NAMES) {
    const s = (ks) => ['above20', 'rows20to25', 'rows26to29', 'rows30to33'].map((b) => ks.reduce((t, k) => t + checks.fit[n][k][b], 0)).join(' / ');
    console.log('  ', n.padEnd(15), 'M', s(KEYS.filter((k) => k[0] === 'M')).padEnd(14), 'F', s(KEYS.filter((k) => k[0] === 'F')).padEnd(16));
  }
  console.log('\nd. beard overhang past the female jaw (rows 26-29), pixels after clipping / removed by the clip');
  for (const n of FACE) console.log('  ', n.padEnd(15), KEYS.filter((k) => k[0] === 'F').map((k) => `${k} ${checks.overhang[n][k]}/${checks.clipped[n][k]}`).join('  '));
  console.log('\n   non-empty layer pixels deleted with the 2 forehead rows (layer rows 26, 27), per layer: F00 F04 F40 F44');
  for (const n of LAYER_NAMES) console.log('  ', n.padEnd(15), KEYS.filter((k) => k[0] === 'F').map((k) => checks.lostByRowOp[n][k]).join(' '));
  console.log('\n   bald spots (skin of rows 4-14 with no hair pixel): male source -> after');
  for (const n of HAIR) console.log('  ', n.padEnd(15), KEYS.map((k) => { const b = checks.bald[n][k]; return `${k} ${b.before}->${b.after}${b.after === b.expectedFromOps ? '' : '(!)'}`; }).join('  '));
  console.log('\ne. lip pixels (of 8) in out/body.png:', JSON.stringify(checks.lips), ' face/hair layers with a pixel on a lip pixel:', JSON.stringify(checks.lipCovered));
  console.log('\nf. contrast (delta E, Lab) vs skin tone 1 / 2 / 3');
  for (const nm of ['lip', 'blush']) { console.log('  ', nm, checks.contrast[nm].hex); for (const r of checks.contrast[nm].rows) console.log('     ', `${r.row} ${r.skin}`.padEnd(12), r.dE_tone1_2_3.join(' / ')); }
  console.log('\npixels pushed outside the cell and dropped (all layers, all bodies):', droppedTotal);
  console.log('\nchecks:', JSON.stringify(pass));
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) main();
