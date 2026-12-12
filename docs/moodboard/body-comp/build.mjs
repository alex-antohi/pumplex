/* Builds the "after" art for docs/moodboard/body-comp/index.html.
 *
 *   node docs/moodboard/body-comp/build.mjs                 arm fix                -> out/
 *   HIP_FIX=1 node docs/moodboard/body-comp/build.mjs       arm fix + hip fix      -> out-hip/
 *   ARM_FIX=0 node docs/moodboard/body-comp/build.mjs       no fix: must equal assets/ byte for byte (a check of this script)
 *
 * Nothing in tools/ or assets/ is changed. The script copies the three real tools into out/gen/,
 * patches the copies and runs them, so the whole chain is the shipping chain:
 *   tools/art_hd/characters.mjs   (+ the arm fix from body_fix.mjs)  -> out/assets/body/body_atlas.png, looks/, out/assets/outfits/
 *   tools/art/palette_index.mjs   (only its output folder changed)   -> out/assets/body/index/
 *   tools/art/lifter_looks.mjs    (only its folders changed)         -> out/assets/body/lifter/  (body.png, hair, face, palette)
 * The two art tools keep their own proofs (every look must rebuild pixel for pixel).
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { execFileSync } from 'node:child_process';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(HERE, '..', '..', '..');
const HIP = process.env.HIP_FIX === '1';                      // HIP_FIX=1: also widen the shorts over wide thighs, into out-hip/
const OUT = path.join(HERE, HIP ? 'out-hip' : 'out'), GEN = path.join(OUT, 'gen');
const url = (p) => JSON.stringify(pathToFileURL(p).href), str = (p) => JSON.stringify(p.replace(/\\/g, '/'));
const rep = (src, find, to, name) => { if (!src.includes(find)) throw new Error(`patch "${name}": text not found`); return src.replace(find, to); };
fs.rmSync(OUT, { recursive: true, force: true }); fs.mkdirSync(GEN, { recursive: true });

/* ---- 1. characters.mjs + the arm fix ---- */
let c = fs.readFileSync(path.join(ROOT, 'tools/art_hd/characters.mjs'), 'utf8');
c = rep(c, "import { png, decode } from '../moodboard/png.mjs';",
  `import { png, decode } from ${url(path.join(ROOT, 'tools/moodboard/png.mjs'))};\nimport { rebuildArms } from ${url(path.join(HERE, 'body_fix.mjs'))};`, 'imports');
c = rep(c, "const ROOT = path.join(path.dirname(fileURLToPath(import.meta.url)), '..', '..');", `const ROOT = ${str(ROOT)};`, 'root');
// PATCH A: rebuild the arms before the inner-ink step
c = rep(c, "  /* outline: keep the outer 1 px;",
  "  const armFix = process.env.ARM_FIX === '0' ? { keep: new Set() } : rebuildArms({ g, set, W, H, S, T, B, ty0, by1, m, hip: process.env.HIP_FIX === '1' });\n  /* outline: keep the outer 1 px;", 'arm rebuild');
// PATCH B: the inner-ink step leaves the arm's own outline alone
c = rep(c, "x++) if (g(x, y) === 1) {", "x++) if (g(x, y) === 1 && !armFix.keep.has(y * W + x)) {", 'protect arm ink');
// PATCH C: the muscle bulge is part of the new arm shape, so the old bulge loop adds nothing
c = rep(c, "e = Math.round(e); if (e <= 0) continue;", "e = armFix.arms ? 0 : Math.round(e); if (e <= 0) continue;", 'old bulge off');
fs.writeFileSync(path.join(GEN, 'characters.mjs'), c);

/* ---- 2. and 3. the index tools, pointed at out/ ---- */
let p = fs.readFileSync(path.join(ROOT, 'tools/art/palette_index.mjs'), 'utf8');
p = rep(p, "from '../moodboard/png.mjs'", `from ${url(path.join(ROOT, 'tools/moodboard/png.mjs'))}`, 'png');
p = rep(p, "const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..');", `const ROOT = ${str(OUT)};`, 'root');
fs.writeFileSync(path.join(GEN, 'palette_index.mjs'), p);
let l = fs.readFileSync(path.join(ROOT, 'tools/art/lifter_looks.mjs'), 'utf8');
l = rep(l, "from '../moodboard/png.mjs'", `from ${url(path.join(ROOT, 'tools/moodboard/png.mjs'))}`, 'png');
l = rep(l, "from './lifter_looks_draw.mjs'", `from ${url(path.join(ROOT, 'tools/art/lifter_looks_draw.mjs'))}`, 'draw');
l = rep(l, "const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..');", `const ROOT = ${str(OUT)};`, 'root');
fs.writeFileSync(path.join(GEN, 'lifter_looks.mjs'), l);

const run = (f, env = {}) => { const o = execFileSync(process.execPath, [path.join(GEN, f)], { env: { ...process.env, ...env }, encoding: 'utf8' }); process.stdout.write(o.split('\n').map((s) => s && `  ${f}: ${s}`).filter(Boolean).join('\n') + '\n'); };
run('characters.mjs', { ART_OUT: OUT });
run('palette_index.mjs');
if (process.env.FAST !== '1') run('lifter_looks.mjs');   // FAST=1: skip the slow last step while tuning (no out/assets/body/lifter then)
console.log((HIP ? 'arm + hip fix: ' : 'arm fix: ') + path.relative(ROOT, path.join(OUT, 'assets')).replace(/\\/g, '/'));
