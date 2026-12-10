// Draws the SIDE (left), BACK and TOP faces of the M04 head box as palette CODES (R = group, G = column, A = 255 / 0 empty)
// into M04_head.png + M04_head.json. Run: node docs/moodboard/lifter-3d/drawn/make_M04_head.mjs "<worktree path>"
// Codes: ink 0:0 | skin 1:0..4 (4 lightest) | hair 2:0..3 (3 lightest) | visor = group 0 columns 1, 11, 14, 18, 19, 22, 27 (as the front).
// Light: from the front-left, like the front art. Side: front = right edge (u 23), back = left edge (u 0). Right side = mirror.
// Back: drawn as seen from BEHIND (natural reading); the loader flips it into the box. Top: rows = depth back -> front, columns = box x.
import fs from 'node:fs';
const WT = process.argv[2] || 'C:/Users/Anca/source/repos/pumplex/.claude/worktrees/agent-aba9a25e1d68018a5';
const { png, decode } = await import('file:///' + WT + '/tools/moodboard/png.mjs');
const OUT = WT + '/docs/moodboard/lifter-3d/drawn/';
const W = 30, H = 31, D = 24;                       // head box: width, height, depth (0.8 x 30)
const E = -1, K = 0, s = (n) => 256 + n, h = (n) => 512 + n, v = (n) => n;   // empty, ink, skin, hair, visor (group 0)
const grid = (w, hh) => ({ w, h: hh, a: new Int16Array(w * hh).fill(E) });
const get = (g, x, y) => (x < 0 || y < 0 || x >= g.w || y >= g.h ? E : g.a[y * g.w + x]);
const put = (g, x, y, c) => { if (x >= 0 && y >= 0 && x < g.w && y < g.h) g.a[y * g.w + x] = c; };
// a 2 x 2 art block (art px) at art column ax, art row ay: rows 2*ay-1, 2*ay (row 0 stays a single ink line, as the front)
const blk = (g, ax, ay, c) => { for (let j = 0; j < 2; j++) for (let i = 0; i < 2; i++) put(g, ax * 2 + i, ay * 2 - 1 + j, c); };
const rect = (g, x0, y0, x1, y1, c) => { for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) put(g, x, y, c); };
const inside = (g, x, y) => get(g, x, y) !== E;
// ink along the rim of the shape (pixels of the shape touching the outside)
function rim(g, mask) {
  for (let y = 0; y < g.h; y++) for (let x = 0; x < g.w; x++) if (mask(x, y) && (!mask(x - 1, y) || !mask(x + 1, y) || !mask(x, y - 1) || !mask(x, y + 1))) put(g, x, y, K);
}

// ============ SIDE (left face): u 0 (back) .. 23 (front), v 0 .. 30 ============
const S = grid(D, H);
// silhouette (rounded skull, flat face with a visor and a nose, neck / collar below)
const sideRange = (y) => {
  if (y === 0) return [7, 15];                                 // round crown: the top corners fall away along a skull curve
  if (y === 1) return [4, 18];
  if (y === 2) return [2, 20];
  if (y === 3) return [1, 21];
  if (y === 4) return [0, 22];
  if (y <= 8) return [0, 22];                                  // forehead rows under the fringe: hair sticks out 1 px
  if (y <= 10) return [0, 21];                                 // bare forehead
  if (y <= 15) return [0, 23];                                 // visor lens: the front-most part
  if (y === 16) return [0, 22];
  if (y <= 18) return [0, 23];                                 // nose
  if (y === 19) return [0, 22];
  if (y <= 21) return [0, 21];                                 // lips plane
  if (y <= 24) return [y >= 23 ? 2 : 0, 22 - (y - 21)];         // chin line sloping back
  if (y <= 27) return [5, 19];                                 // neck behind the jaw
  return [2, 21];                                              // collar flare (the front widens at rows 27..29)
};
const sideMask = (u, y) => { if (u < 0 || y < 0 || u >= D || y >= H) return false; const [a, b] = sideRange(y); return u >= a && u <= b && !(y === 21 && u === 21 && false); };
// skin base: light from the front-left. Front part (cheek, temple) brightest, back darker, under the jaw darkest.
for (let y = 0; y < H; y++) for (let u = 0; u < D; u++) if (sideMask(u, y)) {
  let c = u >= 17 ? 3 : u >= 5 ? 2 : 1;
  if (u >= 15 && u <= 16 && (y & 1)) c = 3;                    // dither on the step (staggered px)
  if (u === 4 && (y & 1)) c = 2;
  if (y >= 23) c = 1;                                          // under the chin, in shade
  if (y >= 25) c = y >= 28 ? 0 : 1;                            // neck / collar in shade, like the front's rows 24-29
  if (u <= 1 && y < 25) c = 1;                                 // back edge darker
  put(S, u, y, s(c));
}
// neck: a little lighter strip toward the front-left light, so the neck reads as a cylinder behind the jaw
for (let y = 24; y <= 27; y++) for (let u = 11; u <= 14; u++) put(S, u, y, s(2));
// jaw line: a darker line from under the ear to the chin
for (let u = 11, y = 22; u <= 20; u++) { put(S, u, y, s(1)); if (u % 3 === 2) y++; if (y > 23) y = 23; }
// cheek highlight (art px blocks)
blk(S, 9, 9, s(4)); blk(S, 10, 9, s(4)); blk(S, 9, 10, s(4));   // u 18..21, v 17..20 region: cheek
// mouth: a short line and a lip pixel at the face plane
rect(S, 19, 20, 21, 20, s(1)); put(S, 21, 21, s(2));
// nose: tip lit, underside dark
put(S, 23, 17, s(3)); put(S, 23, 18, s(3)); put(S, 22, 17, s(4)); put(S, 22, 18, s(3)); put(S, 21, 16, s(3)); put(S, 22, 19, s(1)); put(S, 21, 19, s(1));
// ear: u 8..13, v 16..22 (below the visor strap), C shape with a dark inner curl
const ear = [
  ' KKKK ',
  'K3322K',
  'K3KK2K',
  'K2K11K',
  'K2111K',
  ' K11K ',
  '  KK  ',
];
ear.forEach((row, j) => [...row].forEach((ch, i) => { if (ch !== ' ') put(S, 8 + i, 16 + j, ch === 'K' ? K : s(+ch)); }));
// hair (separate hair codes 2:x): crop. Covers rows 1..10 over the whole depth, sideburn to row 9 at the front,
// a tapered nape behind the ear and under the strap (rows 16..20 at the back). Same rows as the front's fringe (rows 1..7) and sideburns (8, 9).
const hairLow = (u) => (u >= 17 ? 9 : u >= 14 ? 8 : u >= 12 ? 7 : 10);   // hair line above the ear / at the temple: the lowest hair row at this u (before the strap)
for (let u = 0; u < D; u++) for (let y = 1; y <= 10; y++) {
  if (!sideMask(u, y)) continue;
  const low = u >= 14 ? hairLow(u) : 10;
  if (y > low) continue;
  let c = y <= 2 ? 3 : 2;                                        // D crown row, C body
  if (y >= 9 || (y >= 8 && u >= 14)) c = 1;                      // B toward the hair line
  if (u <= 2 && y >= 3) c = 1;                                   // darker round the back
  if (u >= 15 && y >= 3 && y <= 4) c = 3;                        // lit front, as the front hair's top rows
  put(S, u, y, h(c));
}
for (let u = 1; u <= 7; u++) for (let y = 16; y <= 20; y++) {   // nape tapers away behind the ear
  const last = u <= 2 ? 20 : u <= 4 ? 19 : u <= 6 ? 18 : 17;
  if (y <= last && sideMask(u, y)) put(S, u, y, h(y >= last ? 1 : 2));
}
for (let u = 0; u <= 5; u++) put(S, u, 21, E === 0 ? 0 : get(S, u, 21));
// hair lower edge a touch darker (A / B), as the front's sideburn rows
for (let u = 0; u < D; u++) for (let y = 1; y <= 10; y++) if (get(S, u, y) >> 8 === 2 && get(S, u, y + 1) >> 8 !== 2 && get(S, u, y + 1) !== E && y >= 6) put(S, u, y, h(1));
// a lit lock at the top front and 2 stray pixels on the crown so the crop reads as hair, not a cap
put(S, 14, 2, h(3)); put(S, 15, 2, h(3)); put(S, 8, 3, h(2)); put(S, 9, 3, h(2)); put(S, 4, 5, h(0)); put(S, 5, 6, h(0));
// visor: rows 11..15 as the front (11 dark edge, 12 pale, 13 bright, 14 blue, 15 dark edge) wraps round to the side as a band.
// the lens part (u >= 15) has the white glint on row 13; the hinge (pink) sits at the temple u 20..21
for (let u = 0; u < D; u++) for (let y = 11; y <= 15; y++) if (sideMask(u, y)) {
  const c = y === 11 || y === 15 ? v(1) : y === 12 ? v(22) : y === 13 ? v(18) : v(11);
  put(S, u, y, c);
}
rect(S, 15, 13, 18, 13, v(27)); put(S, 19, 13, v(27));
rect(S, 20, 12, 21, 12, v(14)); rect(S, 20, 13, 21, 13, v(19)); rect(S, 20, 14, 21, 14, v(14));
for (let u = 0; u <= 14; u += 4) { put(S, u, 12, v(19)); put(S, u + 1, 12, v(19)); }       // strap stitching, a pink dash every 4
rim(S, sideMask);
// the mask's ink row at the top and bottom
for (let u = 0; u < D; u++) { if (sideMask(u, 0)) put(S, u, 0, K); if (sideMask(u, 30)) put(S, u, 30, K); }

// ============ BACK: as seen from behind. image col i (0 = box right side, 29 = box left). v 0..30 ============
const B = grid(W, H);
const frontMask = (() => {                                   // the front's silhouette (alpha) read from parts.png, so the back has the same shape
  const img = decode(fs.readFileSync(WT + '/assets/body/parts-new/parts.png')), m = [];
  for (let y = 0; y < H; y++) { m[y] = []; for (let x = 0; x < W; x++) m[y][x] = img.data[((38 + y) * img.w + 360 + x) * 4 + 3] > 0; }
  return m;
})();
const CROWN = [7, 4, 3, 2, 1];                                   // back only: top corners rounded (front art untouched)
const backMask = (i, y) => i >= 0 && i < W && y >= 0 && y < H && frontMask[y][W - 1 - i] && !(y < CROWN.length && (i < CROWN[y] || i > W - 1 - CROWN[y]));
for (let y = 0; y < H; y++) for (let i = 0; i < W; i++) if (backMask(i, y)) {
  const lit = i >= 18, mid = i >= 9;                         // light from the left of the box = the right of this picture
  let c = lit ? 3 : 2;
  if (!mid) c = 1;                                           // far side in shade
  if (y >= 24) c = lit ? 2 : 1;                              // neck, in shade
  if (y >= 28) c = lit ? 1 : 0;
  put(B, i, y, s(c));
}
// hair on the back: rows 1..10 solid, then tapering down the back of the head to the nape (row 19), with the strap over it
for (let y = 1; y <= 20; y++) for (let i = 0; i < W; i++) if (backMask(i, y)) {
  const left = i - 3, right = 26 - i;                        // distance from the skull edges (skull = cols 3..26)
  const reach = y <= 10 ? 99 : 1 + Math.min(Math.min(left, right) + (y <= 15 ? 99 : 0), 99);
  const nape = y > 15 ? Math.min(left, right) >= (y - 14) * 1 : true;   // tapers in: row 16 -> 2 px in, 19 -> 5 px in
  if (!nape) continue;
  if (y > 10 && y < 16) { put(B, i, y, h(i >= 9 ? 2 : 1)); continue; }
  let c = i >= 9 ? 2 : 1;                                       // C body, B on the far side
  if (y >= 17) c = 1;                                          // nape in shade
  if (y >= 19) c = 0;
  if (i >= 15 && i <= 23 && y <= 3) c = 3;                   // crown highlight, lit from the left of the box
  put(B, i, y, h(c));
}
// crown whorl: a small swirl of darker and lighter pixels
[[14, 3, 2], [15, 3, 1], [15, 4, 2], [14, 5, 1], [13, 4, 1], [16, 5, 3], [13, 6, 2], [12, 5, 2]].forEach(([i, y, c]) => put(B, i, y, h(c)));
// ears: bumps at the sides under the strap (rows 16..21), the lit one on the right of this picture
for (const [i0, lit] of [[4, false], [23, true]]) for (let y = 16; y <= 21; y++) for (let k = 0; k < 3; k++) {
  const i = i0 + k, edge = lit ? k === 2 : k === 0;
  put(B, i, y, edge ? K : s(lit ? 3 : 1));
}
// visor strap round the back (rows 11..15), clasp in the middle (pink, as the front hinges)
for (let i = 0; i < W; i++) for (let y = 11; y <= 15; y++) if (backMask(i, y)) put(B, i, y, y === 11 || y === 15 ? v(1) : y === 12 ? v(22) : y === 13 ? v(18) : v(11));
for (let y = 12; y <= 14; y++) { put(B, 13, y, v(14)); put(B, 14, y, v(19)); put(B, 15, y, v(19)); put(B, 16, y, v(14)); }
put(B, 14, 13, v(27)); put(B, 15, 13, v(27));
for (let i = 6; i <= 24; i += 6) if (i < 12 || i > 17) put(B, i, 12, v(19));
// neck: collar line at row 27 (ink at the far ends, as the front), a shade under the hair
rect(B, 6, 24, 23, 24, s(0));
for (let i = 0; i < W; i++) if (backMask(i, 27) && (i < 3 || i > 26)) put(B, i, 27, K);
rim(B, backMask);
for (let i = 0; i < W; i++) { if (backMask(i, 30)) put(B, i, 30, K); }

// ============ TOP: rows = z 0 (back) .. 23 (front), cols = box x 0..29 ============
const T = grid(W, D);
const topMask = (x, z) => { const dx = (x - 14.5) / 11.7, dz = (z - 11.5) / 11.8; return dx * dx + dz * dz <= 1; };
for (let z = 0; z < D; z++) for (let x = 0; x < W; x++) if (topMask(x, z)) {
  let c = x < 8 ? 3 : x < 21 ? 2 : 1;                        // lit from the left
  if (z < 4) c = Math.min(c, 1);                             // the back of the crown a bit darker
  if (z > 19) c = Math.min(3, c + 1);                        // front fringe catches the light
  put(T, x, z, h(c));
}
// parting / whorl, matching the back
[[14, 8, 1], [15, 8, 1], [15, 9, 2], [14, 10, 1], [13, 9, 1], [16, 10, 3], [13, 11, 2], [12, 10, 2]].forEach(([x, z, c]) => put(T, x, z, h(c)));
rim(T, topMask);

// ============ write ============
const SW = 54, SH = 55, atlas = new Int16Array(SW * SH).fill(E);
const place = (g, ox, oy) => { for (let y = 0; y < g.h; y++) for (let x = 0; x < g.w; x++) atlas[(oy + y) * SW + ox + x] = g.a[y * g.w + x]; };
place(S, 0, 0); place(B, 24, 0); place(T, 0, 31);
fs.writeFileSync(OUT + 'M04_head.png', png(SW, SH, (x, y) => { const c = atlas[y * SW + x]; return c < 0 ? [0, 0, 0, 0] : [c >> 8, c & 255, 0, 255]; }));
fs.writeFileSync(OUT + 'M04_head.json', JSON.stringify({
  body: 'M04', part: 'head', box: { width: W, height: H, depth: D },
  note: 'codes: R = group (0 ink / visor, 1 skin, 2 hair, 3 beard), G = column, A 0 = empty (see-through). Drawn on the head box of lifter3d.mjs: width 30 (0.8 x 30 = depth 24), height 31.',
  rects: {
    side: { x: 0, y: 0, w: D, h: H, view: 'left side; u 0 = back of head, u 23 = front; the right side is this mirrored' },
    back: { x: 24, y: 0, w: W, h: H, view: 'seen from behind (natural reading); the loader flips it into the box' },
    top: { x: 0, y: 31, w: W, h: D, view: 'seen from above: rows = depth back (0) to front (23), columns = box x' },
  },
}, null, 1));
// a magnified check picture in the temp folder (skin light, hair brown, palette rows as the app)
if (process.argv[3]) {
  const pal = decode(fs.readFileSync(WT + '/assets/body/lifter/palette.png')), row = (g) => (g === 0 ? 0 : g === 1 ? 3 : 11), Z = 10;
  fs.writeFileSync(process.argv[3], png(SW * Z, SH * Z, (X, Y) => { const c = atlas[((Y / Z) | 0) * SW + ((X / Z) | 0)]; if (c < 0) return [232, 224, 240, 255]; const p = (row(c >> 8) * pal.w + (c & 255)) * 4; return [pal.data[p], pal.data[p + 1], pal.data[p + 2], 255]; }));
}
