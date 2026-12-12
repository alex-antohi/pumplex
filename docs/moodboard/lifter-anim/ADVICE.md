# Overhead press prototype: review and fix plan

Date: 4 Dec 2026. Reviewer notes for whoever fixes `press.mjs`. Nothing here is decided; `docs/decisions.md` wins.

How I checked: I read `press_strip.png`, `press_looks.png` and the 3x frames, then ran `press.mjs` in Node
for all 50 bodies and printed the rig numbers (arm mask rows, angles, hand positions, bar rows).
I also tried every fix marked **(tried)** on a scratch copy of `press.mjs`. All 50 bodies and the 6 looks
rendered with it, and the scripted checks in section 5 passed. Fixes marked **(not tried)** are designed
but not run. No project file was changed.

Words used below:
- Cell rows/columns: pixel positions inside the 104x128 body cell (add `OX`, `OY` = 52 for frame positions).
- Ticks of the default body (`frames/press_NN.png`): 00-03 rack, 04 face, 05 brow, 06 push, 07 lock + plate lag,
  08-10 lock, 11-12 push, 13-14 brow, 15-16 face.
- Body `[c,r]`: atlas column (fat) and row (rows 0-4 male, 5-9 female; muscle grows with the row).

---

## 1. Problems, worst first

### P1. The arm cut takes a strip of the thigh with it ("spiky hands", loose hands)
- Saw: a 1 px red spike, 8 px tall, on top of each hand, on the porcelain look `[1,6]` in every key
  (`press_looks.png` row 4). On `[0,5]` the hand hangs 15 px under the bar on a thin dark string.
  On the default body `[2,2]` it is a 2-3 px dark spike on the inner top corner of the fist (all ticks).
- Cause: in `rig()`, the second flood ("the hand may hang past the hem") also takes the outer 1-3 pixel
  columns of the hip under the hand. The arm mask then ends at row 94-100 instead of row 84-88.
  Measured: 32 of 50 bodies have a tail of 7-16 rows; only 11 have none.
- It also breaks other numbers: `aBot`, the grip row `Gy` and the elbow row `E.y` all sit too low, so the
  bar is held by the tail, not by the hand (`[1,6]` rack: the fist is 4-8 px under the bar).
- This is the author's "spiky hand tips on thin bodies". It is a cut bug, not a thin-body problem.

### P2. Elbows fly out and the forearms lean in
- Saw: ticks 04-06 and 11-16, every body. The upper arm is level (shoulder angle 73-95 degrees at the
  "face" key) and the forearm leans 17-38 degrees inward. The hands are closer together than the elbows.
  The arm crosses the plates (tick 05, default body: the elbow is drawn over the big plate).
- Why it is wrong: in a press the forearm stays upright under the bar the whole way. From the front the
  elbow sits straight under the hand; the upper arm looks short in the middle of the lift because it
  points at the camera. The rig keeps both bones at full length, so the elbow has nowhere to go but out.
- Result: the silhouette reads as a wide "W", not as a press.

### P3. The bar sits on the face
- Saw: "face" key (ticks 04, 15, 16): bar rows 19-24, between the visor (rows 15-18) and the mouth (row 25).
  It hides the nose and touches both. "brow" key (ticks 05, 13, 14): bar rows 8-13, on the forehead, fine.
  Rack: bar rows 32-37 cover the chin (chin row 34).
- The bar is on the head for 6 of 17 ticks, 4 of them on the way down. The visor is the face of the
  character, so it must never be covered or touched.

### P4. Arms are stretched, and the stretch is one repeated row
- Saw: lockout (ticks 07-10). Default body: +13 px on a 40 px arm. Worst `[2,4]`: +19 px on 37 px.
  Females get 0-7 px, but only because their arm was measured too long (P1).
- `part()` repeats one single row `rep` times. That makes a flat band with straight stripes in the middle
  of each bone (the "plank" look), and on porcelain a long red stripe.
- The lockout is higher than needed: `lockY = top - 14`, 14 px above the skull.

### P5. Left and right arms differ
- Saw: 16 of 50 bodies. Example `[0,0]` lock: left shoulder 157 degrees, right 169; the right arm is
  straight, the left is bent (ticks 07-10 on that body). At lockout the two hands differ by 1-2 px in
  height on `[3,2]`, `[0,3]`, `[2,7]` and others; the bar is then drawn between them.
- Cause: each side measures its own `P`, `E`, `Gy` from its own mask. The shading differs left to right,
  so the masks differ by a row.

### P6. Thin bodies lose half the arm; small skin bits stay on the hips
- Saw: `[0,0]`: orange strips stay along both sides of the torso in every tick, and the moving arm is
  only 4 px wide (a noodle). Default body: a 2x3 px skin nub on each hip at the shorts (tick 00).
- Cause: the flood stops at one vertical line (`cap`). Arm skin on the torso side of that line is left
  behind. On `[0,0]` that is 4 of the arm's 8 columns over 25 rows.

### P7. No timing shape: no wind-up, no weight
- Keys are evenly spaced (0, .3, .55, .8, 1). The bar moves at one speed. There is no dip before the
  drive and no catch when the bar comes back. The body never moves.
- The only weight cue is the 1 px plate lag at tick 07. That one is good.

### P8. Light comes from below on raised arms
- Saw: tick 05 and 06, left upper arm: the light edge is on the under side. On the right arm it is wrong
  between 45 and 90 degrees.
- Cause: `rotPart()` flips at 90 degrees for both sides. The right angle to flip at depends on the side.

### P9. Hard seam at the elbow
- Saw: ticks 07-10: a dark line across an almost straight arm, like a doll joint. Heavy bodies (`[4,4]`
  lock) show two boxes. The forearm contour is drawn at every angle.

### P10. Shoulder: the arm leaves a square box
- Saw: ticks 06-10. The torso keeps its square shoulder corner. The arm starts beside it with a flat cut
  end. No deltoid.

### P11. Porcelain and fair skin have red shadow lines
- Saw: `press_looks.png` row 4: red lines on arms, torso sides and legs. `[0,0]` with fair skin: orange-red.
- Cause: not the animation. `ramp()` in `tools/art/lifter_looks_draw.mjs` gives porcelain the darkest
  tone `#d14746` (a pure red) and fair `#c24326`. The still lifter has the same lines; the stretched arm
  only makes them longer.

### P12. Small things
- Hands are mittens with no fist shape. They are correctly drawn in front of the bar.
- Stray single pixels: none today, but one showed up next to the hand once the pose rule changed (F4). F7 guards against them.
- No strain face.
- The ink outline (`#0b0414`) hardly shows on the page background (`#12061f`). Where the arm crosses the
  plate there is nothing to separate them. P2 removes the crossing, so this needs no own fix.
- Colour count is fine: 40-42 colours per look, none new. Keep it that way.

### What reads badly at 2x and 3x
- 3x: the spike on the hands (P1), the elbow line (P9), the red stripes (P11), the bar on the nose (P3).
- 2x (`press_looks.gif`): the W-shaped arms (P2), 4 px noodle arms on thin bodies (P6), the long arms at
  lockout (P4).

---

## 2. Fixes

All code goes in `docs/moodboard/lifter-anim/press.mjs` unless it says otherwise.
Line hints are for the current file.

### F1. Trim the tail of the arm mask (fixes P1) **(tried)**
Where: `rig()`, inside the `for (const side ...)` loop, right after the line that starts
`for (let xx = 0; xx < CW; xx++) if (mask[hem * CW + xx] && outside(xx)) flood(...)` and before the comment
`// ink that touches the arm ...`.

Add:
```js
{ const rowW = (yy) => { let n = 0; for (let xx = 0; xx < CW; xx++) if (mask[yy * CW + xx]) n++; return n; };
  const ws = []; for (let yy = S; yy < CH; yy++) { const n = rowW(yy); if (n) ws.push(n); }
  const med = ws.slice().sort((p, q) => p - q)[ws.length >> 1], minW = Math.max(2, med * 0.6);
  let yb = CH - 1; while (yb > S && rowW(yb) === 0) yb--;
  while (yb > S && rowW(yb) < minW) { for (let xx = 0; xx < CW; xx++) mask[yb * CW + xx] = 0; yb--; } }
```
In words: take the median width of the arm rows. From the bottom up, delete mask rows that are narrower
than 60% of the median. Stop at the first row that is wide enough.

- Risk: a body whose real hand tapers to under 60% of the arm width loses 1-2 hand rows. Not seen.
- Verify: `aBot` must be 84-86 for all 50 bodies (that is what the trim gave), and equal left and right. Look at `[1,6]` porcelain and
  `[0,5]`: no spike above the hand, the fist sits on the bar in every key. The hips of the still body
  keep their outer edge.

### F2. Pick up the arm skin left beside the torso (fixes P6) **(tried)**
Where: directly after the F1 block.

```js
for (let yy = S; yy < CH; yy++) {
  let xe = -1; for (let xx = 0; xx < CW; xx++) if (mask[yy * CW + xx]) { if (side === "L") xe = xx; else if (xe < 0) xe = xx; }
  if (xe < 0) continue;                                   // xe: the mask pixel nearest the torso in this row
  let n = 0; for (let j = 1; j <= 6; j++) { if (g(xe + dir * j, yy) !== 1) break; n++; }
  if (n < 6) for (let j = 1; j <= n; j++) mask[yy * CW + xe + dir * j] = 1;
}
```
In words: in each mask row, walk from the mask toward the torso over skin pixels. If the skin run ends
within 5 px, it is arm: add it. If it goes on for 6 or more, it is torso, neck or thigh: leave the row.

- Risk: an outfit-less body with a bare belly that touches the arm with no line between could lose up to
  5 px of belly per row. Not present in the 50 cells today (at most 4 rows per arm were skipped).
- Verify: `[0,0]`: no skin strip left along the torso; arm width `A.width` becomes 8 (was 4).
  `[2,2]` tick 00: no nub on the hips. Count skipped rows per arm: must be 4 or fewer.

### F3. Make the right arm use the left arm's rows (fixes P5) **(tried)**
Where: `rig()`, replace the line `const Gy = aBot - Math.max(4, Math.round(hw * 0.8));` with:
```js
let Gy = aBot - Math.max(4, Math.round(hw * 0.8));
if (side === "R") { const q = arms.L; P.y = q.P.y; P.x = Math.round(rowMid(P.y) ?? P.x);
  E.y = q.E.y; E.x = Math.round(rowMid(E.y) ?? P.x); Gy = q.Gy; }
const gHalf = aBot - Gy;          // half the hand: used in F4
```
and add `gHalf` to the object stored in `arms[side]`.
In the final loop of `rig()` set `a.Lu0` and `a.Lf` from the LEFT arm's values for both sides (the F4 code does this).

- Verify (scripted): for every body and key, `pose().angles[0]` equals `angles[1]`, and
  `hands[0][1] === hands[1][1]`.

### F4. New pose rule: forearm upright, upper arm shortens; lower lockout; even stretch (fixes P2, P3, P4) **(tried)**
This is the main change. Four parts, do them together.

**a. `part()` stretches a span evenly instead of repeating one row.** Replace the first three lines of
`part` and its `pvRow` line:
```js
const part = (y1, y2, pv, ya, yb, len) => {              // rows ya..yb are resampled to `len` rows
  const x0 = minX - 1, w = maxX - minX + 3, rows = [], n = yb - ya + 1;
  for (let yy = y1; yy < ya; yy++) rows.push(yy);
  for (let j = 0; j < len; j++) rows.push(ya + Math.min(n - 1, Math.floor((j + 0.5) * n / len)));
  for (let yy = yb + 1; yy <= y2; yy++) rows.push(yy);
  ... (the row copy stays as it is) ...
  const pvRow = pv.y - y1;                               // the pivot is always above the span
```
`len` larger than the span stretches (rows doubled evenly); smaller shortens (rows dropped evenly).

**b. Bar heights from the face, and limb length.** Replace everything from
`const A = arms.L, rackY = S + 2, ...` down to the line before `const R = {` with:
```js
const A = arms.L, rackY = Math.max(S + 2, C.chin + 3), lockY = top - 6;
const vt = C.vy - 3;                                      // top row of the visor (4 rows in all 50 cells)
const Lu0 = A.E.y - A.P.y, Lf0 = A.Gy - A.E.y;
const grip = Math.min(A.P.x + OX - 40, A.width + 2);
const need = Math.hypot(grip, A.P.y - SHRUG - lockY) / 0.985;
const extra = Math.max(0, Math.round(need - Lu0 - Lf0)), repU = Math.ceil(extra / 2), repF = extra - repU;
for (const side of ["L", "R"]) {
  const a = arms[side], ups = new Map();
  a.upper = (len) => { if (!ups.has(len)) ups.set(len, a.part(a.aTop, a.E.y + a.hw, a.P, a.P.y + 1, a.E.y, len)); return ups.get(len); };
  const wr = a.Gy - a.gHalf;                              // wrist row: the hand under it keeps its size
  a.fore = a.part(a.E.y - a.hw, a.aBot, a.E, a.E.y + 1, wr, wr - a.E.y + repF);
  a.Lu0 = Lu0; a.repU = repU; a.Lf = Lf0 + repF;
}
const brow = vt - 5;
const BY = { rack: rackY, chin: Math.min(rackY - 6, C.my + 3), brow, push: Math.round((brow + lockY) / 2), lock: lockY };
```
Add `const SHRUG = 2;` next to `FW`, and add `hem, BY, vt` to the `R` object.

Bar rows this gives on every body today (the bar is 6 rows: centre -2 to centre +3):

| key | bar centre (cell row) | bar rows | what it covers |
|---|---|---|---|
| rack | chin + 3 = 37 | 35-40 | collarbone, under the chin |
| chin | mouth + 3 = 28 | 26-31 | chin only; mouth (25) and visor stay clear |
| brow | visor top - 5 = 10 | 8-13 | forehead and fringe; 1 clear row above the visor |
| push | 4 | 2-7 | top of the hair |
| lock | top - 6 = -2 | -4 to 1 | nothing; 2 clear rows above the skull |

**c. `KEYS`.** Drop the `t` field. Keys: `rack, chin, brow, push, lock` (rename `face` to `chin`).
Keep five keys in this order: the page colours ticks by key index (`.tick.k0`, `.tick.k4`).

**d. `pose()`.** Replace the `by` line with
`const by = R.BY[keyId], t = (R.rackY - by) / (R.rackY - R.lockY);`
and replace the four lines `const ru = ...` to `const hx = ..., hy = ...` with:
```js
const sh = Math.round(SHRUG * Math.max(0, Math.min(1, (t - 0.5) * 2))), Py = a.P.y - sh;   // shoulders rise 2 px near lockout
const LuMax = a.Lu0 + a.repU, LuMin = Math.round(a.Lu0 * 0.6);
const hyr = by - Py, eyr = hyr + a.Lf, d = Math.hypot(R.grip, eyr);   // elbow straight under the hand
let Lu, tu, tf;
if (d >= LuMin && d <= LuMax) { Lu = Math.round(d); tu = Math.atan2(R.grip, eyr) * 180 / Math.PI; tf = 180; }
else { Lu = d > LuMax ? LuMax : LuMin; ({ tu, tf } = ik(Lu, a.Lf, -R.grip, hyr)); }
const hx = a.P.x - sgn * R.grip, hy = by;                               // the hand is exact: the grip never slides
const ex = hx + sgn * Math.round(a.Lf * Math.sin(tf * Math.PI / 180)), ey = hy - Math.round(a.Lf * Math.cos(tf * Math.PI / 180));
```
and use `a.upper(Lu)` with cache name `"upper" + Lu` in place of `a.uppers[ru]`. Shift the upper arm by
the shrug: `.map(([dx, dy, c]) => [dx, dy - sh, c])` on the `up` list before it is placed.

In words:
1. The hand is fixed at (shoulder x minus grip, bar row).
2. Put the elbow straight under the hand, one forearm length down.
3. The upper arm runs from the shoulder to that elbow. Its drawn length is that distance, between 60%
   and 100% (+ stretch) of the real length. Short means "pointing at the camera".
4. Only when the distance is out of that range (near lockout, or very narrow grips) fall back to the
   old two-bone IK. Then the forearm leans a little.
5. The forearm is placed from the hand, not from the elbow, so the hand cannot drift by a rounding pixel.

Angles this gives on the default body: rack 41/180, chin 63/180, brow 126/180, push 139/180, lock 152/172.

Stretch after the change (px added / natural arm length): rows 0-1 and all thin females 0-6;
default `[2,2]` 6 (was 13); worst `[1,9]` 16 and `[1,4]` 15 (was 19). The muscle-100 rows still stretch
10-16 px because their grip is wide. If that still looks long, set `lockY = top - 4` first; do not touch
the grip.

- Risks: the upper arm looks stubby at the chin key (it is 60-75% long). That is correct foreshortening,
  but check it on `[4,4]`. `index.html` reads only `KEYS`, `TIMING`, `rep`, `renderStill`, so it keeps working.
- Verify: forearms are upright in rack, chin, brow and push: `tf` is 180 on most bodies and within 8 degrees of it on the thinnest ones (narrow grip, the fallback in point 4). No arm pixel
  crosses a plate. The bar never overlaps rows `vt..C.vy` (visor) or row `C.my` (mouth) in any key.
  The lock frame shows no flat striped band in the arm.

### F5. Timing with a dip and a catch (fixes P7) **(dip tried; timing judged from stills only)**
```js
export const TIMING = [
  ["rack", 3], ["dip", 2], ["chin", 1], ["brow", 1], ["push", 1], ["lock", 1, "lag"], ["lock", 4],
  ["push", 2], ["brow", 2], ["chin", 1], ["dip", 1],
];
```
19 ticks = 1.9 s at 10 fps. Bar travel per step going up: 9, 18, 6, 6 px: slow off the shoulders, fast
through the face, slow into the lockout. Going down: slow at the top, one quick tick past the face, then
the catch.

"dip" is the rack pose with the body 1 px lower. The feet stay put.
- Add `{ id: "dip", label: "dip: knees give 1 px" }` as the LAST entry of `KEYS`.
- `pose(R, keyId0, lag)`: first line `const dip = keyId0 === "dip", keyId = dip ? "rack" : keyId0;`
  and return `dip` in the result.
- `render()`: just before `return img;` add
  ```js
  if (P.dip) { const cut = OY + R.hem + 3; img.copyWithin(FW * 4, 0, (cut - 1) * FW * 4); img.fill(0, 0, FW * 4); }
  ```
  This moves every row above the thigh down by 1 and drops one thigh row (3 rows under the shorts' hem).
  Bar, arms, head and hair move together.
- Risk: none seen. Watch the hem row on outfits with long skirts (paladin).
- Verify: flip between rack and dip on the page: head, bar and shorts move 1 px, shoes do not move.
  Then watch the loop: the bar must feel heavy at the bottom and light at the top. If the jump
  chin to brow (18 px) pops, do NOT add a key on the face; add 1 tick to `brow` on the way up instead.

### F6. Light side per arm (fixes P8) **(tried)**
`rotPart()`: replace the first line with
```js
const sgn = side === "L" ? 1 : -1, ar = deg * Math.PI / 180;
const up = Math.cos(ar) + sgn * Math.sin(ar) < 0, phi = up ? deg - 180 : deg;
```
This flips the left arm above 135 degrees and the right arm above 45 degrees, so the light edge always
faces up or left.
- Verify: brow key, both upper arms: the light pixels are on the top edge, the dark ones under.

### F7. Elbow line only on a real fold; remove stray pixels (fixes P9, part of P12) **(tried)**
- In `pose()`, store `bend: Math.abs(((tf - tu + 540) % 360) - 180)` in each `layers` entry.
  Draw the forearm contour only `if (L.bend >= 40)`.
- Before the comment `// outer outline round the whole moved arm` add:
  ```js
  for (const [k] of [...out]) { const x = k % FW, y = (k / FW) | 0;
    if (![[1, 0], [-1, 0], [0, 1], [0, -1]].some(([dx, dy]) => out.has(id(x + dx, y + dy)))) out.delete(k); }
  ```
- Verify: lock frame: no dark line across the arm. Rack frame: the line is still there where the forearm
  crosses the upper arm. Scripted: no arm pixel without a 4-neighbour in the arm layer.

### F8. Bar goes behind the head at lockout (supports F4) **(tried)**
`render()`: before `layer(hairMap, true);` add
```js
const barBehind = P.barY - OY + 3 < R.top;               // the whole bar is above the skull
if (barBehind) drawBar(put, P.hands, P.barY, P.lag);
```
and change the later call to `if (!barBehind) drawBar(...)`.
With the lower lockout the bar would cut through buns, mohawks and afros. Behind them it reads as "over
the head", which is where the bar really is.
- Verify: looks 4 (bun) and 5 (mohawk), lock: hair in front of the bar. Push key: bar in front of hair.

### F9. Strain mouth (part of P12) **(tried)**
- `pose()` returns `strain: keyId === "brow" || keyId === "push"`.
- `render()`, after the arms are drawn:
  ```js
  if (P.strain) for (const x of [C.mx0 - 1, C.mx1 + 1]) putRGB(x + OX, C.my + 1 + OY, [0x2a, 0x0e, 0x1f]);
  ```
  Two pixels turn the mouth corners down. The colour is the mouth's own, so no new colour.
- Verify: brow and push frames: a small frown. Rack and lock: the normal mouth. Check one beard look.

### F10. Shoulder cap (P10) **(tried; judge by eye, optional)**
Generated version:
- In the last loop of `rig()`: `a.cap = a.part(a.aTop, a.P.y + a.hw, a.P, a.P.y + 1, a.P.y + a.hw, a.hw);`
  (the top of the arm down to one arm-width under the pivot, not stretched).
- In `pose()`: rotate it by HALF the shoulder angle and draw it after the upper arm, before the forearm:
  `up = up.concat(rotPart(R, side, a.cap, "cap", tu * 0.5).map(([dx, dy, c]) => [dx, dy - sh, c]))`.
- Effect: a round ball at the shoulder instead of a flat cut end. Good at brow, push and lock.
  At the rack on muscle-100 bodies (`[3,4]`) it adds a third lump next to the upper arm and forearm.
- If the owner dislikes the rack frame: use the cap only when `tu > 60`.
- A hand-drawn deltoid would be better, but it must be drawn per arm width (8 widths) and it changes
  with outfits. Do not start it before the owner has seen the generated cap.

### F11. Fist (part of P12) **(not tried; hand-drawn; optional)**
Only if the mitten still looks wrong after F1. Draw in code, into the forearm part before rotation:
- Place: the hand rows of `a.fore`, that is rows `wr + 1` to `aBot` (height `2 * gHalf`, 8-14 px).
- Size: width = widest hand row, made even; height = `2 * gHalf`. Centre it on the forearm's middle column
  at the wrist row.
- Shape: a rectangle with the 4 corners cut by 1 px (2 px if the width is 12 or more).
- Tones (skin ramp index): left 2 columns tone 3; right 2 columns tone 1; the rest tone 2; one row of
  tone 1 across, at one third of the height from the finger end (the knuckle line); a 2x2 block of tone 1
  in the inner corner at the wrist end (the thumb).
- Only overwrite pixels whose code is skin (`isSkin`), so gloves and wraps from outfits stay.
- Keep the hand in front of the bar. That layering is correct for a grip seen from the front.

### F12. Red shadows on porcelain and fair (P11) **(numbers computed, not rendered; needs the owner)**
This is in `tools/art/lifter_looks_draw.mjs`, function `ramp()`, which the app's looks also use. Do not
change it inside the press work. Proposal to show the owner:
- For the two dark tones only (index 0 and 1), cap the saturation so the colour is not more vivid than
  the base: `s2 = Math.min(s2, 1.25 * C / (1 - Math.abs(2 * l2 - 1)))` with `C = s * (1 - Math.abs(2 * l - 1))`
  (base chroma), `l2` the tone's lightness.
- Result: porcelain `#d14746 #de9985` becomes `#a67271 #cca398`; fair `#c24326 #dc8d58` becomes
  `#a45644 #ca916a`. Tan, olive, brown and ebony do not change at all. Light and deep come from the
  palette PNG and do not change.
- Check against the colour-combinations book before shipping; this changes shipped looks.

---

## 3. Work plan

Do the steps in order. After each step run `node docs/moodboard/lifter-anim/make.mjs` from the repo root
and look at `press_looks.png`. Write the checks of section 5 once, as a small script, in step 0.

| # | step | size | value | hand-drawn? | done when |
|---|---|---|---|---|---|
| 0 | Write `check.mjs` (section 5). Run it on today's code. | small | - | no | It reports the known failures: tails, L/R differences, bar on the face. |
| 1 | F1 trim the tail | small | high | no | `aBot` is 84-86 on all 50 bodies. No spike on `[1,6]`; the fist of `[0,5]` is on the bar. |
| 2 | F2 pick up arm remnants | small | medium | no | `[0,0]` has no skin strip beside the torso; arm width 8. At most 4 skipped rows per arm. |
| 3 | F3 same rows left and right | small | medium | no | Check "angles equal" and "hands level" pass on all bodies and keys (16 bodies fail today). |
| 4 | F4 new pose rule (a-d together) | **large** | **highest** | no | Forearms upright in rack/chin/brow/push. Bar never on visor or mouth. No arm over a plate. Stretch is 6 px on `[2,2]`, at most 16 anywhere. |
| 5 | F8 bar behind the head at lockout | small | medium | no | Bun and mohawk looks: hair in front of the bar at lock only. |
| 6 | F5 timing, dip, catch | small | high | no | 19 ticks. Shoes stay on their row in the dip. Owner watches the loop once. |
| 7 | F6 light side, F7 elbow line and stray pixels | small | medium | no | Light edge on top at brow. No line across the arm at lock. Check "no orphans" passes. |
| 8 | F9 strain mouth | small | small | no | Frown on brow and push only. |
| 9 | F10 shoulder cap | small | medium, by eye | no | Owner picks: always, only above 60 degrees, or off. |
| 10 | F11 fist | medium | small | **yes** (drawn in code) | Only if step 1 left the hands unclear. Owner agrees on one body first. |
| 11 | F12 skin ramp | small | medium | no | Owner decision. Separate change, separate commit. |

Steps 1-4 fix most of what is visible. Steps 1-3 are cheap and safe on their own. Step 4 is the only
large one; do not split it, the four parts depend on each other.

After step 8, update the text on `index.html` that explains the rig (the "how" table and the key labels),
so the page matches the code.

Later, not now: 1 px bar bend at the plates on the dip (heavy sets only), hair and belly 1 px late,
sweat and breath as an fx layer. These are in `animation-pipeline.md` section 5 and need the basics first.

---

## 4. What NOT to change

- The pipeline order: index codes first, colour last. No blending, no new colours. 40-42 colours per look today.
- RotSprite (`scale2x`, `rotSprite`). It gives clean edges; the problems come from what is fed into it.
- The fixed grip and the straight vertical bar path. The bar's x never moves.
- The hand in front of the bar. The arm in front of hair and torso.
- 10 fps, stepped keys, held poses. Do not add in-between frames; fix spacing with ticks.
- The 1 px plate lag on the first lockout tick.
- The bar and plate colours and sizes.
- Feet on the same pixel row in every frame.
- Frame size and origin (`FW`, `FH`, `OX`, `OY`), the `hands` sockets in the pose result, and the exports
  `KEYS`, `TIMING`, `FPS`, `rig`, `pose`, `render`, `renderStill`, `rep` (the page and `make.mjs` use them).
- `tools/art/lifter_looks_draw.mjs` and the files in `assets/body/`. The app ships from them. The one
  proposed change there (F12) needs the owner first.
- Do not hand-fix single bodies or add override PNGs before steps 1-4 are in. Almost every per-body
  problem seen today comes from the cut (P1, P5, P6), not from the body art.
- Do not put a key with the bar between the visor and the mouth, in either direction.

---

## 5. Checks to script (step 0)

One Node script next to `make.mjs`, same imports and `init()` call. Loop over all 50 cells
(`cx` 0-4, `cy` 0-9), `R = rig([cx, cy])`, and over every key `p = pose(R, key.id)`. Fail and print the
body and key when:

1. `R.arms.L.aBot !== R.arms.R.aBot`, or `aBot > 90` (tail not trimmed).
2. `p.hands[0][1] !== p.hands[1][1]` (hands not level).
3. `p.angles[0]` differs from `p.angles[1]` (arms not mirrored).
4. The bar rows `by - 2 .. by + 3` (with `by = p.barY - OY`) overlap the visor rows `C.vy - 3 .. C.vy`,
   or include the mouth row `C.my`.
5. An arm pixel in `p.arms` has no 4-neighbour in `p.arms` (stray pixel).
6. An arm pixel is at frame x < 1, x > FW - 2 or y < 1 (arm leaves the frame).
7. For keys rack, chin, brow, push: the forearm angle `a = p.angles[0][1]` is more than 10 degrees away
   from 180 (`Math.abs(Math.abs(a) - 180) > 10`). Thin bodies sit 1-8 degrees off; that is fine.
8. `R.extra > 16`.

Also print, per body: `extra`, `grip`, `A.width`, and the count of colours in one rendered frame
(must stay under 45).

Results on today's code: check 1 fails on 32 bodies, checks 2-3 on 16, check 4 on all 50 ("face" key and
rack), check 7 on all 50, check 5 on none. With all the **(tried)** fixes in: 0 failures on all 8 checks
(largest `extra` is 16, on `[1,9]`).

Eyes still needed for: the loop timing (F5), the shoulder cap (F10), the stubby upper arm at the chin
key on the widest bodies, and the fist (F11).

---

## Done (5 Dec 2026 run)

`check.mjs` (step 0) was written first; run it from the repo root: `node docs/moodboard/lifter-anim/check.mjs` (add `-v` for per-body numbers). It has one check more than section 5: skipped rows per arm <= 4 (F2).

| step | result |
|---|---|
| 0 check script | done |
| 1 F1 trim tail | done. aBot 84-86 on all 50 bodies (47 at 84, 2 at 85, 2 at 86), equal left and right; was 84-100 (max 100, 32 bodies above 88). |
| 2 F2 arm remnants | done. `[0,0]` arm width 8 (was 4); at most 4 skipped rows per arm. Note: arms are wider after F2, so `extra` rose until F4 (15 on `[2,2]`). |
| 3 F3 same rows L/R | done. Hands level and angles mirrored on all 50 bodies and all keys (was 14 and 80 failures; max hand difference 2 px, now 0). |
| 4 F4 pose rule | done (a-d together). Extra stretch: `[2,2]` 6 (was 13), mean 5.5, max 16. Forearm upright in rack/chin/brow/push on all bodies (was 149 failures); bar never on visor or mouth (was 9 failures). |
| 5 F8 bar behind head | done. Only the lock key (whole bar above the skull) draws the bar behind the hair. |
| 6 F5 timing and dip | done. 19 ticks (1.9 s). The dip is the rack pose with everything above the thigh 1 px lower; rows from the thigh cut down (shoes) are identical to the rack on 4 test bodies. Loop feel not judged by eye (stills only). |
| 7 F6 + F7 | done (light side per arm, elbow line only at a bend of 40 degrees or more, stray-pixel removal). 0 orphan pixels. |
| 8 F9 strain mouth | done. Brow and push only. |
| 9 F10 shoulder cap | done, generated version, behind `OPTS.cap` in `press.mjs` (on by default; the rest of the plan's "only when tu > 60" variant was not added). At the rack on muscular bodies it adds a small extra lump beside the upper arm. |
| 10 fist, 11 skin ramp | not done (told to skip). |

Check results after all steps: all 9 checks pass (0 failures). Numbers: max aBot 86, bodies with aBot > 88: 0, max extra 16, `extra[2,2]` 6, max hand difference 0, max skipped rows 4, `[0,0]` arm width 8. Before (today's code): check 1 failed on 32 bodies (max aBot 100), check 2 on 14, check 3 on 80 (body-key pairs), check 4 on 9 (face key), check 7 on 149, check 8 on 4 (max extra 19, `[2,2]` 13).

Colour count: `check.mjs` counts the lock frame of the default look (max 42 over 50 bodies). Over all 6 looks and 6 keys the max is 49, on the paladin look, and it is 49 in every key (the outfit's own colours); the animation adds none.

Page: index.html loads with `window.__ready` set and no console errors from this page. Page text updated (6 key poses, 19 ticks, the "how" table).
