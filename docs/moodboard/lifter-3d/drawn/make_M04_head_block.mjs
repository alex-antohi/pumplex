// BLOCK version of M04's drawn head: a plain cuboid (Minecraft style). Side, back, top are FULL rectangles, no empty texels; features are painted flat.
// Same codes / grid / rows as make_M04_head.mjs (visor rows 11..15, hair rows 1..10, ink only on the box edges). -> M04_head_block.png + .json
// Run: node docs/moodboard/lifter-3d/drawn/make_M04_head_block.mjs "<worktree path>"
import fs from 'node:fs';
const WT = process.argv[2] || 'C:/Users/Anca/source/repos/pumplex/.claude/worktrees/agent-aba9a25e1d68018a5';
const { png } = await import('file:///' + WT + '/tools/moodboard/png.mjs');
const OUT = WT + '/docs/moodboard/lifter-3d/drawn/';
const W = 30, H = 31, D = 24, K = 0, s = (n) => 256 + n, h = (n) => 512 + n, v = (n) => n;
const grid = (w, hh) => ({ w, h: hh, a: new Int16Array(w * hh).fill(s(2)) });
const put = (g, x, y, c) => { if (x >= 0 && y >= 0 && x < g.w && y < g.h) g.a[y * g.w + x] = c; };
const rect = (g, x0, y0, x1, y1, c) => { for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) put(g, x, y, c); };
const visor = (y) => (y === 11 || y === 15 ? v(1) : y === 12 ? v(22) : y === 13 ? v(18) : v(11));
const box = (g) => { rect(g, 0, 0, g.w - 1, 0, K); rect(g, 0, g.h - 1, g.w - 1, g.h - 1, K); rect(g, 0, 0, 0, g.h - 1, K); rect(g, g.w - 1, 0, g.w - 1, g.h - 1, K); };

// SIDE (left): u 0 = back, 23 = front
const S = grid(D, H);
for (let y = 1; y < 30; y++) for (let u = 0; u < D; u++) put(S, u, y, s(u >= 17 ? 3 : u >= 5 ? 2 : 1));      // skin, lit toward the front
rect(S, 1, 23, 22, 29, s(1)); rect(S, 1, 28, 22, 29, s(0));                                                   // under the jaw / neck in shade
rect(S, 12, 24, 15, 27, s(2));                                                                                // lighter neck strip
for (let u = 1; u <= 22; u++) put(S, u, 23, s(1)), put(S, u, 24, u > 17 ? s(1) : s(0));                       // jaw edge as a shade line
rect(S, 18, 17, 21, 20, s(4));                                                                                // cheek
rect(S, 19, 21, 21, 21, s(1));                                                                                // mouth
for (let y = 1; y <= 10; y++) for (let u = 1; u < D - 1; u++) { let c = y <= 2 ? 3 : y >= 9 ? 1 : 2; if (u <= 2 && y >= 3) c = 1; if (u >= 15 && y >= 3 && y <= 4) c = 3; put(S, u, y, h(c)); }   // crop
for (let y = 9; y <= 10; y++) rect(S, 18, y, 22, y, h(1));                                                    // sideburn
rect(S, 1, 10, 17, 10, h(1));
for (let u = 1; u <= 7; u++) for (let y = 16; y <= 19; y++) put(S, u, y, h(y === 19 ? 1 : 2));                // nape hair behind the ear
for (let u = 1; u < D - 1; u++) for (let y = 11; y <= 15; y++) put(S, u, y, visor(y));                        // visor band round the head
rect(S, 15, 13, 19, 13, v(27)); rect(S, 20, 12, 21, 12, v(14)); rect(S, 20, 13, 21, 13, v(19)); rect(S, 20, 14, 21, 14, v(14));   // lens glint, hinge
for (let u = 1; u <= 13; u += 4) rect(S, u, 12, u + 1, 12, v(19));                                            // strap stitching
['KKKK', 'K32K', 'K1KK', 'K11K', 'KKKK'].forEach((r, j) => [...r].forEach((ch, i) => put(S, 8 + i, 17 + j, ch === 'K' ? K : s(+ch)))); // ear
box(S);

// BACK, seen from behind (image col 0 = box right)
const B = grid(W, H);
for (let y = 1; y < 30; y++) for (let i = 0; i < W; i++) put(B, i, y, s(y >= 28 ? (i >= 18 ? 1 : 0) : y >= 24 ? (i >= 18 ? 2 : 1) : i >= 18 ? 3 : i >= 9 ? 2 : 1));
for (let y = 1; y <= 19; y++) for (let i = 1; i < W - 1; i++) { if (y > 15 && (i < y - 14 || i > W - 1 - (y - 14))) continue; put(B, i, y, h(y >= 19 ? 0 : y >= 17 ? 1 : i >= 18 && y <= 3 ? 3 : i >= 9 ? 2 : 1)); }
[[14, 3, 2], [15, 3, 1], [15, 4, 2], [14, 5, 1], [13, 4, 1], [16, 5, 3], [13, 6, 2]].forEach(([i, y, c]) => put(B, i, y, h(c)));
for (let i = 1; i < W - 1; i++) for (let y = 11; y <= 15; y++) put(B, i, y, visor(y));
for (let y = 12; y <= 14; y++) { put(B, 13, y, v(14)); put(B, 14, y, v(19)); put(B, 15, y, v(19)); put(B, 16, y, v(14)); } put(B, 14, 13, v(27)); put(B, 15, 13, v(27));
for (let i = 4; i <= 24; i += 5) if (i < 12 || i > 17) put(B, i, 12, v(19));
box(B);

// TOP: rows z 0 (back) .. 23 (front), cols box x
const T = grid(W, D);
for (let z = 1; z < D - 1; z++) for (let x = 1; x < W - 1; x++) { let c = x < 8 ? 3 : x < 21 ? 2 : 1; if (z < 4) c = Math.min(c, 1); if (z > 19) c = Math.min(3, c + 1); put(T, x, z, h(c)); }
[[14, 8, 1], [15, 8, 1], [15, 9, 2], [14, 10, 1], [13, 9, 1], [16, 10, 3], [13, 11, 2]].forEach(([x, z, c]) => put(T, x, z, h(c)));
box(T);

const SW = 54, SH = 55, atlas = new Int16Array(SW * SH).fill(-1);
const place = (g, ox, oy) => { for (let y = 0; y < g.h; y++) for (let x = 0; x < g.w; x++) atlas[(oy + y) * SW + ox + x] = g.a[y * g.w + x]; };
place(S, 0, 0); place(B, 24, 0); place(T, 0, 31);
fs.writeFileSync(OUT + 'M04_head_block.png', png(SW, SH, (x, y) => { const c = atlas[y * SW + x]; return c < 0 ? [0, 0, 0, 0] : [c >> 8, c & 255, 0, 255]; }));
const j = JSON.parse(fs.readFileSync(OUT + 'M04_head.json', 'utf8'));
j.note = 'BLOCK head: every face a full rectangle (no empty texels), features painted flat. ' + j.note;
fs.writeFileSync(OUT + 'M04_head_block.json', JSON.stringify(j, null, 1));
