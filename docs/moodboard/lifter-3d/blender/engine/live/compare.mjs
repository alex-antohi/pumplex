// engine/live/compare.mjs: live frames vs Blender frames. Counts differing pixels, writes out/cmp_<name>.png (Blender | live | live no shadows | diff, x3) and out/numbers.json.
// Usage: node compare.mjs [--bias=0.6]   (renders itself, so the bias can be swept)
import fs from 'node:fs'; import path from 'node:path'; import { fileURLToPath } from 'node:url';
import { encodePng, decodePng } from './png.mjs';
import { loadVoxels, loadSkeleton, fkParts, makeRenderer, setBias, TUNE } from './render_live.mjs';
const HERE = path.dirname(fileURLToPath(import.meta.url)), ENGINE = path.dirname(HERE);
const bias = process.argv.find((a) => a.startsWith('--bias=')); if (bias) setBias(parseFloat(bias.slice(7)));
for (const k of ['amb', 'sun', 'slope', 'bias1', 'sm', 'aof', 'k', 'tie']) { const a = process.argv.find((x) => x.startsWith('--' + k + '=')); if (a) TUNE[k] = parseFloat(a.split('=')[1]); }
const quiet = process.argv.includes('--quiet');
const vox = loadVoxels(path.join(HERE, 'M04_voxels.bin'), path.join(HERE, 'M04_voxels.json')), J = loadSkeleton(path.join(ENGINE, 'skeletons', 'M04.json')), R = makeRenderer(vox);
const poses = JSON.parse(fs.readFileSync(path.join(HERE, process.env.POSES || 'poses_ref.json'), 'utf8')), W = 160, H = 160, SC = 3, nums = {};
const same = (a, b, k) => a[k] === b[k] && a[k + 1] === b[k + 1] && a[k + 2] === b[k + 2];
function cmp(ref, live) {       // pixels differ when: one is opaque and the other not, or both opaque with other colour. alpha of the Blender frame is 0 / 255 already
  let diff = 0, sil = 0, col = 0, opaqueUnion = 0, opaqueRef = 0, m = new Uint8Array(W * H);
  for (let i = 0; i < W * H; i++) { const k = i * 4, ao = ref[k + 3] > 127, bo = live[k + 3] > 127; if (ao || bo) opaqueUnion++; if (ao) opaqueRef++;
    if (ao !== bo) { sil++; diff++; m[i] = 1; } else if (ao && !same(ref, live, k)) { col++; diff++; m[i] = 2; } }
  return { diff, silhouette: sil, colour: col, opaque_union: opaqueUnion, opaque_blender: opaqueRef, diff_pct: +(100 * diff / opaqueUnion).toFixed(2), mask: m };
}
const pad = 6, sheet = { w: (W * SC + pad) * 4 - pad, h: H * SC }; let tot = { shadow: 0, noshadow: 0, union: 0 };
for (const t of poses) {
  const ref = decodePng(fs.readFileSync(path.join(HERE, 'ref', t.name + '_' + String(t.angle).padStart(3, '0') + '.png'))).rgba, parts = fkParts(J, t.pose);
  const A = new Uint8Array(R.render(parts, t.angle, true)), B = new Uint8Array(R.render(parts, t.angle, false));
  const ca = cmp(ref, A), cb = cmp(ref, B); nums[t.name + '_' + t.angle] = { with_shadows: { ...ca, mask: undefined }, without_shadows: { ...cb, mask: undefined } };
  tot.shadow += ca.diff; tot.noshadow += cb.diff; tot.union += ca.opaque_union;
  const img = new Uint8Array(sheet.w * sheet.h * 4); for (let i = 0; i < img.length; i += 4) { img[i] = 40; img[i + 1] = 40; img[i + 2] = 48; img[i + 3] = 255; }
  const put = (idx, f) => { for (let y = 0; y < H * SC; y++) for (let x = 0; x < W * SC; x++) { const c = f(Math.floor(x / SC), Math.floor(y / SC)); const o = (y * sheet.w + idx * (W * SC + pad) + x) * 4; if (c) { img[o] = c[0]; img[o + 1] = c[1]; img[o + 2] = c[2]; } } };
  const px = (a) => (x, y) => { const k = (y * W + x) * 4; return a[k + 3] > 127 ? [a[k], a[k + 1], a[k + 2]] : [60, 62, 74]; };
  put(0, px(ref)); put(1, px(A)); put(2, px(B));
  put(3, (x, y) => { const v = ca.mask[y * W + x], k = (y * W + x) * 4; if (v === 1) return [255, 40, 40]; if (v === 2) return [255, 210, 40]; return ref[k + 3] > 127 || A[k + 3] > 127 ? [95, 98, 110] : [60, 62, 74]; });
  fs.writeFileSync(path.join(HERE, 'out', 'cmp_' + t.name + '_' + String(t.angle).padStart(3, '0') + '.png'), encodePng(sheet.w, sheet.h, img));
  if (!quiet) console.log(t.name, 'shadows', ca.diff, '(' + ca.diff_pct + '%; sil ' + ca.silhouette + ', col ' + ca.colour + ')  no shadows', cb.diff, '(' + cb.diff_pct + '%; sil ' + cb.silhouette + ', col ' + cb.colour + ')  opaque', ca.opaque_union);
}
const byView = {}; for (const t of poses) { const v = nums[t.name + '_' + t.angle]; const b = (byView[t.angle] ??= { sil: 0, col: 0, col_noshadow: 0, union: 0 }); b.sil += v.with_shadows.silhouette; b.col += v.with_shadows.colour; b.col_noshadow += v.without_shadows.colour; b.union += v.with_shadows.opaque_union; }
for (const [a, b] of Object.entries(byView)) console.log('VIEW', a, 'silhouette px', b.sil, 'colour diff', (100 * b.col / b.union).toFixed(2) + '%', '(no shadows ' + (100 * b.col_noshadow / b.union).toFixed(2) + '%)');
nums._by_view = byView;
nums._total = { shadows_diff_px: tot.shadow, noshadows_diff_px: tot.noshadow, opaque_px: tot.union, shadows_pct: +(100 * tot.shadow / tot.union).toFixed(2), noshadows_pct: +(100 * tot.noshadow / tot.union).toFixed(2), bias: process.argv.find((a) => a.startsWith('--bias=')) || 'default' };
fs.writeFileSync(path.join(HERE, 'out', 'numbers.json'), JSON.stringify(nums, null, 1)); console.log('TOTAL', JSON.stringify(nums._total));
