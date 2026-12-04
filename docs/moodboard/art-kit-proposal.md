# PUMPLEX art kit: one system for lifter looks, areas and move cards (proposal)

Date: 4 Dec 2026. Status: proposal, nothing built or decided. `docs/decisions.md` wins.
Builds on `art-engine-debate.md` (verdict: a narrow engine plus hand-editable sources) and
`animation-pipeline.md` (the rig).

The art it covers:

1. **Lifter customisation:** hair styles, accessories, clothes (plus skins, beards, class outfits).
2. **Areas:** the 5 today and new ones.
3. **Move cards:** the 23 move pictures of MOVE SELECTION (D166) and new moves.

The main requirement: **adding new art must not need new code.** A new hair, shirt, hat, area or move is a few
files and one catalog line.

## 1. Where we are

| art | today | the problem when it grows |
|---|---|---|
| skin, hair colour | a full recoloured body sheet per pair (`assets/body/looks/body_<skin>_<hair>.png`, 520 × 1280) | skins × hair colours files; a third colour adds 3 sheets |
| hair style | none: one style baked into the body | no way to add one without redrawing 50 bodies |
| beard | a sheet per hair colour | same as above |
| clothes | one outfit per class, a full 50-cell sheet (`assets/outfits/<class>.png`) | each new outfit is hand-fitted to 50 bodies |
| accessories | none | no slots, no anchor points |
| areas | separate scripts per area (`tools/art_hd/areas_*`, `objects_*`, `sky_b`) plus fix scripts | each new area is new code |
| move cards | a mockup script (`move-picker/moves/moves.mjs`), pictures drawn with code | a new move or pose is new code |

## 2. The idea in one picture

```
 sources (pixel files, drawn once)      recipes (JSON)            engine (node tools/art/build.mjs)      app
 ───────────────────────────────        ──────────────            ──────────────────────────────────     ────────────────
 body cells, sockets                    catalog.json  ─────────►  fit to 50 bodies × 5 heights   ─────►  assets/art/...
 hair/<id>/front.png back.png           areas/<id>.json           palette snap, outline, rim             catalog.json
 clothes/<id>/*.png                     poses/<family>.json       compose layers, bake sheets            palette shader
 accessories/<slot>/<id>.png                                      contact sheets + checks                creator lists
 props/, area kits/                                                                                      read the catalog
```

Five rules hold it together:

1. **One palette.** `palette.json` holds every ramp (skin, hair, cloth, metal, the neons, each area). The engine
   writes `palette.gpl` from it, so Aseprite draws with exactly our colours.
2. **Index colours.** Sources are drawn in *ramp slots* ("cloth tone 2"), not in fixed colours. The app swaps the
   ramp in a small fragment shader. A red shirt and a lime shirt are **one** drawing.
3. **Sockets.** Every body cell knows its key points: head box, hairline, eyes, neck, shoulders, chest, waist,
   hands, feet. The engine finds them once (`poses.mjs` already finds most of them). Every item is placed by
   sockets, so it fits all 50 bodies and all 5 heights.
4. **Draw once, fit everywhere.** A person or an agent draws an item **on one reference body** (or for a few
   body groups). The engine fits it to the rest. A human fix for one body goes in an override folder and wins.
5. **Catalog, not code.** `catalog.json` lists every item: id, slot, layer, name key, unlock (level or class),
   tags. The app's creator screens build their lists from it, so a new hair shows up after a build, with no Dart change.

## 3. Lifter customisation

### Layer stack (bottom to top)

`back accessories (cape, bag) → hair BACK → body → beard → bottoms → shoes → top → hands (wraps, gloves) →
neck (chain, towel) → face (glasses, visor) → hair FRONT → head (cap, headband, helmet) → held prop`

Each layer is tied to a body **part** (head, torso, arms, legs). When the rig animates the lifter
(`animation-pipeline.md`, route B), every item moves with its part, so customisation and animation work together
for free.

### Hair styles

- **Source:** `sources/hair/<id>/front.png` and `back.png` (the part behind the head), indexed, drawn on the
  reference head. Also `hat.png`: the shape left when a hat covers the top (or the engine cuts it by the hat's mask).
- **Fit:** placed at the hairline socket. The heads differ only a little by body, so a style needs at most **3
  head-width groups** (narrow, regular, wide); the engine picks the group per cell.
- **Colours:** any hair ramp in the palette. A new hair colour is one palette row.
- **Shipped as:** one small PNG per style and group, placed at runtime from the socket table. No 520 × 1280 sheet.

### Clothes

Clothes must follow the body shape (belly, chest, arms), so they are **fitted, not placed**.

- **Source:** a recipe plus small pixel parts:
  ```json
  { "id": "tank_stripe", "slot": "top",
    "covers": { "torso": "to-waist", "sleeves": "none" },
    "material": "cloth", "ramp": "cloth_pink",
    "details": [{ "file": "stripe.png", "socket": "chest", "mode": "repeat-x" }],
    "unlock": { "level": 4 } }
  ```
  `covers` uses the body regions that `characters.mjs` already labels (shirt, shorts, skin, feet). Sleeve and leg
  lengths are a few choices (none, short, long). `details` are small pixel files (stripe, logo, pocket, belt)
  placed at sockets and clipped to the cloth.
- **Fit:** the engine paints the covered regions of every cell with the material ramp, then adds folds and
  shading by fat and muscle (the HD script already shades by row and column), then the details.
- **Hand-drawn pieces** that no recipe can make (a hood, a spiked shoulder of a class outfit) are drawn per body
  group (5 fat steps) and fitted by sockets. The 4 class outfits become recipes plus such pieces.
- **Shipped as:** one baked 50-cell sheet per item (about 25-30 KB), because it follows the body shape.

### Accessories

- **Slots:** head (cap, headband, helmet), face (glasses, visor, mask), neck (chain, towel), wrists (wraps,
  watch), hands (gloves, chalk), waist (lifting belt), feet (shoes), back (cape, bag).
- **Source:** `sources/accessories/<slot>/<id>.png`, indexed, drawn once with its anchor pixel marked. Items that
  must change with width (belt, gloves on big hands) get up to 3 width variants.
- **Fit:** placed at the slot's socket; the belt stretches between the waist sockets by repeating its middle
  column.
- **Rules in the catalog:** what an item hides (a helmet hides hair FRONT and uses its hat shape) and what cannot
  go together.
- **Shipped as:** one small PNG each, placed at runtime.

### Skins and beards

- Skins: palette rows. A new skin tone is one line in `palette.json`.
- Beards: style sources like hair (one per style, at the jaw socket), coloured by the hair ramp.

## 4. Areas

An area is a **recipe** over shared kits, not a script.

```json
{ "id": "rustbelt", "palette": "rustbelt",
  "sky":   { "kind": "gradient", "dither": "bayer4", "stops": ["sky0", "sky2"] },
  "back":  [{ "kit": "wasteland", "piece": "mesa", "x": 10, "y": 40 }, ...],
  "floor": { "kit": "wasteland", "tile": "dust", "edge": "cracks" },
  "object":{ "source": "rustbelt/barrel", "states": ["idle", "tap", "hit"] },
  "fx":    { "kind": "particles", "preset": "dust", "count": 14 },
  "burst": { "preset": "spark", "ramp": "orange" },
  "marks": { "source": "rustbelt/spray", "spots": [[30,120], ...] },
  "lifter":{ "pos": [6, 73] } }
```

- **Kits** are folders of pixel pieces per biome (wasteland, snow, beach, neon city, viking hall): back
  pieces, floor tiles and edges, props. Drawn by hand or agent, reused by many areas.
- **Generators** in the engine for what is better made by rules: sky gradients with dither, floor tiling,
  particles (dust, snow, bubbles, sparks), bursts. Their parameters sit in the recipe.
- **Free variants:** a palette swap gives the same area at dusk, at night or in a season, with no new drawing.
- The current `anim.json` per area (positions, layer stack, lifter spot) becomes the recipe output, so the app code
  for areas does not change.
- **New area:** pick or draw a kit (the most work, 5-15 pieces), write the recipe, pick a palette. The CC0
  backgrounds on the finds page can seed kits after a palette pass.

## 5. Move cards

A move card is **the lifter in the move's key pose, holding the tool, tank top in the zone colour** (D166).
Make it with the same engine instead of a separate script:

- **Pose:** the key pose of the move's motion family, from the same `poses/<family>.json` the animation uses
  (the hardest point of the rep: bottom of the squat, top of the curl). One pose file serves both the card and
  the animation.
- **Body:** a neutral reference body (or, later, **the user's own lifter**, hair and outfit included: a personal
  card set for free).
- **Prop:** the tool sprite (barbell, dumbbell, kettlebell, cable, band, machine handle) at the hand sockets.
- **Colour:** the zone colour by palette swap on the top.
- **Small sizes:** cards show at 24-32 px, where full detail turns to noise. An "icon pass" in the engine keeps
  the silhouette, thickens the outline and drops details; a hand-fixed version in the override folder wins.
- **New move:** one catalog line (`family`, `tool`, `zone`). A move whose pose no family has needs one new pose
  JSON, which the animation gets too.
- **Lying and floor moves** (bench, row, plank, push-up) do not read from the front; the cards can show those in
  a side view drawn by hand per family (about 9 drawings) until a side-view body exists.

## 6. The engine and its files

```
tools/art/
  build.mjs            one command: node tools/art/build.mjs [--only hair] [--board]
  core/                indexed PNG, palette, layers, sockets, outline, rim light, dither, scale2x
  fit/                 hair, clothes, accessories, poses (rig), icon pass
  area/                sky, floor, particles, bursts, recipe runner
  check.mjs            sizes, only palette colours, fits in every cell, layer registration, contrast
  board.mjs            contact sheets: each item on all 50 bodies, areas at 1x and 3x, cards at real size
art/
  palette.json  palette.gpl (written)
  sockets.json  (written from the body cells)
  catalog.json
  sources/body  hair  beards  clothes  accessories  props  kits  areas  poses
  overrides/    hand-fixed outputs that win
```

- **Source format:** indexed PNG at the HD grid (the 104 × 128 cell that ships), so a person edits it in
  Aseprite with `palette.gpl`. Agents may write **text pixel grids** (`.px`: one letter per palette slot), which
  the engine turns into the same PNG. Both edit the same thing; no more art drawn by formulas (`disc`, `rect`)
  in code.
- **Board:** every build writes `docs/moodboard/art-board/index.html`: each new item on all bodies and on every
  area ground, plus the move cards at phone size. The blind test runs on it.
- **Checks:** `check.mjs` fails the build if an item leaves its cell, uses a colour outside the palette, or
  misses a socket. It replaces and extends `tools/app/art_check.mjs`.

## 7. In the app (Flutter)

- `assets/art/catalog.json` drives the creator: hair, clothes and accessory lists, unlocks and names come from
  it, so new items need no Dart change.
- One `LifterPainter` draws the layer stack from the catalog: baked sheets (body, clothes) by cell, small
  sprites (hair, accessories, props) at the sockets of `sockets.json`, height rows as today (D64).
- One palette-swap fragment shader (built into Flutter, no package, D26) for skins, hair, cloth and zone colours.
  The per-look body sheets go away.
- Size: about 30 KB per clothing item, about 1 KB per hair style or accessory, so 100 items stay under 2 MB.

## 8. How to add art later

| to add | files | code | effort |
|---|---|---|---|
| a skin tone or hair colour | 1 row in `palette.json` | none | minutes |
| a hair style | `front.png`, `back.png` (and up to 3 width groups) + 1 catalog line | none | hours |
| a shirt, pants, shoes | a recipe JSON (+ small detail PNGs) + 1 catalog line | none | hours |
| a special piece (hood, armour) | drawings for 5 fat groups + recipe | none | a day |
| an accessory | 1 PNG (up to 3 widths) + 1 catalog line | none | an hour |
| an area variant (night, season) | a palette | none | minutes |
| a new area | a kit (5-15 pieces) + recipe + palette | none | days |
| a move card | 1 catalog line (family, tool, zone) | none | minutes |
| a new pose family | 1 pose JSON (also animates) | none | hours |
| a new kind of thing (a new slot, a new generator) | | **engine code** | days |

Only the last row needs code.

## 9. Order of work

1. **Core** (2-3 days): `tools/art/core`, palette and `palette.gpl`, indexed sources, checks, board. Port
   `lib_px.mjs`; the icon scripts become sources.
2. **Sockets and palette swap** (2 days): `sockets.json` from the body cells; the Flutter shader; drop the
   per-look sheets.
3. **Hair styles and accessories** (3-4 days): placed items first, because they are the simplest and make the
   creator richer at once. 3 hair styles, 4 accessories as the test set.
4. **Clothes recipes** (4-5 days): the 4 class outfits re-made as recipes (they must match today's), then 3 new tops.
5. **Move cards from poses** (3 days): the 14 front-view moves from pose files; the 9 floor and lying moves hand-drawn.
6. **Areas as recipes** (5-7 days): rebuild one area to match today's, then the other four, then one new area to prove it.

## Questions for the owner

- Which comes first: hair styles and accessories, new clothes, new areas, or the move cards?
- Are hair, clothes and accessories **unlocked** by playing (levels, classes), or open from the start?
- Should move cards show a neutral lifter, or the user's own lifter (their hair and outfit)?
- Can the lifter's head look slightly different per body group (3 width groups), or must every hair fit every body
  pixel-perfectly (more drawing)?
