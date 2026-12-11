// engine/live/render_live.mjs: node side of the live renderer (file loading, the CLI). The renderer itself is live_core.mjs (pure, the same file runs in the browser, see compare.html).
// Run: node render_live.mjs            (renders poses_ref.json to out/<name>_<angle>_shadow.png and _noshadow.png, writes out/timing.json)
import fs from 'node:fs'; import path from 'node:path'; import { fileURLToPath, pathToFileURL } from 'node:url';
import { encodePng } from './png.mjs';
import { decodeVoxels, parseSkeleton, fkParts, makeRenderer, setBias, TUNE } from './live_core.mjs';
export * from './live_core.mjs';
const HERE = path.dirname(fileURLToPath(import.meta.url)), ENGINE = path.dirname(HERE);
export function loadVoxels(binPath, metaPath) { return decodeVoxels(fs.readFileSync(binPath), JSON.parse(fs.readFileSync(metaPath, 'utf8'))); }
export function loadSkeleton(file) { return parseSkeleton(JSON.parse(fs.readFileSync(file, 'utf8'))); }

// ------------------------------------------------------------------------------------------------ CLI
if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const vox = loadVoxels(path.join(HERE, 'M04_voxels.bin'), path.join(HERE, 'M04_voxels.json')), J = loadSkeleton(path.join(ENGINE, 'skeletons', 'M04.json'));
  const R = makeRenderer(vox), poses = JSON.parse(fs.readFileSync(path.join(HERE, 'poses_ref.json'), 'utf8')).filter((t, i) => i % 2 === 0 || true); fs.mkdirSync(path.join(HERE, 'out'), { recursive: true });
  const timing = {}; let maxErr = 0;
  const bias = process.argv.find((a) => a.startsWith('--bias=')); if (bias) setBias(parseFloat(bias.slice(7)));
  for (const t of poses) {
    const parts = fkParts(J, t.pose);                       // check the fk port against fk.py
    for (const [name, M] of Object.entries(t.parts)) { const m = parts[name]; for (let i = 0; i < 3; i++) { for (let j = 0; j < 3; j++) maxErr = Math.max(maxErr, Math.abs(m.R[i * 3 + j] - M[i][j])); maxErr = Math.max(maxErr, Math.abs(m.t[i] - M[i][3])); } }
    for (const [tag, sh] of [['shadow', true], ['noshadow', false]]) {
      const img = R.render(parts, t.angle, sh); fs.writeFileSync(path.join(HERE, 'out', t.name + '_' + t.angle + '_' + tag + '.png'), encodePng(R.W, R.H, img));
      const ms = []; for (let i = 0; i < 25; i++) R.render(parts, t.angle, sh);        // warm up (JIT)
      for (let i = 0; i < 100; i++) { const a = process.hrtime.bigint(); R.render(parts, t.angle, sh); ms.push(Number(process.hrtime.bigint() - a) / 1e6); }
      ms.sort((a, b) => a - b); (timing[t.name + '_' + t.angle] ??= {})[tag] = { median_ms: +ms[50].toFixed(2), p90_ms: +ms[90].toFixed(2), min_ms: +ms[0].toFixed(2), faces: R.stats.faces, tris: R.stats.tris, pixel_tests: R.stats.pix, sun_faces: R.stats.shFaces, sun_tris: R.stats.shTris };
    }
  }
  timing._fk_port_max_error_vs_fk_py = maxErr; timing._tune = TUNE;
  fs.writeFileSync(path.join(HERE, 'out', 'timing.json'), JSON.stringify(timing, null, 1)); console.log(JSON.stringify(timing, null, 1));
}
