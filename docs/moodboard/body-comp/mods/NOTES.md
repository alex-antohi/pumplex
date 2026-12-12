# Body mods trial: M30 and F30 (preview only)

Files: `mods.mjs` (the rule and the run), `gen.mjs` (copy of tools/art/lifter_bodies.mjs, see below), `mods.png` (2 cells, M30 then F30, 104 x 128 each, index colours, same encoding as the atlas), `mods.json` (all measures), `index.html` (page).
Run: `node docs/moodboard/body-comp/mods/mods.mjs` from the worktree root. It writes only into this folder.

## What was measured (stored px at 2x; art px = stored / 2)
Per row 32-67 the shirt's left edge (first shirt-colour pixel; if an ink pixel with empty space before it sits right before that, the ink pixel), the arm's inner edge (last drawn pixel left of the shirt edge), and the arm's outer edge.

| | TODAY | NEW | NEW + MODS |
|---|---|---|---|
| M30 belly (widest torso row 46-67) | 27 art (54) | 24 (48) | 27 (54) |
| M30 chest, rows 36-44 | 19 (38) | 23 (46) | 19 (38) |
| M30 shoulders (outer arm to outer arm, rows 34-44) | 30 (60) | 35 (70) | 31 (62) |
| F30 belly | 23 (46) | 20 (40) | 23 (46) |
| F30 chest | 17 (34) | 19 (38) | 17 (34) |
| F30 shoulders | 26 (52) | 31 (62) | 29 (58) |

Shape of TODAY's M30: the shirt edge is x 33 (rows 34-46), then moves out to x 25 by row 58 and stays (belly), so the torso is narrow on top and wide at the belly. TODAY's arm is the same width but hangs diagonally: its inner edge follows the shirt (x 32 at the shoulder, x 25 at the belly), gap 0 all the way. NEW's torso edge is x 29 (rows 35-58) then 28, and its arm hangs straight (inner edge x 28 down to row 58). So NEW is wider at the chest and shoulders and narrower at the belly.

## The rule (`modBody(sex, f, m, todayCell, opt)` in mods.mjs)
1. Torso: the shirt edge per row (rows 32-67) is taken from TODAY's cell of the same body (opt.belly = [row0, row1] limits the rows). One-row nicks are removed as in the generator.
2. Arms: the generator builds the arm parts as always (NEW parts). Then each row's arm gets a sideways shift so its inner edge is TODAY's inner edge, but never inside the shirt (gap 0 at least). Shift changes at most 1 px per row and has no one-row nicks, so the arm leans out over the belly like TODAY's. The shift is applied to the arm parts when they are put together (mirrored on the right), rows 33-67; below the shirt the arm is as NEW, the shift fades back to 0 over the next rows.
3. Everything else runs as in the generator: head, neck, legs, shorts, detail lines (mapped onto the new edge list), outline, gap rule (it moved 2 edge rows on M30, 1 on F30), short-slit closing, nick repair on the arm outline (3 rows each), mirror symmetry. Checks on both cells: mirror true, head mirror true, closed outline, 0 one-pixel slits, 0 nicks, 0 gap-rule violations.

`gen.mjs` is a copy because the original builds all 50 and writes files at import time. Changes in the copy: `buildBody(..., mods)` hook, `armBx(row)` (per-row arm x), `repairNicks()` run again after the shift, `render` adds the per-row shift to arm parts, exports. With `mods = null` it makes the same cells as assets/body/parts (M30: identical to assets/body/lifter; F30 differs in 7 px from assets/body/lifter, which was touched after the generator ran).

## Things that look different or off
- Shoulders: MODS is 2 art px wider than TODAY on M30 and 3 on F30. Reason: the NEW arm parts are wider than TODAY's arms (the inner edge is matched, the outer edge is not). To go narrower the arm parts would have to be narrower, which was not allowed here.
- Belly detail lines (belly curve, navel) follow the wider torso by the generator's ratio rule, fine on both cells.
- The paladin outfit layer is drawn for the NEW body, so it does not fit NEW + MODS exactly (stated on the page).
- The page draws all stored pixels. bodies-50.html samples only even pixels (x*2, y*2), so odd-pixel edges seen here may not show there.

## Running it on all 50 (recommendation only)
Difference TODAY minus NEW in belly width, art px (rows muscle 0..4, columns fat 0..4):
- Male: m0 `2 -1 0 3 4`, m1 `2 0 -2 -1 3`, m2 `2 1 -2 -3 2`, m3 `2 1 0 -2 0`, m4 `2 1 0 0 -1`
- Female: m0 `-1 1 3 3 5`, m1 `0 0 1 1 4`, m2 `2 -1 0 0 3`, m3 `4 0 1 1 -1`, m4 `5 5 1 2 0`

Difference NEW minus TODAY in shoulder width (positive = NEW wider):
- Male: m0 `2 2 3 5 7`, m1 `1 2 3 5 4`, m2 `1 2 2 1 2`, m3 `3 1 0 0 0`, m4 `2 1 0 0 -2`
- Female: m0 `3 4 4 5 6`, m1 `2 3 3 4 4`, m2 `0 1 1 1 0`, m3 `0 0 -1 -3 -3`, m4 `-1 -2 -4 -5 -5`

Recommendation:
- Belly rule: fat 3 and 4 (belly 2-5 px wider in TODAY for muscle 0-2). On fat 2 the difference is 0 to 3 for females at muscle 0 but 0 to -2 for males, so fat 2 is a coin flip; start with fat 3+ and look at fat 2 females on their own. At muscle 3-4 the NEW belly is as wide or wider already (fat 4, muscle 4: NEW is wider), so limit it to muscle 0-2.
- Shoulder rule: muscle 0 and 1, all fat levels (NEW is 1 to 7 px wider; the gap grows with fat). Muscle 2 is 0 to 3 px, mostly 1 to 2, so I would leave it out at first. Muscle 3-4 must not get it: TODAY is equal or narrower there, and for strong females NEW is narrower than TODAY (the rule would widen them).
- Because the arm lean (step 2) is what makes the wide belly fit, run the two rules together: belly rule without the arm shift would put the belly under the arms at fat 3+.
- Before running on all 50: decide the arm width (narrower NEW arm parts for muscle 0-1 would take away the 2-3 px left over), and the outfit layers will need the same edge list (they are cut from the body edges per cell).
