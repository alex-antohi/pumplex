// Dumps a body's leg parts (shorts, thighL, shinL, shoeL: today's 2D front art, palette codes) + palette rows for groups 0..7, for make_legs.py
import fs from 'node:fs';
const WT = process.argv[2];
const ARGS = process.argv.slice(3), flag = (n, d) => { const a = ARGS.find((x) => x.startsWith('--' + n + '=')); return a ? a.slice(n.length + 3) : d; };   // --body=M04 (default) --out=<dir> (default: this blender/ folder, today's file names)
const BODY = flag('body', 'M04'), OUT = flag('out', WT + '/docs/moodboard/lifter-3d/blender'); fs.mkdirSync(OUT, { recursive: true });
const { decode } = await import('file:///' + WT + '/tools/moodboard/png.mjs');
const L = await import('file:///' + WT + '/docs/moodboard/lifter-3d/lifter3d.mjs');
const img = (p) => { const d = decode(fs.readFileSync(WT + '/' + p)); return { data: d.data, width: d.w, height: d.h }; };
const pal = img('assets/body/lifter/palette.png'), parts = img('assets/body/parts-new/parts.png');
const J = JSON.parse(fs.readFileSync(WT + '/assets/body/parts-new/parts.json')), body = J.bodies[BODY];
if (!body) throw new Error('no body ' + BODY + ' in parts.json');
const out = { parts: {}, pivots: {}, rgb: {} };
for (const id of ['shorts', 'thighL', 'shinL', 'shoeL', 'thighR', 'shinR', 'shoeR']) {
  const p = body.parts.find((q) => q.id === id), a = [];
  for (let y = 0; y < p.h; y++) for (let x = 0; x < p.w; x++) { const i = ((p.rect.y + y) * parts.width + p.rect.x + x) * 4; a.push(parts.data[i + 3] ? parts.data[i] * 256 + parts.data[i + 1] : -1); }
  out.parts[id] = { x0: p.x0, y0: p.y0, w: p.w, h: p.h, a }; out.pivots[id] = body.pivots[id];
}
const rowOf = L.rowFor({ skin: 'light', hair: 'brown', outfit: 'scrapper' });
for (let g = 0; g < 8; g++) { const r = rowOf(g); out.rgb[g] = []; for (let c = 0; c < pal.width; c++) { const i = (r * pal.width + c) * 4; out.rgb[g].push(pal.data[i + 3] ? [pal.data[i], pal.data[i + 1], pal.data[i + 2]] : null); } }
fs.writeFileSync(OUT + '/legs_art.json', JSON.stringify(out));
for (const id of ['shorts', 'thighL', 'shinL', 'shoeL']) { const q = out.parts[id]; console.log(id, q.x0, q.y0); for (let y = 0; y < q.h; y++) console.log(q.a.slice(y * q.w, y * q.w + q.w).map((c) => c < 0 ? ' . ' : (c >> 8).toString() + (c & 255).toString(16).padStart(2, '0')).join(' ')); }
console.log(JSON.stringify(out.rgb[5]), JSON.stringify(out.rgb[6]), JSON.stringify(out.rgb[7]), JSON.stringify(out.rgb[1]));
