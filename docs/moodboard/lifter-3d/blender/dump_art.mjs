// Dumps a body's head pictures (default M04; node dump_art.mjs <worktree> [--body=M04] [--out=dir]) (front = today's 2D art, side/back/top = drawn/M04_head.png) as palette codes + outline masks, for make_head.py
import fs from 'node:fs';
const WT = process.argv[2];
const ARGS = process.argv.slice(3), flag = (n, d) => { const a = ARGS.find((x) => x.startsWith('--' + n + '=')); return a ? a.slice(n.length + 3) : d; };   // --body=M04 (default) --out=<dir> (default: this blender/ folder, today's file names)
const BODY = flag('body', 'M04'), OUT = flag('out', WT + '/docs/moodboard/lifter-3d/blender'); fs.mkdirSync(OUT, { recursive: true });
const { decode } = await import('file:///' + WT + '/tools/moodboard/png.mjs');
const L = await import('file:///' + WT + '/docs/moodboard/lifter-3d/lifter3d.mjs');
const img = (p) => { const d = decode(fs.readFileSync(WT + '/' + p)); return { data: d.data, width: d.w, height: d.h }; };
const A = 'assets/body/lifter/', pal = img(A + 'palette.png'), parts = img('assets/body/parts-new/parts.png');
const J = JSON.parse(fs.readFileSync(WT + '/assets/body/parts-new/parts.json')), body = J.bodies[BODY], [cx, cy] = body.cell;
const lay = (f, h) => L.cellTex(img(A + f), cx * 104, cy * h, 104, h, L.OX, h === 128 ? L.OY : 0);
if (!body) throw new Error('no body ' + BODY + ' in parts.json');
const layers = { hair: lay('hair_crop.png', 144) };   // M04-DESIGNED: the hair style (crop) is the same for every body
const dj = JSON.parse(fs.readFileSync(WT + '/docs/moodboard/lifter-3d/drawn/M04_head.json')), dimg = img('docs/moodboard/lifter-3d/drawn/M04_head.png');   // M04-DESIGNED: the head side / back / top pictures are M04's, drawn once; every body gets them (its own front comes from parts.png)
const drawn = { head: L.loadDrawn(dimg, dj) };
const boxes = L.buildBoxes(body, parts, { ...layers, drawn });
const hb = boxes.find((b) => b.id === 'head'), hf = boxes.find((b) => b.id === 'hairFront');
const w = hb.x1 - hb.x0, h = hb.y1 - hb.y0, fr = new Int16Array(w * h).fill(-1);
for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) { const k = (hb.y0 + y) * L.FW + hb.x0 + x; if (hb.tex[k] < 0) continue; fr[y * w + x] = hf && hf.tex[k] >= 0 ? hf.tex[k] : hb.tex[k]; }
const pic = (a, e, w, h) => { const m = L.rimMaps(a, e, w, h), o = new Uint8Array(w * h); for (let i = 0; i < w * h; i++) if (a[i] >= 0 && m.inner[i] !== a[i]) o[i] = 1; return { w, h, a: Array.from(a), inner: Array.from(m.inner), o: Array.from(o) }; };
const d = drawn.head, out = { front: pic(fr, null, w, h), side: pic(d.side.a, d.side.e, d.side.w, d.side.h), back: pic(d.back.a, d.back.e, d.back.w, d.back.h), top: pic(d.top.a, d.top.e, d.top.w, d.top.h) };
// every body but M04: ONE canvas, 34 x 31 (cell x 35-68, rows 4-34, axis in the middle). The front is pasted centred; the female heads (cell rows 6.., 2 rows down) get M04's side / back / top with the 2D art's delete lists (SHAPE-RULE section 3):
// side: rows 6, 7 and depth columns 3, 14 (round 2, note 4: M04's 24 x 25 proportion; round 1 deleted 3, 4, 14, 15); back: rows 6, 7 and columns 9, 10, 19, 20; top: columns 9, 10, 19, 20 and depth rows 3, 14. Rows above a deleted pair move down 2. M04 keeps its own pictures (30 wide, byte-identical file).
if (BODY !== 'M04') {
  const CW = 34, CH = 31, fem = BODY[0] === 'F';
  const xf = (p, delRows, delCols, padTop, W2, offX, offY) => {
    const rows = []; for (let y = 0; y < p.h; y++) if (!delRows.includes(y)) rows.push(y); const cols = []; for (let x = 0; x < p.w; x++) if (!delCols.includes(x)) cols.push(x);
    const top = padTop ? delRows.length : 0, h2 = rows.length + top, H2 = offY !== undefined ? CH : h2, o = { w: W2, h: H2, a: new Array(W2 * H2).fill(-1), inner: new Array(W2 * H2).fill(-1), o: new Array(W2 * H2).fill(0) };
    rows.forEach((y, j) => cols.forEach((x, i) => { const X = i + offX, Y = j + top + (offY || 0); if (X < 0 || X >= W2 || Y < 0 || Y >= H2) return; for (const k of ['a', 'inner', 'o']) o[k][Y * W2 + X] = p[k][y * p.w + x]; }));
    return o;
  };
  const dr = fem ? [6, 7] : [], dc = fem ? [9, 10, 19, 20] : [], offF = hb.x0 - (84 - CW / 2), offFy = (hb.y0 - 16) - 4;
  out.front = xf(out.front, [], [], false, CW, offF, offFy);
  out.side = xf(out.side, dr, fem ? [3, 14] : [], true, d.side.w - (fem ? 2 : 0), 0, 0);
  out.back = xf(out.back, dr, dc, true, CW, (CW - (d.back.w - dc.length)) / 2, 0);
  out.top = xf(out.top, fem ? [3, 14] : [], dc, false, CW, (CW - (d.top.w - dc.length)) / 2);
  out.canvas = { w: CW, h: CH, offX: offF, offY: offFy, female: fem };
}
const rowOf = L.rowFor({ skin: 'light', hair: 'brown', outfit: 'scrapper' }), rgb = {};
for (const g of [0, 1, 2, 3]) { const r = rowOf(g); rgb[g] = []; for (let c = 0; c < pal.width; c++) { const i = (r * pal.width + c) * 4; rgb[g].push(pal.data[i + 3] ? [pal.data[i], pal.data[i + 1], pal.data[i + 2]] : null); } }
out.rgb = rgb; out.ink = L.INK ?? 0;
fs.writeFileSync(OUT + '/art.json', JSON.stringify(out));
console.log(BODY, 'head front', w, h, out.canvas ? 'canvas ' + JSON.stringify(out.canvas) : '', 'side', d.side.w, d.side.h, 'back', d.back.w, d.back.h, 'top', d.top.w, d.top.h, 'ink', out.ink, 'pal', pal.width, pal.height);
