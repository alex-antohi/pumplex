// Dumps M04's head pictures (front = today's 2D art, side/back/top = drawn/M04_head.png) as palette codes + outline masks, for make_head.py
import fs from 'node:fs';
const WT = process.argv[2];
const { decode } = await import('file:///' + WT + '/tools/moodboard/png.mjs');
const L = await import('file:///' + WT + '/docs/moodboard/lifter-3d/lifter3d.mjs');
const img = (p) => { const d = decode(fs.readFileSync(WT + '/' + p)); return { data: d.data, width: d.w, height: d.h }; };
const A = 'assets/body/lifter/', pal = img(A + 'palette.png'), parts = img('assets/body/parts-new/parts.png');
const J = JSON.parse(fs.readFileSync(WT + '/assets/body/parts-new/parts.json')), body = J.bodies.M04, [cx, cy] = body.cell;
const lay = (f, h) => L.cellTex(img(A + f), cx * 104, cy * h, 104, h, L.OX, h === 128 ? L.OY : 0);
const layers = { hair: lay('hair_crop.png', 144) };
const dj = JSON.parse(fs.readFileSync(WT + '/docs/moodboard/lifter-3d/drawn/M04_head.json')), dimg = img('docs/moodboard/lifter-3d/drawn/M04_head.png');
const drawn = { head: L.loadDrawn(dimg, dj) };
const boxes = L.buildBoxes(body, parts, { ...layers, drawn });
const hb = boxes.find((b) => b.id === 'head'), hf = boxes.find((b) => b.id === 'hairFront');
const w = hb.x1 - hb.x0, h = hb.y1 - hb.y0, fr = new Int16Array(w * h).fill(-1);
for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) { const k = (hb.y0 + y) * L.FW + hb.x0 + x; if (hb.tex[k] < 0) continue; fr[y * w + x] = hf && hf.tex[k] >= 0 ? hf.tex[k] : hb.tex[k]; }
const pic = (a, e, w, h) => { const m = L.rimMaps(a, e, w, h), o = new Uint8Array(w * h); for (let i = 0; i < w * h; i++) if (a[i] >= 0 && m.inner[i] !== a[i]) o[i] = 1; return { w, h, a: Array.from(a), inner: Array.from(m.inner), o: Array.from(o) }; };
const d = drawn.head, out = { front: pic(fr, null, w, h), side: pic(d.side.a, d.side.e, d.side.w, d.side.h), back: pic(d.back.a, d.back.e, d.back.w, d.back.h), top: pic(d.top.a, d.top.e, d.top.w, d.top.h) };
const rowOf = L.rowFor({ skin: 'light', hair: 'brown', outfit: 'scrapper' }), rgb = {};
for (const g of [0, 1, 2, 3]) { const r = rowOf(g); rgb[g] = []; for (let c = 0; c < pal.width; c++) { const i = (r * pal.width + c) * 4; rgb[g].push(pal.data[i + 3] ? [pal.data[i], pal.data[i + 1], pal.data[i + 2]] : null); } }
out.rgb = rgb; out.ink = L.INK ?? 0;
fs.writeFileSync(WT + '/docs/moodboard/lifter-3d/blender/art.json', JSON.stringify(out));
console.log(w, h, 'side', d.side.w, d.side.h, 'back', d.back.w, d.back.h, 'top', d.top.w, d.top.h, 'ink', out.ink, 'pal', pal.width, pal.height);
