# Style mockup on the 360 page: steps for a Sonnet worker

Goal: the owner SEES the style turning live, one drawing at a time. After EVERY step: STOP, report, the owner looks. Do not start the next step yourself.
Read `STYLE.md` first (10 principles). Model: M04 only. Page: `rotate.html` (the live 3D page).
Rules: mockup only. Touch nothing in `lib/`, `test/`, `assets/`. No commit. No npm, no CDN, no downloads. Original art only: do not look up or copy any game's sprites. Do not change `drawn/M04_head.png`, `M04_head_block.png` or their scripts.
All paths are inside the art worktree `.claude/worktrees/agent-aba9a25e1d68018a5/`, folder `docs/moodboard/lifter-3d/`.
Address: `http://localhost:8139/.claude/worktrees/agent-aba9a25e1d68018a5/docs/moodboard/lifter-3d/rotate.html` (server already runs).

The three variants (the same in every step):
- **A, today's ink**: full ink rim, flat fills. For the head this is the existing profile head (`drawn/M04_head.png`), untouched.
- **B, round + coloured edge**: STYLE.md 2, 3, 6, 8. Rounder shapes, ink only on the shadow rim, the lit rim in the part's own dark column, no ink inside.
- **C, B + soft bands**: exactly B's shape and edge (the same texels filled), only the inside changes: STYLE.md 4, 5, 9.

## Step 1: the head, A / B / C, turning (full detail)

### 1.1 Before anything: save today's result

`DUMP0=<scratch>/before node docs/moodboard/lifter-3d/check3d.mjs "<worktree>" M04 curl 0.5 > <scratch>/before.txt` (writes `before_drawn.bin`, `before_block.bin`, `before_gen.bin`: the 0-degree frames). `<scratch>` = your temp folder, not the project.

### 1.2 Draw: `drawn/make_M04_head_style.mjs` -> `drawn/M04_head_B.png` + `.json`, `drawn/M04_head_C.png` + `.json`

- Start from a copy of `drawn/make_M04_head.mjs` (same helpers: `grid`, `put`, `rect`, `rim`, `blk`). One script writes both variants.
- Same atlas and json as `M04_head.json`: 54 x 55 px; `side` 24 x 31 at (0, 0); `back` 30 x 31 at (24, 0); `top` 30 x 24 at (0, 31).
- Side: u 0 = back of the head, u 23 = front (face). The right side is this mirrored by the renderer. Back: as seen from behind. Top: rows = depth back (0) to front (23).
- Rows are fixed by the front art, do not move them: row 0 = top rim, hair rows 1..10, visor rows 11..15 (11 and 15 dark edge 0:1, 12 pale 0:22, 13 bright 0:18, 14 blue 0:11, glint 0:27, hinge pink 0:14 / 0:19), face rows 16..23, neck and collar rows 24..30.
- Codes: skin 1:0..4 (4 lightest), hair 2:0..3 (3 lightest), ink 0:0, visor as above. Nothing else. Skin only in group 1 and hair only in group 2, so the page's switches recolour them.
- **Side shape (B and C)**: rounder than A. Crown: the top corners fall away in steps (about 7, 4, 2, 1 px in). Back of the skull: a curve, widest at rows 6..14, coming in toward the nape. Face plane on u 21..22; the visor (rows 11..15) and the nose (2 rows) reach u 23. Jaw slopes back from the chin to under the ear. Neck 12 to 14 px wide, behind the jaw, not under the whole head.
- **Hair (B and C)**: one mass. It covers rows 1..10 over the whole depth, overhangs the forehead by 1 px, comes down behind the ear to the nape (rows 16..20 at u 0..7, tapering). Clumps of 2 x 2 or more, a light band (2:3) across the crown, a dark lower edge (2:1), no single stray pixels.
- **Face in profile**: ear = a small C at about u 8..13, rows 16..22, drawn in skin tones (1:0 inner curl, no ink). Nose tip lit (1:4 / 1:3), underside 1:1. Mouth 2 to 3 px of 1:1. Cheek accent 2 x 2 of 1:4.
- **Edge (B and C)**: the rim texels of the side and top pictures. Shadow rim = ink 0:0: the bottom row, the back edge below row 10, under the chin, the neck. Lit rim = the dark column of what lies inside it: the top edge and the front (face) edge get 2:0 over hair, 1:0 over skin; the visor's rim stays 0:1. Every lit-rim texel is MARKED: blue channel = 1 in the PNG (see R1). No ink texel anywhere inside the shape.
- **Back picture**: every texel of the front head's shape must be filled (an empty texel there would show the generated back). So no rounding of the back's outline in this step. Hair mass over rows 1..15 and tapering to the nape at row 19, crown light band, strap rows 11..15 with the pink clasp in the middle, ears as 2 px bumps at rows 16..21 in skin tones, neck in shade (1:1, 1:0). Edge: the top rim 2:0 and marked; the rest ink.
- **Top picture**: an ellipse as today (`topMask`), hair codes, the light band toward the front, rim 2:0 and marked.
- **B inside**: flat fills as A (2 skin tones + shade under the jaw, 2 hair tones).
- **C inside**: 3 to 4 bands per material, each at least 2 px wide, curved along the skull and the cheek: lightest on top and toward the face, one band darker toward the back, darkest under the jaw and at the nape. No dither columns (A has them at u 4 and u 15..16: not in C).
- The script takes a 3rd argument like the old one: a magnified check picture (x10) written to your temp folder. Look at it before going on.

### 1.3 Renderer changes for step 1 (in `lifter3d.mjs`; small, and off for A, block and generated)

- **R1, coloured edge mark.** Problem: `outline()` puts ink on every empty pixel that touches a non-ink pixel, so a coloured rim would get a black line outside it and the head would grow 1 px.
  - `loadDrawn`: besides `a`, read the blue channel into `edge` (Uint8Array, 1 = marked) per face.
  - New face constant `EDGE = 5`. In `rasterize`, when a drawn side / top / back texel is marked, write `out.face[pi] = EDGE` (the code stays as drawn). For the back: keep a frame-space `b.backEdge` filled in `buildBoxes` where the drawn back is copied in.
  - `outline()`: a neighbour whose face is `EDGE` does not make ink (treat it like an ink neighbour). `colour()`: `EDGE` counts as `FRONT` for the pink mark.
  - A, block, generated have blue = 0 everywhere, so nothing changes for them.
- **R2, no generated hair side over a drawn head.** Problem: the `hairFront` box draws its generated side over the front half of the drawn hair at 90 degrees (a lump at the forehead). When the head's json has `"hairSides": "drawn"` (put it in B and C only), set `frontOnly = true` on `hairFront` in `buildBoxes`, and in `rasterize` skip the pixel for that box when the face hit is not the front (`axis !== 2`). A keeps today's behaviour.
- Nothing else. In particular NOT R3 (carving): in this step the round shape is exact at 90 / 270 and at 180, and still box-like in between. Say so in the report; the owner decides on step 1b.

### 1.4 The page (`rotate.html`)

- The `head` picker gets two more entries; labels in plain words: "A today (ink edge)" = value `profile`, "B round + coloured edge", "C round + coloured edge + soft bands", then "block", "generated". Selected at load: A.
- `drawnFor`: file name `M04_head` + `''` / `_B` / `_C` / `_block`. Rebuild the boxes on change, as today.
- Add three buttons A / B / C beside the picture that set the same picker, so the owner can flip between variants while he turns. The angle, zoom, skin and hair colour stay as they are when flipping.
- Update the one-line legend. No numbers on the page.

### 1.5 Checks (all must hold before the report)

- `check3d.mjs`: add B and C to the HEAD SIDE TEST loop (labels `B`, `C`, loaded like `drawn`) and to the 0-degree dump list. Run it again with `DUMP0=<scratch>/after`.
  - `HEAD SIDE TEST: PASS`, with PASS lines for drawn, block, generated, B, C at 90 and 270 (face on the hand's side, nape hair on the other).
  - 0 degrees byte-identical: `after_drawn.bin`, `after_block.bin`, `after_gen.bin` equal the `before_` files (`cmp`); `after_B.bin` and `after_C.bin` equal `after_drawn.bin`. The `rest diff` lines equal those in `before.txt`.
- The script prints PASS / FAIL for: only groups 0, 1, 2 used; every code is a real palette cell (alpha > 0) for the skins fair, light, tan, deep, ebony and all 12 hair colours; B and C fill exactly the same texels and have the same marks; no ink texel with filled texels on all 4 sides in B or C; the back picture has no empty texel inside the front head's shape; visor on rows 11..15 in side and back.
- Coloured edge: for each of the 5 skins, skin column 0 is darker than column 1, and hair column 0 darker than column 1 or equal. If not for some row, name it in the report (do not change the palette).
- `git status`: only `lifter3d.mjs`, `rotate.html`, `check3d.mjs` changed and the 5 new files in `drawn/`.
- In the in-app browser (own new tab): no console errors; A / B / C switch while turning; skin and hair colour switches recolour B and C; read state by text / JS; at most 4 small screenshots (B and C at 90 and at 180).

### 1.6 STOP. Report (10 lines at most)

What each variant looks like at 45 / 90 / 180, what is weak, which checks pass, the address. Then wait for the owner.

## Step 1b (only if the owner says the turn between the views still looks like a box): R3, carving

In `rasterize`'s walk, for a box whose json has `"carve": true`: a texel counts as solid only if it is also inside the side picture (depth, row) and the top picture (x, depth); walk with a step short enough in depth too (`STEP / max(side, |dz|)`). The picture to sample: front / back when the ray runs more along the depth, else side. Carving is switched off when the body faces exactly front or back, so 0 degrees stays byte-identical (same check as 1.5). Head B / C only. STOP, report.

## Later steps (in the variant the owner picked; each ends with STOP and a report of 10 lines at most)

2. **Torso: side + back.** Needs R4 once: drawn faces looked up for any part (`layers.drawn[b.id] || layers.drawn[b.kind]`), files `drawn/M04_torso.png` + `.json`. Side 26 wide x 38: chest forward, hollow waist, curved back. Back 52 x 38: shoulder blades, spine. Shown without outfit. STOP.
3. **Arms: side + back** of upper arm, forearm, hand, shoulder cap (left drawn, right mirrored): tapered capsules with their own bands. Look at stand, curl and raise. STOP.
4. **Shorts + legs: side + back** of shorts, thigh, shin. STOP.
5. **Shoes: side + back + top**: a real shoe from the side. STOP.
6. Only after 5: the plan for the rest (eyes for bodies without a visor, hair styles, outfits, the other 49 bodies, the app).

Every step repeats the checks of 1.5: HEAD SIDE TEST passes and 0 degrees is byte-identical to `before_`.
