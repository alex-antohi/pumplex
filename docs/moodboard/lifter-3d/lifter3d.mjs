// Live 3D pixel lifter: the whole renderer. Pure functions, no DOM, no libraries.
// Pieces (each ports 1:1 to Dart, see PORT.md):
//   buildBoxes  parts + layers -> shaped boxes (front art, generated back, depth)
//   pose        joint angles + body turn -> one matrix per box
//   rasterize   boxes + matrices -> palette CODES per pixel (z-buffer, nearest texel)
//   outline     1 px ink round the silhouette (+ between parts)
//   colour      codes -> RGBA with the app's palette rows
// A code is group * 256 + column. -1 = empty. 0 = ink (group 0, column 0).

export const FW = 168, FH = 144, OX = 32, OY = 16;   // the app's frame cell: the 104 x 128 body cell + margins
export const CX = OX + 51.5;                          // the body's turning axis (x), z = 0
export const EMPTY = -1, INK = 0;
export const FRONT = 0, BACK = 1, SIDE = 2, TOP = 3, BOTTOM = 4, EDGE = 5;   // which face a pixel came from

// depth of each box as a share of the drawn part's width (the choice; see PORT.md)
export const DEPTH = { head: 0.8, torso: 0.5, shorts: 0.5, upper: 0.7, fore: 0.7, hand: 0.7, cap: 0.7, thigh: 0.75, shin: 0.75, shoe: 1.0 };
const SHOE_FORWARD = 0.15;                            // the shoe's box sits this share of its width toward the toes
// the drawn layer order (who covers whom in the front picture)
const ORDER = ['thigh', 'shin', 'shoe', 'shorts', 'torso', 'head', 'cap', 'upper', 'fore', 'hand'];
const LAYER_BIAS = 1.6;                               // depth-test help per layer step, so the front view stacks like the art
const kindOf = (id) => id.replace(/[LR]$/, '');

// ---------- textures (frame space, Int16 codes) ----------
export const newTex = () => new Int16Array(FW * FH).fill(EMPTY);
// one atlas cell -> frame-space texture. img = { data (RGBA), width }
export function cellTex(img, sx, sy, w, h, dx, dy) {
  const t = newTex();
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const i = ((sy + y) * img.width + sx + x) * 4;
    if (img.data[i + 3]) t[(dy + y) * FW + dx + x] = img.data[i] * 256 + img.data[i + 1];
  }
  return t;
}
function bounds(tex) {
  let x0 = FW, x1 = 0, y0 = FH, y1 = 0;
  for (let y = 0; y < FH; y++) for (let x = 0; x < FW; x++) if (tex[y * FW + x] >= 0) { if (x < x0) x0 = x; if (x >= x1) x1 = x + 1; if (y < y0) y0 = y; if (y >= y1) y1 = y + 1; }
  return { x0, x1, y0, y1 };
}

// GENERATED back face: the front mirrored inside each row, small details (lines, mouth) smoothed away
// by taking the most common code in a 7 x 3 window; the rim is ink. A placeholder for drawn art.
export function makeBack(tex) {
  const out = newTex(), b = bounds(tex), at = (x, y) => (x < 0 || y < 0 || x >= FW || y >= FH ? EMPTY : tex[y * FW + x]);
  const count = new Map();
  const mode = (cx, y) => {
    count.clear(); let best = EMPTY, n = 0;
    for (let dy = -1; dy <= 1; dy++) for (let dx = -3; dx <= 3; dx++) {
      const c = at(cx + dx, y + dy); if (c <= INK) continue;
      const k = (count.get(c) || 0) + 1; count.set(c, k); if (k > n) { n = k; best = c; }
    }
    return best;
  };
  for (let y = b.y0; y < b.y1; y++) {
    let a = -1, e = -1;
    for (let x = b.x0; x < b.x1; x++) if (tex[y * FW + x] >= 0) { if (a < 0) a = x; e = x; }
    for (let x = a; a >= 0 && x <= e; x++) {
      if (tex[y * FW + x] < 0) continue;
      const rim = at(x - 1, y) < 0 || at(x + 1, y) < 0 || at(x, y - 1) < 0 || at(x, y + 1) < 0;
      if (rim) { out[y * FW + x] = INK; continue; }
      let c = mode(a + e - x, y); if (c < 0) c = mode(x, y);
      out[y * FW + x] = c < 0 ? tex[y * FW + x] : c;
    }
  }
  return out;
}

// DRAWN faces (art, not generated): drawn/<body>_head.png + .json. R = group, G = column, A 0 = empty.
// Returns { side, back, top } as { w, h, a: Int16Array } or null. Lookup by body / part / face: see DRAWN_PARTS in the page.
export function loadDrawn(img, json) {
  const cut = (r) => { const a = new Int16Array(r.w * r.h).fill(EMPTY), e = new Uint8Array(r.w * r.h); for (let y = 0; y < r.h; y++) for (let x = 0; x < r.w; x++) { const i = ((r.y + y) * img.width + r.x + x) * 4; if (img.data[i + 3]) { a[y * r.w + x] = img.data[i] * 256 + img.data[i + 1]; if (img.data[i + 2] === 1) e[y * r.w + x] = 1; } } return { w: r.w, h: r.h, a, e }; };   // e: blue channel 1 = lit-rim texel (no ink outside it)
  const out = {}; for (const k of ['side', 'back', 'top']) if (json.rects[k]) out[k] = cut(json.rects[k]);
  out.carve = json.carve === true;   // R3: the walk only counts a texel solid if it is also inside the side and top pictures
  out.hairSides = json.hairSides === 'drawn';   // the drawn side hair replaces the generated side of hairFront (R2)
  return out;
}

// ---------- carving helpers (FIX-1c) ----------
// One picture (codes a, marks e, w x h) -> three maps of the same size:
//   inner: the picture without its OUTLINE (ink that touches the empty outside, ink joined to that ink, and marked texels): each outline texel takes the colour next to it
//   flat:  inner without any ink at all (drawn lines too): for a picture seen far from its own view
//   rim:   for every texel, the drawn code of the nearest outline texel (ink, or the coloured edge of R1)
const NB4 = [[-1, 0], [1, 0], [0, 1], [0, -1]];   // left, right, down, up: the order matters, keep it
function spread(val, ok, need, w, h) {   // texels with need[i] take val of an ok 4-neighbour, round by round (a round only reads the round before)
  for (let round = 0; round < w + h; round++) {
    const todo = [];
    for (let i = 0; i < w * h; i++) {
      if (!need[i] || ok[i]) continue; const x = i % w, y = (i / w) | 0;
      for (const [dx, dy] of NB4) { const X = x + dx, Y = y + dy; if (X < 0 || Y < 0 || X >= w || Y >= h) continue; const j = Y * w + X; if (ok[j]) { todo.push(i, val[j]); break; } }
    }
    if (!todo.length) break;
    for (let k = 0; k < todo.length; k += 2) { val[todo[k]] = todo[k + 1]; ok[todo[k]] = 1; }
  }
}
export function rimMaps(a, e, w, h) {
  const n = w * h, O = new Uint8Array(n), at = (x, y) => (x < 0 || y < 0 || x >= w || y >= h ? EMPTY : a[y * w + x]), q = [];
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const i = y * w + x; if (a[i] < 0) continue;
    if (e && e[i]) O[i] = 1;
    else if (a[i] === INK && (at(x - 1, y) < 0 || at(x + 1, y) < 0 || at(x, y - 1) < 0 || at(x, y + 1) < 0)) { O[i] = 1; q.push(i); }
  }
  while (q.length) { const i = q.pop(), x = i % w, y = (i / w) | 0; for (const [dx, dy] of NB4) { const X = x + dx, Y = y + dy; if (X < 0 || Y < 0 || X >= w || Y >= h) continue; const j = Y * w + X; if (a[j] === INK && !O[j]) { O[j] = 1; q.push(j); } } }
  const filled = new Uint8Array(n), ok = new Uint8Array(n); for (let i = 0; i < n; i++) { filled[i] = a[i] >= 0 ? 1 : 0; ok[i] = filled[i] && !O[i] ? 1 : 0; }
  const inner = Int16Array.from(a); spread(inner, ok, O, w, h);
  const flat = Int16Array.from(inner), ok2 = new Uint8Array(n), ink = new Uint8Array(n); for (let i = 0; i < n; i++) { ok2[i] = flat[i] > INK ? 1 : 0; ink[i] = flat[i] === INK ? 1 : 0; } spread(flat, ok2, ink, w, h);
  const rim = new Int16Array(n).fill(INK), ok3 = Uint8Array.from(O); for (let i = 0; i < n; i++) if (O[i]) rim[i] = a[i]; spread(rim, ok3, filled, w, h);
  return { inner, flat, rim };
}
// everything the carved walk needs, once per box. hairBox = the hairFront card (or null): its texels over the head become part of the head.
function buildCarve(b, hairBox) {
  const w = b.x1 - b.x0, h = b.y1 - b.y0, sd = b.side, tp = b.top;
  const fr = new Int16Array(w * h).fill(EMPTY), bk = new Int16Array(w * h).fill(EMPTY), be = new Uint8Array(w * h);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const k = (b.y0 + y) * FW + b.x0 + x; if (b.tex[k] < 0) continue;
    fr[y * w + x] = hairBox && hairBox.tex[k] >= 0 ? hairBox.tex[k] : b.tex[k]; bk[y * w + x] = b.back[k]; if (b.backEdge && b.backEdge[k]) be[y * w + x] = 1;
  }
  const cv = { w, h, front: rimMaps(fr, null, w, h), back: rimMaps(bk, be, w, h), side: rimMaps(sd.a, sd.e, sd.w, sd.h) };
  // loft: per row, the first column and the width of the front picture and of the side picture; the bounds of the top picture
  cv.fx0 = new Int16Array(h); cv.fw = new Int16Array(h).fill(1); cv.su0 = new Int16Array(h); cv.sw = new Int16Array(h).fill(1);
  for (let y = 0; y < h; y++) {
    let a0 = -1, a1 = -1; for (let x = 0; x < w; x++) if (fr[y * w + x] >= 0) { if (a0 < 0) a0 = x; a1 = x; }
    if (a0 >= 0) { cv.fx0[y] = a0; cv.fw[y] = a1 - a0 + 1; }
    a0 = a1 = -1; const sy = Math.min(sd.h - 1, y); for (let u = 0; u < sd.w; u++) if (sd.a[sy * sd.w + u] >= 0) { if (a0 < 0) a0 = u; a1 = u; }
    if (a0 >= 0) { cv.su0[y] = a0; cv.sw[y] = a1 - a0 + 1; }
  }
  let tx0 = tp.w, tx1 = -1, tu0 = tp.h, tu1 = -1;
  for (let u = 0; u < tp.h; u++) for (let x = 0; x < tp.w; x++) if (tp.a[u * tp.w + x] >= 0) { if (x < tx0) tx0 = x; if (x > tx1) tx1 = x; if (u < tu0) tu0 = u; if (u > tu1) tu1 = u; }
  cv.tx0 = tx0; cv.tw = tx1 - tx0 + 1; cv.tu0 = tu0; cv.td = tu1 - tu0 + 1;
  if (hairBox) { hairBox.hole = new Uint8Array(FW * FH); for (let k = 0; k < FW * FH; k++) if (hairBox.tex[k] >= 0 && b.tex[k] >= 0) hairBox.hole[k] = 1; }
  return cv;
}
const LINES = 0.6;   // drawn ink lines inside a picture show only while the view is within about 53 degrees of that picture's own view

// ---------- 1. boxes ----------
// body: one entry of parts.json bodies. partsImg: parts.png pixels.
// layers (all optional, frame-space textures): outfit [bottom, shoes, top], beard, hair, hairBack
export function buildBoxes(body, partsImg, layers = {}) {   // layers.drawn = { head: { side, back, top } } (optional, see loadDrawn)
  const boxes = [], byId = {};
  for (const p of body.parts) {
    const kind = kindOf(p.id), tex = newTex(), shown = new Uint8Array(FW * FH);
    for (let y = 0; y < p.h; y++) for (let x = 0; x < p.w; x++) {
      const i = ((p.rect.y + y) * partsImg.width + p.rect.x + x) * 4, a = partsImg.data[i + 3]; if (!a) continue;
      const k = (p.y0 + y + OY) * FW + p.x0 + x + OX;
      tex[k] = partsImg.data[i] * 256 + partsImg.data[i + 1]; if (a === 255) shown[k] = 1;   // alpha 128 = drawn but hidden at rest
    }
    const depth = Math.max(3, Math.round(DEPTH[kind] * p.w)), zc = kind === 'shoe' ? Math.round(SHOE_FORWARD * p.w) : 0;
    const box = { id: p.id, kind, parent: p.parent, order: ORDER.indexOf(kind), pivot: [body.pivots[p.id][0] + OX, body.pivots[p.id][1] + OY, 0], tex, shown, z0: zc - depth / 2, z1: zc + depth / 2 };
    boxes.push(box); byId[p.id] = box;
  }
  // clothes and beard go onto the box that shows at that pixel (so they turn with it)
  const paint = (layer, fallback) => {
    if (!layer) return;
    for (let k = 0; k < FW * FH; k++) {
      if (layer[k] < 0) continue;
      let best = null;
      for (const b of boxes) if (b.shown[k] && (!best || b.order > best.order)) best = b;
      if (!best) for (const b of boxes) if (b.tex[k] >= 0 && (!best || b.order > best.order)) best = b;
      if (!best) best = byId[typeof fallback === 'function' ? fallback(k % FW) : fallback];
      best.tex[k] = layer[k]; best.shown[k] = 1;
    }
  };
  if (layers.outfit) { paint(layers.outfit[0], 'shorts'); paint(layers.outfit[1], (x) => (x < CX ? 'shoeL' : 'shoeR')); paint(layers.outfit[2], 'torso'); }
  paint(layers.beard, 'head');
  // hair: the drawn hair is the front half of a shell round the head; the back half is GENERATED
  const head = byId.head;
  if (layers.hair && head) {
    const hb = bounds(layers.hair), hd = head.z1 + 1;
    boxes.push({ id: 'hairFront', kind: 'hair', parent: 'head', order: 5.5, pivot: head.pivot, tex: layers.hair, z0: 0, z1: hd, frontOnly: !!(layers.drawn && layers.drawn.head && layers.drawn.head.hairSides) });
    // flat hair colour: the most common non-ink code of the drawn hair
    const n = new Map(); let flat = INK, top = 0;
    for (const c of layers.hair) if (c > INK) { const k = (n.get(c) || 0) + 1; n.set(c, k); if (k > top) { top = k; flat = c; } }
    const hbn = bounds(head.tex), low = Math.min(hbn.y1 - 6, hb.y1 - 1), cover = newTex();   // hair comes down the back of the head to where the drawn hair ends
    for (let k = 0; k < FW * FH; k++) { const y = (k / FW) | 0; if (layers.hair[k] >= 0 || (head.tex[k] >= 0 && y >= hb.y0 && y <= low)) cover[k] = flat; }
    if (!(layers.drawn && layers.drawn.head)) boxes.push({ id: 'hairBackGen', kind: 'hair', parent: 'head', order: 5.4, pivot: head.pivot, tex: cover, z0: -hd, z1: 0, generated: true });
    if (layers.hairBack) boxes.push({ id: 'hairLong', kind: 'hair', parent: 'head', order: -1, pivot: head.pivot, tex: layers.hairBack, z0: -hd - 2, z1: -hd + 1, backIsFront: true });
  }
  for (const b of boxes) {
    Object.assign(b, bounds(b.tex));
    b.back = b.backIsFront ? b.tex : makeBack(b.tex);
    const dr = layers.drawn && b.id === 'head' ? layers.drawn.head : null;   // drawn faces of the head (hair codes included)
    if (dr) {
      b.drawn = true;
      if (dr.back) {   // the back is drawn as seen from behind: flip it into the box (box column c = picture column w - 1 - c); gaps fall back to the generated back
        for (let y = b.y0; y < b.y1; y++) for (let x = b.x0; x < b.x1; x++) { if (b.tex[y * FW + x] < 0) continue; const j = (y - b.y0) * dr.back.w + (dr.back.w - 1 - (x - b.x0)), c = dr.back.a[j]; if (c >= 0) { b.back[y * FW + x] = c; if (dr.back.e && dr.back.e[j]) (b.backEdge ||= new Uint8Array(FW * FH))[y * FW + x] = 1; } }
      }
      b.side = dr.side; b.top = dr.top; b.depth = Math.round(b.z1 - b.z0); b.carve = !!dr.carve && !!dr.side && !!dr.top;
      if (b.carve) {   // FIX-1c
        b.cv = buildCarve(b, boxes.find((q) => q.id === 'hairFront' && q.frontOnly) || null);
        b.z0 += 0.5; b.z1 += 0.5;   // half a texel forward: the turning axis is at x = 83.5, so at 90 / 270 every pixel centre is now the middle of a side-picture texel
      }
    }
    if (!b.shown) { b.shown = new Uint8Array(FW * FH); for (let k = 0; k < FW * FH; k++) if (b.tex[k] >= 0) b.shown[k] = 1; }
  }
  return boxes;
}

// ---------- 2. pose ----------
// a transform is { r: 3x3 (row major), t: [x, y, z] }: world = r * local + t
// axes: x right, y down, z toward the viewer.
const mul = (a, b) => { const o = new Array(9); for (let i = 0; i < 3; i++) for (let j = 0; j < 3; j++) o[i * 3 + j] = a[i * 3] * b[j] + a[i * 3 + 1] * b[3 + j] + a[i * 3 + 2] * b[6 + j]; return o; };
const app = (r, v) => [r[0] * v[0] + r[1] * v[1] + r[2] * v[2], r[3] * v[0] + r[4] * v[1] + r[5] * v[2], r[6] * v[0] + r[7] * v[1] + r[8] * v[2]];
const rad = (d) => d * Math.PI / 180;
const rotX = (d) => { const c = Math.cos(rad(d)), s = Math.sin(rad(d)); return [1, 0, 0, 0, c, -s, 0, s, c]; };   // + : the hanging arm swings toward the viewer
const rotY = (d) => { const c = Math.cos(rad(d)), s = Math.sin(rad(d)); return [c, 0, s, 0, 1, 0, -s, 0, c]; };   // + : the body turns to face screen right
const rotZ = (d) => { const c = Math.cos(rad(d)), s = Math.sin(rad(d)); return [c, -s, 0, s, c, 0, 0, 0, 1]; };   // + : the hanging arm swings to screen left
const about = (pivot, r) => { const p = app(r, pivot); return { r, t: [pivot[0] - p[0], pivot[1] - p[1], pivot[2] - p[2]] }; };
const chain = (a, b) => { const t = app(a.r, b.t); return { r: mul(a.r, b.r), t: [t[0] + a.t[0], t[1] + a.t[1], t[2] + a.t[2]] }; };

// angles: { upper: [rx, rz], fore: [rx, rz], hand: [rx, rz] } in degrees, for the screen-left arm; the other arm mirrors.
// (any box id or kind may be given; legs stay still in this mockup)
export function pose(boxes, angles, yawDeg) {
  const byId = {}, done = {}; for (const b of boxes) byId[b.id] = b;
  const root = about([CX, 0, 0], rotY(yawDeg));
  const solve = (b) => {
    if (done[b.id]) return done[b.id];
    const parent = b.parent && byId[b.parent] ? solve(byId[b.parent]) : root;
    const a = angles[b.id] || angles[b.kind], right = b.id.endsWith('R');
    const local = a ? about(b.pivot, mul(rotZ(right ? -a[1] : a[1]), rotX(a[0]))) : null;
    return (done[b.id] = local ? chain(parent, local) : parent);
  };
  return boxes.map(solve);
}

// ---------- shade steps on codes ----------
// "one step darker / lighter" for every palette cell, found once from the palette picture:
// the cell of the same row nearest to the colour x 0.8 (darker) or 25 % toward white (lighter).
export function buildShade(pal) {
  const W = pal.width, H = pal.height, dark = new Uint8Array(W * H), light = new Uint8Array(W * H);
  const px = (r, c) => { const i = (r * W + c) * 4; return pal.data[i + 3] ? [pal.data[i], pal.data[i + 1], pal.data[i + 2]] : null; };
  const lum = (p) => p[0] * 0.3 + p[1] * 0.59 + p[2] * 0.11;
  for (let r = 0; r < H; r++) for (let c = 0; c < W; c++) {
    const p = px(r, c); dark[r * W + c] = light[r * W + c] = c; if (!p) continue;
    for (const [map, want, sign] of [[dark, p.map((v) => v * 0.8), -1], [light, p.map((v) => v + (255 - v) * 0.25), 1]]) {
      let best = 1e9;
      for (let k = 0; k < W; k++) {
        const q = px(r, k); if (!q || (lum(q) - lum(p)) * sign < 6) continue;
        const d = Math.hypot(q[0] - want[0], q[1] - want[1], q[2] - want[2]);
        if (d < best && d < 110) { best = d; map[r * W + c] = k; }
      }
    }
  }
  return { dark, light, W };
}

// ---------- 3. rasterize ----------
// out = { code: Int16Array, face: Uint8Array, part: Int8Array, depth: Float32Array } of FW * FH
// cam = { perspective: bool }. rowOf(group) = the palette row in use (skin / hair / outfit switches).
export const newFrame = () => ({ code: new Int16Array(FW * FH), face: new Uint8Array(FW * FH), part: new Int8Array(FW * FH), depth: new Float32Array(FW * FH), key: new Float32Array(FW * FH), rim: new Int16Array(FW * FH).fill(-1) });
const EYE = [CX, 70, 300], FAR = 500, STEP = 0.34;

// slab test on one axis; sets the module-level result (_s0 entry, _s1 exit, _ax entry axis, _miss)
let _s0 = 0, _s1 = 0, _ax = 2, _miss = false;
function slab(i, o, d, lo, hi) {
  if (Math.abs(d) < 1e-9) { if (o < lo || o >= hi) _miss = true; return; }
  let a = (lo - o) / d, e = (hi - o) / d; if (a > e) { const k = a; a = e; e = k; }
  if (a > _s0) { _s0 = a; _ax = i; } if (e < _s1) _s1 = e;
}

export function rasterize(boxes, mats, yawDeg, cam, shade, rowOf, out) {
  out.code.fill(EMPTY); out.key.fill(1e9); out.part.fill(-1); out.face.fill(0); out.rim.fill(-1);
  const persp = !!cam.perspective, facing = Math.cos(rad(yawDeg)), light = cam.light || 'topbottom';
  const ysin = Math.abs(Math.sin(rad(yawDeg))), ycos = Math.abs(Math.cos(rad(yawDeg)));
  const EX = EYE[0], EY = EYE[1], EZ = EYE[2];
  for (let bi = 0; bi < boxes.length; bi++) {
    const b = boxes[bi], r = mats[bi].r, t = mats[bi].t, tx = t[0], ty = t[1], tz = t[2];
    const r0 = r[0], r1 = r[1], r2 = r[2], r3 = r[3], r4 = r[4], r5 = r[5], r6 = r[6], r7 = r[7], r8 = r[8];
    // screen rectangle of the box: its 8 corners
    let sx0 = FW, sx1 = 0, sy0 = FH, sy1 = 0;
    for (let c = 0; c < 8; c++) {
      const lx = c & 1 ? b.x1 : b.x0, ly = c & 2 ? b.y1 : b.y0, lz = c & 4 ? b.z1 : b.z0;
      const wz = r6 * lx + r7 * ly + r8 * lz + tz; let x = r0 * lx + r1 * ly + r2 * lz + tx, y = r3 * lx + r4 * ly + r5 * lz + ty;
      if (persp) { const k = EZ / (EZ - wz); x = EX + (x - EX) * k; y = EY + (y - EY) * k; }
      if (x < sx0) sx0 = x; if (x > sx1) sx1 = x; if (y < sy0) sy0 = y; if (y > sy1) sy1 = y;
    }
    sx0 = Math.max(0, Math.floor(sx0) - 1); sy0 = Math.max(0, Math.floor(sy0) - 1); sx1 = Math.min(FW, Math.ceil(sx1) + 1); sy1 = Math.min(FH, Math.ceil(sy1) + 1);
    const bias = b.order * LAYER_BIAS * facing, hid = 12 * LAYER_BIAS * facing, tex = b.tex, shown = b.shown, bx0 = b.x0, bx1 = b.x1, by0 = b.y0, by1 = b.y1;
    // orthographic: the ray direction (in the box's space) is the same for every pixel
    let dx = -r6, dy = -r7, dz = -r8;
    for (let py = sy0; py < sy1; py++) for (let px = sx0; px < sx1; px++) {
      let ox, oy, oz;
      if (persp) {
        const vx = px + 0.5 - EX, vy = py + 0.5 - EY, vz = -EZ, n = Math.sqrt(vx * vx + vy * vy + vz * vz), wx = vx / n, wy = vy / n, wz = vz / n;
        dx = r0 * wx + r3 * wy + r6 * wz; dy = r1 * wx + r4 * wy + r7 * wz; dz = r2 * wx + r5 * wy + r8 * wz;
        const qx = EX - tx, qy = EY - ty, qz = EZ - tz;
        ox = r0 * qx + r3 * qy + r6 * qz; oy = r1 * qx + r4 * qy + r7 * qz; oz = r2 * qx + r5 * qy + r8 * qz;
      } else {
        const qx = px + 0.5 - tx, qy = py + 0.5 - ty, qz = FAR - tz;
        ox = r0 * qx + r3 * qy + r6 * qz; oy = r1 * qx + r4 * qy + r7 * qz; oz = r2 * qx + r5 * qy + r8 * qz;
      }
      // where the ray is inside the box (slab test)
      _s0 = -1e9; _s1 = 1e9; _ax = 2; _miss = false;
      slab(0, ox, dx, bx0, bx1); if (_miss) continue; slab(1, oy, dy, by0, by1); if (_miss) continue; slab(2, oz, dz, b.z0, b.z1); if (_miss) continue;
      if (_s0 >= _s1) continue;
      const pi = py * FW + px; if (_s0 - bias >= out.key[pi]) continue;
      let axis = _ax;
      // walk through the box until the first drawn texel of the part's shape
      const side = Math.sqrt(dx * dx + dy * dy), s1 = _s1, carveOn = b.carve && ysin > 1e-4, den = carveOn ? Math.max(side, Math.abs(dz)) : side, step = den < 1e-6 ? 1e9 : STEP / den;   // R3: carving walks short in depth too, and is off at exactly front / back
      const csd = b.side, ctp = b.top, cv = carveOn ? b.cv : null, hole = b.hole && ysin > 1e-4 ? b.hole : null;   // hole: hairFront texels that are part of the carved head (FIX-1c)
      let hit = -1, ix = 0, iy = 0, pix = 0, piy = 0, first = true, s = _s0 + 1e-4;
      for (; s < s1; s += step) {
        ix = Math.floor(ox + dx * s); iy = Math.floor(oy + dy * s);
        if (ix >= bx0 && ix < bx1 && iy >= by0 && iy < by1 && tex[iy * FW + ix] >= 0 && !(hole && hole[iy * FW + ix])) {
          if (carveOn) {   // R3 + FIX-1c: solid only inside the side picture (depth, row) and inside the top picture SCALED to this row's width and depth (a loft: every row is a round slice)
            const row = Math.min(csd.h - 1, iy - by0), cu = Math.min(b.depth - 1, Math.max(0, Math.floor(oz + dz * s - b.z0)));
            let solid = csd.a[row * csd.w + Math.min(csd.w - 1, cu)] >= 0;
            if (solid) { const X = cv.tx0 + Math.floor((ix - bx0 - cv.fx0[row] + 0.5) * cv.tw / cv.fw[row]), U = cv.tu0 + Math.floor((cu - cv.su0[row] + 0.5) * cv.td / cv.sw[row]); solid = X >= 0 && X < ctp.w && U >= 0 && U < ctp.h && ctp.a[U * ctp.w + X] >= 0; }
            if (!solid) { pix = ix; piy = iy; first = false; continue; }
          }
          hit = iy * FW + ix; break;
        }
        pix = ix; piy = iy; first = false;
      }
      if (hit < 0) continue;
      const key = s - bias + (shown[hit] ? 0 : hid);   // a hidden (alpha 128) texel loses to a shown one
      if (key >= out.key[pi]) continue;
      // which face of the shaped box is it
      if (!first) axis = ix !== pix && (iy === piy || (pix >= bx0 && pix < bx1 && tex[iy * FW + pix] < 0)) ? 0 : 1;
      const topView = carveOn && axis === 1 && Math.abs(dy) > Math.max(Math.abs(dx), Math.abs(dz)); if (carveOn && !topView) axis = 0;   // a carved box seen from above keeps the old top-picture path
      if (b.frontOnly && axis !== 2) continue;   // R2: the generated side of hairFront is skipped when the head's hair is drawn
      let code, face, drawnFace = false, edge = false, rimc = -1;
      if (carveOn && !topView) {
        // FIX-1c: which picture = WHERE on the round slice the hit is (nx across, nu along the depth, both -1..1), weighted by the view:
        // at 90 / 270 everything is the side picture, at 45 the slice is split on its diagonals, near 0 / 180 everything is front / back.
        const row = Math.min(csd.h - 1, iy - by0), cu = Math.min(b.depth - 1, Math.max(0, Math.floor(oz + dz * s - b.z0))), js = row * csd.w + Math.min(csd.w - 1, cu), jf = (iy - by0) * cv.w + ix - bx0;
        const nx = (ix - bx0 - cv.fx0[row] + 0.5) / cv.fw[row] * 2 - 1, nu = (cu - cv.su0[row] + 0.5) / cv.sw[row] * 2 - 1;
        if (Math.abs(nx) * ysin > Math.abs(nu) * ycos) { code = (ysin < LINES ? cv.side.flat : cv.side.inner)[js]; rimc = cv.side.rim[js]; face = SIDE; }
        else if (nu > 0) { code = (ycos < LINES ? cv.front.flat : cv.front.inner)[jf]; rimc = cv.front.rim[jf]; face = FRONT; }
        else { code = (ycos < LINES ? cv.back.flat : cv.back.inner)[jf]; rimc = cv.back.rim[jf]; face = BACK; }
        if (code < 0) continue; drawnFace = true;
      } else
      if (axis !== 2 && b.drawn) {   // DRAWN side / top: look up the picture by (depth, row) or (x, depth); an empty texel = see-through
        const zz = oz + dz * s - b.z0 - (carveOn ? 1e-3 : 0), D = b.depth, u = Math.min(D - 1, Math.max(0, Math.floor(zz)));
        if (axis === 0) { const f = b.side; if (f) { const uu = u; const j = Math.min(f.h - 1, iy - b.y0) * f.w + Math.min(f.w - 1, uu); code = f.a[j]; edge = !!(f.e && f.e[j]); face = SIDE; } }
        else if (dy > 0) { const f = b.top; if (f) { const j = Math.min(f.h - 1, u) * f.w + Math.min(f.w - 1, ix - bx0); code = f.a[j]; edge = !!(f.e && f.e[j]); face = TOP; } }
        if (code !== undefined) { if (code < 0) continue; drawnFace = true; }
      }
      if (drawnFace) { /* drawn: codes as drawn, no shift */ }
      else if (axis === 2) { face = dz < 0 ? FRONT : BACK; code = face === FRONT ? tex[hit] : b.back[hit]; if (face === BACK && b.backEdge && b.backEdge[hit]) edge = true; }
      else {
        // GENERATED side / top / bottom: the first non-ink texel inward from the edge, stretched over the depth
        const da = axis === 0 ? dx : dy;
        face = axis === 0 ? SIDE : dy > 0 ? TOP : BOTTOM; code = INK;
        const ex = axis === 0 ? Math.sign(dx) : 0, ey = axis === 1 ? Math.sign(dy) : 0;
        for (let k = 0, x = ix, y = iy; k < 5 && x >= bx0 && x < bx1 && y >= by0 && y < by1; k++, x += ex, y += ey) { const c = tex[y * FW + x]; if (c < 0) break; if (c !== INK) { code = c; break; } }
        // light: no real lighting. 'topbottom': a face that looks up is one step lighter, down one darker.
        // 'all': also one darker to screen right. 'none': no shift.
        if (light !== 'none') {
          const sgn = -Math.sign(da), nx = r[axis] * sgn, ny = r[3 + axis] * sgn;
          const row = rowOf(code >> 8) * shade.W + (code & 255);
          if (ny < -0.5) code = (code & ~255) | shade.light[row]; else if (ny > 0.5 || (light === 'all' && nx > 0.5)) code = (code & ~255) | shade.dark[row];
        }
      }
      out.code[pi] = code; out.rim[pi] = rimc; out.key[pi] = key; out.depth[pi] = s; out.part[pi] = bi; out.face[pi] = edge ? EDGE : drawnFace || (b.drawn && face === BACK) ? FRONT : b.generated && face === FRONT ? BACK : face;   // drawn faces are not tinted as generated
    }
  }
  return out;
}

// ---------- 4. outline ----------
// ink on every empty pixel that touches a non-ink pixel (drawn ink edges are kept, so nothing doubles);
// inner: also where two different boxes meet with a jump in depth, on the farther pixel.
export function outline(f, inner, scratch) {
  const src = scratch || new Int16Array(FW * FH); src.set(f.code);
  // FIX-1c: a carved part wears its drawn rim on its REAL silhouette, inside the shape: next to an empty pixel, or next to another part more than 5 behind it.
  for (let y = 0; y < FH; y++) for (let x = 0; x < FW; x++) {
    const i = y * FW + x; if (f.rim[i] < 0 || src[i] < 0) continue;
    let sil = x === 0 || y === 0 || x === FW - 1 || y === FH - 1;
    if (!sil) for (const j of [i - 1, i + 1, i - FW, i + FW]) if (src[j] < 0 || (f.part[j] !== f.part[i] && f.rim[j] < 0 && f.depth[j] - f.depth[i] > 5)) { sil = true; break; }
    if (sil) { f.code[i] = f.rim[i]; f.face[i] = EDGE; }   // EDGE: the old rules below add no ink outside it
  }
  for (let y = 0; y < FH; y++) for (let x = 0; x < FW; x++) {
    const i = y * FW + x, c = src[i];
    if (c < 0) {
      if ((x > 0 && src[i - 1] > INK && f.face[i - 1] !== EDGE) || (x < FW - 1 && src[i + 1] > INK && f.face[i + 1] !== EDGE) || (y > 0 && src[i - FW] > INK && f.face[i - FW] !== EDGE) || (y < FH - 1 && src[i + FW] > INK && f.face[i + FW] !== EDGE)) { f.code[i] = INK; f.face[i] = FRONT; }
    } else if (inner && c > INK) {
      for (const j of [x < FW - 1 ? i + 1 : -1, y < FH - 1 ? i + FW : -1]) {
        if (j < 0 || src[j] <= INK || f.part[j] === f.part[i]) continue;
        const gap = f.depth[i] - f.depth[j]; if (Math.abs(gap) > 5 && f.face[gap > 0 ? j : i] !== EDGE) f.code[gap > 0 ? i : j] = INK;
      }
    }
  }
}

// ---------- 5. colour ----------
// codes -> RGBA, the app's palette lookup. mark: tint the GENERATED faces (placeholders for drawn art).
export function colour(f, pal, rowOf, rgba, mark) {
  for (let i = 0; i < FW * FH; i++) {
    const c = f.code[i], o = i * 4;
    if (c < 0) { rgba[o + 3] = 0; continue; }
    const p = (rowOf(c >> 8) * pal.width + (c & 255)) * 4;
    let r = pal.data[p], g = pal.data[p + 1], b = pal.data[p + 2];
    if (mark && f.face[i] !== FRONT && f.face[i] !== EDGE && c !== INK) { const k = ((i % FW) + ((i / FW) | 0)) & 1 ? 0.55 : 0.3; r += (255 - r) * k; g += (0 - g) * k; b += (200 - b) * k; }
    rgba[o] = r; rgba[o + 1] = g; rgba[o + 2] = b; rgba[o + 3] = 255;
  }
}

// ---------- moves = data ----------
// keys over one loop (t 0..1); angles in degrees: [toward the viewer, out to the side], for upper arm, forearm, hand.
export const MOVES = {
  stand: { label: 'stand (rest)', secs: 2, keys: [{ t: 0 }, { t: 1 }] },
  curl: { label: 'curl', secs: 1.8, keys: [{ t: 0 }, { t: 0.42, upper: [10, 0], fore: [132, 0] }, { t: 0.55, upper: [10, 0], fore: [132, 0] }, { t: 1 }] },
  raise: { label: 'lateral raise', secs: 2.0, keys: [{ t: 0 }, { t: 0.42, upper: [0, 86], fore: [0, 4] }, { t: 0.58, upper: [0, 86], fore: [0, 4] }, { t: 1 }] },
  front: { label: 'front raise', secs: 2.0, keys: [{ t: 0 }, { t: 0.42, upper: [88, 0], fore: [4, 0] }, { t: 0.58, upper: [88, 0], fore: [4, 0] }, { t: 1 }] },
  press: { label: 'overhead press', secs: 2.0, keys: [{ t: 0, upper: [0, 72], fore: [0, 104] }, { t: 0.42, upper: [0, 166], fore: [0, 12] }, { t: 0.58, upper: [0, 166], fore: [0, 12] }, { t: 1, upper: [0, 72], fore: [0, 104] }] },
};
const JOINTS = ['upper', 'fore', 'hand'];
export function anglesAt(move, t) {
  const keys = move.keys; let k = 0; while (k < keys.length - 2 && t >= keys[k + 1].t) k++;
  const a = keys[k], b = keys[k + 1], u = Math.min(1, Math.max(0, (t - a.t) / (b.t - a.t || 1))), e = u * u * (3 - 2 * u), out = {};
  for (const j of JOINTS) { const p = a[j] || [0, 0], q = b[j] || [0, 0]; out[j] = [p[0] + (q[0] - p[0]) * e, p[1] + (q[1] - p[1]) * e]; }
  return out;
}

// the app's palette row for a group (same rule as moves.html)
export const SKINS = ['porcelain', 'fair', 'light', 'tan', 'olive', 'deep', 'brown', 'ebony'];
export const HAIRC = ['black', 'darkbrown', 'brown', 'auburn', 'ginger', 'blonde', 'platinum', 'silver', 'pink', 'violet', 'sky', 'lime'];
export const OUTF = ['scrapper', 'bruiser', 'paladin', 'cablemancer'];
export const rowFor = (look) => (g) => (g === 0 ? 0 : g === 1 ? 1 + SKINS.indexOf(look.skin) : g < 4 ? 9 + HAIRC.indexOf(look.hair) : 21 + (g - 4) * 4 + Math.max(0, OUTF.indexOf(look.outfit)));

// one whole frame: the five steps in order
export function renderFrame(boxes, angles, yawDeg, opt, shade, rowOf, frame) {
  const mats = pose(boxes, angles, yawDeg);
  rasterize(boxes, mats, yawDeg, { perspective: opt.perspective, light: opt.light }, shade, rowOf, frame);
  if (opt.outline) outline(frame, opt.inner);
  return frame;
}
