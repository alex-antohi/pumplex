# Live 3D lifter mockup: build plan (for a Sonnet worker)

State on 9 Dec 2026: the renderer exists and runs in node. The page `rotate.html` does NOT exist yet.
Rules: mockup only. Touch nothing in `lib/`, `test/`, `assets/`. No commit. No npm, no CDN, no downloads.
All paths are inside the art worktree `.claude/worktrees/agent-aba9a25e1d68018a5/`.

## What exists

| file (docs/moodboard/lifter-3d/) | what |
|---|---|
| `lifter3d.mjs` | the whole renderer, pure functions, no DOM. Works. |
| `check3d.mjs` | node check: builds one body, prints the rest difference and ms per frame, writes a strip picture `shot_<body>_<move>.png` into the current folder. Run: `node docs/moodboard/lifter-3d/check3d.mjs "<worktree path with / slashes>" M04 curl 0.45 "{}" 0,90,180,270` (args: body, move, time 0..1, look json e.g. `{"outfit":"paladin","style":"long"}`, angles, `p` = perspective, `m` = mark generated faces) |
| `first_M04_0_45_90_135.png` | the first render (M04, rest, 0 / 45 / 90 / 135 degrees), before the fixes below |
| `PORT.md` | how it maps to Flutter |

## Decisions already made (keep them)

- **Render size**: the index grid, in the app's frame cell: 168 x 144 px (104 x 128 body cell + 32 left/right + 16 top). `FW, FH, OX, OY`. Shown at 2x to 5x with `image-rendering: pixelated`.
- **Box model**: "shaped box". Each part's drawn pixels (shown AND hidden, alpha 255 and 128 of `parts.png`) are pushed back into depth. All textures are `Int16Array(FW*FH)` in frame space, code = group * 256 + column, -1 = empty, 0 = ink.
- **Depths** (`DEPTH`, share of the part's width): head 0.8, torso 0.5, shorts 0.5, upper arm / forearm / hand / cap 0.7, thigh / shin 0.75, shoe 1.3 pushed 0.25 x width to the toes. Pivots from `parts.json`, z = 0.
- **Faces**: front = the drawn part. Back = `makeBack`: the front mirrored inside each row, details removed by the most common code in a 7 x 3 window, ink rim. Side / top / bottom = the first non-ink texel inward from the edge, the same over the whole depth. All except the front are GENERATED placeholders (`face` buffer != `FRONT`; `colour(..., mark=true)` tints them pink).
- **Hair**: `hairFront` = the drawn hair layer, front half of a shell 1 px outside the head. `hairBackGen` = generated: flat hair colour over the back of the head down to where the drawn hair ends. `hairLong` = `hair_long_back.png` as a thin slab behind the head (only style long).
- **Outfits, beard**: painted onto the box that shows at that pixel (`paint` in `buildBoxes`), so they turn with it.
- **Light**: no lighting. Front and back keep their codes. Side/top/bottom: looks up = one step lighter, looks down or to screen right = one step darker. Steps come from `buildShade(pal)`: per palette cell, the nearest cell of the same row to colour x 0.8 / 25 % to white. (Fixes the proof's wash-out: the front never shifts.)
- **Depth test**: z-buffer per pixel on `s - order * LAYER_BIAS * cos(yaw)`; the bias makes the front view stack like the drawn layer order (arms over torso), and fades to nothing at 90 degrees.
- **Outline**: `outline(frame, inner)`: an empty pixel touching a non-ink pixel becomes ink (drawn ink edges stay, nothing doubles). `inner`: ink where two boxes meet with a depth jump > 3.
- **Moves** (`MOVES`): keys over one loop, `{ t, upper: [rx, rz], fore: [rx, rz], hand: [rx, rz] }` in degrees for the screen-left arm, the right arm mirrors. rx = toward the viewer, rz = out to the side. `anglesAt(move, t)` interpolates (smoothstep). Built: stand, curl, raise, front, press. Legs still.
- **Camera**: orthographic; `perspective: true` = eye 300 px away (mild).

## Seen in the first render (honest)

- 0 degrees: reads as today's lifter. 319 px differ from the rest picture (step 1).
- 45 degrees: boxy but readable. The side of the head and the shoe are too dark (step 2). The shoe is a long black brick (step 3).
- 90 degrees: a plank. One column of each part stretched over the depth: stripes, no profile, no nose, no arm shape. This is the view that most needs drawn art.
- 135 / 180: the back is a smoothed front. Acceptable as a placeholder; the visor band shows on the back of the head under the hair line.

## Steps

Do them in order. After each: run the check line, look at the strip picture, then go on.

1. **Rest difference** (`lifter3d.mjs`, `rasterize`). Now 319 px for M04, almost all at the neck: hidden head pixels (alpha 128) win over shown torso pixels. Fix: keep `b.shown` on the box (do not delete it in `buildBoxes`; for hair boxes make it all-ones where tex >= 0), and when the hit texel is not shown add `2 * LAYER_BIAS * facing` to its key. Check: `check3d.mjs ... M04 stand` and `F44 stand` print `rest diff` under 40 with `inner=false`. If `inner=true` adds more than 30, raise the depth jump in `outline` from 3 to 5.
2. **Side shade** (`rasterize`, the light lines). Make the rule a parameter `opt.light`: `'none'` (no shift), `'topbottom'` (top lighter, bottom darker, sides unchanged), `'all'` (as now). Default `'topbottom'`. The page gets a switch with all three (owner picks by looking).
3. **Shoe depth**: `DEPTH.shoe` 1.3 -> 1.0, `SHOE_FORWARD` 0.25 -> 0.15. Look at 90 degrees.
4. **Speed** (`rasterize`). Now about 50 ms per frame cold in node. Remove the per-pixel arrays (`ow`, `dw`, `o`, `d` -> plain numbers), and for orthographic compute `d` once per box. Target: under 8 ms per frame in `check3d.mjs` (it prints `ms/frame`).
5. **The page `rotate.html`** (new, same folder; copy the look of `docs/moodboard/lifter-anim/moves.html`: its `loadImg`, `pix`, `getJson`, the `.bar` style). Module script imports `./lifter3d.mjs`. Paths from the page: `../../../assets/body/lifter/` (palette.png, hair_*.png, face_*.png, outfit_*_{bottom,shoes,top}.png; hair/face cells are 104 x 144 -> `cellTex(img, cx*104, cy*144, 104, 144, OX, 0)`, outfit cells 104 x 128 -> `(…, cy*128, 104, 128, OX, OY)`), `../../../assets/body/parts-new/parts.png`, `parts.json`, `rest.png`. `check3d.mjs` shows the exact loading and the rest composite; copy it.
   - One canvas 168 x 144, CSS size x zoom, background `#e8e0f0`. Rebuild boxes (`buildBoxes`) only when body or look changes; render only when something changed.
   - Loop: `requestAnimationFrame`; stepped mode = move time and auto-spin angle rounded down to 1/12 s ticks; smooth = every frame.
   - Controls: drag left/right on the canvas turns (pointer events, 1 degree per CSS px, wraps 0..359); angle slider; auto-spin checkbox; play/pause; move picker (`MOVES`); body picker (all 50 keys of `parts.json` bodies, M04 first, F44 second); skin (fair, light, tan, deep, ebony), hair style, hair colour, beard, outfit, zoom (2, 3, 4, 5); outline on/off; lines between parts on/off; perspective on/off; smooth/stepped; light rule (step 2); "mark generated faces" (pink = placeholder, needs drawn art); "show today's rest picture" (second canvas beside, the rest composite); "numbers" (off by default: ms per frame, px that differ from rest at 0 degrees in the stand pose).
   - No numbers or stats visible unless "numbers" is ticked. One short plain line of text above the picture, a one-line legend for the pink mark.
   - Address: `http://localhost:8139/.claude/worktrees/agent-aba9a25e1d68018a5/docs/moodboard/lifter-3d/rotate.html` (server already runs).
6. **Check in the in-app browser** (own new tab): no console errors; drag turns; play runs; each move; M04 and F44; one outfit and style long. Read state by text/JS, at most 4 small screenshots (0, 90, 180, 270 degrees).
7. **Report** (15 lines at most): what each angle looks like, what is ugly, generated vs needs drawing, the address, the next step. Update the "expected cost" line in `PORT.md` with the measured ms.

## Not to do

No gear (bar, dumbbells), no legs moving, no app code, no new art. If a step fails twice, stop and report.
