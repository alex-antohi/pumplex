/* Measures the body composition of one cell of a body atlas (assets/body/lifter/body.png format).
 * Plain functions, no imports: the page (browser) and check.mjs (node) both use it.
 *
 * Atlas: 5 x 10 cells of 104 x 128 px. Index colours: red = group (0 fixed, 1 skin, 2 hair),
 * green = column in palette.png, alpha 0 = empty. All results are in atlas px (2 per art px).
 */
export const CW = 104, CH = 128, COLS = 5, ROWS = 10;
/* Fixed palette columns that are the shorts ramp (#361f5c #593597 #7b4fd0 #ad8ed6 #cab6e4). */
export const SHORTS_COLS = [6, 9, 10, 16, 20];
/* Pixel classes */
export const EMPTY = 0, INK = 1, SKIN = 2, SHIRT = 3, SHORTS = 4, SHOE = 5, FACE = 6;

/** One cell as classes. data = RGBA bytes of the whole atlas, width = atlas width in px. */
export function cellClasses(data, width, cx, cy) {
  const c = new Uint8Array(CW * CH);
  for (let y = 0; y < CH; y++) for (let x = 0; x < CW; x++) {
    const i = ((cy * CH + y) * width + cx * CW + x) * 4; if (!data[i + 3]) continue;
    const g = data[i], col = data[i + 1];
    c[y * CW + x] = g === 1 ? SKIN : g === 2 ? FACE : col === 0 ? INK : y < 30 ? FACE : SHORTS_COLS.includes(col) ? SHORTS : SHIRT;
  }
  let by1 = 0; for (let k = 0; k < CW * CH; k++) if (c[k] === SHORTS) by1 = Math.floor(k / CW);
  for (let k = (by1 + 1) * CW; k < CW * CH; k++) if (c[k] === SHIRT) c[k] = SHOE;
  return c;
}

const median = (a) => { const s = [...a].sort((p, q) => p - q); return s.length ? s[s.length >> 1] : 0; };
/** Greatest convex function below f (one value per row): a taut string under the points. */
function taut(f) {
  const h = [];
  for (let i = 0; i < f.length; i++) {
    while (h.length >= 2) { const a = h[h.length - 2], b = h[h.length - 1]; if ((b - a) * (f[i] - f[a]) - (f[b] - f[a]) * (i - a) <= 0) h.pop(); else break; }
    h.push(i);
  }
  const out = f.slice();
  for (let k = 0; k + 1 < h.length; k++) { const a = h[k], b = h[k + 1]; for (let i = a; i <= b; i++) out[i] = f[a] + (f[b] - f[a]) * (i - a) / (b - a); }
  return out;
}

/**
 * Measure one cell. Returns
 *   rows: ty0 (first shirt row), by0, by1 (first and last shorts row), fy0 (first shoe row), top, bottom
 *   widths: head, shoulders (arm to arm), chest, waist, hip, thigh (just under the shorts)
 *   shortsOff: how far the middle of the shorts is from the middle of the chest (+ = to the right)
 *   shelf: how much wider the thighs are than the shorts' hem, px a side
 *   arms: { L, R } each with
 *     y0, y1            first and last arm row
 *     rows[]            { y, outer, inner, w, gap, line }  gap = empty px to the torso, line = ink px between
 *     upper, fore, hand middle width of the upper arm (12-42 %), the forearm (50 % to the shorts) and the hand (in the shorts rows)
 *     handLump          hand - fore: how much wider the hand is than the forearm
 *     handVsUpper       hand - upper
 *     innerStep         how far the inner edge moves toward the torso from forearm to hand
 *     dip               the deepest the inner edge sits inside a taut string from armpit to hand: how far the arm
 *                       follows the torso into the waist. 0 = a clean line. dipY = the row of that
 *     nicks             rows where the outer edge jumps for one row only
 *     fused             true if the hand's skin runs into the thigh's skin with no outline between
 *     lumpRows          [y0, y1] of the rows where the inner edge is inside the taut string by 2 px or more (or null)
 */
export function measureCell(c) {
  const g = (x, y) => (x < 0 || y < 0 || x >= CW || y >= CH ? 0 : c[y * CW + x]);
  const range = (y, k) => { let l = -1, r = -1; for (let x = 0; x < CW; x++) if (g(x, y) === k) { if (l < 0) l = x; r = x; } return l < 0 ? null : [l, r]; };
  const runs = (y) => { const o = []; let a = -1; for (let x = 0; x <= CW; x++) { if (g(x, y) === SKIN) { if (a < 0) a = x; } else if (a >= 0) { o.push([a, x - 1]); a = -1; } } return o; };
  let ty0 = -1, ty1 = 0, by0 = -1, by1 = 0, fy0 = -1, top = -1, bottom = 0;
  for (let y = 0; y < CH; y++) {
    if (range(y, SHIRT)) { if (ty0 < 0) ty0 = y; ty1 = y; }
    if (range(y, SHORTS)) { if (by0 < 0) by0 = y; by1 = y; }
    if (range(y, SHOE) && fy0 < 0) fy0 = y;
    let any = false; for (let x = 0; x < CW; x++) if (g(x, y)) { any = true; break; }
    if (any) { if (top < 0) top = y; bottom = y; }
  }
  const body = (y) => { const t = range(y, SHIRT), b = range(y, SHORTS); if (t && b) return [Math.min(t[0], b[0]), Math.max(t[1], b[1])]; return t || b; };
  const arms = {};
  for (const [name, side] of [['L', -1], ['R', 1]]) {
    const rows = [];
    for (let y = ty0 + 2; y <= by1; y++) {
      const r = body(y); if (!r) continue;
      let pick = null;
      for (const [a, b] of runs(y)) if (side < 0 ? b < r[0] : a > r[1]) if (!pick || (side < 0 ? a < pick[0] : b > pick[1])) pick = [a, b];
      if (!pick) continue;
      const inner = side < 0 ? pick[1] : pick[0], outer = side < 0 ? pick[0] : pick[1];
      let gap = 0, line = 0; for (let x = inner - side; side < 0 ? x < r[0] : x > r[1]; x -= side) { if (g(x, y) === EMPTY) gap++; else if (g(x, y) === INK) line++; }
      rows.push({ y, outer, inner, w: pick[1] - pick[0] + 1, gap, line });
    }
    if (rows.length < 12) { arms[name] = null; continue; }
    const y0 = rows[0].y, y1 = rows[rows.length - 1].y, L = y1 - y0;
    const zone = (a, b) => rows.filter((r) => r.y >= a && r.y <= b);
    const up = zone(y0 + Math.round(L * 0.12), y0 + Math.round(L * 0.42)), fo = zone(y0 + Math.round(L * 0.5), by0 - 1), ha = zone(by0 + 2, y1 - 2);
    const upper = median(up.map((r) => r.w)), fore = median(fo.map((r) => r.w)), hand = median(ha.map((r) => r.w));
    // "toward the torso" is +x for the left arm and -x for the right
    const tw = (x) => -side * x;
    const innerStep = tw(median(ha.map((r) => r.inner))) - tw(median(fo.map((r) => r.inner)));
    const mid = rows.slice(4, -2), f = mid.map((r) => tw(r.inner)), t = taut(f);
    let dip = 0, dipY = -1, l0 = -1, l1 = -1;
    mid.forEach((r, i) => { const d = f[i] - t[i]; if (d > dip) { dip = d; dipY = r.y; } if (d >= 2) { if (l0 < 0) l0 = r.y; l1 = r.y; } });
    let nicks = 0; for (let i = 1; i + 1 < rows.length; i++) if (rows[i - 1].outer === rows[i + 1].outer && rows[i].outer !== rows[i - 1].outer) nicks++;
    // fused: flood the skin from the arm; does it reach well below the shorts?
    const seen = new Uint8Array(CW * CH), q = [[rows[10].outer, rows[10].y]]; let fused = false;
    while (q.length) { const [x, y] = q.pop(); if (x < 0 || y < 0 || x >= CW || y >= CH || seen[y * CW + x] || g(x, y) !== SKIN) continue; seen[y * CW + x] = 1; if (y >= by1 + 6) { fused = true; break; } q.push([x + 1, y], [x - 1, y], [x, y + 1], [x, y - 1]); }
    arms[name] = { y0, y1, rows, upper, fore, hand, handLump: hand - fore, handVsUpper: hand - upper, innerStep, dip: Math.round(dip * 10) / 10, dipY, nicks, fused, lumpRows: l0 < 0 ? null : [l0, l1] };
  }
  const tw = (y) => { const r = range(y, SHIRT); return r ? r[1] - r[0] + 1 : 0; }, span = ty1 - ty0;
  let chest = 0, waist = 999, hip = 0, head = 0;
  for (let y = ty0 + 2; y <= ty0 + Math.round(span * 0.45); y++) chest = Math.max(chest, tw(y));
  for (let y = ty0 + Math.round(span * 0.45); y < by0; y++) { const w = tw(y); if (w) waist = Math.min(waist, w); }
  for (let y = by0; y <= by1; y++) { const r = range(y, SHORTS); if (r) hip = Math.max(hip, r[1] - r[0] + 1); }
  for (let y = top; y < ty0 - 6; y++) { let l = CW, r = -1; for (let x = 0; x < CW; x++) if (g(x, y)) { l = Math.min(l, x); r = x; } head = Math.max(head, r - l + 1); }
  const sr = arms.L && arms.R ? [arms.L.rows[4], arms.R.rows.find((r) => r.y === arms.L.rows[4].y) || arms.R.rows[4]] : null;
  const shoulders = sr ? sr[1].outer - sr[0].outer + 1 : 0;
  const t = range(ty0 + 3, SHIRT), s = range(by0 + 4, SHORTS), hem = range(by1 - 1, SHORTS), th = range(by1 + 4, SKIN);
  return {
    rows: { ty0, by0, by1, fy0, top, bottom },
    widths: { head, shoulders, chest, waist, hip, thigh: th ? th[1] - th[0] + 1 : 0 },
    shortsOff: (s[0] + s[1] - t[0] - t[1]) / 2,
    shelf: th && hem ? ((th[1] - th[0]) - (hem[1] - hem[0])) / 2 : 0,
    arms,
  };
}

/** Totals over all 50 cells. cells = [{cx, cy, m: measureCell(...)}]. Lists hold cell names "fat,row". */
export function summary(cells) {
  const name = (c) => `${c.cx},${c.cy}`, both = (c) => [c.m.arms.L, c.m.arms.R].filter(Boolean);
  const list = (fn) => cells.filter(fn).map(name);
  const worst = (fn) => Math.max(...cells.map((c) => Math.max(...both(c).map(fn))));
  return {
    dip2: list((c) => both(c).some((a) => a.dip >= 2)),                 // inner edge follows the torso in by 2 px or more
    dip4: list((c) => both(c).some((a) => a.dip >= 4)),
    dipMax: worst((a) => a.dip),
    handWider: list((c) => both(c).some((a) => a.handVsUpper >= 2)),    // hand at least 2 px wider than the upper arm
    handLump: list((c) => both(c).some((a) => a.handLump >= 2)),        // hand at least 2 px wider than the forearm
    handInward: list((c) => both(c).some((a) => a.innerStep >= 2)),     // hand reaches 2 px or more toward the hip
    leftRight: list((c) => c.m.arms.L && c.m.arms.R && (c.m.arms.L.hand !== c.m.arms.R.hand || c.m.arms.L.upper !== c.m.arms.R.upper)),
    fused: list((c) => both(c).some((a) => a.fused)),
    nicks: cells.reduce((n, c) => n + both(c).reduce((k, a) => k + a.nicks, 0), 0),
    shortsOff: list((c) => Math.abs(c.m.shortsOff) >= 1),
    shelf2: list((c) => c.m.shelf >= 2),
    shelfMax: Math.max(...cells.map((c) => c.m.shelf)),
  };
}
