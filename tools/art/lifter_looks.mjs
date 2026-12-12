/* Lifter looks for the app (paper-doll layers, docs/moodboard/pixel-art-production.md).
 *
 *   node tools/art/lifter_looks.mjs
 *
 * ONE COMMAND for everything the app ships for the lifter: it first runs tools/art/lifter_bodies.mjs
 * (the 50 rule-made bodies -> assets/body/parts/; stops here when a must check of the generator fails),
 * then draws the looks the owner picked on docs/moodboard/lifter-looks/ with the page's own rules
 * (tools/art/lifter_looks_draw.mjs) for every cell of assets/body/parts/ and writes what the app
 * ships (assets/body/lifter/), all in index colours (red = group, green = column, see
 * shaders/palette.frag):
 *   body.png            the body with its drawn hair taken off (bald base)       5 x 10 cells of 104 x 128
 *   hair_<style>.png    one hair style in front of the body                      5 x 10 cells of 104 x (HEAD + 128)
 *   hair_<style>_back.png  the part of a style behind the body (long, pigtails)  same
 *   face_<facial>.png   one facial hair style                                    same
 *   palette.png         row 0 fixed colours, then one row per skin, then one row per hair colour
 *                       (order of SKINS and HAIRS here = paletteSkinIds and paletteHairIds in lib/game/rules.dart)
 *   outfit_<class>_<piece>.png and the clothes rows of palette.png: made by tools/art/lifter_outfits.mjs,
 *                       which this tool runs last (D221), on the same assets/body/parts/ (it also writes the reference sheets
 *                       assets/outfits/<class>.png)
 * The hair and face cells have HEAD extra rows on top: tall styles (bun, spikes, mohawk, afro)
 * rise above the body cell. The app draws those layers HEAD rows higher.
 * Blue in an index pixel = opacity of that pixel (0 = opaque): stubble is the hair colour laid
 * over the skin at that opacity.
 *
 * Reads assets/body/parts/ (body.png, beard.png, palette.png: made by tools/art/lifter_bodies.mjs, whose palette is the
 * index palette plus the lips and blush columns). assets/body/index/ (made once by tools/art/palette_index.mjs) is only the
 * source of the heads for lifter_bodies.mjs and is never written here.
 * Fails unless the files written rebuild the page's drawing for every body, skin, hair colour,
 * style and facial hair. No npm packages.
 */
import fs from 'node:fs';
import { execFileSync } from 'node:child_process';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { png, decode } from '../moodboard/png.mjs';
import { init, pal, CW, CH, SKINS, HAIRS, STYLES, FACIAL, INK, PINK, skinRamp, hairRamp, cell, STYLE, FACE } from './lifter_looks_draw.mjs';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..');
const SRC = path.join(ROOT, 'assets/body/parts'), OUT = path.join(ROOT, 'assets/body/lifter');
const COLS = 5, ROWS = 10, HEAD = 16;            // HEAD: index rows above each cell (8 art px)
const V = 'B';                                   // the page's version B: the owner's picks
const T0 = Date.now();
const fail = m => { console.error('FAIL: ' + m); process.exit(1); };

/* ---------- the bodies first: lifter_bodies.mjs writes assets/body/parts/ (and fails when a must check of the generator fails) ---------- */
{
  let text;
  try { text = execFileSync(process.execPath, [path.join(path.dirname(fileURLToPath(import.meta.url)), 'lifter_bodies.mjs')], { encoding: 'utf8', maxBuffer: 1 << 26 }); }
  catch (e) { process.stdout.write(String(e.stdout || '')); fail('tools/art/lifter_bodies.mjs failed (a must check of the generator, see above)'); }
  const keep = text.split('\n').filter(l => /^[a-f]\. (MUST|REPORT)|MUST  female head|shoulders: |^all MUST|MUST CHECKS|cells failing/.test(l));
  console.log('bodies (tools/art/lifter_bodies.mjs):\n  ' + keep.join('\n  '));
}
const read = f => { const im = decode(fs.readFileSync(path.join(SRC, f))); return { width: im.w, height: im.h, data: im.data }; };
const body = read('body.png'), beard = read('beard.png'), oldPal = read('palette.png');
if (body.width !== COLS * CW || body.height !== ROWS * CH) fail(`body.png is ${body.width}x${body.height}, not ${COLS * CW}x${ROWS * CH}`);
// crop and sweep copy the drawn hair of two cells of the OLD atlas (the generated bodies are bald): assets/body/index/ is read for that, never written
const idxRead = f => { const im = decode(fs.readFileSync(path.join(ROOT, 'assets/body/index', f))); return { width: im.w, height: im.h, data: im.data }; };
init(body, beard, oldPal, { body: idxRead('body.png'), beard: idxRead('beard.png'), pal: idxRead('palette.png') });

/* ---------- palette: fixed row (old row 0), skins, hairs ---------- */
const fixed = [];
for (let x = 0; x < oldPal.width; x++) { const i = x * 4; fixed.push(oldPal.data[i + 3] ? [oldPal.data[i], oldPal.data[i + 1], oldPal.data[i + 2]] : null); }
const fixedCol = rgb => { let c = fixed.findIndex(f => f && f.every((v, j) => v === rgb[j])); if (c < 0) { fixed.push(rgb.slice()); c = fixed.length - 1; } return c; };
const INK_COL = fixedCol(INK), PINK_COL = fixedCol(PINK);
const extraCols = new Map();                      // any other fixed colour a style uses ({col})
const skinRows = SKINS.map(s => skinRamp(V, s)), hairRows = HAIRS.map(h => hairRamp(V, h));
const palRows = () => [fixed, ...skinRows, ...hairRows];

/* ---------- draw every cell ---------- */
const H2 = HEAD + CH;                             // cell height of the head layers
const bald = new Uint8Array(COLS * CW * ROWS * CH * 4);
const layer = () => new Uint8Array(COLS * CW * ROWS * H2 * 4);
const hair = Object.fromEntries(STYLES.map(s => [s, { front: layer(), back: layer(), backUsed: false }]));
const face = Object.fromEntries(FACIAL.filter(f => f !== 'none').map(f => [f, layer()]));
const setPx = (img, w, x, y, rgba) => { const i = (y * w + x) * 4; img[i] = rgba[0]; img[i + 1] = rgba[1]; img[i + 2] = rgba[2]; img[i + 3] = rgba[3]; };
const cells = {};
let highest = 0;
for (let cy = 0; cy < ROWS; cy++) for (let cx = 0; cx < COLS; cx++) {
  const C = cell([cx, cy]);
  if (C.vy < 0 || C.my < 0) fail(`cell ${cx},${cy}: no visor or mouth found`);
  cells[`${cx},${cy}`] = C;
  for (let k = 0; k < CW * CH; k++) if (C.bg[k] >= 0)
    setPx(bald, COLS * CW, cx * CW + (k % CW), cy * CH + Math.floor(k / CW), [C.bg[k], C.bc[k], 0, 255]);
  const put = (img, map, keepBehind) => {
    for (const [k, p] of map) {
      if (!!p.behind !== keepBehind) continue;
      const x = ((k % CW) + CW) % CW, y = Math.floor(k / CW);
      if (y < -HEAD || y >= CH) fail(`cell ${cx},${cy}: pixel at row ${y} is outside the layer`);
      highest = Math.max(highest, -y);
      let rgba;
      if (p.ink) rgba = [0, INK_COL, 0, 255];
      else if (p.col) { const key = p.col.join(','); if (!extraCols.has(key)) extraCols.set(key, fixedCol(p.col)); rgba = [0, extraCols.get(key), 0, 255]; }
      else if (p.mix) rgba = [2, p.mix[0], Math.max(1, Math.round(p.mix[1] * 255)), 255];
      else rgba = [2, p.t, 0, 255];
      setPx(img, COLS * CW, cx * CW + x, cy * H2 + HEAD + y, rgba);
    }
  };
  for (const s of STYLES) { const m = STYLE[s](C); put(hair[s].front, m, false); put(hair[s].back, m, true); if ([...m.values()].some(p => p.behind)) hair[s].backUsed = true; }
  for (const f of Object.keys(face)) put(face[f], FACE[f](C), false);
}
if (fixed.length > 255) fail('too many fixed colours');

/* ---------- write ---------- */
fs.mkdirSync(OUT, { recursive: true });
for (const f of fs.readdirSync(OUT)) if (f.endsWith('.png')) fs.unlinkSync(path.join(OUT, f));   // no stale layers
const write = (f, img, w, h) => fs.writeFileSync(path.join(OUT, f), png(w, h, (x, y) => { const i = (y * w + x) * 4; return [img[i], img[i + 1], img[i + 2], img[i + 3]]; }));
write('body.png', bald, COLS * CW, ROWS * CH);
for (const s of STYLES) { write(`hair_${s}.png`, hair[s].front, COLS * CW, ROWS * H2); if (hair[s].backUsed) write(`hair_${s}_back.png`, hair[s].back, COLS * CW, ROWS * H2); }
for (const f of Object.keys(face)) write(`face_${f}.png`, face[f], COLS * CW, ROWS * H2);
const rows = palRows(), PW = Math.max(...rows.map(r => r.length));
fs.writeFileSync(path.join(OUT, 'palette.png'), png(PW, rows.length, (x, y) => { const c = rows[y][x]; return c ? [c[0], c[1], c[2], 255] : [0, 0, 0, 0]; }));

/* ---------- proof: rebuild looks from the files, as the app does, against the page's drawing ---------- */
const load = f => decode(fs.readFileSync(path.join(OUT, f)));
const P = load('palette.png');
const colour = (g, c, skin, hairId) => { const r = g === 0 ? 0 : g === 1 ? 1 + SKINS.indexOf(skin) : 1 + SKINS.length + HAIRS.indexOf(hairId); const q = (r * P.w + c) * 4;
  if (!P.data[q + 3]) fail(`palette row ${r} column ${c} is empty`); return [P.data[q], P.data[q + 1], P.data[q + 2]]; };
const files = { body: load('body.png') };
for (const s of STYLES) { files['hair_' + s] = load(`hair_${s}.png`); if (hair[s].backUsed) files[`hair_${s}_back`] = load(`hair_${s}_back.png`); }
for (const f of Object.keys(face)) files['face_' + f] = load(`face_${f}.png`);
// the app: back hair, body, facial hair, front hair (outfits are separate art, left out here)
function appLook(cx, cy, skin, hairId, style, facial) {
  const out = new Map();                           // key y*CW+x (y from -HEAD) -> [r,g,b]
  const over = (im, h, top) => { for (let y = 0; y < h; y++) for (let x = 0; x < CW; x++) {
    const i = (((cy * h + y) * im.w) + cx * CW + x) * 4; if (!im.data[i + 3]) continue;
    const k = (y - top) * CW + x, col = colour(im.data[i], im.data[i + 1], skin, hairId), a = im.data[i + 2];
    if (a) { const u = out.get(k); out.set(k, u.map((v, j) => v * (1 - a / 255) + col[j] * (a / 255))); } else out.set(k, col);
  } };
  if (files[`hair_${style}_back`]) over(files[`hair_${style}_back`], H2, HEAD);
  over(files.body, CH, 0);
  if (facial !== 'none') over(files['face_' + facial], H2, HEAD);
  over(files['hair_' + style], H2, HEAD);
  return out;
}
// the page (drawLifter in docs/moodboard/lifter-looks/index.html), without the canvas
function pageLook(cx, cy, skin, hairId, style, facial) {
  const C = cells[`${cx},${cy}`], sk = skinRamp(V, skin), hr = hairRamp(V, hairId), oldP = pal(), out = new Map();
  for (let k = 0; k < CW * CH; k++) { const g = C.bg[k]; if (g < 0) continue; const q = C.bc[k] * 4;
    out.set(k, g === 1 ? sk[C.bc[k]] : [oldP.data[q], oldP.data[q + 1], oldP.data[q + 2]]); }
  const lay = mp => { for (const [k, p] of mp) {
    if (p.behind && k >= 0 && k < CW * CH && C.bg[k] >= 0) continue;
    if (p.mix) { const a = out.get(k), b = hr[p.mix[0]], w = p.mix[1]; out.set(k, a.map((v, j) => Math.round(v * (1 - w) + b[j] * w))); continue; }
    out.set(k, p.ink ? INK : p.col ? p.col : hr[p.t]); } };
  const m = STYLE[style](C), split = b => new Map([...m].filter(([, p]) => !!p.behind === b));
  lay(split(true)); lay(FACE[facial](C)); lay(split(false));
  return out;
}
let checked = 0, worst = 0;
const sameLook = (a, b, what) => {
  if (a.size !== b.size) fail(`${what}: ${a.size} pixels in the app, ${b.size} on the page`);
  for (const [k, v] of b) { const u = a.get(k); if (!u) fail(`${what}: pixel ${k} missing in the app`);
    const d = Math.max(...v.map((x, j) => Math.abs(x - u[j]))); worst = Math.max(worst, d);
    if (d > 2) fail(`${what}: pixel ${k % CW},${Math.floor(k / CW)} is ${u.map(Math.round)} in the app, ${v} on the page`); }
  checked++;
};
for (let cy = 0; cy < ROWS; cy++) for (let cx = 0; cx < COLS; cx++)
  for (const style of STYLES) for (const facial of FACIAL) {
    const skin = SKINS[(cx + cy + checked) % SKINS.length], hairId = HAIRS[(cx * 3 + cy + checked) % HAIRS.length];
    sameLook(appLook(cx, cy, skin, hairId, style, facial), pageLook(cx, cy, skin, hairId, style, facial), `cell ${cx},${cy} ${skin}/${hairId}/${style}/${facial}`);
  }
for (const skin of SKINS) for (const hairId of HAIRS)
  sameLook(appLook(1, 2, skin, hairId, 'long', 'full'), pageLook(1, 2, skin, hairId, 'long', 'full'), `colours ${skin}/${hairId}`);

// the clothes: layers and palette rows from the body, proved against the outfit drawing (D221)
const outfitTool = path.join(path.dirname(fileURLToPath(import.meta.url)), 'lifter_outfits.mjs');
try { process.stdout.write(execFileSync(process.execPath, [outfitTool], { env: { ...process.env, ART_OUT: ROOT }, encoding: 'utf8', maxBuffer: 1 << 26 })); }
catch (e) { process.stdout.write(String(e.stdout || '')); process.stderr.write(String(e.stderr || '')); fail('tools/art/lifter_outfits.mjs failed (see above)'); }

const kb = f => (fs.statSync(path.join(OUT, f)).size / 1024).toFixed(1);
/* ---------- the shipped body picture: the rest picture of the NEW bodies (D226) ----------
 * assets/body/parts-new/rest.png (made by tools/art/lifter_fix.mjs --src new --split --hidden: the waist line of F02 F03 F04 F12,
 * the dark neck kept, the pointy neck tick removed) is the owner's pick for body.png. The bodies of lifter_bodies.mjs above are the same
 * bodies without those three owner fixes, so the two pictures may differ by a few pixels only; the hair, beard and outfit layers
 * (drawn on the generated bodies) do not change. Same size, same index colours. */
{
  const restFile = path.join(ROOT, 'assets/body/parts-new/rest.png');
  if (fs.existsSync(restFile)) {
    const rest = decode(fs.readFileSync(restFile)), mine = decode(fs.readFileSync(path.join(OUT, 'body.png')));
    if (rest.w !== mine.w || rest.h !== mine.h) fail(`assets/body/parts-new/rest.png is ${rest.w}x${rest.h}, not ${mine.w}x${mine.h}`);
    let diff = 0; for (let i = 0; i < rest.data.length; i += 4) if (rest.data[i] !== mine.data[i] || rest.data[i + 1] !== mine.data[i + 1] || rest.data[i + 2] !== mine.data[i + 2] || rest.data[i + 3] !== mine.data[i + 3]) diff++;
    if (diff > 400) fail(`assets/body/parts-new/rest.png differs from the generated bodies in ${diff} px (more than the owner fixes: 400); rebuild one of them`);
    fs.copyFileSync(restFile, path.join(OUT, 'body.png'));
    console.log(`body.png = assets/body/parts-new/rest.png (the owner fixes: ${diff} px differ from the generated bodies)`);
  }
}
const list = fs.readdirSync(OUT).filter(f => f.endsWith('.png')).sort();
const finalPal = decode(fs.readFileSync(path.join(OUT, 'palette.png')));
const nHair = list.filter(f => /^hair_/.test(f)).length, nFace = list.filter(f => /^face_/.test(f)).length, nOutfit = list.filter(f => /^outfit_/.test(f)).length;
console.log(`assets/body/lifter: ${list.length} files, ${list.reduce((s, f) => s + +kb(f), 0).toFixed(0)} KB; looks palette ${PW}x${rows.length} (${fixed.length} fixed, ${SKINS.length} skins, ${HAIRS.length} hair colours); final palette.png ${finalPal.w}x${finalPal.h}`);
console.log(`highest hair pixel: ${highest} rows above the cell (room: ${HEAD})${highest > HEAD ? '  TOO HIGH' : '  ok'}`);
console.log(`OK: ${checked} looks rebuild from the files (largest colour difference ${worst.toFixed(1)}, stubble rounding)`);
console.log(`50 bodies, ${nHair} hair layers, ${nFace} beard layers, ${nOutfit} outfit layers   (${((Date.now() - T0) / 1000).toFixed(1)} s)`);
