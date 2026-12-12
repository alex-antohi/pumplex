// Dumps a body's torso front picture (no outfit, today's 2D art) + part boxes and pivots, for make_torso.py
import fs from 'node:fs';
const WT = process.argv[2];
const ARGS = process.argv.slice(3), flag = (n, d) => { const a = ARGS.find((x) => x.startsWith('--' + n + '=')); return a ? a.slice(n.length + 3) : d; };   // --body=M04 (default) --out=<dir> (default: this blender/ folder, today's file names)
const BODY = flag('body', 'M04'), OUT = flag('out', WT + '/docs/moodboard/lifter-3d/blender'); fs.mkdirSync(OUT, { recursive: true });
const { decode } = await import('file:///' + WT + '/tools/moodboard/png.mjs');
const L = await import('file:///' + WT + '/docs/moodboard/lifter-3d/lifter3d.mjs');
const img = (p) => { const d = decode(fs.readFileSync(WT + '/' + p)); return { data: d.data, width: d.w, height: d.h }; };
const parts = img('assets/body/parts-new/parts.png');
const J = JSON.parse(fs.readFileSync(WT + '/assets/body/parts-new/parts.json')), body = J.bodies[BODY];
if (!body) throw new Error('no body ' + BODY + ' in parts.json');
const boxes = L.buildBoxes(body, parts, {});
const out = { CX: L.CX, FW: L.FW, FH: L.FH, boxes: {}, pivots: {} };
for (const b of boxes) out.boxes[b.id] = { x0: b.x0, x1: b.x1, y0: b.y0, y1: b.y1, z0: b.z0, z1: b.z1 };
for (const k in body.pivots) out.pivots[k] = [body.pivots[k][0] + L.OX, body.pivots[k][1] + L.OY];
const t = boxes.find((b) => b.id === 'torso'), w = t.x1 - t.x0, h = t.y1 - t.y0, a = [];
for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) a.push(t.tex[(t.y0 + y) * L.FW + t.x0 + x]);
const rowOf = L.rowFor({ skin: 'light', hair: 'brown', outfit: 'scrapper' }), pal = img('assets/body/lifter/palette.png'), rgb = {};
for (const g of [0, 1, 2, 3]) { const r = rowOf(g); rgb[g] = []; for (let c = 0; c < pal.width; c++) { const i = (r * pal.width + c) * 4; rgb[g].push(pal.data[i + 3] ? [pal.data[i], pal.data[i + 1], pal.data[i + 2]] : null); } }
const m = L.rimMaps(Int16Array.from(a), null, w, h), o = []; for (let i = 0; i < w * h; i++) o.push(a[i] >= 0 && m.inner[i] !== a[i] ? 1 : 0);
out.front = { w, h, a, inner: Array.from(m.inner), o }; out.rgb = rgb;
fs.writeFileSync(OUT + '/torso_art.json', JSON.stringify(out));
console.log(BODY, JSON.stringify(out.boxes), JSON.stringify(out.pivots), w, h);
