/* Index colours for the lifter (docs/moodboard/pixel-art-production.md, solution 1).
 *
 *   node tools/art/palette_index.mjs
 *
 * Reads the finished look sheets that tools/art_hd/characters.mjs draws:
 *   assets/body/body_atlas.png                 light skin + brown hair (the drawn atlas)
 *   assets/body/looks/body_<skin>_<hair>.png   the other skin and hair pairs
 *   assets/body/looks/beard_<hair>.png         beard overlays
 * and writes what the app ships instead (assets/body/index/):
 *   body.png      every pixel says WHICH colour, not the colour: red = group, green = column
 *   beard.png     the same for the beard overlay
 *   palette.png   the colour table: one row per look, one column per colour of a group
 *                 row 0: fixed colours (ink, eyes, top, shorts, shoes, visor ...)
 *                 then one row per skin, per hair and per beard colour (order of SKINS, HAIRS)
 * Groups: 0 fixed, 1 skin, 2 hair, 3 beard. The app's shader (shaders/palette.frag) looks the
 * colour up in palette.png with the rows of the chosen skin and hair.
 *
 * The tool fails unless the index + palette rebuild every look sheet pixel for pixel.
 * A new skin or hair colour: add its sheet (characters.mjs), add the id here and in
 * lib/game/rules.dart (same order), run this tool. No npm packages.
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { png, decode } from "file:///C:/Users/Anca/source/repos/pumplex/tools/moodboard/png.mjs";

const ROOT = "C:/Users/Anca/source/repos/pumplex/docs/moodboard/body-comp/out-hip";
const BODY = path.join(ROOT, 'assets/body');
const OUT = path.join(BODY, 'index');
// Same order as skinIds and hairIds in lib/game/rules.dart: the rows follow it.
const SKINS = ['light', 'deep'], HAIRS = ['brown', 'blonde'];
const G = { fixed: 0, skin: 1, hair: 2, beard: 3 };

const read = f => decode(fs.readFileSync(path.join(BODY, f)));
const bodyFile = (s, h) => (s === SKINS[0] && h === HAIRS[0] ? 'body_atlas.png' : `looks/body_${s}_${h}.png`);
const body = {}; for (const s of SKINS) for (const h of HAIRS) body[`${s}_${h}`] = read(bodyFile(s, h));
const beard = {}; for (const h of HAIRS) beard[h] = read(`looks/beard_${h}.png`);
const base = body[`${SKINS[0]}_${HAIRS[0]}`], W = base.w, H = base.h, N = W * H;
for (const im of [...Object.values(body), ...Object.values(beard)]) if (im.w !== W || im.h !== H) throw new Error('sheet sizes differ');

const key = (d, i) => (d[i] << 16) | (d[i + 1] << 8) | d[i + 2];
const lum = k => 0.299 * (k >> 16) + 0.587 * ((k >> 8) & 255) + 0.114 * (k & 255);
const fail = m => { console.error('FAIL: ' + m); process.exit(1); };

/* 1. Which group does each pixel belong to? Compare the sheets. */
const group = new Int8Array(N).fill(-1);
for (let p = 0; p < N; p++) {
  const i = p * 4, a = base.data[i + 3];
  for (const im of Object.values(body)) if (im.data[i + 3] !== a) fail(`alpha differs between looks at pixel ${p}`);
  if (a === 0) continue;
  if (a !== 255) fail(`half-transparent pixel ${p % W},${Math.floor(p / W)}`);
  const b = key(base.data, i);
  const bySkin = SKINS.some(s => key(body[`${s}_${HAIRS[0]}`].data, i) !== b);
  const byHair = HAIRS.some(h => key(body[`${SKINS[0]}_${h}`].data, i) !== b);
  if (bySkin && byHair) fail(`pixel ${p} changes with skin AND hair`);
  group[p] = bySkin ? G.skin : byHair ? G.hair : G.fixed;
}

/* 2. Columns: the distinct base colours of each group, dark to light. */
const columns = gi => {
  const set = new Set();
  for (let p = 0; p < N; p++) if (group[p] === gi) set.add(key(base.data, p * 4));
  return [...set].sort((a, b) => lum(a) - lum(b) || a - b);
};
const cols = { [G.fixed]: columns(G.fixed), [G.skin]: columns(G.skin), [G.hair]: columns(G.hair) };
const beardSet = new Set();
for (let p = 0; p < N; p++) if (beard[HAIRS[0]].data[p * 4 + 3]) beardSet.add(key(beard[HAIRS[0]].data, p * 4));
cols[G.beard] = [...beardSet].sort((a, b) => lum(a) - lum(b) || a - b);
for (const [g, c] of Object.entries(cols)) if (c.length > 255) fail(`group ${g} has ${c.length} colours (max 255)`);

/* 3. Palette rows: the colour each column has in each look (must be one colour). */
function row(gi, sheet, mask) {
  const out = new Array(cols[gi].length).fill(null);
  for (let p = 0; p < N; p++) {
    if (!mask(p)) continue;
    const c = cols[gi].indexOf(key(gi === G.beard ? beard[HAIRS[0]].data : base.data, p * 4)), v = key(sheet.data, p * 4);
    if (out[c] === null) out[c] = v; else if (out[c] !== v) fail(`group ${gi} column ${c} has two colours in one look`);
  }
  return out;
}
const rows = [row(G.fixed, base, p => group[p] === G.fixed)];
for (const s of SKINS) rows.push(row(G.skin, body[`${s}_${HAIRS[0]}`], p => group[p] === G.skin));
for (const h of HAIRS) rows.push(row(G.hair, body[`${SKINS[0]}_${h}`], p => group[p] === G.hair));
for (const h of HAIRS) rows.push(row(G.beard, beard[h], p => beard[HAIRS[0]].data[p * 4 + 3] > 0));
const PW = Math.max(...rows.map(r => r.length)), PH = rows.length;

/* 4. Write the index sheets and the palette. */
const idxBody = p => group[p] < 0 ? [0, 0, 0, 0] : [group[p], cols[group[p]].indexOf(key(base.data, p * 4)), 0, 255];
const idxBeard = p => { const i = p * 4; return beard[HAIRS[0]].data[i + 3] ? [G.beard, cols[G.beard].indexOf(key(beard[HAIRS[0]].data, i)), 0, 255] : [0, 0, 0, 0]; };
const bodyIdx = Array.from({ length: N }, (_, p) => idxBody(p)), beardIdx = Array.from({ length: N }, (_, p) => idxBeard(p));
fs.mkdirSync(OUT, { recursive: true });
fs.writeFileSync(path.join(OUT, 'body.png'), png(W, H, (x, y) => bodyIdx[y * W + x]));
fs.writeFileSync(path.join(OUT, 'beard.png'), png(W, H, (x, y) => beardIdx[y * W + x]));
fs.writeFileSync(path.join(OUT, 'palette.png'), png(PW, PH, (x, y) => {
  const v = rows[y][x]; return v === null || v === undefined ? [0, 0, 0, 0] : [v >> 16, (v >> 8) & 255, v & 255, 255];
}));

/* 5. Proof: rebuild every sheet from the files just written, as the shader does. */
const pal = decode(fs.readFileSync(path.join(OUT, 'palette.png')));
const bi = decode(fs.readFileSync(path.join(OUT, 'body.png'))), be = decode(fs.readFileSync(path.join(OUT, 'beard.png')));
const rowOf = { skin: s => 1 + SKINS.indexOf(s), hair: h => 1 + SKINS.length + HAIRS.indexOf(h), beard: h => 1 + SKINS.length + HAIRS.length + HAIRS.indexOf(h) };
function rebuild(idx, skin, hair) {
  const d = new Uint8Array(N * 4);
  for (let p = 0; p < N; p++) {
    const i = p * 4; if (!idx.data[i + 3]) continue;
    const g = idx.data[i], c = idx.data[i + 1];
    const r = g === G.fixed ? 0 : g === G.skin ? rowOf.skin(skin) : g === G.hair ? rowOf.hair(hair) : rowOf.beard(hair);
    const q = (r * PW + c) * 4; d[i] = pal.data[q]; d[i + 1] = pal.data[q + 1]; d[i + 2] = pal.data[q + 2]; d[i + 3] = 255;
  }
  return d;
}
const same = (a, b) => { for (let i = 0; i < a.length; i++) if (a[i] !== b[i]) return false; return true; };
let checked = 0;
for (const s of SKINS) for (const h of HAIRS) { if (!same(rebuild(bi, s, h), body[`${s}_${h}`].data)) fail(`body ${s}/${h} does not rebuild`); checked++; }
for (const h of HAIRS) { if (!same(rebuild(be, SKINS[0], h), beard[h].data)) fail(`beard ${h} does not rebuild`); checked++; }

const kb = f => (fs.statSync(path.join(OUT, f)).size / 1024).toFixed(1) + ' KB';
console.log(`index: ${W}x${H}, palette ${PW}x${PH} (fixed ${cols[G.fixed].length}, skin ${cols[G.skin].length}, hair ${cols[G.hair].length}, beard ${cols[G.beard].length} colours)`);
console.log(`body.png ${kb('body.png')}, beard.png ${kb('beard.png')}, palette.png ${kb('palette.png')}`);
console.log(`OK: ${checked} sheets rebuild pixel for pixel`);
