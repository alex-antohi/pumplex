# Arms trial: M30 and F30 (preview only)

Run: `node docs/moodboard/body-comp/arms/arms.mjs` (from the worktree root). It writes only into this folder: `out/arms.png` (atlas, 160 x 128 cells: rest, raised, torso, arms; row 0 M30, row 1 F30), `out/arms.json` (all numbers), `out/split/` (the parts of today's bodies, made by a patched COPY of `tools/art/lifter_fix.mjs` with M30 and F30 set to split; the real tool and `assets/body/parts/` are untouched). Page: `index.html`.
All numbers are stored px (2 per art px), cell 104 x 128.

## The rule
1. **Torso owns the belly.** Today's shirt edge is kept as it is. Today's arm never covers the shirt (the skin sits beside it), so that edge is already fully visible. The torso is closed by a 1 px ink ring on every empty 4-neighbour of its pixels (hidden under the arm in today's art). Torso ring: 102 px on both bodies (together with the shorts and thigh tops). No pixel of the shirt is invented or moved.
2. **Clean arm**, drawn straight: skin width = today's skin width at the shoulder minus 1 (the inner skin column becomes the arm's inner ink line): M30 9 (today 10), F30 7 (today 8). Gentle taper of 1 px, only on arms 8 wide or more: M30 9 -> 8 at row 49, forearm 8 -> 7 at row 68; F30 stays 7. Hand = forearm width, 9 rows, closed with an ink row (85). Shoulder cap rows 34-38 and the outer edge at the shoulder are today's. Shading: today's profile (lit 3 3, middle 2s, shadow 1 1), cut or stretched in the middle to the width.
3. **Rest pose by row offsets (shear).** The arm turns out about the shoulder pivot (row 39) by the smallest shear at which its inner ink line stays out of the torso on every row (and out of the shorts below). The forearm and hand then hang straight down from the elbow (row 59). So the elbow bends back by the same angle as the shoulder turns out. Left and right are exact mirrors. Where the gap to the torso would be only 1-2 px (a thin slit or a doubled ink line) the arm's inner edge is snapped onto the torso ring (the arm gets 1-2 px wider on its inner side in those rows; the outer edge stays smooth).
4. Head, shorts, legs: today's pixels. Only added: the thighs' top seam (rows 84-85, which today's hand covers) and the thigh outline ring at rows 84-90, outer side, because the narrower hand no longer covers them.

## Numbers
| | M30 | F30 |
|---|---|---|
| shoulder turn | 23.8 degrees (shear 0.442 px per row) | 19.0 degrees (0.344) |
| elbow bend back | 23.8 degrees | 19.0 degrees |
| px differ from today | **888** | **640** |
| ...rows 34-45 / 46-58 / 59-75 / 76-86 | 130 / 160 / 334 / 262 | 114 / 136 / 210 / 178 |
| arm pixels on a torso pixel | 0 | 1 (74,73: today's right shorts edge is 1 px off the mirror) |
| torso edge not mirrored in today's art (rows) | 6 | 3 |

The differences are mostly the arm itself moving: the arms hang 1-4 px further out and are narrower below the belly (today the hand is about 14 wide on M30 and 13 on F30 (split check P8) and fills the hip; the clean arm is 7-9 skin), plus the new inner ink line.

## What would change to run it on all heavy bodies (fat 2-4)
- Run the split on them (`split: true` in `tools/art/lifter_fixes.mjs`, Step 1 batches) and loop `run()` over the keys. Everything is measured per body: torso edge, shorts edge, skin width, shading profile, cap rows. Nothing is M30 or F30 specific.
- Fat 2 and 4, and muscle 1-4: the arm outer edge in today's art may not hug the belly the same way; the rule would still work but the angle gets smaller (fat 2) or the belly is wider than the hip by more (fat 4, the arm would stand out further). The M40 slit between hand and shorts is not handled.
- The hand wider than the forearm (W5) and tick marks (W4) vanish by construction: the clean arm replaces them.
- Hair, beard and outfit layers: the outfits (cut from the body edges) need the new arm silhouette; not checked here.

## Guesses and open points
- **What "the belly" is.** I took it as today's shirt edge (the visible edge), not the arm's outer edge. If the owner meant a wider belly that continues under today's arm out to the arm's outer edge, the torso would need a different, wider continuation (and the arm would sit even further out). Not tried.
- **Forearm hangs straight down** (elbow bent back by the same angle). This was my choice: continuing the shoulder angle would put the hand 15 px out. It leaves a 3-4 px gap between the hand and the hips on M30 (background shows, the shorts have their own ink line there).
- **Asymmetry of today's torso** (6 rows on M30, 3 on F30, by 1 px): the arm uses the wider side on both sides, so the arms are exact mirrors; on the narrower side a 1-2 row double ink line shows.
- **Shoulder rows 34-36:** the arm's inner edge is pulled in by up to 2 px there because today's right shoulder is narrower than the left; the cap is slightly smaller than today's.
- **Shoulder gap when raised: not really closed.** Only a round cap of the arm (radius 6, rows 34-44) is kept at the shoulder behind the raised arm. Straight shirt corner and arm base meet at a hard line; no deltoid shape. On F30 the wide thigh top shows as small flags at rows 84-86 when the arm is not covering it (the thigh top was under the hand in today's art). That seam would need a proper hip fix (Step 2).
- Torso part alone has little ink "ears" at the top corners (rows 33-34): today's art ink that belongs to the shoulder; left as it is.
- Shading: the arm's top highlights (cap rows) are today's; the hand has no knuckle or crease detail (today's has none either, only a 1 px lighter patch).
- The skin colour on the page is palette row 3 ("light"), from `grid/today/palette.png`.

---
# Round 2: the four fixes (owner: "fix them")
Before-fix pictures are kept in `out/arms_before.png` / `out/arms_before.json` and shown on the page next to the new (b) and (d).

| | M30 | F30 |
|---|---|---|
| px differ from today, before fixes | 888 | 640 |
| px differ from today, now | **685** (130 / 151 / 245 / 157 by rows 34-45 / 46-58 / 59-75 / 76-86) | **623** (115 / 136 / 171 / 198) |
| shoulder turn (unchanged) | 22.6 degrees | 19.0 degrees |
| arm pixels on the torso | 0 | 0 |
| shorts hem widened | no (thigh edge x 29 = shorts edge 29, nothing sticks out) | 6 px a side over the last 12 rows (edge 32 -> 26), 36 px added |

1. **Forearm follows the belly.** Upper arm as before. The forearm starts plumb at the elbow (so the elbow still bends back by the shoulder angle, 22.6 / 19.0 degrees), then each row it may turn in by 1 px per 2 rows, never past the torso / shorts edge. It therefore touches the belly, slides along it and ends against the shorts edge: no background gap beside the shorts. The hand ends at row 85 as today. A straight rigid forearm cannot do this (the belly does not let it move in before row 65), so the forearm is a polyline, not a single shear. On F30 the hand follows the widened hem outwards by 3 px at the end (the arm may not overlap the hem).
2. **Mirror.** Torso (rows 34-67) and shorts (68-83) are made exactly symmetric: one side's edge becomes the mirror of the other (the shirt shape only; each side keeps its own shading colours, new pixels copy the edge pixel of the row). Both choices change the same number of pixels (torso 8 on M30, 5 on F30; shorts 13 and 1), a tie, so I kept the LEFT side (the arm cap rows were drawn from the left, and the left is the side the earlier version measured from). Result: 0 torso asymmetry rows, no doubled ink lines, no stray F30 arm pixel.
3. **Raised shoulder.** A skin disc of radius (arm skin width + 2) / 2 at the shoulder pivot; only its torso half is used. Its edge is a closed 1 px ink outline; its shading continues the arm's bands; the arm base is cut to the same round shape. Arm and shirt now meet in a rounded joint. It is a plain dome, not a drawn deltoid (no extra highlight).
4. **Shorts vs thighs.** The hem (last 12 rows, 72-83) flares linearly so its last row starts where the thigh's outer skin starts (rows 84-87), each new pixel copying the shorts' own edge pixel of that row (so outline and shading follow today's shorts, including the darker hem band). Thighs are not trimmed. Checked on M30: the thigh edge and the shorts edge are already equal (29), so nothing is added there. 12 rows are my choice: 6 rows looked like a skirt.

Still unsure: the F30 hem now flares noticeably (6 px a side), which also changes the look of the leg-to-shorts line; a hand-drawn smaller flare plus a thigh trim would be gentler, but thighs must not be trimmed per the brief. The right/left tie in fix 2 is arbitrary.
