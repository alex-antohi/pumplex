/* Lifter outfits as index-colour layers (D203), made from the body like the hair and the skin.
 *
 *   node tools/art/lifter_outfits.mjs        (tools/art/lifter_looks.mjs runs it as its last step)
 *
 * Reads the bodies tools/art/lifter_bodies.mjs made: assets/body/parts/ (body.png, palette.png row 0) and adds to
 * assets/body/lifter/ (so run lifter_looks.mjs first, or let it call this):
 *   outfit_<class>_top.png | _bottom.png | _shoes.png   one layer per piece, 5 x 10 cells of 104 x 128,
 *                                                       index colours like body.png: red = group,
 *                                                       green = column of palette.png, blue = 0 (opaque)
 *   palette.png                                         gets the clothes rows after the hair rows
 * Groups (shaders/palette.frag): 4 top, 5 bottom, 6 shoes, 7 trim. Rows: first the top rows (one per
 * outfit, in the order of OUTFITS = outfitIds in lib/game/rules.dart), then bottom, shoes and trim.
 * Columns of top, bottom and shoes: the 5 tones of the cloth, 0 spec, 1 light, 2 base, 3 shadow, 4 deep.
 * Columns of trim: 0-4 trim ramp, 5-9 gold ramp, 10-14 brown ramp, 15 glint, 16 accent, 17 accent 2,
 * 18 accent 3 (an outfit's row fills only the columns its layers use).
 *
 * How a piece is found: the body's shirt, shorts and shoes are fixed colours of palette row 0 (the
 * ramps of tools/art_hd/characters.mjs: SHIRT, SHORTS, FEET), so every body pixel says which piece it
 * is and which tone. The soles are the other fixed colours in the foot rows. A piece's rows are the
 * ones with a lit pixel (tone 0-2), and the shirt's centre is the cell's (52). The trims are drawn with
 * the rules tools/art_hd/characters.mjs always had (stripes, tape, plates, belts by distance from
 * the shape's edges), now on index pixels: the outfit follows any body whose shirt, shorts and
 * shoes keep those colours. ART_OUT=<folder> works on <folder>/assets instead of the repo's.
 *
 * Proof (the old drawing of characters.mjs is gone: it drew the OLD body shapes): from the body alone, in every cell and for
 * every outfit: each layer pixel lies on a body pixel of its own piece (top on the shirt, bottom on the shorts, shoes on
 * the shoes and soles); every cloth pixel of the body is covered by exactly one layer pixel; no pixel is in two layers; every
 * (group, column) a layer uses has a colour in the outfit's palette row; the layers use only their own group and the trim.
 * Then this tool WRITES the composed outfit sheets assets/outfits/<class>.png (the three pieces coloured through the
 * palette rows, 5 x 10 cells, same names and size as before): the reference that test/palette_atlas_test.dart compares the app's
 * colouring against. They are an output of this tool now, not of characters.mjs. No npm packages.
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { png, decode } from '../moodboard/png.mjs';
import { SKINS, HAIRS } from './lifter_looks_draw.mjs';

const ROOT = process.env.ART_OUT || path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..');
const SRC = path.join(ROOT, 'assets/body/parts'), OUT = path.join(ROOT, 'assets/body/lifter'), REF = path.join(ROOT, 'assets/outfits');
const COLS = 5, ROWS = 10, W = 104, H = 128;
const fail = m => { console.error('FAIL: ' + m); process.exit(1); };

/* ---------- colours (same ramps as tools/art_hd/characters.mjs) ---------- */
const hx = h => parseInt(h.slice(1), 16);
const mix = (a, b, t) => { const c = [16, 8, 0].map(s => Math.round(((a >> s) & 255) * (1 - t) + ((b >> s) & 255) * t)); return (c[0] << 16) | (c[1] << 8) | c[2]; };
const ramp5 = ([a, b, c]) => [mix(hx(a), 0xffffff, 0.35), hx(a), hx(b), hx(c), mix(hx(c), hx('#0b0414'), 0.45)];
const SHIRT = ramp5(['#decfe5', '#c9b8e8', '#8672a5']), SHORTS = ramp5(['#ad8ed6', '#7b4fd0', '#593597']), FEET = ramp5(['#857788', '#3a2a52', '#33204e']);
const INK = hx('#0b0414');
const TAPE = ramp5(['#f3e6b0', '#e8d9a0', '#bfae78']), SILVER = ramp5(['#e6ecf2', '#b4bfcc', '#7a8799']), BROWN = ramp5(['#a8723a', '#7a4d24', '#4f3016']), GOLD = ramp5(['#fff0a0', '#ffd447', '#c28a14']);
const WHITE = hx('#ffffff');

/* ---------- the outfits: the colour of every group and column ---------- */
const G = { top: 4, bottom: 5, shoes: 6, trim: 7 };
const TR = { ramp: 0, gold: 5, brown: 10, glint: 15, accent: 16, accent2: 17, accent3: 18 };
// The palette rows of an outfit: columns 0-4 of top, bottom, shoes and the named columns of trim.
const OUTFITS = {
  scrapper: { top: ramp5(['#ffc36b', '#ffa033', '#c4681a']), bottom: ramp5(['#7a5a3c', '#5a3d28', '#3e2a1c']), shoes: ramp5(['#6b5a4a', '#4a3b30', '#33271f']),
    trim: { [TR.ramp]: TAPE } },
  bruiser: { top: ramp5(['#8ae6ff', '#3fd2ff', '#1f8fb8']), bottom: ramp5(['#2f4f8a', '#243b6b', '#182a4e']), shoes: ramp5(['#ffffff', '#dfe9f5', '#9fb3cc']),
    trim: { [TR.glint]: WHITE, [TR.accent]: hx('#3fd2ff'), [TR.accent2]: hx('#9fb3cc'), [TR.accent3]: hx('#1f8fb8') } },
  paladin: { top: ramp5(['#e4ffa0', '#c6ff3d', '#7fa81f']), bottom: ramp5(['#6b8a2a', '#4d6620', '#344716']), shoes: ramp5(['#b4bfcc', '#7a8799', '#4d5766']),
    trim: { [TR.ramp]: SILVER, [TR.gold]: GOLD, [TR.brown]: BROWN, [TR.glint]: WHITE, [TR.accent]: hx('#c6ff3d') } },
  cablemancer: { top: ramp5(['#4a3380', '#2e1f55', '#1a1033']), bottom: ramp5(['#3a2870', '#241747', '#150c2b']), shoes: ramp5(['#4a3380', '#241747', '#150c2b']),
    trim: { [TR.glint]: hx('#e4d4ff'), [TR.accent]: hx('#a77bff'), [TR.accent2]: hx('#724eb2') } },
};
const IDS = Object.keys(OUTFITS);
const PIECES = ['top', 'bottom', 'shoes'];

/* ---------- the body: which piece and tone is every pixel ---------- */
const read = (dir, f) => { const im = decode(fs.readFileSync(path.join(dir, f))); return { width: im.w, height: im.h, data: im.data }; };
const body = read(SRC, 'body.png'), fixedPal = read(SRC, 'palette.png');
if (body.width !== COLS * W || body.height !== ROWS * H) fail(`body.png is ${body.width}x${body.height}, not ${COLS * W}x${ROWS * H}`);
const fixedRgb = c => { const i = c * 4; return fixedPal.data[i + 3] ? (fixedPal.data[i] << 16) | (fixedPal.data[i + 1] << 8) | fixedPal.data[i + 2] : -1; };
const T = 1, B = 2, F = 3, X = 4;                 // piece of a body pixel: shirt, shorts, shoes, sole
const toneOf = new Map();
for (const [piece, ramp] of [[T, SHIRT], [B, SHORTS], [F, FEET]]) ramp.forEach((rgb, s) => {
  if (toneOf.has(rgb)) fail(`the body's clothes colours ${rgb.toString(16)} are two tones`);
  toneOf.set(rgb, [piece, s]);
});
{ const have = new Set(); for (let c = 0; c < fixedPal.width; c++) have.add(fixedRgb(c));
  for (const rgb of toneOf.keys()) if (!have.has(rgb)) fail(`the body has no clothes colour ${rgb.toString(16)} (shirt, shorts or shoes changed: update SHIRT, SHORTS, FEET)`); }
const SOLE_FROM = 116;                              // the foot rows: other fixed colours here are soles

/* The piece of the body pixel at RGBA index i of body.png (0 = not cloth). */
function pieceOfBody(i) {
  if (!body.data[i + 3] || body.data[i] !== 0) return 0;
  const rgb = fixedRgb(body.data[i + 1]), t = toneOf.get(rgb);
  if (t) return t[0];
  return Math.floor(i / 4 / body.width) % H >= SOLE_FROM && rgb !== INK ? X : 0;
}

/* One cell: piece and tone per pixel (0 = nothing). */
function readCell(cx, cy) {
  const piece = new Uint8Array(W * H), tone = new Uint8Array(W * H);
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    const i = ((cy * H + y) * body.width + cx * W + x) * 4;
    if (!body.data[i + 3] || body.data[i] !== 0) continue;
    const rgb = fixedRgb(body.data[i + 1]), k = y * W + x, t = toneOf.get(rgb);
    if (t) { piece[k] = t[0]; tone[k] = t[1]; } else if (y >= SOLE_FROM && rgb !== INK) piece[k] = X;
  }
  // (the bodies of lifter_bodies.mjs outline the soles with real ink: no sole pixel is an outline, every one is outfit)
  return { piece, tone, cx, cy };
}

/* ---------- the drawing rules (characters.mjs, outfits) with index tokens, not colours ---------- */
const clampSh = v => Math.max(0, Math.min(4, v));
const top = s => [G.top, s], bottom = s => [G.bottom, s], shoes = s => [G.shoes, s];
const trim = c => [G.trim, c];
const ramp = (base, s) => trim(base + clampSh(s));    // a ramp of the trim row
const pieceAt = (C, x, y) => (x < 0 || y < 0 || x >= W || y >= H ? 0 : C.piece[y * W + x]);
const rowRangeOf = (C, y, c) => { let l = -1, r = -1; for (let x = 0; x < W; x++) if (pieceAt(C, x, y) === c) { if (l < 0) l = x; r = x; } return l < 0 ? null : [l, r]; };
function geometry(C) {
  const { piece, tone } = C, rowRange = (y, c) => rowRangeOf(C, y, c);
  // The shape's rows are those with a lit pixel (tone 0-2): the deepest tones also mark the outline
  // the body drew round a piece (ink turned into the piece's own colour), which is not a row of it.
  let ty0 = 999, ty1 = 0, by0 = 999, by1 = 0, fy0 = 999;
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    const q = piece[y * W + x]; if (!q || tone[y * W + x] > 2) continue;
    if (q === T) { ty0 = Math.min(ty0, y); ty1 = Math.max(ty1, y); } else if (q === B) { by0 = Math.min(by0, y); by1 = Math.max(by1, y); } else if (q === F) fy0 = Math.min(fy0, y);
  }
  const tr0 = rowRange(ty0, T), mid = W / 2, span = ty1 - ty0, hw = (tr0[1] - tr0[0]) / 2;
  return { ty0, ty1, by0, by1, fy0, mid, span, hw };
}
function drawCell(id, C, geo = geometry(C)) {
  const { piece, tone } = C, out = new Map();         // pixel key -> [group, column]
  const { ty0, ty1, by0, by1, fy0, mid, span, hw } = geo;
  const p = (x, y) => pieceAt(C, x, y), rowRange = (y, c) => rowRangeOf(C, y, c);
  const tr = y => rowRange(y, T), br = y => rowRange(y, B);
  const TAPE_ = (s) => ramp(TR.ramp, s), SILVER_ = (s) => ramp(TR.ramp, s), GOLD_ = s => ramp(TR.gold, s), BROWN_ = s => ramp(TR.brown, s);
  const glint = trim(TR.glint), accent = trim(TR.accent), accent2 = trim(TR.accent2), accent3 = trim(TR.accent3);
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    const k = p(x, y); if (k !== T && k !== B && k !== F && k !== X) continue;
    const s = tone[y * W + x]; let v;
    if (k === T) {
      const r = tr(y), dl = x - r[0], dr = r[1] - x, u = x - mid, vv = y - ty0, tt = vv / span;
      v = top(s);
      if (id === 'scrapper') {
        const dx = (tt * 2 - 1) * (hw - 3);
        if (tt > 0.08 && tt < 0.8) { const a = Math.min(Math.abs(u - dx), Math.abs(u + dx)); if (a <= 1.5) v = a < 0.9 ? TAPE_(s) : TAPE_(s + 1); }
        if (y >= ty1 - 1) v = TAPE_(s); else if (y === ty1 - 2) v = TAPE_(s + 2);
        if (dl === 2 && vv % 4 < 2) v = TAPE_(3);   // stitched hem
      } else if (id === 'bruiser') {
        if ((dl >= 4 && dl <= 6) || (dr >= 4 && dr <= 6)) v = glint; else if (dl === 7 || dr === 7) v = accent2;
        if ((vv <= 1 && Math.abs(u) <= 8) || (vv >= 2 && vv <= 3 && Math.abs(u) <= 5) || (vv === 4 && Math.abs(u) <= 2)) v = glint;
        if (vv === 5 && Math.abs(u) <= 3 && Math.abs(u) >= 1) v = accent3;
      } else if (id === 'paladin') {
        if (dl >= 4 && dr >= 4 && vv >= 2 && y <= ty1 - 4) {
          v = SILVER_(s);
          const q = (vv - 2) % 10;
          if (q === 0 || q === 1) v = SILVER_(s + 2); else if (q === 2) v = SILVER_(s - 1);
          if (Math.abs(u) <= 1) v = SILVER_(s + 2);
          if (q === 5 && (Math.abs(u) === 8 || Math.abs(u) === Math.max(12, Math.round(hw) - 8))) v = glint;
          if (q === 6 && (Math.abs(u) === 8 || Math.abs(u) === Math.max(12, Math.round(hw) - 8))) v = SILVER_(4);
        } else if (vv <= 3 && dl >= 2) v = top(clampSh(s - 1));
      } else {
        if (Math.abs(u) <= 1 || dl === 4 || dl === 5 || dr === 4 || dr === 5) v = dl <= 5 || dr <= 5 ? accent2 : accent;
        if (vv <= 1 && Math.abs(u) <= 6) v = glint;
        if (vv >= 12 && vv <= 16 && Math.abs(u) <= 4 && (Math.abs(u) === 4 || vv === 14 || vv === 12 || vv === 16) && Math.abs(u) > 1) v = glint;
      }
    } else if (k === B) {
      const r = br(y), dl = x - r[0], dr = r[1] - x, u = x - mid;
      v = bottom(s);
      if (id === 'scrapper' && y >= by1 - 1) v = TAPE_(s);
      if (id === 'bruiser' && (dl === 2 || dl === 3 || dr === 2 || dr === 3)) v = glint;
      if (id === 'paladin' && y <= by0 + 3) v = Math.abs(u) <= 3 ? GOLD_(y === by0 ? 1 : 2) : BROWN_(clampSh(y === by0 ? 1 : y <= by0 + 1 ? 2 : 3));
      if (id === 'cablemancer' && (dl === 2 || dl === 3 || dr === 2 || dr === 3)) v = accent2;
      if (id === 'cablemancer' && y === by0) v = accent;
    } else if (k === F) {
      v = shoes(s);
      if (id === 'scrapper' && (y === fy0 + 4 || y === fy0 + 5)) v = TAPE_(s);
      if (id === 'paladin' && y <= fy0 + 1) v = accent;
      if (id === 'cablemancer' && y === fy0 + 2) v = accent2;
      if (id === 'bruiser' && y === fy0 + 3 && x % 3 === 0) v = accent;
    } else v = shoes(3);                           // sole
    out.set(y * W + x, v);
  }
  return out;
}

/* ---------- palette rows ---------- */
const baseRow = 1 + SKINS.length + HAIRS.length;   // clothes rows come after the hair rows
const rowOf = (group, id) => baseRow + (group - G.top) * IDS.length + IDS.indexOf(id);
const rgbOf = c => [(c >> 16) & 255, (c >> 8) & 255, c & 255];
function clothesRows() {
  const rows = [];
  for (const group of [G.top, G.bottom, G.shoes, G.trim]) for (const id of IDS) {
    const o = OUTFITS[id], row = [];
    if (group === G.trim) { for (const [c, ramp] of Object.entries(o.trim)) { if (Array.isArray(ramp)) ramp.forEach((v, i) => { row[+c + i] = rgbOf(v); }); else row[+c] = rgbOf(ramp); } }
    else (group === G.top ? o.top : group === G.bottom ? o.bottom : o.shoes).forEach((v, i) => { row[i] = rgbOf(v); });
    rows.push(row);
  }
  return rows;
}

/* ---------- run ---------- */
const layers = {};                                  // `${id}_${piece}` -> RGBA bytes of the whole sheet
const sheet = () => new Uint8Array(COLS * W * ROWS * H * 4);
for (const id of IDS) for (const pc of PIECES) layers[`${id}_${pc}`] = sheet();
const piecePx = { [T]: 'top', [B]: 'bottom', [F]: 'shoes', [X]: 'shoes' };
for (let cy = 0; cy < ROWS; cy++) for (let cx = 0; cx < COLS; cx++) {
  const C = readCell(cx, cy);
  if (![...C.piece].some(v => v === T) || ![...C.piece].some(v => v === B) || ![...C.piece].some(v => v === F)) fail(`cell ${cx},${cy}: no shirt, shorts or shoes found`);
  for (const id of IDS) for (const [k, [g, c]] of drawCell(id, C)) {
    const img = layers[`${id}_${piecePx[C.piece[k]]}`], i = ((cy * H + Math.floor(k / W)) * COLS * W + cx * W + (k % W)) * 4;
    img[i] = g; img[i + 1] = c; img[i + 2] = 0; img[i + 3] = 255;
  }
}

fs.mkdirSync(OUT, { recursive: true });
for (const f of fs.readdirSync(OUT)) if (/^outfit_.*\.png$/.test(f)) fs.unlinkSync(path.join(OUT, f));
const write = (f, img) => fs.writeFileSync(path.join(OUT, f), png(COLS * W, ROWS * H, (x, y) => { const i = (y * COLS * W + x) * 4; return [img[i], img[i + 1], img[i + 2], img[i + 3]]; }));
for (const id of IDS) for (const pc of PIECES) write(`outfit_${id}_${pc}.png`, layers[`${id}_${pc}`]);

// the palette: the hair-and-skin table lifter_looks.mjs wrote, plus the clothes rows
const oldPal = decode(fs.readFileSync(path.join(OUT, 'palette.png')));
if (oldPal.h < baseRow) fail('palette.png has no skin and hair rows: run tools/art/lifter_looks.mjs first');
const rows = [];
for (let r = 0; r < baseRow; r++) { const row = []; for (let x = 0; x < oldPal.w; x++) { const i = (r * oldPal.w + x) * 4; row.push(oldPal.data[i + 3] ? [oldPal.data[i], oldPal.data[i + 1], oldPal.data[i + 2]] : undefined); } rows.push(row); }
rows.push(...clothesRows());
const PW = Math.max(...rows.map(r => r.length));
fs.writeFileSync(path.join(OUT, 'palette.png'), png(PW, rows.length, (x, y) => { const c = rows[y][x]; return c ? [c[0], c[1], c[2], 255] : [0, 0, 0, 0]; }));

/* ---------- proof from the body alone, then the reference sheets ---------- */
const P = read(OUT, 'palette.png');
const L = {}; for (const key of Object.keys(layers)) L[key] = read(OUT, `outfit_${key}.png`);
const OWN = { top: G.top, bottom: G.bottom, shoes: G.shoes };
fs.mkdirSync(REF, { recursive: true });
let checked = 0, pixels = 0;
for (const id of IDS) {
  const mine = new Uint8Array(COLS * W * ROWS * H * 4);
  for (const pc of PIECES) {
    const im = L[`${id}_${pc}`];
    if (im.width !== COLS * W || im.height !== ROWS * H) fail(`${id}_${pc}: wrong size`);
    for (let i = 0; i < im.data.length; i += 4) {
      if (!im.data[i + 3]) continue;
      const x = (i / 4) % im.width, y = Math.floor(i / 4 / im.width), cell = `cell ${Math.floor(x / W)},${Math.floor(y / H)} px ${x % W},${y % H}`;
      const g = im.data[i], c = im.data[i + 1];
      if (g !== OWN[pc] && g !== G.trim) fail(`${id}_${pc}: group ${g} is not its own group or the trim (${cell})`);
      if (mine[i + 3]) fail(`${id}: a pixel is in two pieces (${cell})`);
      const q = (rowOf(g, id) * P.width + c) * 4;
      if (c >= P.width || !P.data[q + 3]) fail(`${id}_${pc}: group ${g} column ${c} has no colour in its palette row (${cell})`);
      // the body pixel under it: the right piece
      const bi = i, bpiece = pieceOfBody(bi);
      if (!(pc === 'top' ? bpiece === T : pc === 'bottom' ? bpiece === B : bpiece === F || bpiece === X)) fail(`${id}_${pc}: pixel on the wrong body pixel (${cell})`);
      mine[i] = P.data[q]; mine[i + 1] = P.data[q + 1]; mine[i + 2] = P.data[q + 2]; mine[i + 3] = 255;
    }
  }
  // every cloth pixel of the body is covered, nothing else is
  let n = 0;
  for (let i = 0; i < body.data.length; i += 4) {
    const cloth = pieceOfBody(i) !== 0;
    if (cloth !== !!mine[i + 3]) { const x = (i / 4) % body.width, y = Math.floor(i / 4 / body.width); fail(`${id}: body pixel ${x % W},${y % H} of cell ${Math.floor(x / W)},${Math.floor(y / H)} is ${cloth ? 'cloth but not covered' : 'not cloth but covered'}`); }
    if (cloth) n++;
  }
  fs.writeFileSync(path.join(REF, `${id}.png`), png(COLS * W, ROWS * H, (x, y) => { const i = (y * COLS * W + x) * 4; return [mine[i], mine[i + 1], mine[i + 2], mine[i + 3]]; }));
  pixels += n; checked++;
}
const kb = f => (fs.statSync(path.join(OUT, f)).size / 1024).toFixed(1);
const list = fs.readdirSync(OUT).filter(f => f.startsWith('outfit_')).sort();
console.log(`assets/body/lifter: ${list.length} outfit layers, ${list.reduce((s, f) => s + +kb(f), 0).toFixed(0)} KB; palette ${PW}x${rows.length} (rows ${baseRow}-${rows.length - 1}: top, bottom, shoes, trim x ${IDS.join(', ')})`);
console.log(`OK: ${checked} outfits: every layer pixel on its own body piece, every cloth pixel covered once (${pixels} cloth pixels in all), palette rows complete, groups valid; reference sheets written to assets/outfits/`);
