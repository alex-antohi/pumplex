// ref_front.mjs: the whole M04 as lifter3d.mjs composes it at 0 degrees (head + torso + arms + legs, hair, no outfit, ortho, 1-px outline) -> ref_front.png (168 x 144 frame). For make_lifter's check.
import fs from 'node:fs';
const WT = process.argv[2];
const { decode, png } = await import('file:///' + WT + '/tools/moodboard/png.mjs');
const L = await import('file:///' + WT + '/docs/moodboard/lifter-3d/lifter3d.mjs');
const img = (p) => { const d = decode(fs.readFileSync(WT + '/' + p)); return { data: d.data, width: d.w, height: d.h }; };
const A = 'assets/body/lifter/', pal = img(A + 'palette.png'), parts = img('assets/body/parts-new/parts.png');
const J = JSON.parse(fs.readFileSync(WT + '/assets/body/parts-new/parts.json')), body = J.bodies.M04, [cx, cy] = body.cell;
const lay = (f, h) => L.cellTex(img(A + f), cx * 104, cy * h, 104, h, L.OX, h === 128 ? L.OY : 0);
const layers = { hair: lay('hair_crop.png', 144) };
const dj = JSON.parse(fs.readFileSync(WT + '/docs/moodboard/lifter-3d/drawn/M04_head.json')), dimg = img('docs/moodboard/lifter-3d/drawn/M04_head.png');
layers.drawn = { head: L.loadDrawn(dimg, dj) };
const boxes = L.buildBoxes(body, parts, layers);
const rowOf = L.rowFor({ skin: 'light', hair: 'brown', outfit: 'scrapper' }), shade = L.buildShade(pal), frame = L.newFrame();
L.renderFrame(boxes, {}, 0, { perspective: false, light: 'topbottom', outline: true, inner: false }, shade, rowOf, frame);
const rgba = new Uint8Array(L.FW * L.FH * 4); L.colour(frame, pal, rowOf, rgba, false);
fs.writeFileSync(WT + '/docs/moodboard/lifter-3d/blender/ref_front.png', png(L.FW, L.FH, (x, y) => { const i = (y * L.FW + x) * 4; return [rgba[i], rgba[i + 1], rgba[i + 2], rgba[i + 3]]; }));
let n = 0; for (let i = 0; i < L.FW * L.FH; i++) if (rgba[i * 4 + 3]) n++;
console.log('ref px', n);
