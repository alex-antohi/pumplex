# Swap the art

Every drawing in the app is one PNG file in `assets/`. The app draws each PNG
into a fixed box in logical art pixels (BoxFit.fill, nearest neighbour). So:

1. Keep the file name and folder.
2. Draw the new PNG at a whole-number multiple of the base size (2x, 3x).
   The base sizes are in `tools/app/art_base_sizes.json`.
3. Use the same multiple for all files of one set (one area, one atlas group).
   Atlases (body, looks, outfits) keep the 5 x 10 cell grid; a cell is
   52 x 64 at 1x, 104 x 128 at 2x.
4. Keep transparent pixels where the old art had them (hit boxes, the
   lifter's feet, the LED window and the mark spots do not move).
5. Run `node tools/app/art_check.mjs`. It fails on a wrong size.
6. Run the app (hot restart). No code change is needed.

The lifter (D209): the app ships `body/lifter/`, paper-doll layers in index
colours: `body.png` (bald), `hair_<style>.png` (+ `hair_long_back.png`),
`face_<facial>.png` and `palette.png` (the colour table: fixed, then one row
per skin, then one per hair colour, then the clothes rows). Hair and face cells
are 52 x 72 at 1x: 8 rows of room above the body cell.
ONE COMMAND rebuilds all of it: `node tools/art/lifter_looks.mjs`. It runs
`tools/art/lifter_bodies.mjs` first (the 50 bodies, 5 fat x 5 muscle x 2 sexes,
made by rules from 8 anchor bodies: the anchors and the details of each are in
`tools/art/lifter_parts.mjs`, the heads, neck, female face and beards in
`tools/art/lifter_heads.mjs`; it fails when a must check fails) into
`body/parts/` (`body.png`, `beard.png`, `palette.png` = the index palette plus
the lips and blush columns, `checks.json`). Then it draws the hair and the beards
on those bodies with the rules of the lifter-looks moodboard
(`tools/art/lifter_looks_draw.mjs`, shared with `docs/moodboard/lifter-looks/`),
writes `body/lifter/`, fails unless the files rebuild the page's drawing, and runs
the clothes tool. `body/index/`, `body/body_atlas.png` and `body/looks/` are only the
source of the heads now (`body/index/` is made by `node tools/art/palette_index.mjs`;
nothing writes there); none of them is shipped, nor is `body/parts/`.
The bodies (D226) are the boxy NEW bodies: the tool ends by copying `assets/body/parts-new/rest.png` to `body/lifter/body.png`
(`tools/art/lifter_fix.mjs --src new --split --hidden` writes `rest.png`; the waist line of F02 F03 F04 F12 is in it, the dark neck is kept,
the pointy neck tick is gone). It is the generated body plus those owner fixes (a few hundred pixels); `palette.png` is 30 x 37.
A new skin or hair colour is one more palette row: add it to SKINS or HAIRS in
`tools/art/lifter_looks_draw.mjs` and to `skinIds` or `hairIds` in
`lib/game/rules.dart` (same order), its look in `lib/game/content.dart` and its
names in `assets/i18n/`, then run the tool. A new style is one more function
in the drawing rules, the same steps.

The clothes (D221) are layers of the same kind: `outfit_<class>_top.png`, `_bottom.png`
and `_shoes.png` (5 x 10 cells of 52 x 64 at 1x, no room above), coloured by the palette rows
of groups 4 top, 5 bottom, 6 shoes and 7 trim. `node tools/art/lifter_outfits.mjs` makes them
from `body/parts/` (the body's shirt, shorts and shoes colours say which piece and tone each
pixel is) and adds the clothes rows to `palette.png`; `lifter_looks.mjs` runs it last. It
fails unless every layer pixel lies on its own piece of the body and every cloth pixel is covered
once, and it WRITES the reference sheets `assets/outfits/<class>.png` (the three pieces coloured
through the palette rows; not shipped): they are an output of this tool now, not of
`tools/art_hd/characters.mjs`, and `test/palette_atlas_test.dart` compares the app's colouring
against them. A new outfit colour is one more palette row per group; a new outfit is one more
entry of OUTFITS in the tool and of `outfitIds` in `lib/game/rules.dart`.

Icons: also put the new PNG in `assets/icons/2.0x/` and `assets/icons/3.0x/`
(the same file in all three), or Flutter shows the old variant on dense screens.

Add a NEW file: add it to `pubspec.yaml` and the code, then run
`node tools/app/art_check.mjs --write`.

Area `sky.png` (175 x 160 base): optional strip above the scene in the area card;
its bottom row continues the top row of `background.png`.
