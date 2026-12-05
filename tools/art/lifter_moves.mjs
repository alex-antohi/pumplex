// PUMPLEX arm moves from the NEW parts (docs/moodboard/lifter-anim/MOVES-PLAN.md, Step N2).
// Run from the repo root:  node tools/art/lifter_moves.mjs            the trial bodies (trial: true in lifter_moves_data.mjs), writes the files
//                          node tools/art/lifter_moves.mjs --all --dry  all 50 bodies, counts only, nothing written
// Reads  assets/body/parts-new/ (parts.png + parts.json; READ ONLY, its hash is checked) and assets/body/lifter/ (checks only).
// Writes docs/moodboard/lifter-anim/moves/  still.png, <variant>/arms_0..7.png + <move>.json, checks_moves.json.
// The turn rig (RotSprite, light, clean-up, press IK) is copied from docs/moodboard/lifter-anim/press.mjs, not imported.
// Codes: 0 empty, 1 + (group << 8 | column) a body pixel, 1 = fixed ink. Coordinates: index px of the 104 x 128 body cell
// (2 per art px); an arm cell is 168 x 144 with the body cell at (32, 16). Left arm = screen left, the right arm mirrors (x -> 103 - x).
import fs from "node:fs";
import path from "node:path";
import crypto from "node:crypto";
import { fileURLToPath } from "node:url";
import { png, decode } from "../moodboard/png.mjs";
import { init, cell, CW, CH } from "./lifter_looks_draw.mjs";
import { MOVES, VARIANTS, PRESS_VARIANTS, BODIES_MOVES, TRIAL, LOOP_TICKS, FLEX_SPEEDS, PRESS_DIP, PRESS_LAG } from "./lifter_moves_data.mjs";

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const PARTS = path.join(ROOT, "assets/body/parts-new"), LIFT = path.join(ROOT, "assets/body/lifter");
const OUT = path.join(ROOT, "docs/moodboard/lifter-anim/moves");
const ARGS = process.argv.slice(2), ALL = ARGS.includes("--all"), DRY = ARGS.includes("--dry");
const FW = 168, FH = 144, OX = 32, OY = 16, COLS = 5, ROWS = 10;
const fail = (m) => { console.error("FAIL: " + m); process.exit(1); };
const sha = (f) => crypto.createHash("sha256").update(fs.readFileSync(f)).digest("hex");
const hashParts = () => Object.fromEntries(fs.readdirSync(PARTS).sort().map((f) => [f, sha(path.join(PARTS, f))]));
const hashBefore = hashParts();

// ---------- codes ----------
const B = (g, c) => 1 + ((g << 8) | c);
const K_INK = B(0, 0);
const isSkin = (code) => code > 256 && code <= 512;
const N4 = [[1, 0], [-1, 0], [0, 1], [0, -1]];
const SEAM = 90;                          // the forearm contour crosses the upper arm only on a fold this sharp (degrees)
const SHRUG = 2;

// ---------- RotSprite (copied from press.mjs) ----------
function scale2x(src, w, h) {
  const out = new Int32Array(w * h * 4), W = w * 2;
  const at = (x, y) => src[Math.min(h - 1, Math.max(0, y)) * w + Math.min(w - 1, Math.max(0, x))];
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const E = at(x, y), Bq = at(x, y - 1), D = at(x - 1, y), F = at(x + 1, y), H = at(x, y + 1);
    let e0 = E, e1 = E, e2 = E, e3 = E;
    if (Bq !== H && D !== F) { e0 = D === Bq ? D : E; e1 = Bq === F ? F : E; e2 = D === H ? D : E; e3 = H === F ? F : E; }
    out[(2 * y) * W + 2 * x] = e0; out[(2 * y) * W + 2 * x + 1] = e1;
    out[(2 * y + 1) * W + 2 * x] = e2; out[(2 * y + 1) * W + 2 * x + 1] = e3;
  }
  return out;
}
function rotSprite(part, deg, flip) {
  let { w, h, px, pvx, pvy } = part;
  if (flip) { const f = new Int32Array(w * h); for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) f[(h - 1 - y) * w + x] = px[y * w + x]; px = f; pvy = h - 1 - pvy; }
  let g = px, gw = w, gh = h;
  for (let i = 0; i < 3; i++) { g = scale2x(g, gw, gh); gw *= 2; gh *= 2; }
  const a = deg * Math.PI / 180, ca = Math.cos(a), sa = Math.sin(a);
  const R = Math.ceil(Math.hypot(Math.max(pvx, w - pvx), Math.max(pvy, h - pvy))) + 1, out = [];
  for (let dy = -R; dy <= R; dy++) for (let dx = -R; dx <= R; dx++) {
    const sx = dx * ca + dy * sa, sy = -dx * sa + dy * ca;
    const X = Math.floor((pvx + 0.5 + sx) * 8), Y = Math.floor((pvy + 0.5 + sy) * 8);
    if (X < 0 || Y < 0 || X >= gw || Y >= gh) continue;
    const c = g[Y * gw + X]; if (c) out.push([dx, dy, c]);
  }
  return out;
}
// ---------- light (copied from press.mjs) ----------
const LIGHT_BAND = 0.45;
function lightMix(side, deg, flip) {
  const r = (side === "L" ? 1 : -1) * (flip ? deg - 180 : deg) * Math.PI / 180;
  const s = (Math.cos(r) + Math.sin(r)) / Math.SQRT2;
  return Math.round(4 * Math.max(0, Math.min(1, (LIGHT_BAND - s) / (2 * LIGHT_BAND)))) / 4;
}
const MIXED = new WeakMap();
function relight(part, w) {
  if (!w) return part;
  let m = MIXED.get(part); if (!m) MIXED.set(part, m = new Map());
  if (m.has(w)) return m.get(w);
  const { w: W, h, px } = part, out = px.slice();
  for (let y = 0; y < h; y++) {
    let l = -1, r = -1; for (let x = 0; x < W; x++) if (isSkin(px[y * W + x])) { if (l < 0) l = x; r = x; }
    if (l < 0) continue;
    for (let x = l; x <= r; x++) {
      const a = px[y * W + x], b = px[y * W + l + r - x]; if (!isSkin(a) || !isSkin(b)) continue;
      const ca = (a - 1) & 255, cb = (b - 1) & 255;
      out[y * W + x] = B(1, Math.round(ca + w * (cb - ca)));
    }
  }
  const p = { ...part, px: out }; m.set(w, p); return p;
}
// where a point of a part (px, py) lands relative to the pivot once the part is (flipped and) turned as rotPart does
function gripOffset(part, [px, py], side, deg, flip = true) {
  const sgn = side === "L" ? 1 : -1, a = sgn * (flip ? deg - 180 : deg) * Math.PI / 180;
  const sx = px - part.pvx, sy = flip ? (part.h - 1 - py) - (part.h - 1 - part.pvy) : py - part.pvy;
  return [sx * Math.cos(a) - sy * Math.sin(a), sx * Math.sin(a) + sy * Math.cos(a)];
}
const rotPart = (R, side, part, name, deg, flip, w = lightMix(side, deg, flip)) => {
  const sgn = side === "L" ? 1 : -1, phi = flip ? deg - 180 : deg;
  const key = side + name + Math.round(phi * 2) + "w" + w + (flip ? "f" : "");
  if (!R.cache.has(key)) R.cache.set(key, rotSprite(relight(part, w), sgn * phi, flip));
  return R.cache.get(key);
};

// ---------- read the parts ----------
const rdPng = (f) => { const d = decode(fs.readFileSync(f)); return { width: d.w, height: d.h, data: d.data }; };
const SHEET = rdPng(path.join(PARTS, "parts.png")), PJ = JSON.parse(fs.readFileSync(path.join(PARTS, "parts.json"), "utf8"));
const LIFTBODY = rdPng(path.join(LIFT, "body.png"));
const RESTPIC = fs.existsSync(path.join(PARTS, "rest.png")) ? rdPng(path.join(PARTS, "rest.png")) : LIFTBODY;   // the rest picture of the final parts (assets/body/lifter/body.png is older than the final parts)
init(LIFTBODY, rdPng(path.join(ROOT, "assets/body/index/beard.png")), rdPng(path.join(LIFT, "palette.png")));

// pixels of one part: [{x, y, g, c, hid}] in body-cell coords
function partPx(p) {
  const o = [];
  for (let y = 0; y < p.h; y++) for (let x = 0; x < p.w; x++) {
    const i = ((p.rect.y + y) * SHEET.width + p.rect.x + x) * 4, a = SHEET.data[i + 3];
    if (a) o.push({ x: p.x0 + x, y: p.y0 + y, g: SHEET.data[i], c: SHEET.data[i + 1], hid: a !== 255 });
  }
  return o;
}
function loadBody(name) {
  const b = PJ.bodies[name]; if (!b) fail("no body " + name);
  if (!b.rest || !b.hidden) fail(`${name} has no rest: true and hidden in parts.json: refused`);
  const parts = {}; for (const p of b.parts) parts[p.id] = { meta: p, px: partPx(p) };
  return { name, b, parts, cell: b.cell, wTop: b.hidden.wTop, hw: Math.floor(b.hidden.wTop / 2) };
}
const compose = (layers, W, H, ox = 0, oy = 0) => {          // layers: [[px list, dx, dy]]; shown first (later wins), then hidden only where nothing is
  const m = new Map(), put = (x, y, code, fill) => { x += ox; y += oy; if (x < 0 || y < 0 || x >= W || y >= H) return; const k = y * W + x; if (fill && m.has(k)) return; m.set(k, code); };
  for (const [px, dx = 0, dy = 0] of layers) for (const q of px) if (!q.hid) put(q.x + dx, q.y + dy, B(q.g, q.c), false);
  for (const [px, dx = 0, dy = 0] of layers) for (const q of px) if (q.hid) put(q.x + dx, q.y + dy, B(q.g, q.c), true);
  return m;
};
const STILL_IDS = ["thighL", "thighR", "shinL", "shinR", "shoeL", "shoeR", "shorts", "torso", "head"];
function stillBody(bd) {
  const ids = STILL_IDS.slice().sort((p, q) => bd.parts[p].meta.z - bd.parts[q].meta.z);
  const [ccx, ccy] = bd.cell, newHas = (x, y) => RESTPIC.data[((ccy * CH + y) * RESTPIC.width + ccx * CW + x) * 4 + 3] > 0;
  return compose(ids.map((id) => [/^(thigh|shin|shoe)/.test(id) ? bd.parts[id].px.filter((q) => !q.hid || newHas(q.x, q.y)) : bd.parts[id].px]), CW, CH);   // leg hidden pixels that stick out beside the legs (empty in the NEW picture) are dropped   // the legs do not move: no hidden pixels for them
}
const ARM_IDS = (side) => ["upper", "fore", "hand"].map((n) => n + side);
const restArm = (bd, side) => compose([bd.parts[ARM_IDS(side)[0]].px, bd.parts[ARM_IDS(side)[1]].px, bd.parts[ARM_IDS(side)[2]].px].map((px) => [px.filter((q) => !q.hid)]), CW, CH);

// ---------- one arm cut from the parts (skin only, the outline is drawn again after a turn) ----------
function armRig(bd, side) {
  const A = restArm(bd, side), skin = new Map(); let interiorInk = 0;
  const has = (x, y) => x >= 0 && y >= 0 && x < CW && y < CH && A.has(y * CW + x);
  for (const [k, c] of A) {
    const x = k % CW, y = (k / CW) | 0;
    const outline = c === K_INK && N4.some(([dx, dy]) => !has(x + dx, y + dy));
    if (c === K_INK && !outline) interiorInk++;
    if (!outline) skin.set(k, c);
  }
  let aTop = CH, aBot = -1, minX = CW, maxX = -1;
  for (const [k] of skin) { const y = (k / CW) | 0, x = k % CW; aTop = Math.min(aTop, y); aBot = Math.max(aBot, y); minX = Math.min(minX, x); maxX = Math.max(maxX, x); }
  const away = side === "L" ? Math.floor : Math.ceil;
  const pv = bd.b.pivots, up = pv["upper" + side], fo = pv["fore" + side], ha = pv["hand" + side];
  const P = { x: away(up[0]), y: up[1] }, E = { x: away(fo[0]), y: fo[1] }, wr = ha[1], Gy = wr + 4, hw = bd.hw;
  const part = (y1, y2, pvt, ya, yb, len) => {
    const x0 = minX - 1, w = maxX - minX + 3, rows = [], n = yb - ya + 1;
    for (let yy = y1; yy < ya; yy++) rows.push(yy);
    for (let j = 0; j < len; j++) rows.push(ya + Math.min(n - 1, Math.floor((j + 0.5) * n / len)));
    for (let yy = yb + 1; yy <= y2; yy++) rows.push(yy);
    const h = rows.length, px = new Int32Array(w * h);
    rows.forEach((yy, j) => { for (let xx = 0; xx < w; xx++) { const k = yy * CW + x0 + xx; if (x0 + xx >= 0 && x0 + xx < CW && skin.has(k)) px[j * w + xx] = skin.get(k); } });
    return { w, h, px, pvx: pvt.x - x0, pvy: pvt.y - y1 };
  };
  const a = { side, rest: A, skin, aTop, aBot, minX, maxX, P, E, wr, Gy, hw, part, interiorInk, width: bd.wTop, Lu0: E.y - P.y, Lf0: Gy - E.y };
  const ups = new Map();
  a.upper = (len) => { if (!ups.has(len)) ups.set(len, part(aTop, E.y + hw, P, P.y + 1, E.y, len)); return ups.get(len); };
  a.foreFor = (rep) => { const f = part(E.y - hw, aBot, E, E.y + 1, wr, wr - E.y + rep); const gr = f.pvy + a.Lf0 + rep; let l = -1, r = -1;
    for (let x = 0; x < f.w; x++) if (f.px[gr * f.w + x]) { if (l < 0) l = x; r = x; }
    return { f, grip: [l < 0 ? f.pvx : (l + r) / 2, gr] }; };
  // the cap: skin pixels of N1's cap part (not turned)
  a.cap = bd.parts["cap" + side].px.filter((q) => q.g === 1).map((q) => [q.x, q.y, B(q.g, q.c)]);
  // the fist: half the width of the rest hand at the grip row (ink included)
  { let l = CW, r = -1; for (const [k] of A) if (((k / CW) | 0) === Gy) { l = Math.min(l, k % CW); r = Math.max(r, k % CW); } a.fistHW = r < 0 ? 7 : (r - l + 1) / 2; a.fistX = r < 0 ? P.x : (l + r) / 2; }
  return a;
}
const mirrorKey = (k, W = CW) => { const x = k % W, y = (k / W) | 0; return y * W + (W - 1 - x); };

// ---------- shared pose clean-up (copied from poseAt of press.mjs) ----------
// layers: [{side, up: [[x,y,c]], fo: [[x,y,c]], cap: [[x,y,c]], bend, elbow, hw}] in frame coords. Returns the arms map (frame idx -> code).
function finishArms(layers, elbow) {
  if (elbow) for (const L of layers) {                                 // owner note: the square block of the upper arm at a bent elbow
    const foSet = new Set(L.fo.map(([x, y]) => y * FW + x)), [dx, dy] = L.dir, hw = L.hw;
    L.up = L.up.filter(([x, y]) => {
      const px = x - L.elbow[0], py = y - L.elbow[1], along = px * dx + py * dy, perp = Math.abs(-px * dy + py * dx);
      if (elbow === "tuck") return !(along > 0 || (along > -1 && perp >= hw - 1));   // ends at the elbow, 1 px rounded corner; the forearm covers the joint
      return !(along > 0 && !foSet.has(y * FW + x) && perp + along > hw + 1);        // round: diagonal cut where it sticks out past the forearm
    });
  }
  const out = new Map(), id = (x, y) => y * FW + x, part = new Map();
  for (const L of layers) for (const [x, y, c] of L.cap) { out.set(id(x, y), c); part.set(id(x, y), 0); }
  for (const L of layers) for (const [x, y, c] of L.up) { out.set(id(x, y), c); part.set(id(x, y), 1); }
  for (const L of layers) for (const [x, y, c] of L.fo) { out.set(id(x, y), c); part.set(id(x, y), 2); }
  const ink = new Map();
  for (const L of layers) if (L.bend >= SEAM) for (const [x, y] of L.fo) for (const [dx, dy] of N4) {
    const n = id(x + dx, y + dy);
    if (part.get(n) === 1 && Math.hypot(x + dx - L.elbow[0], y + dy - L.elbow[1]) > L.hw + 1.5) ink.set(n, K_INK);
  }
  const seamK = new Set(ink.keys());
  for (const [k] of [...out]) { const x = k % FW, y = (k / FW) | 0;                       // F7: no stray single pixels
    if (!N4.some(([dx, dy]) => out.has(id(x + dx, y + dy)))) out.delete(k); }
  const D4 = [1, -1, FW, -FW];                                                           // W7: trim spurs twice, drop crumbs of 6 px or less
  for (let pass = 0; pass < 2; pass++) for (const [k] of [...out]) if (D4.filter((d) => out.has(k + d)).length <= 1) out.delete(k);
  { const seen = new Set();
    for (const [k] of out) { if (seen.has(k)) continue; const comp = [k], st = [k]; seen.add(k);
      while (st.length) { const q = st.pop(); for (const d of D4) if (out.has(q + d) && !seen.has(q + d)) { seen.add(q + d); st.push(q + d); comp.push(q + d); } }
      if (comp.length <= 6) for (const q of comp) out.delete(q); } }
  { const fill = new Map();                                                              // blobby edges: close 1 px notches (3 of 4 neighbours are skin), then drop new spurs
    for (const [k, c] of out) { if (c === K_INK) continue; for (const d of D4) { const n = k + d; if (out.has(n) || fill.has(n)) continue;
      const nb = D4.map((e) => n + e).filter((q) => out.has(q) && out.get(q) !== K_INK); if (nb.length >= 3) fill.set(n, out.get(nb[0])); } }
    for (const [k, c] of fill) out.set(k, c);
    for (const [k] of [...out]) if (D4.filter((d) => out.has(k + d)).length <= 1) out.delete(k); }
  for (const [k] of out) { const x = k % FW, y = (k / FW) | 0;                          // the outline round the whole moved arm
    for (const [dx, dy] of N4) { const n = id(x + dx, y + dy); if (!out.has(n)) ink.set(n, K_INK); } }
  for (const [k, c] of ink) out.set(k, c);
  for (const [k, c] of [...out]) if (c !== K_INK && !D4.some((d) => out.has(k + d) && out.get(k + d) !== K_INK)) out.set(k, K_INK);   // boxed in by ink
  const partF = new Map();                                                               // which layer each pixel belongs to: 0 cap, 1 upper arm, 2 forearm and hand
  for (const [k] of out) { let p = part.get(k); if (seamK.has(k)) p = 2;
    else if (p === undefined) { const nb = D4.map((d) => part.get(k + d)).filter((q) => q !== undefined); p = nb.includes(2) ? 2 : nb.length ? 1 : 2; }
    partF.set(k, p); }
  return { out, part: partF };
}
// the left arm decides the shape: the right arm is its mirror (colours of the right arm kept where they exist); then tiny empty pockets (3 px or less) become ink
function finalize(arms, part, stillFrame, mode) {      // mode: "all" = every pixel behind the still body, "split" = caps and upper arms behind (forearms and hands in front), null = none
  const midX = OX + CW / 2, res = new Map(), back = new Set(), mir = (k) => ((k / FW) | 0) * FW + (2 * OX + CW - 1 - (k % FW));
  const isBack = (k) => mode === "all" || (mode === "split" && part.get(k) <= 1);
  for (const [k, c] of arms) if (k % FW < midX) { res.set(k, c); const r = arms.get(mir(k)); res.set(mir(k), c === K_INK || r === undefined || r === K_INK ? c : r); if (isBack(k)) { back.add(k); back.add(mir(k)); } }
  for (let pass = 0; pass < 2; pass++) { const m = new Map(stillFrame); for (const [k, c] of res) if (!back.has(k) || !m.has(k)) m.set(k, c);
    for (const p of emptyPockets(m)) if (p.n <= 3) for (const k of p.cells) { res.set(k, K_INK); back.delete(k); } }
  return { arms: res, back };
}
const toFrame = (list) => list.map(([x, y, c]) => [x + OX, y + OY, c]);
const restFrame = (bd) => { const m = new Map(); for (const side of ["L", "R"]) for (const [k, c] of restArm(bd, side)) m.set((((k / CW) | 0) + OY) * FW + (k % CW) + OX, c); return m; };

// ---------- FK moves (raise, flex, curl side swing) ----------
function fkFrames(bd, R, v, U, F, flip) {
  const frames = [];
  for (let f = 0; f < 8; f++) {
    if (f === 0) { frames.push({ arms: restFrame(bd), hands: { L: [R.arms.L.fistX, R.arms.L.Gy], R: [R.arms.R.fistX, R.arms.R.Gy] }, U: 0, F: 0, Lu: R.arms.L.Lu0 }); continue; }
    const layers = [], hands = {};
    for (const side of ["L", "R"]) {
      const a = R.arms[side], sgn = side === "L" ? 1 : -1, ur = U[f] * Math.PI / 180;
      const ex = a.P.x - sgn * Math.round(a.Lu0 * Math.sin(ur)), ey = a.P.y + Math.round(a.Lu0 * Math.cos(ur));
      const upPart = a.upper(a.Lu0);
      const up = U[f] === 0 ? (() => { const o = []; for (let y = 0; y < upPart.h; y++) for (let x = 0; x < upPart.w; x++) { const c = upPart.px[y * upPart.w + x]; if (c) o.push([x - upPart.pvx, y - upPart.pvy, c]); } return o; })()
        : rotPart(R, side, upPart, "upper", U[f], false);
      const { f: forePart, grip } = a.foreFor(0);
      const fo = rotPart(R, side, forePart, "fore", F[f], flip);
      const [gx, gy] = gripOffset(forePart, grip, side, F[f], flip);
      hands[side] = [ex + Math.round(gx), ey + Math.round(gy)];
      const capOn = v.cap !== false && U[f] >= 20;
      layers.push({ side, dir: [-sgn * Math.sin(ur), Math.cos(ur)], bend: Math.abs(((F[f] - U[f] + 540) % 360) - 180), elbow: [ex + OX, ey + OY], hw: a.hw,
        cap: capOn ? toFrame(a.cap) : [], up: up.map(([dx, dy, c]) => [a.P.x + dx + OX, a.P.y + dy + OY, c]), fo: fo.map(([dx, dy, c]) => [ex + dx + OX, ey + dy + OY, c]) });
    }
    const fin = finalize(finishArms(layers, v.elbow).out, null, R.stillFrame, v.behind ? "all" : null);
    frames.push({ arms: fin.arms, back: fin.back, hands, U: U[f], F: F[f], Lu: R.arms.L.Lu0 });
  }
  return frames;
}

// ---------- the fold (curl) ----------
function foldFrames(bd, R, bend) {
  const frames = [], restUpper = {};
  for (const side of ["L", "R"]) restUpper[side] = bd.parts["upper" + side].px;
  for (let f = 0; f < 8; f++) {
    if (f === 0) { frames.push({ arms: restFrame(bd), hands: { L: [R.arms.L.fistX, R.arms.L.Gy], R: [R.arms.R.fistX, R.arms.R.Gy] }, U: 0, F: 0, Lu: R.arms.L.Lu0, upperPx: restUpper }); continue; }
    const m = new Map(), hands = {}, upperUsed = {};
    const cr = Math.cos(bend[f] * Math.PI / 180), flip = bend[f] > 90;
    const per = [];
    for (const side of ["L", "R"]) {
      const a = R.arms[side], fo = bd.parts["fore" + side].px, ha = bd.parts["hand" + side].px, E = a.E.y, wr = a.wr, rows = wr - E;
      const L = Math.round(rows * Math.abs(cr)), wr2 = flip ? E - L : E + L, dir = flip ? -1 : 1;
      // forearm: the rows above the elbow and from the wrist down move as they are; the rows between are resampled to L rows
      const src = Array.from({ length: L }, (_, j) => Math.min(rows - 1, Math.floor((j + 0.5) * rows / L)));
      const fpx = [];
      for (const q of fo) {
        if (q.y < E) fpx.push({ ...q, y: E + dir * (q.y - E) });
        else if (q.y < wr) { src.forEach((s, j) => { if (s === q.y - E) fpx.push({ ...q, y: E + dir * j }); }); }
        else fpx.push({ ...q, y: wr2 + dir * (q.y - wr) });
      }
      const hpx = ha.map((q) => ({ ...q, y: wr2 + dir * (q.y - wr) }));
      per.push({ side, fpx, hpx, upper: bd.parts["upper" + side].px, wr2 });
      upperUsed[side] = bd.parts["upper" + side].px;
      hands[side] = [a.fistX, wr2 + dir * 4];
    }
    // shown pixels: upper, forearm, hand; then hidden ones only where nothing is
    const layers = per.flatMap((p) => [[p.upper], [p.fpx], [p.hpx]]);
    // the order must be upper, fore, hand for BOTH sides: sort stable by kind
    const ordered = [...per.map((p) => [p.upper]), ...per.map((p) => [p.fpx]), ...per.map((p) => [p.hpx])];
    const arms = compose(ordered, FW, FH, OX, OY);
    // ink on every empty neighbour of a non-ink arm pixel (empty: not in the arm, not in the still body)
    const still = R.stillFrame, add = [];
    for (const [k, c] of arms) { if (c === K_INK) continue; const x = k % FW, y = (k / FW) | 0;
      for (const [dx, dy] of N4) { const n = (y + dy) * FW + x + dx; if (x + dx < 0 || y + dy < 0 || x + dx >= FW || y + dy >= FH) continue; if (!arms.has(n) && !still.has(n)) add.push(n); } }
    for (const n of add) arms.set(n, K_INK);
    for (const [k, c] of [...arms]) if (c !== K_INK && !N4.some(([dx, dy]) => { const q = k + dy * FW + dx; return arms.has(q) && arms.get(q) !== K_INK; })) arms.set(k, K_INK);   // a pixel boxed in by ink turns to ink
    frames.push({ arms, hands, U: 0, F: bend[f], Lu: R.arms.L.Lu0, upperPx: upperUsed, bend: bend[f] });
    void layers;
  }
  return frames;
}

// ---------- the press ----------
const TIMING8 = [["rack", 0], ["rack>chin", 0.22], ["rack>chin", 0.55], ["chin", 0], ["brow", 0], ["brow>lock", 0.42], ["brow>lock", 0.75], ["lock", 0]];
const barRow = (R, id, f = 0) => { if (!id.includes(">")) return R.BY[id]; const [a, b] = id.split(">"); return Math.round(R.BY[a] + f * (R.BY[b] - R.BY[a])); };
const shrug = (R, by) => Math.round(SHRUG * Math.max(0, Math.min(1, ((R.rackY - by) / (R.rackY - R.lockY) - 0.5) * 2)));
function ik(Lu, Lf, hx, hy) {
  let d = Math.hypot(hx, hy); const dn = Math.min(d, Lu + Lf - 0.01);
  const base = Math.atan2(-hx, hy);
  const cosA = (Lu * Lu + dn * dn - Lf * Lf) / (2 * Lu * dn);
  const A = Math.acos(Math.max(-1, Math.min(1, cosA)));
  const tu = base - A;
  const ex = -Lu * Math.sin(tu), ey = Lu * Math.cos(tu);
  const tf = Math.atan2(-(hx - ex), hy - ey);
  return { tu: tu * 180 / Math.PI, tf: tf * 180 / Math.PI };
}
const TILT = 8;
function band(R, a, by) {
  const Y = by - (a.P.y - shrug(R, by));
  let lo = Infinity, hi = -Infinity;
  for (let i = -4; i <= 4; i++) { const th = TILT * i / 4 * Math.PI / 180, L = Math.hypot(R.grip + a.Lf * Math.sin(th), Y + a.Lf * Math.cos(th)); lo = Math.min(lo, L); hi = Math.max(hi, L); }
  return [lo, hi, Math.hypot(R.grip, Y)];
}
function cruise(R) {
  if (R.Lc) return R.Lc;
  const a = R.arms.L; let mLo = 0, mHi = Infinity;
  for (let by = R.BY.rack; by >= R.BY.push; by--) { if (by < R.BY.chin && by > R.BY.brow) continue;
    const [lo, hi] = band(R, a, by); mLo = Math.max(mLo, lo); mHi = Math.min(mHi, hi); }
  const LuMax = a.Lu0 + a.repU;
  R.Lc = Math.min(LuMax, Math.round(mLo <= mHi ? Math.max(mLo, Math.min(mHi, a.Lu0)) : (mLo + mHi) / 2));
  return R.Lc;
}
const clampLen = (R, a, by) => { const [lo, hi] = band(R, a, by); return Math.max(lo, Math.min(hi, cruise(R))); };
function upperLen(R, a, by) {
  const [, , D] = band(R, a, by), LuMax = a.Lu0 + a.repU;
  let L = clampLen(R, a, by);
  if (by < R.BY.brow) {
    const u = (R.BY.brow - by) / (R.BY.brow - R.BY.lock), L0 = clampLen(R, a, R.BY.brow), D1 = band(R, a, R.BY.lock)[2];
    L = Math.max(L, L0 + Math.pow(u, 1.6) * (Math.min(LuMax, D1 - a.Lf) - L0));
  }
  let Lu = Math.round(L);
  if (Lu + a.Lf < D) Lu = Math.ceil(D - a.Lf);
  return Math.max(1, Math.min(LuMax, Lu));
}
function lengthTable(R) {
  if (R.LuTable) return R.LuTable;
  const a = R.arms.L, LuMax = a.Lu0 + a.repU;
  const rows = [...new Set(TIMING8.map(([id, f]) => barRow(R, id, f)))].sort((p, q) => q - p);
  const x = rows.map((by) => upperLen(R, a, by));
  const need = rows.map((by) => Math.min(LuMax, Math.ceil(band(R, a, by)[2] - a.Lf)));
  const lim = (i) => (rows[i] >= R.BY.chin && rows[i + 1] <= R.BY.brow) ? 4 : 2;
  for (let pass = 0; pass < 20; pass++) {
    let moved = false;
    for (let i = 1; i < x.length; i++) { const v = Math.max(need[i], Math.min(x[i], x[i - 1] + lim(i - 1)), x[i - 1] - lim(i - 1)); if (v !== x[i]) { x[i] = v; moved = true; } }
    for (let i = x.length - 2; i >= 0; i--) { const v = Math.max(need[i], Math.min(x[i], x[i + 1] + lim(i)), x[i + 1] - lim(i)); if (v !== x[i]) { x[i] = v; moved = true; } }
    if (!moved) break;
  }
  R.LuTable = new Map(rows.map((by, i) => [by, Math.min(LuMax, x[i])]));
  R.WTable = new Map(rows.map((by) => [by, {}]));
  for (const side of ["L", "R"]) { const k = 1;
    const w = rows.map((by, i) => { const Py = a.P.y - shrug(R, by); return lightMix(side, k * ik(R.LuTable.get(by), a.Lf, -R.grip, by - Py).tu, false); });
    for (let pass = 0; pass < 20; pass++) { let moved = false;
      for (const [i, j] of [...w.keys()].slice(1).map((i) => [i, i - 1]).concat([...w.keys()].slice(0, -1).reverse().map((i) => [i, i + 1]))) {
        const l = lim(Math.min(i, j)) / 8, v = Math.max(w[j] - l, Math.min(w[j] + l, w[i])); if (v !== w[i]) { w[i] = v; moved = true; } }
      if (!moved) break; }
    rows.forEach((by, i) => { R.WTable.get(by)[side + "upper"] = w[i]; });
  }
  return R.LuTable;
}
function pressRig(bd, R0, pv, elbow) {
  const V = PRESS_VARIANTS[pv], C = R0.C, L = R0.arms.L, top = R0.top;
  const grip = V.grip(bd.wTop, L.P.x), reach = (lock) => Math.hypot(grip, L.P.y - SHRUG - lock) / 0.985;
  const extraFor = (lock) => Math.max(0, Math.round(reach(lock) - L.Lu0 - L.Lf0));
  let lockY = top - 6; while (extraFor(lockY) > V.maxExtra) lockY++;
  const extra = extraFor(lockY), repU = Math.ceil(extra / 2), repF = extra - repU;
  const R = { ...R0, cache: new Map(), grip, lockY, extra, repU, repF, Lc: null, LuTable: null, WTable: null, poses: new Map(), pv, elbow: elbow || null };
  R.arms = {};
  for (const side of ["L", "R"]) {
    const a = armRigClone(R0.arms[side]); a.repU = repU; a.repF = repF; a.Lf = a.Lf0 + repF;
    const { f, grip: g } = a.foreFor(repF); a.fore = f; a.grip = g; R.arms[side] = a;
  }
  const vt = C.vy - 3, brow = vt - 5;
  R.BY = { rack: R0.rackY, chin: Math.min(R0.rackY - 6, C.my + 3), brow, push: Math.round((brow + lockY) / 2), lock: lockY };
  R.rackY = R0.rackY; R.vt = vt;
  return R;
}
const armRigClone = (a) => ({ ...a });
function poseAt(R, by, cap) {
  const key = by + "|" + cap; if (R.poses.has(key)) return R.poses.get(key);
  const layers = [], hands = {}, sh = shrug(R, by), tab = lengthTable(R); let angles = null, Lus = null;
  for (const side of ["L", "R"]) {
    const a = R.arms[side], sgn = side === "L" ? 1 : -1, Py = a.P.y - sh;
    const Lu = tab.get(by) ?? upperLen(R, R.arms.L, by), hyr = by - Py;
    const { tu, tf } = ik(Lu, a.Lf, -R.grip, hyr);
    const hx = a.P.x - sgn * R.grip, hy = by;
    const [gx, gy] = gripOffset(a.fore, a.grip, side, tf, true);
    const ex = hx - Math.round(gx), ey = hy - Math.round(gy);
    hands[side] = [hx, hy];
    const wt = R.WTable?.get(by) || {}, wU = wt[side + "upper"] ?? lightMix(side, tu, false);
    const up = rotPart(R, side, a.upper(Lu), "upper" + Lu, tu, false, wU);
    const fo = rotPart(R, side, a.fore, "fore", tf, true);
    layers.push({ side, dir: [-sgn * Math.sin(tu * Math.PI / 180), Math.cos(tu * Math.PI / 180)], Lu, bend: Math.abs(((tf - tu + 540) % 360) - 180), elbow: [ex + OX, ey + OY], hw: a.hw, tu, tf,
      cap: cap && tu >= 20 ? a.cap.map(([x, y, c]) => [x + OX, y - sh + OY, c]) : [],
      up: up.map(([dx, dy, c]) => [a.P.x + dx + OX, a.P.y + dy - sh + OY, c]), fo: fo.map(([dx, dy, c]) => [ex + dx + OX, ey + dy + OY, c]) });
    if (side === "L") { angles = [Math.round(tu), Math.round(tf)]; Lus = Lu; }
  }
  const fa = finishArms(layers, R.elbow), fin = finalize(fa.out, fa.part, R.stillFrame, layers[0].tu >= 20 ? "split" : null);
  const P = { arms: fin.arms, back: fin.back, hands, U: angles[0], F: angles[1], Lu: Lus, by };
  R.poses.set(key, P); return P;
}
function pressFrames(bd, R, cap) {
  return TIMING8.map(([id, f]) => poseAt(R, barRow(R, id, f), cap));
}

// ---------- rigs shared by every move of a body ----------
function bodyRig(bd, name) {
  const C = cell(bd.cell), still = stillBody(bd), arms = { L: armRig(bd, "L"), R: armRig(bd, "R") };
  let top = CH; for (const [k] of still) top = Math.min(top, (k / CW) | 0);
  const span = (y) => { let l = -1, r = -1; for (let x = 0; x < CW; x++) if (C.bg[y * CW + x] >= 0) { if (l < 0) l = x; r = x; } return [l, r]; };   // the whole body at rest, as press.mjs
  let t2 = 0; while (t2 < CH && span(t2)[0] < 0) t2++;
  const headW = span(t2 + 5)[1] - span(t2 + 5)[0];
  let S = t2 + 8; while (S < CH - 1 && span(S)[1] - span(S)[0] < headW + 5) S++;
  const rackY = Math.max(S + 2, C.chin + 3);
  const stillFrame = new Map(); for (const [k, c] of still) stillFrame.set((((k / CW) | 0) + OY) * FW + (k % CW) + OX, c);
  return { name, C, still, stillFrame, arms, top, S, rackY, cache: new Map() };
}

// ---------- build one variant for one body ----------
function buildVariant(bd, R0, v) {
  const mv = MOVES[v.move]; let frames, R = R0, info = {};
  if (v.how === "fold") frames = foldFrames(bd, R0, mv.bend);
  else if (v.how === "hybrid") { const fold = foldFrames(bd, R0, v.bend), fk = fkFrames(bd, R0, v, v.table.U, v.table.F, true); frames = fk.map((F, i) => (i >= 1 && i <= 3 ? fold[i] : F)); }
  else if (v.how === "side") frames = fkFrames(bd, R0, { cap: false, elbow: v.elbow }, Array(8).fill(0), mv.bend, true);
  else if (v.how === "fk") { const T = v.table || mv; frames = fkFrames(bd, R0, v, T.U, T.F, v.move === "flex"); }
  else { R = pressRig(bd, R0, v.press, v.elbow); frames = pressFrames(bd, R, v.cap); info = { grip: R.grip, lockY: R.lockY, extra: R.extra, repU: R.repU, repF: R.repF, BY: R.BY }; }
  return { frames, R, info };
}

// ---------- checks ----------
const idxOf = (x, y) => y * FW + x;
function compositeOf(R0, arms, back) { const m = new Map(R0.stillFrame); for (const [k, c] of arms) if (!(back && back.has(k)) || !m.has(k)) m.set(k, c); return m; }
function emptyPockets(m) {
  const seen = new Uint8Array(FW * FH), out = [];
  const flood = (sx, sy) => { const st = [[sx, sy]]; let n = 0, edge = false, first = null; const cells = [];
    while (st.length) { const [x, y] = st.pop(); if (x < 0 || y < 0 || x >= FW || y >= FH) { edge = true; continue; } const k = y * FW + x; if (seen[k] || m.has(k)) continue; seen[k] = 1; n++; cells.push(k); if (!first) first = [x - OX, y - OY]; for (const [dx, dy] of N4) st.push([x + dx, y + dy]); }
    return { n, edge, first, cells }; };
  for (let y = -1; y <= FH; y++) for (let x = -1; x <= FW; x++) { if (x >= 0 && y >= 0 && x < FW && y < FH && (seen[y * FW + x] || m.has(y * FW + x))) continue; if (x >= 0 && y >= 0 && x < FW && y < FH) { const r = flood(x, y); if (!r.edge) out.push(r); } }
  return out;
}
function components(map, filterFn) {
  const keys = [...map.keys()].filter(filterFn), set = new Set(keys), seen = new Set(), comps = [];
  for (const k of keys) { if (seen.has(k)) continue; const comp = [k], st = [k]; seen.add(k);
    while (st.length) { const q = st.pop(), x = q % FW, y = (q / FW) | 0; for (const [dx, dy] of N4) { const n = (y + dy) * FW + x + dx; if (x + dx >= 0 && x + dx < FW && set.has(n) && !seen.has(n)) { seen.add(n); st.push(n); comp.push(n); } } }
    comps.push(comp); }
  return comps;
}
function checkVariant(bd, R0, v, built, restOK) {
  const { frames, R, info } = built, res = { V2: [], V3: [], V4: {}, V5: {}, V7: null }, mv = MOVES[v.move];
  const cx = FW / 2 + 0, midX = OX + CW / 2;                               // left arm = frame x < midX
  // V-2 no holes, per frame
  let v2ok = true; const pockets = [];
  frames.forEach((F, f) => {
    const comp = compositeOf(R0, F.arms, F.back); let touch = 0, tiny = 0; const tat = [];
    for (const [k, c] of comp) { if (c === K_INK) continue; const x = k % FW, y = (k / FW) | 0; if (N4.some(([dx, dy]) => x + dx < 0 || y + dy < 0 || x + dx >= FW || y + dy >= FH || !comp.has((y + dy) * FW + x + dx))) { touch++; tat.push([x - OX, y - OY]); } }
    const pk = emptyPockets(comp); for (const p of pk) { if (p.n <= 3) tiny++; else pockets.push({ f, n: p.n, at: p.first }); }
    if (touch || tiny) { v2ok = false; res.V2.push({ f, touch, tiny, touchAt: tat.slice(0, 6), at: pk.filter((p) => p.n <= 3).map((p) => p.first) }); }
  });
  res.V2ok = v2ok; res.pockets = pockets.slice(0, 12);
  // V-3 stray pixels: each arm one piece joined to the body, none of 6 px or less, no boxed-in single pixel
  let v3ok = true;
  frames.forEach((F, f) => {
    const probs = [];
    for (const [name, side] of [["L", (k) => (k % FW) < midX], ["R", (k) => (k % FW) >= midX]]) {
      const comps = components(F.arms, side);
      const big = comps.filter((c) => c.length > 6);
      if (comps.length - big.length) probs.push(`${name}: ${comps.length - big.length} small piece(s)`);
      if (big.length !== 1) probs.push(`${name}: ${big.length} pieces`);
      else { const set = new Set(big[0]); let join = false; for (const k of set) { const x = k % FW, y = (k / FW) | 0; if (R0.stillFrame.has(k) || N4.some(([dx, dy]) => R0.stillFrame.has((y + dy) * FW + x + dx))) { join = true; break; } } if (!join) probs.push(`${name}: not joined to the body`); }
    }
    for (const [k, c] of F.arms) if (c !== K_INK && !N4.some(([dx, dy]) => { const n = k + dy * FW + dx; return F.arms.has(n) && F.arms.get(n) !== K_INK; })) probs.push("boxed-in pixel at " + ((k % FW) - OX) + "," + (((k / FW) | 0) - OY));
    if (probs.length) { v3ok = false; res.V3.push({ f, probs }); }
  });
  res.V3ok = v3ok;
  // V-4 symmetric
  const hxsym = frames.every((F) => F.hands.L[0] + F.hands.R[0] === CW - 1), hysym = frames.every((F) => F.hands.L[1] === F.hands.R[1]);
  let worst = 0; const lim = v.how === "fold" ? 0 : 2;
  const mirrorDiff = frames.map((F) => { let d = 0; for (const [k, c] of F.arms) { const x = k % FW, y = (k / FW) | 0; if (x >= midX) continue; if (!F.arms.has(y * FW + (2 * OX + CW - 1 - x))) d++; } for (const [k] of F.arms) { const x = k % FW, y = (k / FW) | 0; if (x >= midX && !F.arms.has(y * FW + (2 * OX + CW - 1 - x))) d++; } return d; });
  worst = Math.max(...mirrorDiff);
  res.V4 = { ok: hxsym && hysym && worst <= lim, hxsym, hysym, mirrorDiff, limit: lim };
  // V-5 steady
  const counts = frames.map((F) => F.arms.size), ratio = counts.slice(1).map((n, i) => Math.abs(n - counts[i]) / counts[i]);
  const pressJump = v.how === "ik" ? 3 : -1;                                // press: the chin-to-brow step is frame 3 -> 4
  const ratioBad = ratio.map((r, i) => r > 0.12 && i !== pressJump);
  const steps = frames.slice(1).map((F, i) => [F.hands.L[0] - frames[i].hands.L[0], F.hands.L[1] - frames[i].hands.L[1]]);
  const stops = steps.map((s, i) => s[0] === 0 && s[1] === 0 ? i : -1).filter((i) => i >= 0);
  const turns = steps.slice(1).map((s, i) => (s[0] * steps[i][0] + s[1] * steps[i][1]) < 0 ? i + 1 : -1).filter((i) => i >= 0);
  const LuStep = frames.slice(1).map((F, i) => Math.abs(F.Lu - frames[i].Lu));
  const luLim = v.how === "ik" ? 2 : 0;
  res.V5 = { ok: !ratioBad.some(Boolean) && !stops.length && !turns.length && LuStep.every((d) => d <= luLim), counts, ratio: ratio.map((r) => +r.toFixed(3)), ratioBadAt: ratioBad.map((b, i) => b ? i : -1).filter((i) => i >= 0), stopsAt: stops, turnsBackAt: turns, LuStep };
  // V-6 colours and frame
  const restCols = new Set(); for (const side of ["L", "R"]) for (const [, c] of R0.arms[side].rest) if (c !== K_INK && isSkin(c)) restCols.add((c - 1) & 255);
  let badCode = 0, outside = 0; frames.forEach((F) => { for (const [k, c] of F.arms) { const g = (c - 1) >> 8, col = (c - 1) & 255; if (g > 1 || (g === 1 && !restCols.has(col)) || (g === 0 && col !== 0)) badCode++; const x = k % FW, y = (k / FW) | 0; if (x < 0 || y < 0 || x >= FW || y >= FH) outside++; } });
  res.V6 = { ok: !badCode && !outside, badCode, outside };
  // V-7 curl is exact (fold and side swing)
  if (v.move === "curl") {
    let diff = 0;
    frames.forEach((F, f) => { if (v.how === "fold" && f > 0) for (const side of ["L", "R"]) { const a = F.upperPx[side], b = R0.arms[side] && bd.parts["upper" + side].px; if (a !== b) { const sa = new Set(a.map((q) => `${q.x},${q.y},${q.g},${q.c},${q.hid}`)); for (const q of b) if (!sa.has(`${q.x},${q.y},${q.g},${q.c},${q.hid}`)) diff++; } } });
    res.V7 = { ok: v.how === "fold" ? diff === 0 : null, diff, note: v.how === "side" ? "side swing: the upper arm is the cut piece, drawn again with a fresh outline (not pixel-exact by design)" : "" };
  }
  void cx; void restOK; void mv; void R; void info;
  return res;
}
// V-1: still + rest arms = the NEW body cell of assets/body/lifter/body.png
function checkRest(bd, R0) {
  const [cx, cy] = bd.cell; let diff = 0; const at = [];
  const m = new Map(R0.still); for (const side of ["L", "R"]) for (const [k, c] of R0.arms[side].rest) m.set(k, c);
  for (let y = 0; y < CH; y++) for (let x = 0; x < CW; x++) {
    const i = ((cy * CH + y) * RESTPIC.width + cx * CW + x) * 4, a = RESTPIC.data[i + 3];
    const want = a ? B(RESTPIC.data[i], RESTPIC.data[i + 1]) : 0, got = m.get(y * CW + x) || 0;
    if (want !== got) { diff++; if (at.length < 8) at.push([x, y, want, got]); }
  }
  return { ok: diff === 0, diff, at };
}

// ---------- V-9: layers against the shipped atlases ----------
const ATL = {};
const atlas = (f) => ATL[f] ||= rdPng(path.join(LIFT, f));
const OUTFITS = ["scrapper", "bruiser", "paladin", "cablemancer"], HAIRS_CHECK = ["afro", "long", "pigtails"];
function layers9(bd, R0, built, v) {
  const [cx, cy] = bd.cell, res = {};
  const hasOut = (f, x, y) => { const a = atlas(f); if (x < 0 || y < 0 || x >= CW || y >= CH) return false; return a.data[(((cy * CH + y) * a.width) + cx * CW + x) * 4 + 3] > 0; };
  const hasHair = (f, x, y) => { const a = atlas(f); y += 16; if (x < 0 || y < 0 || x >= CW) return false; return a.data[(((cy * (CH + 16) + y) * a.width) + cx * CW + x) * 4 + 3] > 0; };
  const restPx = new Set(); for (const side of ["L", "R"]) for (const [k] of R0.arms[side].rest) restPx.add(k);
  for (const o of OUTFITS) {
    const pieces = ["top", "bottom", "shoes"].map((p) => `outfit_${o}_${p}.png`);
    res[o] = built.frames.map((F) => {
      let seen = 0, capOver = 0;
      for (const k of restPx) { const x = k % CW, y = (k / CW) | 0, fk = (y + OY) * FW + x + OX;
        if (!F.arms.has(fk) && R0.still.has(k) && !pieces.some((p) => hasOut(p, x, y))) seen++; }
      if (v.cap !== false && F.U >= 20) for (const side of ["L", "R"]) for (const [x, y] of R0.arms[side].cap) {
        const X = side === "L" ? x : x, Y = y; if (pieces.some((p) => hasOut(p, X, Y))) capOver++; }
      return { seen, capOver };
    });
  }
  res.hair = {};
  for (const h of HAIRS_CHECK) { const files = [`hair_${h}.png`, ...(h === "long" ? ["hair_long_back.png"] : [])];
    res.hair[h] = built.frames.map((F) => { let n = 0; for (const [k] of F.arms) { const x = (k % FW) - OX, y = ((k / FW) | 0) - OY; if (files.some((f) => hasHair(f, x, y))) n++; } return n; }); }
  return res;
}

// ---------- files ----------
const cellOf = (bd) => bd.cell[1] * COLS + bd.cell[0];
function writeArmPng(file, framesByBody, f) {
  const W = COLS * FW, H = ROWS * FH, buf = new Uint8Array(W * H * 4);
  for (const { bd, frames } of framesByBody) { const [cx, cy] = bd.cell;
    for (const [k, c] of frames[f].arms) { const x = k % FW, y = (k / FW) | 0, i = ((cy * FH + y) * W + cx * FW + x) * 4, g = (c - 1) >> 8, col = (c - 1) & 255; buf[i] = g; buf[i + 1] = col; buf[i + 2] = frames[f].back && frames[f].back.has(k) ? 1 : 0; buf[i + 3] = 255; } }
  return Buffer.from(png(W, H, (x, y) => { const i = (y * W + x) * 4; return [buf[i], buf[i + 1], buf[i + 2], buf[i + 3]]; }));
}
function stillPng(list) {
  const W = COLS * CW, H = ROWS * CH, buf = new Uint8Array(W * H * 4);
  for (const { bd, R0 } of list) { const [cx, cy] = bd.cell;
    for (const [k, c] of R0.still) { const x = k % CW, y = (k / CW) | 0, i = ((cy * CH + y) * W + cx * CW + x) * 4; buf[i] = (c - 1) >> 8; buf[i + 1] = (c - 1) & 255; buf[i + 2] = 0; buf[i + 3] = 255; } }
  return Buffer.from(png(W, H, (x, y) => { const i = (y * W + x) * 4; return [buf[i], buf[i + 1], buf[i + 2], buf[i + 3]]; }));
}
function tickList(v) {
  if (v.move === "flex") return Object.fromEntries(Object.entries(FLEX_SPEEDS).map(([k, l]) => [k, l.map((f) => ({ f }))]));
  return LOOP_TICKS.map((f, i) => { const e = { f }; if (v.move === "press") { if (PRESS_DIP.includes(i)) e.dip = true; if (PRESS_LAG.includes(i)) e.lag = true; } return e; });
}

// ---------- main ----------
const WRITE = !DRY && (!ALL || ARGS.some((a) => a.startsWith("--only="))), OUTD = ALL ? path.join(OUT, "all") : OUT;
const names = ALL ? Object.keys(PJ.bodies) : TRIAL;
const ONLY = (ARGS.find((a) => a.startsWith("--only=")) || "").slice(7).split(",").filter(Boolean);
const variantsToRun = ONLY.length ? VARIANTS.filter((v) => ONLY.includes(v.id)) : ALL ? VARIANTS.filter((v) => ["curl", "curl_side", "raise", "raise_behind", "flex", "flex_a", "flex_b", "press", "press_p2", "press_p3"].includes(v.id)) : VARIANTS;
const rigs = names.map((n) => { const bd = loadBody(n); return { bd, R0: bodyRig(bd, n) }; });
function runAll() {
  const out = {};   // variant -> body -> { built, checks }
  for (const v of variantsToRun) { out[v.id] = {}; for (const { bd, R0 } of rigs) { const built = buildVariant(bd, R0, v); out[v.id][bd.name] = { built, checks: null }; } }
  return out;
}
const run = runAll();
const restChecks = Object.fromEntries(rigs.map(({ bd, R0 }) => [bd.name, checkRest(bd, R0)]));
const checks = {};
for (const v of variantsToRun) for (const { bd, R0 } of rigs) {
  const e = run[v.id][bd.name], c = checkVariant(bd, R0, v, e.built, restChecks[bd.name]);
  c.V1 = ["fold", "side", "fk"].includes(v.how) ? restChecks[bd.name] : null;
  if (!ALL) c.V9 = layers9(bd, R0, e.built, v);
  const f0 = e.built.frames[0];
  c.V10 = { U: e.built.frames.map((F) => F.U), F: e.built.frames.map((F) => F.F), hx: e.built.frames.map((F) => F.hands.L[0]), hy: e.built.frames.map((F) => F.hands.L[1]), left: Math.min(...e.built.frames.flatMap((F) => [...F.arms.keys()].map((k) => (k % FW) - OX))), press: v.how === "ik" ? e.built.info : null, f0px: f0.arms.size };
  (checks[v.id] ||= {})[bd.name] = c; e.checks = c;
}

// files
const files = new Map();
if (!ALL || WRITE) {
  files.set("still.png", stillPng(rigs));
  for (const v of variantsToRun) {
    const list = rigs.map(({ bd }) => ({ bd, frames: run[v.id][bd.name].built.frames }));
    for (let f = 0; f < 8; f++) files.set(`${v.id}/arms_${f}.png`, writeArmPng(`${v.id}/arms_${f}.png`, list, f));
    const mv = MOVES[v.move], bodies = {};
    for (const { bd } of rigs) { const b = run[v.id][bd.name].built, fr = b.frames, R = b.R, c = checks[v.id][bd.name];
      bodies[bd.name] = { cell: bd.cell, hx: fr.map((F) => Math.round(F.hands.L[0])), hy: fr.map((F) => F.hands.L[1]), hw: Math.floor(R0of(bd).arms.L.fistHW), left: c.V10.left, U: fr.map((F) => F.U), F: fr.map((F) => F.F), Lu: fr.map((F) => F.Lu),
        ...(v.how === "ik" ? { behind: fr.map((F) => F.by <= R.BY.push), bar: fr.map((F) => F.by), grip: R.grip, stretch: R.extra, lockout: R.lockY, rows: R.BY } : {}),
        ...(v.how === "fold" ? { bend: mv.bend } : {}) }; }
    files.set(`${v.id}/${v.move}.json`, Buffer.from(JSON.stringify({ move: v.move, variant: v.id, how: v.how, kind: mv.kind, fps: 10, cell: [FW, FH], origin: [OX, OY], loop: mv.loop, ticks: tickList(v), flexRest: v.move === "flex" ? 6 : undefined, gear: mv.gear, gearFront: v.move !== "press", armsBackFlag: "blue channel 1 in arms_N.png = drawn UNDER the still body (shoulder, upper arm, cap); 0 = over it", zOrder: v.move === "press" ? ["bar if behind[f] (bar above the skull: behind head and hair)", "hair-back", "arms with blue=1", "still body", "outfit", "beard", "hair", "gear (bar or dumbbells) when not behind[f]: OVER the shoulders, upper arms and torso", "arms with blue=0 (forearms, hands): over the bar, the fists hold it"] : undefined, cap: v.cap, behind: !!v.behind, elbow: v.elbow, height: v.height, press: v.press, bodies }, null, 1)));
  }
}
function R0of(bd) { return rigs.find((r) => r.bd.name === bd.name).R0; }

// determinism: build everything a second time from scratch and compare bytes
let deterministic = true;
if (!ALL || WRITE) {
  const run2 = []; for (const v of variantsToRun) { const list = rigs.map(({ bd }) => { const R2 = bodyRig(bd, bd.name); return { bd, frames: buildVariant(bd, R2, v).frames }; }); for (let f = 0; f < 8; f++) run2.push([`${v.id}/arms_${f}.png`, writeArmPng("", list, f)]); }
  for (const [f, buf] of run2) if (!files.get(f).equals(buf)) deterministic = false;
}
const hashAfter = hashParts();
const partsSame = JSON.stringify(hashBefore) === JSON.stringify(hashAfter);

if (WRITE) {
  fs.mkdirSync(OUTD, { recursive: true });
  for (const [f, buf] of files) { const p = path.join(OUTD, f); fs.mkdirSync(path.dirname(p), { recursive: true }); fs.writeFileSync(p, buf); }
}
// read back: the written arm files must equal what was computed
let readBack = true;
if (WRITE) for (const v of variantsToRun) for (let f = 0; f < 8; f++) {
  const d = decode(fs.readFileSync(path.join(OUTD, `${v.id}/arms_${f}.png`)));
  for (const { bd } of rigs) { const [cx, cy] = bd.cell, fr = run[v.id][bd.name].built.frames[f], want = new Map();
    for (let y = 0; y < FH; y++) for (let x = 0; x < FW; x++) { const i = ((cy * FH + y) * d.w + cx * FW + x) * 4; if (d.data[i + 3]) want.set(y * FW + x, B(d.data[i], d.data[i + 1])); }
    if (want.size !== fr.arms.size || [...fr.arms].some(([k, c]) => want.get(k) !== c)) readBack = false; }
}
let sizeKB = {};
if (WRITE) for (const v of variantsToRun) { const dir = path.join(OUTD, v.id); sizeKB[v.id] = +(fs.readdirSync(dir).reduce((s, f) => s + fs.statSync(path.join(dir, f)).size, 0) / 1024).toFixed(1); }

// ---------- report ----------
const MUSTS = ["V1", "V2", "V3", "V4", "V5", "V6", "V7"];
const okOf = (c, m) => m === "V1" ? (c.V1 ? c.V1.ok : null) : m === "V2" ? c.V2ok : m === "V3" ? c.V3ok : m === "V4" ? c.V4.ok : m === "V5" ? c.V5.ok : m === "V6" ? c.V6.ok : (c.V7 ? c.V7.ok : null);
if (ALL) {
  console.log(`${WRITE ? "written to moves/all/" : "forecast"}, ${names.length} bodies (counts of bodies that pass each MUST)`);
  for (const v of variantsToRun) { const row = MUSTS.map((m) => { const vals = names.map((n) => okOf(checks[v.id][n], m)).filter((x) => x !== null); return vals.length ? `${m} ${vals.filter(Boolean).length}/${vals.length}` : null; }).filter(Boolean); console.log(`  ${v.id.padEnd(12)} ${row.join("  ")}`); }
  for (const v of variantsToRun) for (const m of MUSTS) { const bad = names.filter((n) => okOf(checks[v.id][n], m) === false); if (bad.length) console.log(`  ${v.id} ${m} FAIL: ${bad.join(" ")}`); }
  console.log(`V-1 rest, bodies with a difference: ${names.filter((n) => !restChecks[n].ok).join(" ") || "none"}; V-6 deterministic ${deterministic}, read back ${readBack}; parts hash unchanged ${partsSame}`);
  if (WRITE) fs.writeFileSync(path.join(OUTD, "checks_moves.json"), JSON.stringify({ run: { bodies: names, deterministic, readBack, partsHashUnchanged: partsSame, partsHash: hashAfter, sizeKB }, rest: restChecks, variants: checks }));
} else {
  for (const v of variantsToRun) for (const { bd } of rigs) { const c = checks[v.id][bd.name];
    const f = (m) => { const o = okOf(c, m); return o === null ? `${m} -` : `${m} ${o ? "PASS" : "FAIL"}`; };
    console.log(`${v.id.padEnd(14)} ${bd.name}  ${MUSTS.map(f).join("  ")}   hand0..7 y ${c.V10.hy.join(",")}  left ${c.V10.left}${c.V10.press ? `  grip ${c.V10.press.grip} stretch ${c.V10.press.extra} lockout ${c.V10.press.lockY}` : ""}`); }
  console.log(`V-1 rest, per body: ${rigs.map(({ bd }) => `${bd.name} ${restChecks[bd.name].diff} px differ ${JSON.stringify(restChecks[bd.name].at)}`).join("; ")}`);
  console.log(`V-6 deterministic ${deterministic}, read back ${readBack}; V-8 parts-new hash unchanged ${partsSame}`);
  console.log(`interior ink px of the arms: ${rigs.map(({ bd, R0 }) => `${bd.name} ${R0.arms.L.interiorInk}/${R0.arms.R.interiorInk}`).join(", ")}`);
  console.log(`V-10 size KB: ${JSON.stringify(sizeKB)}`);
  if (!DRY) fs.writeFileSync(path.join(OUT, "checks_moves.json"), JSON.stringify({ run: { bodies: names, deterministic, readBack, partsHashUnchanged: partsSame, partsHash: hashAfter, sizeKB }, rest: restChecks, variants: checks }, null, 1));
}
const mustFail = !partsSame || ((!ALL || WRITE) && (!deterministic || !readBack));
if (mustFail) { console.error("a MUST failed (parts hash, determinism or read back)"); process.exit(1); }
