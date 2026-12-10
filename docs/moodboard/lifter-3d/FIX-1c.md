# FIX-1c: the rough angles of the carved head (A, M04)

Date: 9 Dec 2026. For a Sonnet worker. Thinking is done; this is the build brief.
Files: `lifter3d.mjs` (the fix), `check3d.mjs` (one new test). NOT touched: the drawings (`drawn/*.png`, `drawn/*.json`, `make_*.mjs`), `rotate.html`, the app. No commit.
Everything below was measured in node (M04, crop hair, brown, light skin, curl at t 0.5, orthographic, outline + lines between parts on), and the whole fix was tried as a throwaway copy: all checks at the end pass with it.

## What the owner saw, and the real causes

Screen coordinates are frame pixels (x, y); the head's rows are y 20..50, head row = y - 20. "u" = the depth column of the side picture (0 = back of the head, 23 = front).

**C1. The big black area behind the head (91..149 and 211..269), and a black face front (31..89, 271..329).**
R3 picks ONE picture for the whole head by the direction of the ray (`lifter3d.mjs` line 254: side picture when the ray runs more across than along the depth). So the back wall of the head, seen at 120, is coloured from the side picture at depth u = 0. That column is the side picture's OUTLINE (ink). One outline texel becomes a whole black surface.
- 120, row y 28: x 71..74 are all "side picture, u 0" = ink. 4 px of black on every row 24..42.
- 120, row y 45 (neck): x 72..82 are all "side picture, u 5" = the neck's back outline. 11 px of black.
- 120, row y 21: x 72..83 ink (side picture row 1, columns 4..6). With row 20 this is the black block at the top back.
- Ink texels that come from the side picture: 104 at 90 (right: the drawn outline and ear), 139 at 105, 211 at 120, 242 at 135.
- The same at the front: at 60, rows y 36..44 have 6 to 8 px of ink where the face should be (side picture columns 21..23, the profile outline).

**C2. The black vertical stripe through hair and visor (150..165 and 195..210).**
Here the back picture is picked for everything. The side wall of the head (box column 3, depth 10..13) is coloured from the back picture's column 3 = its outline.
- 150, row y 28: x 92 and x 93 are "back picture, box column 3" = ink; x 94 beyond them is hair again (box column 4, depth 16). So: a 2 px black stripe, 1 px inside the edge, on rows y 25..35 and 42..44.
- On rows y 21..24 and 36..41 it is 6 px wide, because there the back picture has two ink columns (3 and 4).
- 210 is the mirror (stripe at x 72..73).

**C3. "Cut in bands", and the head jumps.**
- Because the pick is by view, the whole head changes picture in one step at 45, 135, 225, 315: 70 to 73 % of the head's pixels change between 135 and 136 degrees (median for one degree: 3 %).
- A wall seen at a slant is one picture column stretched (the back wall at 120 = side column 0, then column 1, each 2 to 4 px wide): vertical bands.
- Part of the bands is in the drawing itself, see "Not a renderer fault" below.

**C4. The hair flap.** It is the `hairFront` card, but at other angles than the screenshot note says: at 100..115 no hairFront pixel is drawn at all (0 px). The flap is there at 60..89 and 271..300.
`hairFront` is a flat card at z = 13 (front only, R2). The carved head is round, so the card floats in front of the forehead.
- 75: card at x 94..98, rows y 21..27; row 21 has an EMPTY pixel between head and card (x 93). 41 hairFront px.
- 85: a 1 px column at x 96, rows y 21..27, cut loose from the head by one empty column.
- 30: an ink line inside the forehead (x 80, rows y 25..29): the "lines between parts" rule fires between card and head.
- What sits at the top back at 100..115 is the black block of C1.

**C5. The hard flat top line, the blocky neck.**
Carving = inside the front picture AND the side picture AND the top picture. The top picture is used unscaled, so a row whose front is 18 wide and whose side is 9 deep (row 0) is carved as an 18 x 9 RECTANGLE. Seen at a slant, a rectangle's top is a long flat line: 9 px at 90 (as drawn), 14 px at 105, 17 at 120, 19 at 135. The neck (rows 25..27) is a 24 x 15 rectangle: its flat back wall is the 11 px of C1.

**C6. A wobbling edge.** The outline is taken from the pictures where the edge happens to hit an outline texel, and added OUTSIDE by `outline()` where it does not. At 105 the right edge, rows y 23..30, goes: inside, outside x 5, inside, inside. 1 px in and out.

**C7. At exactly 90 the head is not the drawn side picture.** Column 0 is drawn twice, column 23 (nose, visor tip) is lost: 20 texels differ. At 270 it is exact. Cause: the turning axis is at x = 83.5 and the head's depth runs -12..12, so at 90 / 270 every pixel centre lies exactly ON a border between two texels; the 0.001 nudge and the clamp then decide. This also makes the head jump at 89 > 90 and 270 > 271 (27 to 30 % of the pixels).

**Not a renderer fault (the drawing; left as it is, the owner decides).**
- Back picture, hair: columns 4..8 are tone 2:1 on rows 1..10 and skin 1:1 on rows 16..21, with a dead straight vertical border at column 8 | 9; on rows 1..3 tone 2:3 starts at column 15, again straight. That is a vertical band in the art; it shows at exactly 180 too. STYLE.md point 4 wants band borders curved along the form.
- Visor, back picture rows 11..15: the same code in every column (but the clasp, columns 13..16). After the fix it wraps a round head with no black stripe through it. If it still reads flat, that is an art step (a darker column toward each side), not this fix.

## The fix (one idea per step)

The drawn art stays as it is. Only `lifter3d.mjs` changes. Uncarved boxes (generated head, block head, body, a drawn head without `"carve": true`) do not change by one pixel at any angle.
The exact text is the patch in Appendix A, also saved next to this brief as `FIX-1c.diff`; `git apply --check` accepts it on today's file. Apply it (`git apply docs/moodboard/lifter-3d/FIX-1c.diff` from the worktree root), or type it in by hand: the steps say what each part is.

1. **Pictures without their outline: `rimMaps(a, e, w, h)` (new, before `buildBoxes`).** For one picture it makes three maps of the same size.
   - OUTLINE of a picture = ink texels that touch the empty outside (or the picture's border), ink joined to those through ink (4 neighbours), and every marked texel (R1, blue = 1).
   - `inner`: each outline texel takes the code of the texel next to it, round by round, neighbours tried in the order left, right, down, up (helper `spread`). Drawn lines inside the picture (the ear) stay ink.
   - `flat`: `inner` with the remaining ink replaced the same way. Used when a picture is seen far from its own view, where a drawn line would be squeezed into a blob.
   - `rim`: for every texel the DRAWN code of the nearest outline texel (ink for A; ink or the coloured edge for B and C).
2. **Once per carved box: `buildCarve(b, hairBox)` (new), called in `buildBoxes` where `b.carve` is set (line 129).** It stores in `b.cv`:
   - the three maps for the side picture, for the back (the box's `b.back` with `b.backEdge` as marks), and for the front. The front is the head's own texture WITH the hair layer laid over it where both are filled: that is how hairFront becomes part of the head (step 5);
   - for the loft (step 3): per row the first column and width of the front picture (`fx0`, `fw`) and of the side picture (`su0`, `sw`), and the bounds of the top picture (`tx0`, `tw`, `tu0`, `td`);
   - `hairBox.hole`: 1 for every hairFront texel that lies over a head texel.
   - In the same place: `b.z0 += 0.5; b.z1 += 0.5` (C7): the carved box sits half a texel forward, so at 90 / 270 a pixel centre is the middle of a texel. The two `- 1e-3` nudges in the carve walk go away.
3. **Loft, in the walk of `rasterize` (lines 241..244).** Solid = inside the front picture, inside the side picture at (depth, row), and inside the top picture looked up at SCALED coordinates: the row's front span is stretched onto the top picture's width, the row's side span onto its depth. Every row becomes a round slice that touches its drawn front and side extents (C5).
4. **Which picture, in `rasterize` (replaces line 254, new branch at line 256).** Not by the ray, but by WHERE on the round slice the hit is. `nx` = position across the row (-1..1), `nu` = position along the depth (-1..1).
   - side picture if `|nx| * |sin yaw| > |nu| * |cos yaw|`, else front (`nu > 0`) or back.
   - So at 90 / 270 everything is the side picture, exactly as drawn; at 45 the slice is split on its diagonals; near 0 / 180 everything is front / back. The border slides slowly as he turns: no jump (C3), and no wall is coloured from one stretched column (C1, C2).
   - The code comes from `inner`; from `flat` when the view is far from that picture's view (`|sin yaw| < LINES` for the side picture, `|cos yaw| < LINES` for front / back, `LINES = 0.6`).
   - The pixel also stores `out.rim[pi]` = the `rim` code of that texel (new `rim` array in `newFrame`, filled with -1 at the start of `rasterize`, -1 for every uncarved pixel).
   - A carved box seen steeply from above keeps the old top-picture path (`topView`).
5. **hairFront joins the head (C4).** In the walk (line 240) a hairFront texel with `hole` set is not solid while carving is on (`|sin yaw| > 1e-4`). Its colours are already in the head's front map (step 2). Hair texels outside the head's front shape (afro, long, spikes) stay a card as today: known limit, the drawn heads carry crop hair in their side / back pictures anyway.
6. **The outline goes where the edge really is: `outline()` (new first pass).** A pixel of a carved part (`f.rim >= 0`) that touches an empty pixel, or another uncarved part more than 5 behind it, takes its `rim` code and gets face `EDGE`. `EDGE` already means "no ink outside me" in the old rules; the lines-between-parts rule gets the same guard. Result: a 1 px edge inside the shape at every angle, ink for A, coloured where B and C drew it coloured (C6). At 90 / 270 this gives back the drawn outline texel for texel.
7. **Words.** Add to STYLE.md ("Renderer") and PORT.md two lines: "R5 (FIX-1c): a carved part is a loft of its top picture; the picture is chosen by the place on the surface, weighted by the view; a picture's outline is only drawn on the real silhouette." Nothing else in the docs.

Exactly at 0 and 180 carving is off, as before: those frames stay byte-identical.

## Checks (all must pass; numbers in brackets = what the throwaway copy gave)

Run from `docs/moodboard/lifter-3d`: `node check3d.mjs <worktree root> M04 curl 0.5`.

1. **0 degrees byte-identical for every head.** Before the change: `DUMP0=<scratchpad>/before node check3d.mjs ...`; after: `DUMP0=<scratchpad>/after ...`; `cmp` the five pairs `_drawn _block _gen _B _C`. [all identical]
2. **HEAD SIDE TEST: PASS** (all ten lines). [pass]
3. **CARVE TEST: PASS**, 0 texels outside the side silhouette for A, B, C at all six angles. The straight-edge numbers should drop (A at 135: left 26 / right 27 rows before, 18 / 8 after).
4. **STYLE checks** for B and C: unchanged (they read the pictures only).
5. **New: ROUGH TEST** (Appendix B; paste it into `check3d.mjs` just above the line `// ---------- STYLE checks for the drawn heads B and C ----------`). For A, B and C:
   - at 90 and at 270 the head is the drawn side picture, texel for texel, rows 0..26 [0 differ; before: 20 at 90 for A, 18 for B / C];
   - every 15 degrees from 15 to 345 (not 180): ink inside the head (more than 1 px from its edge) is at most what the drawn side picture has at 270 [A: 19 = the ear lines, B / C: 0; before up to 194], no run of it longer than 5 px across or down [4 / 4; before 14 / 26], no row where the head is split by empty pixels [0; before 1], no hairFront pixel left [0; before up to 146];
   - no jump: from one degree to the next (1..359) less than 20 % of the head's pixels change [12 %; before 73 %].
6. **Untouched paths.** The generated head and the block head, 24 angles (0, 15, ..., 345): the frame codes are equal before and after [0 px differ]. Quick way: a 10-line throwaway script in the scratchpad that imports the old file (`git stash` is NOT allowed here: copy `lifter3d.mjs` to the scratchpad before you start) and the new one, and compares `frame.code`.
7. `rest diff` lines at the top of the check3d output: the same numbers as before (10 and 70).
8. Report the ms/frame line too (before about 5 to 12 ms in node; the fix adds no measurable time).

Then stop and report. The owner looks at `rotate.html` (M04, drawn head A, curl, zoom 5) at 60, 75, 105, 120, 150, 195, 210. If the hair still looks banded at 150..210, it is the art item above: say so, do not redraw.

## Appendix A: the patch for lifter3d.mjs

~~~diff
--- a/docs/moodboard/lifter-3d/lifter3d.mjs
+++ b/docs/moodboard/lifter-3d/lifter3d.mjs
@@ -74,6 +74,62 @@
   return out;
 }
 
+// ---------- carving helpers (FIX-1c) ----------
+// One picture (codes a, marks e, w x h) -> three maps of the same size:
+//   inner: the picture without its OUTLINE (ink that touches the empty outside, ink joined to that ink, and marked texels): each outline texel takes the colour next to it
+//   flat:  inner without any ink at all (drawn lines too): for a picture seen far from its own view
+//   rim:   for every texel, the drawn code of the nearest outline texel (ink, or the coloured edge of R1)
+const NB4 = [[-1, 0], [1, 0], [0, 1], [0, -1]];   // left, right, down, up: the order matters, keep it
+function spread(val, ok, need, w, h) {   // texels with need[i] take val of an ok 4-neighbour, round by round (a round only reads the round before)
+  for (let round = 0; round < w + h; round++) {
+    const todo = [];
+    for (let i = 0; i < w * h; i++) {
+      if (!need[i] || ok[i]) continue; const x = i % w, y = (i / w) | 0;
+      for (const [dx, dy] of NB4) { const X = x + dx, Y = y + dy; if (X < 0 || Y < 0 || X >= w || Y >= h) continue; const j = Y * w + X; if (ok[j]) { todo.push(i, val[j]); break; } }
+    }
+    if (!todo.length) break;
+    for (let k = 0; k < todo.length; k += 2) { val[todo[k]] = todo[k + 1]; ok[todo[k]] = 1; }
+  }
+}
+export function rimMaps(a, e, w, h) {
+  const n = w * h, O = new Uint8Array(n), at = (x, y) => (x < 0 || y < 0 || x >= w || y >= h ? EMPTY : a[y * w + x]), q = [];
+  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
+    const i = y * w + x; if (a[i] < 0) continue;
+    if (e && e[i]) O[i] = 1;
+    else if (a[i] === INK && (at(x - 1, y) < 0 || at(x + 1, y) < 0 || at(x, y - 1) < 0 || at(x, y + 1) < 0)) { O[i] = 1; q.push(i); }
+  }
+  while (q.length) { const i = q.pop(), x = i % w, y = (i / w) | 0; for (const [dx, dy] of NB4) { const X = x + dx, Y = y + dy; if (X < 0 || Y < 0 || X >= w || Y >= h) continue; const j = Y * w + X; if (a[j] === INK && !O[j]) { O[j] = 1; q.push(j); } } }
+  const filled = new Uint8Array(n), ok = new Uint8Array(n); for (let i = 0; i < n; i++) { filled[i] = a[i] >= 0 ? 1 : 0; ok[i] = filled[i] && !O[i] ? 1 : 0; }
+  const inner = Int16Array.from(a); spread(inner, ok, O, w, h);
+  const flat = Int16Array.from(inner), ok2 = new Uint8Array(n), ink = new Uint8Array(n); for (let i = 0; i < n; i++) { ok2[i] = flat[i] > INK ? 1 : 0; ink[i] = flat[i] === INK ? 1 : 0; } spread(flat, ok2, ink, w, h);
+  const rim = new Int16Array(n).fill(INK), ok3 = Uint8Array.from(O); for (let i = 0; i < n; i++) if (O[i]) rim[i] = a[i]; spread(rim, ok3, filled, w, h);
+  return { inner, flat, rim };
+}
+// everything the carved walk needs, once per box. hairBox = the hairFront card (or null): its texels over the head become part of the head.
+function buildCarve(b, hairBox) {
+  const w = b.x1 - b.x0, h = b.y1 - b.y0, sd = b.side, tp = b.top;
+  const fr = new Int16Array(w * h).fill(EMPTY), bk = new Int16Array(w * h).fill(EMPTY), be = new Uint8Array(w * h);
+  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
+    const k = (b.y0 + y) * FW + b.x0 + x; if (b.tex[k] < 0) continue;
+    fr[y * w + x] = hairBox && hairBox.tex[k] >= 0 ? hairBox.tex[k] : b.tex[k]; bk[y * w + x] = b.back[k]; if (b.backEdge && b.backEdge[k]) be[y * w + x] = 1;
+  }
+  const cv = { w, h, front: rimMaps(fr, null, w, h), back: rimMaps(bk, be, w, h), side: rimMaps(sd.a, sd.e, sd.w, sd.h) };
+  // loft: per row, the first column and the width of the front picture and of the side picture; the bounds of the top picture
+  cv.fx0 = new Int16Array(h); cv.fw = new Int16Array(h).fill(1); cv.su0 = new Int16Array(h); cv.sw = new Int16Array(h).fill(1);
+  for (let y = 0; y < h; y++) {
+    let a0 = -1, a1 = -1; for (let x = 0; x < w; x++) if (fr[y * w + x] >= 0) { if (a0 < 0) a0 = x; a1 = x; }
+    if (a0 >= 0) { cv.fx0[y] = a0; cv.fw[y] = a1 - a0 + 1; }
+    a0 = a1 = -1; const sy = Math.min(sd.h - 1, y); for (let u = 0; u < sd.w; u++) if (sd.a[sy * sd.w + u] >= 0) { if (a0 < 0) a0 = u; a1 = u; }
+    if (a0 >= 0) { cv.su0[y] = a0; cv.sw[y] = a1 - a0 + 1; }
+  }
+  let tx0 = tp.w, tx1 = -1, tu0 = tp.h, tu1 = -1;
+  for (let u = 0; u < tp.h; u++) for (let x = 0; x < tp.w; x++) if (tp.a[u * tp.w + x] >= 0) { if (x < tx0) tx0 = x; if (x > tx1) tx1 = x; if (u < tu0) tu0 = u; if (u > tu1) tu1 = u; }
+  cv.tx0 = tx0; cv.tw = tx1 - tx0 + 1; cv.tu0 = tu0; cv.td = tu1 - tu0 + 1;
+  if (hairBox) { hairBox.hole = new Uint8Array(FW * FH); for (let k = 0; k < FW * FH; k++) if (hairBox.tex[k] >= 0 && b.tex[k] >= 0) hairBox.hole[k] = 1; }
+  return cv;
+}
+const LINES = 0.6;   // drawn ink lines inside a picture show only while the view is within about 53 degrees of that picture's own view
+
 // ---------- 1. boxes ----------
 // body: one entry of parts.json bodies. partsImg: parts.png pixels.
 // layers (all optional, frame-space textures): outfit [bottom, shoes, top], beard, hair, hairBack
@@ -127,6 +183,10 @@
         for (let y = b.y0; y < b.y1; y++) for (let x = b.x0; x < b.x1; x++) { if (b.tex[y * FW + x] < 0) continue; const j = (y - b.y0) * dr.back.w + (dr.back.w - 1 - (x - b.x0)), c = dr.back.a[j]; if (c >= 0) { b.back[y * FW + x] = c; if (dr.back.e && dr.back.e[j]) (b.backEdge ||= new Uint8Array(FW * FH))[y * FW + x] = 1; } }
       }
       b.side = dr.side; b.top = dr.top; b.depth = Math.round(b.z1 - b.z0); b.carve = !!dr.carve && !!dr.side && !!dr.top;
+      if (b.carve) {   // FIX-1c
+        b.cv = buildCarve(b, boxes.find((q) => q.id === 'hairFront' && q.frontOnly) || null);
+        b.z0 += 0.5; b.z1 += 0.5;   // half a texel forward: the turning axis is at x = 83.5, so at 90 / 270 every pixel centre is now the middle of a side-picture texel
+      }
     }
     if (!b.shown) { b.shown = new Uint8Array(FW * FH); for (let k = 0; k < FW * FH; k++) if (b.tex[k] >= 0) b.shown[k] = 1; }
   }
@@ -184,7 +244,7 @@
 // ---------- 3. rasterize ----------
 // out = { code: Int16Array, face: Uint8Array, part: Int8Array, depth: Float32Array } of FW * FH
 // cam = { perspective: bool }. rowOf(group) = the palette row in use (skin / hair / outfit switches).
-export const newFrame = () => ({ code: new Int16Array(FW * FH), face: new Uint8Array(FW * FH), part: new Int8Array(FW * FH), depth: new Float32Array(FW * FH), key: new Float32Array(FW * FH) });
+export const newFrame = () => ({ code: new Int16Array(FW * FH), face: new Uint8Array(FW * FH), part: new Int8Array(FW * FH), depth: new Float32Array(FW * FH), key: new Float32Array(FW * FH), rim: new Int16Array(FW * FH).fill(-1) });
 const EYE = [CX, 70, 300], FAR = 500, STEP = 0.34;
 
 // slab test on one axis; sets the module-level result (_s0 entry, _s1 exit, _ax entry axis, _miss)
@@ -196,8 +256,9 @@
 }
 
 export function rasterize(boxes, mats, yawDeg, cam, shade, rowOf, out) {
-  out.code.fill(EMPTY); out.key.fill(1e9); out.part.fill(-1); out.face.fill(0);
+  out.code.fill(EMPTY); out.key.fill(1e9); out.part.fill(-1); out.face.fill(0); out.rim.fill(-1);
   const persp = !!cam.perspective, facing = Math.cos(rad(yawDeg)), light = cam.light || 'topbottom';
+  const ysin = Math.abs(Math.sin(rad(yawDeg))), ycos = Math.abs(Math.cos(rad(yawDeg)));
   const EX = EYE[0], EY = EYE[1], EZ = EYE[2];
   for (let bi = 0; bi < boxes.length; bi++) {
     const b = boxes[bi], r = mats[bi].r, t = mats[bi].t, tx = t[0], ty = t[1], tz = t[2];
@@ -232,15 +293,17 @@
       const pi = py * FW + px; if (_s0 - bias >= out.key[pi]) continue;
       let axis = _ax;
       // walk through the box until the first drawn texel of the part's shape
-      const side = Math.sqrt(dx * dx + dy * dy), s1 = _s1, carveOn = b.carve && Math.abs(Math.sin(rad(yawDeg))) > 1e-4, den = carveOn ? Math.max(side, Math.abs(dz)) : side, step = den < 1e-6 ? 1e9 : STEP / den;   // R3: carving walks short in depth too, and is off at exactly front / back
-      const csd = b.side, ctp = b.top;
+      const side = Math.sqrt(dx * dx + dy * dy), s1 = _s1, carveOn = b.carve && ysin > 1e-4, den = carveOn ? Math.max(side, Math.abs(dz)) : side, step = den < 1e-6 ? 1e9 : STEP / den;   // R3: carving walks short in depth too, and is off at exactly front / back
+      const csd = b.side, ctp = b.top, cv = carveOn ? b.cv : null, hole = b.hole && ysin > 1e-4 ? b.hole : null;   // hole: hairFront texels that are part of the carved head (FIX-1c)
       let hit = -1, ix = 0, iy = 0, pix = 0, piy = 0, first = true, s = _s0 + 1e-4;
       for (; s < s1; s += step) {
         ix = Math.floor(ox + dx * s); iy = Math.floor(oy + dy * s);
-        if (ix >= bx0 && ix < bx1 && iy >= by0 && iy < by1 && tex[iy * FW + ix] >= 0) {
-          if (carveOn) {   // R3: solid only where the side picture (depth, row) and the top picture (x, depth) are filled too
-            const cu = Math.min(b.depth - 1, Math.max(0, Math.floor(oz + dz * s - b.z0 - 1e-3)));
-            if (csd.a[Math.min(csd.h - 1, iy - by0) * csd.w + Math.min(csd.w - 1, cu)] < 0 || ctp.a[Math.min(ctp.h - 1, cu) * ctp.w + Math.min(ctp.w - 1, ix - bx0)] < 0) { pix = ix; piy = iy; first = false; continue; }
+        if (ix >= bx0 && ix < bx1 && iy >= by0 && iy < by1 && tex[iy * FW + ix] >= 0 && !(hole && hole[iy * FW + ix])) {
+          if (carveOn) {   // R3 + FIX-1c: solid only inside the side picture (depth, row) and inside the top picture SCALED to this row's width and depth (a loft: every row is a round slice)
+            const row = Math.min(csd.h - 1, iy - by0), cu = Math.min(b.depth - 1, Math.max(0, Math.floor(oz + dz * s - b.z0)));
+            let solid = csd.a[row * csd.w + Math.min(csd.w - 1, cu)] >= 0;
+            if (solid) { const X = cv.tx0 + Math.floor((ix - bx0 - cv.fx0[row] + 0.5) * cv.tw / cv.fw[row]), U = cv.tu0 + Math.floor((cu - cv.su0[row] + 0.5) * cv.td / cv.sw[row]); solid = X >= 0 && X < ctp.w && U >= 0 && U < ctp.h && ctp.a[U * ctp.w + X] >= 0; }
+            if (!solid) { pix = ix; piy = iy; first = false; continue; }
           }
           hit = iy * FW + ix; break;
         }
@@ -251,9 +314,19 @@
       if (key >= out.key[pi]) continue;
       // which face of the shaped box is it
       if (!first) axis = ix !== pix && (iy === piy || (pix >= bx0 && pix < bx1 && tex[iy * FW + pix] < 0)) ? 0 : 1;
-      if (carveOn) { if (!(axis === 1 && Math.abs(dy) > Math.max(Math.abs(dx), Math.abs(dz)))) axis = Math.abs(dz) > Math.abs(dx) ? 2 : 0; }   // R3: the picture to sample: front / back when the ray runs more along the depth, else side
+      const topView = carveOn && axis === 1 && Math.abs(dy) > Math.max(Math.abs(dx), Math.abs(dz)); if (carveOn && !topView) axis = 0;   // a carved box seen from above keeps the old top-picture path
       if (b.frontOnly && axis !== 2) continue;   // R2: the generated side of hairFront is skipped when the head's hair is drawn
-      let code, face, drawnFace = false, edge = false;
+      let code, face, drawnFace = false, edge = false, rimc = -1;
+      if (carveOn && !topView) {
+        // FIX-1c: which picture = WHERE on the round slice the hit is (nx across, nu along the depth, both -1..1), weighted by the view:
+        // at 90 / 270 everything is the side picture, at 45 the slice is split on its diagonals, near 0 / 180 everything is front / back.
+        const row = Math.min(csd.h - 1, iy - by0), cu = Math.min(b.depth - 1, Math.max(0, Math.floor(oz + dz * s - b.z0))), js = row * csd.w + Math.min(csd.w - 1, cu), jf = (iy - by0) * cv.w + ix - bx0;
+        const nx = (ix - bx0 - cv.fx0[row] + 0.5) / cv.fw[row] * 2 - 1, nu = (cu - cv.su0[row] + 0.5) / cv.sw[row] * 2 - 1;
+        if (Math.abs(nx) * ysin > Math.abs(nu) * ycos) { code = (ysin < LINES ? cv.side.flat : cv.side.inner)[js]; rimc = cv.side.rim[js]; face = SIDE; }
+        else if (nu > 0) { code = (ycos < LINES ? cv.front.flat : cv.front.inner)[jf]; rimc = cv.front.rim[jf]; face = FRONT; }
+        else { code = (ycos < LINES ? cv.back.flat : cv.back.inner)[jf]; rimc = cv.back.rim[jf]; face = BACK; }
+        if (code < 0) continue; drawnFace = true;
+      } else
       if (axis !== 2 && b.drawn) {   // DRAWN side / top: look up the picture by (depth, row) or (x, depth); an empty texel = see-through
         const zz = oz + dz * s - b.z0 - (carveOn ? 1e-3 : 0), D = b.depth, u = Math.min(D - 1, Math.max(0, Math.floor(zz)));
         if (axis === 0) { const f = b.side; if (f) { const uu = u; const j = Math.min(f.h - 1, iy - b.y0) * f.w + Math.min(f.w - 1, uu); code = f.a[j]; edge = !!(f.e && f.e[j]); face = SIDE; } }
@@ -276,7 +349,7 @@
           if (ny < -0.5) code = (code & ~255) | shade.light[row]; else if (ny > 0.5 || (light === 'all' && nx > 0.5)) code = (code & ~255) | shade.dark[row];
         }
       }
-      out.code[pi] = code; out.key[pi] = key; out.depth[pi] = s; out.part[pi] = bi; out.face[pi] = edge ? EDGE : drawnFace || (b.drawn && face === BACK) ? FRONT : b.generated && face === FRONT ? BACK : face;   // drawn faces are not tinted as generated
+      out.code[pi] = code; out.rim[pi] = rimc; out.key[pi] = key; out.depth[pi] = s; out.part[pi] = bi; out.face[pi] = edge ? EDGE : drawnFace || (b.drawn && face === BACK) ? FRONT : b.generated && face === FRONT ? BACK : face;   // drawn faces are not tinted as generated
     }
   }
   return out;
@@ -287,6 +360,13 @@
 // inner: also where two different boxes meet with a jump in depth, on the farther pixel.
 export function outline(f, inner, scratch) {
   const src = scratch || new Int16Array(FW * FH); src.set(f.code);
+  // FIX-1c: a carved part wears its drawn rim on its REAL silhouette, inside the shape: next to an empty pixel, or next to another part more than 5 behind it.
+  for (let y = 0; y < FH; y++) for (let x = 0; x < FW; x++) {
+    const i = y * FW + x; if (f.rim[i] < 0 || src[i] < 0) continue;
+    let sil = x === 0 || y === 0 || x === FW - 1 || y === FH - 1;
+    if (!sil) for (const j of [i - 1, i + 1, i - FW, i + FW]) if (src[j] < 0 || (f.part[j] !== f.part[i] && f.rim[j] < 0 && f.depth[j] - f.depth[i] > 5)) { sil = true; break; }
+    if (sil) { f.code[i] = f.rim[i]; f.face[i] = EDGE; }   // EDGE: the old rules below add no ink outside it
+  }
   for (let y = 0; y < FH; y++) for (let x = 0; x < FW; x++) {
     const i = y * FW + x, c = src[i];
     if (c < 0) {
@@ -294,7 +374,7 @@
     } else if (inner && c > INK) {
       for (const j of [x < FW - 1 ? i + 1 : -1, y < FH - 1 ? i + FW : -1]) {
         if (j < 0 || src[j] <= INK || f.part[j] === f.part[i]) continue;
-        const gap = f.depth[i] - f.depth[j]; if (Math.abs(gap) > 5) f.code[gap > 0 ? i : j] = INK;
+        const gap = f.depth[i] - f.depth[j]; if (Math.abs(gap) > 5 && f.face[gap > 0 ? j : i] !== EDGE) f.code[gap > 0 ? i : j] = INK;
       }
     }
   }
~~~

## Appendix B: the ROUGH TEST block for check3d.mjs

~~~js
  // ---------- ROUGH TEST (FIX-1c): the carved drawn heads A, B, C between the views. M04, crop hair, curl at 0.5 ----------
  {
    const say = (ok, msg) => { console.log((ok ? 'PASS ' : 'FAIL ') + msg); return ok; };
    const FW = L.FW, FH = L.FH, ang = L.anglesAt(L.MOVES.curl, TT); let roughOk = true;
    for (const [label, dd] of [['A', drawn], ['B', drawnB], ['C', drawnC]]) {
      const bx = L.buildBoxes(body, parts, { ...layers, drawn: dd }), isHead = bx.map((b) => b.id === 'head' || b.id === 'hairFront'), isHF = bx.map((b) => b.id === 'hairFront'), hb = bx.find((b) => b.id === 'head'), sd = hb.side;
      const shot = (yaw) => { const fr = L.newFrame(); L.renderFrame(bx, ang, yaw, { outline: true, inner: true }, shade, rowOf, fr); return fr; };
      const H = (fr, i) => fr.code[i] >= 0 && fr.part[i] >= 0 && isHead[fr.part[i]];
      // one frame: ink INSIDE the head (not within 1 px of its edge): how many, the longest run across and down; rows where the head is split by empty pixels (a flap or a hole); hairFront pixels
      const measure = (fr) => {
        const inside = new Uint8Array(FW * FH); let ink = 0, runH = 0, runV = 0, split = 0, hf = 0;
        for (let y = 1; y < FH - 1; y++) for (let x = 1; x < FW - 1; x++) { const i = y * FW + x; if (!H(fr, i)) continue; if (isHF[fr.part[i]]) hf++; if (fr.code[i] !== 0) continue;
          let edge = false; for (let dy = -1; dy <= 1; dy++) for (let dx = -1; dx <= 1; dx++) if (!H(fr, i + dy * FW + dx)) edge = true; if (!edge) { ink++; inside[i] = 1; } }
        for (let y = 0; y < FH; y++) { let k = 0; for (let x = 0; x < FW; x++) { k = inside[y * FW + x] ? k + 1 : 0; if (k > runH) runH = k; } }
        for (let x = 0; x < FW; x++) { let k = 0; for (let y = 0; y < FH; y++) { k = inside[y * FW + x] ? k + 1 : 0; if (k > runV) runV = k; } }
        for (let y = 0; y < FH; y++) { let a = -1, e = -1; for (let x = 0; x < FW; x++) if (H(fr, y * FW + x)) { if (a < 0) a = x; e = x; } for (let x = a; a >= 0 && x <= e; x++) if (fr.code[y * FW + x] < 0) { split++; break; } }
        return { ink, runH, runV, split, hf };
      };
      // 1. at 90 and 270 the head IS the drawn side picture, texel for texel (rows 0..26, above the shoulders; 270 mirrored; one column of empty on each side)
      for (const yaw of [90, 270]) { const fr = shot(yaw); let best = 1e9;
        for (let X = hb.x0 - 4; X < hb.x0 + 12; X++) { let d = 0; for (let y = 0; y < 27; y++) for (let u = -1; u <= sd.w; u++) { const want = u < 0 || u >= sd.w ? -1 : sd.a[y * sd.w + (yaw === 90 ? u : sd.w - 1 - u)]; if (want !== fr.code[(hb.y0 + y) * FW + X + u]) d++; } best = Math.min(best, d); }
        roughOk = say(best === 0, 'rough ' + label + ' yaw ' + yaw + ': ' + best + ' texels differ from the drawn side picture') && roughOk; }
      // 2. every 15 degrees (not 0 / 180): no more ink inside the head than the drawn side picture has (its lines, counted at 270), no run of it longer than 5, no split row, no hairFront pixel left (crop hair lies inside the head shape)
      const cap = measure(shot(270)).ink; let worst = { ink: 0, runH: 0, runV: 0, split: 0, hf: 0 }, bad = [];
      for (let yaw = 15; yaw < 360; yaw += 15) { if (yaw % 180 === 0) continue; const m = measure(shot(yaw)); for (const k in worst) worst[k] = Math.max(worst[k], m[k]); if (m.ink > cap || m.runH > 5 || m.runV > 5 || m.split || m.hf) bad.push(yaw); }
      roughOk = say(!bad.length, 'rough ' + label + ' 15..345: ink inside the head at most ' + worst.ink + ' (limit ' + cap + '), longest run ' + worst.runH + ' across / ' + worst.runV + ' down (limit 5), split rows ' + worst.split + ', hairFront pixels ' + worst.hf + (bad.length ? ' | bad angles ' + bad.join(' ') : '')) && roughOk;
      // 3. no pop: from one degree to the next (1..359) less than 20 % of the head's pixels change
      let prev = shot(1), top = 0, at = 0;
      for (let yaw = 2; yaw <= 359; yaw++) { const cur = shot(yaw); let d = 0, n = 0; for (let i = 0; i < FW * FH; i++) if (H(prev, i) || H(cur, i)) { n++; if (prev.code[i] !== cur.code[i]) d++; } if (d / n > top) { top = d / n; at = yaw - 1; } prev = cur; }
      roughOk = say(top < 0.2, 'rough ' + label + ' pops: the biggest change in one degree is ' + (top * 100).toFixed(0) + ' % of the head (' + at + ' > ' + (at + 1) + '), limit 20 %') && roughOk;
    }
    console.log(roughOk ? 'ROUGH TEST: PASS' : 'ROUGH TEST: FAIL');
  }
~~~
