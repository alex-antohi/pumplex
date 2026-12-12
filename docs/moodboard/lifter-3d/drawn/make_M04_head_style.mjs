// Draws the SIDE, BACK and TOP faces of the M04 head in the two STYLE.md variants:
//   B = round shape + coloured edge, flat fills      C = exactly B's shape and edge, soft bands inside.
// Output: M04_head_B.png + .json and M04_head_C.png + .json (54 x 55 atlas like M04_head.png).
// Run: node docs/moodboard/lifter-3d/drawn/make_M04_head_style.mjs "<worktree path>" [checkpicture.png]
// Codes: ink 0:0 | skin 1:0..4 (4 lightest) | hair 2:0..3 (3 lightest) | visor = group 0 columns 1, 11, 14, 18, 19, 22, 27 (as the front).
// Blue channel of the PNG = 1 marks a LIT-RIM texel (the renderer must not put ink outside it). Everything else 0.
// Side: u 0 = back of the head, u 23 = front (face). Back: seen from behind. Top: rows = depth back (0) .. front (23).
import fs from 'node:fs';
const WT = process.argv[2] || 'C:/Users/Anca/source/repos/pumplex/.claude/worktrees/agent-aba9a25e1d68018a5';
const { png, decode } = await import('file:///' + WT + '/tools/moodboard/png.mjs');
const OUT = WT + '/docs/moodboard/lifter-3d/drawn/';
const W = 30, H = 31, D = 24;
const E = -1, K = 0, s = (n) => 256 + n, h = (n) => 512 + n, v = (n) => n;
const grid = (w, hh) => ({ w, h: hh, a: new Int16Array(w * hh).fill(E), e: new Uint8Array(w * hh) });
const get = (g, x, y) => (x < 0 || y < 0 || x >= g.w || y >= g.h ? E : g.a[y * g.w + x]);
const put = (g, x, y, c) => { if (x >= 0 && y >= 0 && x < g.w && y < g.h) g.a[y * g.w + x] = c; };
const lit = (g, x, y, c) => { put(g, x, y, c); g.e[y * g.w + x] = 1; };
const rect = (g, x0, y0, x1, y1, c) => { for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) put(g, x, y, c); };
const filled = (g) => (x, y) => get(g, x, y) !== E;
const visorRow = (y) => (y === 11 || y === 15 ? v(1) : y === 12 ? v(22) : y === 13 ? v(18) : v(11));

// the front head's shape (alpha of parts.png): the back picture must fill exactly this
const front = decode(fs.readFileSync(WT + '/assets/body/parts-new/parts.png'));
const frontMask = (i, y) => i >= 0 && i < W && y >= 0 && y < H && front.data[((38 + y) * front.w + 360 + (W - 1 - i)) * 4 + 3] > 0;

function head(C) {
  // ================= SIDE =================
  const S = grid(D, H), fS = filled(S);
  const Aa = [7, 4, 2, 1, 1, ...Array(11).fill(0), 1, 1, 2, 3, 4, ...Array(7).fill(5), 3, 2, 2];                       // back edge per row
  const Bb = [16, 19, 21, 22, 22, 22, 22, 22, 22, 22, 22, 23, 23, 23, 23, 23, 22, 23, 23, 22, 22, 21, 20, 19, 17, 17, 17, 17, 20, 21, 21]; // front edge per row
  for (let y = 0; y < H; y++) for (let u = Aa[y]; u <= Bb[y]; u++) put(S, u, y, s(2));
  const startRow = (u) => { for (let y = 0; y < H; y++) if (fS(u, y)) return y; return 0; };
  // skin: face rows 16..23, neck 24..27, collar 28..30
  for (let y = 16; y < H; y++) for (let u = 0; u < D; u++) if (fS(u, y) && get(S, u, y) >> 8 === 1) {
    let c;
    if (y >= 28) c = 1;
    else if (y >= 24) c = C ? (u <= 8 ? 0 : u <= 14 ? 1 : 2) : (u >= 14 ? 2 : 1);
    else if (y >= 22) c = C && u <= 7 ? 0 : 1;
    else if (y === 21 && u <= 7) c = C ? 0 : 1;
    else c = C ? (u >= 16 + Math.abs(y - 18.5) * 0.7 ? 3 : 2) : (u >= 16 ? 3 : 2);
    put(S, u, y, s(c));
  }
  if (C) for (let y = 28; y <= 29; y++) for (let u = 0; u < D; u++) if (fS(u, y)) put(S, u, y, s(y === 29 ? 0 : 1));
  // under the jaw (C): a darker band
  if (C) for (let u = 14; u <= 20; u++) put(S, u, 22, s(1));
  // cheek accent 2 x 2, nose (tip lit, underside dark), mouth 3 px
  rect(S, 16, 18, 17, 19, s(4));
  put(S, 22, 17, s(4)); put(S, 22, 18, s(3)); put(S, 21, 17, s(3)); put(S, 21, 18, s(3)); rect(S, 21, 19, 22, 19, s(1));
  rect(S, 19, 20, 21, 20, s(1));
  // ear: a small C (opens to the face) at u 8..13, rows 16..22, skin tones, 1:0 inner curl, no ink
  [' 3332 ', '32001 ', '3200  ', '3201  ', '32221 ', ' 3221 ', '  11  '].forEach((row, j) => [...row].forEach((ch, i) => { if (ch !== ' ') put(S, 8 + i, 16 + j, s(+ch)); }));
  // hair: one mass, rows 1..10 over the whole depth, overhangs the forehead by 1 px, nape behind the ear (rows 16..20)
  const hairTone = (u, y) => {
    const dt = y - startRow(u);
    if (!C) return y >= 9 ? 1 : u <= 1 && y >= 4 ? 1 : y <= 3 ? 3 : 2;
    if (y >= 9) return 1;
    if (u >= 17 && dt <= 5) return 3;
    const t = dt + (u < 12 ? (12 - u) * 0.35 : 0);
    return t <= 3.4 ? 3 : t <= 7.5 ? 2 : 1;
  };
  for (let y = 1; y <= 10; y++) for (let u = 0; u < D; u++) if (fS(u, y)) put(S, u, y, h(hairTone(u, y)));
  rect(S, 13, 5, 14, 6, h(3)); rect(S, 8, 6, 9, 7, h(1));                                       // two clumps of 2 x 2
  const napeEnd = [7, 6, 6, 5, 5];
  for (let y = 16; y <= 20; y++) for (let u = Aa[y]; u <= napeEnd[y - 16]; u++) put(S, u, y, h(C ? (y <= 17 ? 2 : 1) : (y <= 18 ? 2 : 1)));
  // visor rows 11..15 wraps round to the side
  for (let y = 11; y <= 15; y++) for (let u = Aa[y]; u <= Bb[y]; u++) put(S, u, y, visorRow(y));
  rect(S, 15, 13, 19, 13, v(27)); rect(S, 20, 12, 21, 12, v(14)); rect(S, 20, 13, 21, 13, v(19)); rect(S, 20, 14, 21, 14, v(14));
  for (let u = 1; u <= 13; u += 4) { put(S, u, 12, v(19)); put(S, u + 1, 12, v(19)); }
  // edge: shadow rim = ink; lit rim (top, face) = the dark column of the group, marked
  for (let y = 0; y < H; y++) for (let u = 0; u < D; u++) if (fS(u, y)) {
    const up = !fS(u, y - 1), dn = !fS(u, y + 1), bk = !fS(u - 1, y), fr = !fS(u + 1, y);
    if (!(up || dn || bk || fr)) continue;
    if (y >= 21) put(S, u, y, K);
    else if (y >= 11 && y <= 15) { if (fr) lit(S, u, y, v(1)); else put(S, u, y, K); }
    else if (y >= 16) { if (fr && y <= 19) lit(S, u, y, s(0)); else put(S, u, y, K); }
    else lit(S, u, y, h(0));
  }

  // ================= BACK (seen from behind: picture column i = box column W - 1 - i) =================
  const B = grid(W, H), fB = (i, y) => frontMask(i, y);
  const bStart = (i) => { for (let y = 0; y < H; y++) if (fB(i, y)) return y; return 0; };
  for (let y = 0; y < H; y++) for (let i = 0; i < W; i++) if (fB(i, y)) {
    let code;
    if (y <= 10) {                                                                              // hair mass
      let c;
      if (!C) c = y >= 9 ? 1 : i <= 8 ? 1 : y <= 3 && i >= 8 && i <= 21 ? 3 : 2;
      else { const dt = y - bStart(i), t = dt + (i < 15 ? (15 - i) * 0.3 : 0); c = y >= 9 ? 1 : t <= 3.2 ? 3 : t <= 6.5 ? 2 : 1; }
      code = h(c);
    } else if (y <= 15) code = visorRow(y);                                                     // strap
    else if (y <= 19 && i >= 6 + (y - 16) && i <= 23 - (y - 16)) code = h(C ? (y <= 17 ? 2 : 1) : (y <= 18 ? 2 : 1));   // nape hair, tapering
    else {                                                                                      // ears, neck in shade
      let c = 1;
      if (y <= 21 && (i === 4 || i === 5)) c = C ? (i === 4 ? 2 : (y === 16 || y === 21 ? 2 : 1)) : 2;
      else if (y <= 21 && (i === 24 || i === 25)) c = C ? (i === 25 ? 3 : (y === 16 || y === 21 ? 3 : 2)) : 3;
      else if (C && y >= 20 && y <= 21 && i >= 9 - (y - 20) && i <= 20 + (y - 20)) c = 0;
      else if (y >= 27) c = C ? (y === 29 ? 0 : 1) : 0;
      else if (!C && y >= 24 && y <= 26) c = 0;
      code = s(c);
    }
    put(B, i, y, code);
  }
  rect(B, 13, 12, 16, 14, v(19)); rect(B, 13, 12, 16, 12, v(14)); rect(B, 13, 14, 16, 14, v(14)); rect(B, 14, 13, 15, 13, v(27));   // clasp
  for (const i0 of [6, 19]) { put(B, i0, 12, v(19)); put(B, i0 + 1, 12, v(19)); }
  for (let y = 0; y < H; y++) for (let i = 0; i < W; i++) if (fB(i, y)) {
    const up = !fB(i, y - 1), dn = !fB(i, y + 1), lf = !fB(i - 1, y), rt = !fB(i + 1, y);
    if (!(up || dn || lf || rt)) continue;
    if (up && y <= 10) lit(B, i, y, h(0)); else put(B, i, y, K);
  }

  // ================= TOP (rows = depth back 0 .. front 23, columns = box x) =================
  const T = grid(W, D);
  const topMask = (x, z) => { const dx = (x - 14.5) / 11.7, dz = (z - 11.5) / 11.8; return dx * dx + dz * dz <= 1; };
  for (let z = 0; z < D; z++) for (let x = 0; x < W; x++) if (topMask(x, z)) {
    const d = Math.hypot(x - 9, z - 17);                                                      // light from the front-left
    let c;
    if (!C) c = z <= 3 || x >= 22 ? 1 : z >= 17 && x <= 20 ? 3 : x <= 7 ? 3 : 2;
    else c = d <= 7 ? 3 : d <= 13.5 ? 2 : 1;
    put(T, x, z, h(c));
  }
  for (let z = 0; z < D; z++) for (let x = 0; x < W; x++) if (topMask(x, z) && (!topMask(x - 1, z) || !topMask(x + 1, z) || !topMask(x, z - 1) || !topMask(x, z + 1))) lit(T, x, z, h(0));
  return { S, B, T };
}

// ================= write =================
const SW = 54, SH = 55;
for (const [name, C] of [['B', false], ['C', true]]) {
  const { S, B, T } = head(C), atlas = new Int16Array(SW * SH).fill(E), mark = new Uint8Array(SW * SH);
  const place = (g, ox, oy) => { for (let y = 0; y < g.h; y++) for (let x = 0; x < g.w; x++) { atlas[(oy + y) * SW + ox + x] = g.a[y * g.w + x]; mark[(oy + y) * SW + ox + x] = g.e[y * g.w + x]; } };
  place(S, 0, 0); place(B, 24, 0); place(T, 0, 31);
  fs.writeFileSync(OUT + `M04_head_${name}.png`, png(SW, SH, (x, y) => { const c = atlas[y * SW + x]; return c < 0 ? [0, 0, 0, 0] : [c >> 8, c & 255, mark[y * SW + x], 255]; }));
  fs.writeFileSync(OUT + `M04_head_${name}.json`, JSON.stringify({
    body: 'M04', part: 'head', box: { width: W, height: H, depth: D }, hairSides: 'drawn',
    note: 'STYLE.md variant ' + name + (C ? ' (round + coloured edge + soft bands)' : ' (round + coloured edge, flat fills)') + '. codes: R = group (0 ink / visor, 1 skin, 2 hair), G = column, A 0 = empty, B = 1 marks a lit-rim texel (no ink outside it).',
    rects: {
      side: { x: 0, y: 0, w: D, h: H, view: 'left side; u 0 = back of head, u 23 = front; the right side is this mirrored' },
      back: { x: 24, y: 0, w: W, h: H, view: 'seen from behind (natural reading); the loader flips it into the box' },
      top: { x: 0, y: 31, w: W, h: D, view: 'seen from above: rows = depth back (0) to front (23), columns = box x' },
    },
  }, null, 1));
  if (process.argv[3]) {   // magnified check picture (x10), skin light, hair brown, a white dot on every marked texel
    const pal = decode(fs.readFileSync(WT + '/assets/body/lifter/palette.png')), row = (g) => (g === 0 ? 0 : g === 1 ? 3 : 11), Z = 10;
    fs.writeFileSync(process.argv[3].replace(/\.png$/, '_' + name + '.png'), png(SW * Z, SH * Z, (X, Y) => {
      const x = (X / Z) | 0, y = (Y / Z) | 0, c = atlas[y * SW + x]; if (c < 0) return [232, 224, 240, 255];
      if (mark[y * SW + x] && X % Z >= 4 && X % Z <= 5 && Y % Z >= 4 && Y % Z <= 5) return [255, 255, 255, 255];
      const p = (row(c >> 8) * pal.w + (c & 255)) * 4; return [pal.data[p], pal.data[p + 1], pal.data[p + 2], 255];
    }));
  }
}
