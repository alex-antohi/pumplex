/* Body composition fix: rebuild both arms of one body cell.
 *
 * Called from a patched copy of tools/art_hd/characters.mjs (see build.mjs), once per cell,
 * right after the 1x atlas is scaled to 2x and BEFORE the "inner ink" step.
 *
 * Why: today the arm is "all the skin between the outer outline and the torso". Its inner
 * edge is the torso's edge, so the arm gets wider where the waist goes in and where the
 * shorts start, and the hand becomes a lump. And the inner-ink step hands the ink between
 * hand and shorts to the left hand (3 of 4 px) but to the shorts on the right (3 of 4 px).
 *
 * The rule here (all numbers are 2x atlas px):
 *   1. Take the old arm off. Give the torso a plain outline again.
 *   2. Inner edge = a taut string from the armpit down to the hand. A belly or wide hips
 *      can push it out. A narrow waist can never pull it in.
 *   3. Width comes from the arm only: upper arm W0 (as drawn in the source, at least MIN_W),
 *      a taper to the wrist, then a hand that is 2 px wider than the wrist.
 *      All of the taper is on the outer edge, so the inner edge stays one clean line.
 *   4. The arm gets its own 1 px outline, also under the hand. It is protected from the
 *      inner-ink step, so the hand can no longer melt into the thigh or the shorts.
 *
 * Classes (from characters.mjs): 0 empty, 1 ink, S skin, T shirt, B shorts.
 */
export const ARM = {
  MIN_W: 6,          // thinnest upper arm (3 art px). Today the thinnest is 4.
  WRIST: 0.62,       // wrist width = W0 * WRIST (at least 4)
  HAND_PLUS: 2,      // hand = wrist + 2, never wider than the upper arm
  T_ELBOW: 0.50,     // the taper starts here (0 = shoulder, 1 = fingertips)
  T_WRIST: 0.72,     // the taper ends here
  T_HAND: 0.83,      // the hand starts here. Rows 74-75 (height row 37 of the art) stay plain wrist rows
  BICEPS: 2,         // biceps bulge at muscle 100, px (today: 2)
  FOREARM: 1.5,      // forearm bulge at muscle 100, px (today: 1.5)
  SHELF_MIN: 2,      // widen the shorts when the thigh is this much wider than the hem, px a side
  HIP_AT: 0.6,       // the hip reaches the thigh's width at this share of the shorts' height
};

/** Arm width at t (0 shoulder .. 1 fingertips) for an upper arm of w0 px and muscle m (0..1). Not rounded. */
export function armWidth(t, w0, m = 0) {
  const wrist = Math.max(4, Math.round(w0 * ARM.WRIST)), hand = Math.min(w0, wrist + ARM.HAND_PLUS);
  let w;
  if (t <= ARM.T_ELBOW) w = w0;
  else if (t <= ARM.T_WRIST) w = w0 + (wrist - w0) * (t - ARM.T_ELBOW) / (ARM.T_WRIST - ARM.T_ELBOW);
  else if (t <= ARM.T_HAND) w = wrist;
  else if (t <= ARM.T_HAND + 0.03) w = Math.min(hand, wrist + 1);
  else w = hand;
  // biceps and forearm bulge: the same two sine bumps characters.mjs adds today, but added before rounding
  if (t > 0.1 && t < 0.42) w += m * ARM.BICEPS * Math.sin(Math.PI * (t - 0.1) / 0.32);
  else if (t > 0.5 && t < 0.74) w += m * ARM.FOREARM * Math.sin(Math.PI * (t - 0.5) / 0.24);
  return w;
}
/** Whole-pixel widths for rows 0..L, with single-row steps taken out (no 1 px nicks in the outline). */
export function armWidths(L, w0, m) {
  const w = []; for (let i = 0; i <= L; i++) w.push(Math.round(armWidth(i / L, w0, m)));
  for (let i = 1; i < L; i++) if (w[i - 1] === w[i + 1] && w[i] !== w[i - 1]) w[i] = w[i - 1];
  return w;
}

/** Greatest convex function below the points f[0..n-1] (one per row): the taut string. */
function tautString(f) {
  const hull = [];
  for (let i = 0; i < f.length; i++) {
    while (hull.length >= 2) {
      const a = hull[hull.length - 2], b = hull[hull.length - 1];
      if ((b - a) * (f[i] - f[a]) - (f[b] - f[a]) * (i - a) <= 0) hull.pop(); else break;
    }
    hull.push(i);
  }
  const out = new Array(f.length);
  for (let k = 0; k + 1 < hull.length; k++) { const a = hull[k], b = hull[k + 1]; for (let i = a; i <= b; i++) out[i] = f[a] + (f[b] - f[a]) * (i - a) / (b - a); }
  if (hull.length === 1) out[0] = f[0];
  return out;
}

/**
 * g(x, y) -> class, set(x, y, class, shade). W, H cell size. S, T, B class codes.
 * ty0 = first shirt row, by1 = last shorts row.
 * Returns { keep: Set of y*W+x ink pixels the inner-ink step must leave alone, arms: [...] }.
 */
export function rebuildArms({ g, set, W, H, S, T, B, ty0, by1, m = 0, hip = false }) {
  const keep = new Set(), arms = [];
  const rowRange = (y, c) => { let l = -1, r = -1; for (let x = 0; x < W; x++) if (g(x, y) === c) { if (l < 0) l = x; r = x; } return l < 0 ? null : [l, r]; };
  const runs = (y) => { const out = []; let a = -1; for (let x = 0; x <= W; x++) { if (g(x, y) === S) { if (a < 0) a = x; } else if (a >= 0) { out.push([a, x - 1]); a = -1; } } return out; };
  const bodyRange = (y) => { const t = rowRange(y, T), b = rowRange(y, B); if (t && b) return [Math.min(t[0], b[0]), Math.max(t[1], b[1])]; return t || b; };

  /* 1. find both arms on the 2x grid (here every arm still has ink all around it) */
  const found = [];
  for (const side of [-1, 1]) {
    const inner = {}, outer = {}; let a0 = -1, a1 = -1;
    for (let y = ty0; y <= by1; y++) {
      const r = bodyRange(y); if (!r) continue;
      let pick = null;
      for (const [a, b] of runs(y)) if (side < 0 ? b < r[0] : a > r[1]) if (!pick || (side < 0 ? a < pick[0] : b > pick[1])) pick = [a, b];
      if (pick && (a1 < 0 || y === a1 + 1)) { if (a0 < 0) a0 = y; a1 = y; inner[y] = side < 0 ? pick[1] : pick[0]; outer[y] = side < 0 ? pick[0] : pick[1]; }
    }
    if (a0 < 0) continue;
    found.push({ side, a0, a1, inner, outer });
  }
  /* 2. take them off, and give the torso a plain 2 px outline in those rows (the form the 2x scale makes) */
  for (const A of found) for (let y = A.a0; y <= A.a1; y++) for (let x = Math.min(A.inner[y], A.outer[y]); x <= Math.max(A.inner[y], A.outer[y]); x++) set(x, y, 0, 0);
  const edgeOf = (side, y) => { if (side < 0) { for (let x = 0; x < W; x++) if (g(x, y) > 1) return x; } else { for (let x = W - 1; x >= 0; x--) if (g(x, y) > 1) return x; } return -1; };
  for (const A of found) {
    const d = -A.side;                               // d: one step from the arm toward the torso
    A.edge = {};
    for (let y = A.a0 - 2; y <= A.a1 + 2; y++) {
      const e = edgeOf(A.side, y); if (e < 0) continue; A.edge[y] = e;
      for (let x = e - 3 * d; x >= 0 && x < W; x -= d) if (g(x, y) === 1) set(x, y, 0, 0);
      set(e - d, y, 1, 0); set(e - 2 * d, y, 1, 0);
    }
  }
  /* 2b. (only with hip = true) hip shelf: where the thigh right under the shorts is wider than the hem, the shorts
     widen to it. The side of the shorts becomes a round hip: a quarter sine from the waistband, full width at
     ARM.HIP_AT of the shorts' height, straight down from there. Never narrower than today. */
  let by0 = by1; for (let y = ty0; y <= by1; y++) if (rowRange(y, B)) { by0 = y; break; }
  const shelf = {};
  for (const A of found) {
    const side = A.side, d = -side, top = edgeOf(side, by0), hem = edgeOf(side, by1);
    let xt = hem; for (let y = by1 + 1; y <= by1 + 4; y++) { const e = edgeOf(side, y); if (e >= 0 && (e - xt) * d < 0) xt = e; }
    shelf[side] = (hem - xt) * d;
    if (!hip || shelf[side] < ARM.SHELF_MIN) continue;
    for (let y = by0; y <= by1; y++) {
      const e = edgeOf(side, y), q = Math.min(1, (y - by0 + 1) / ((by1 - by0 + 1) * ARM.HIP_AT)), want = Math.round(top + (xt - top) * Math.sin(Math.PI / 2 * q));
      if ((e - want) * d <= 0) continue;                                   // already that wide
      for (let x = want; x !== e; x += d) set(x, y, B, 2);
      set(want - d, y, 1, 0); set(want - 2 * d, y, 1, 0); A.edge[y] = want;
    }
  }
  /* 3. one shape for both arms: same rows, same width, same inner line (mirrored on the middle of the chest) */
  if (!found.length) return { keep, arms };
  const a0 = Math.min(...found.map((A) => A.a0)), a1 = Math.max(...found.map((A) => A.a1)), Y0 = a0 - 1, Y1 = a1 + 1, L = Y1 - Y0;
  const tr = rowRange(a0, T) || bodyRange(a0), mid2 = tr[0] + tr[1];            // x and mid2 - x are mirror pixels
  const lx = (A, x) => (A.side < 0 ? x : mid2 - x);                              // any x as "left arm" x
  let w0 = ARM.MIN_W, xaL = Infinity; const fL = new Array(L + 1).fill(Infinity);
  for (const A of found) {
    const d = -A.side;
    // upper arm width: the drawn width (middle value of the upper arm rows) + the 2 px the old arm won from its ink
    const ws = []; for (let y = A.a0 + Math.round(L * 0.1); y <= A.a0 + Math.round(L * 0.42); y++) if (A.inner[y] !== undefined) ws.push(Math.abs(A.inner[y] - A.outer[y]) + 1);
    ws.sort((p, q) => p - q);
    w0 = Math.max(w0, ws[ws.length >> 1] + 2);
    // armpit: the inner skin edge of the old arm at its top, one px into the shared ink (as today)
    xaL = Math.min(xaL, lx(A, A.inner[A.a0 + 1] + d));
    // limit per row: the torso's outer ink pixel. The row above the arm does not count: there the shirt's
    // shoulder seam is 2 px wider, and the arm just starts beside it.
    for (let y = a0; y <= Y1; y++) { const e = A.edge[y]; if (e !== undefined) fL[y - Y0] = Math.min(fL[y - Y0], lx(A, e - 2 * d)); }
  }
  const xiL = tautString(fL.map((v) => Math.min(v, xaL))).map((v) => Math.round(v));
  const widths = armWidths(L, w0, m);
  // the outer edge is what the eye follows: take single-row steps out of it too (a slanted inner line plus the taper can make them)
  { const o = widths.map((w, i) => xiL[i] - (w - 1));
    for (let i = 1; i < L; i++) if (o[i - 1] === o[i + 1] && o[i] !== o[i - 1]) o[i] = o[i - 1];
    for (let i = 0; i <= L; i++) widths[i] = xiL[i] - o[i] + 1; }
  for (const A of found) {
    const { side } = A, d = -side, xi = xiL.map((x) => lx(A, x)), xa = lx(A, xaL);
    const skin = [];
    for (let y = Y0; y <= Y1; y++) {
      const w = widths[y - Y0], x1 = xi[y - Y0];
      for (let k = 0; k < w; k++) { const x = x1 - d * k; if (x < 1 || x > W - 2) continue; const c = g(x, y); if (c > 1) continue; set(x, y, S, 2); skin.push([x, y]); }
    }
    // outline: every empty pixel next to the new skin
    for (const [x, y] of skin) for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) if (g(x + dx, y + dy) === 0) set(x + dx, y + dy, 1, 0);
    for (const [x, y] of skin) for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) if (g(x + dx, y + dy) === 1) keep.add((y + dy) * W + x + dx);
    // the torso's side next to the arm: keep its outer ink pixel as ink, turn its inner ink pixel into the
    // deepest tone of the cloth behind it. Same on both sides (today the left and right differ).
    // Where only 1 px is free between arm and torso, the arm's outline fills it and the torso's outer ink
    // becomes cloth too: one dark line, not two.
    for (let y = Y0; y <= Y1; y++) {
      const e = A.edge[y]; if (e === undefined) continue;
      const c = g(e, y), o = e - 2 * d, i = e - d; if (c < S) continue;
      if (c !== T && c !== B) { if (g(i, y) === 1) keep.add(y * W + i); if (g(o, y) === 1) keep.add(y * W + o); continue; }   // thigh: the line stays ink
      if (g(i, y) === 1) set(i, y, c, 4);
      if (g(o, y) === 1) { if (g(o - d, y) === 1 && g(o - 2 * d, y) === S) set(o, y, c, 4); else keep.add(y * W + o); }
    }
    arms.push({ side, a0, a1, w0, xa, xi });
  }
  return { keep, arms, shelf };
}
