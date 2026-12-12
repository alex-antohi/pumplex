# Art engine debate: should a pixel art generator make the app's new art?

Date: 4 Dec 2026. Exploratory only: nothing here is built or decided. `docs/decisions.md` wins.
Background: `docs/moodboard/animation-pipeline.md` (the animation proposal) and
`docs/moodboard/free-pixel-art/index.html` (free packs found online).

## What "engine" means here

A program that holds the rules of the PUMPLEX look (palette, ramps, outline, rim light, layer order, sizes) and
**makes** art from small inputs: a body, a pose, a tool, an area. The opposite is art **drawn**: one file per picture,
by a person in a pixel editor (Aseprite, LibreSprite, Pixelorama).

## The facts on the table

- **We already make art with code, but it isn't one engine.** `tools/art_hd`, `tools/moodboard` and `tools/app` hold
  62 files and about 8,200 lines. Every picture in `assets/` comes from a script.
- **It is a pile of scripts, not one engine.** Only 4 of the `art_hd` scripts use the shared helpers (`lib_px.mjs`, 113
  lines); others carry their own copy (`icons_fix5.mjs` has its own `Bm` class). There are 7 icon scripts: `icons`,
  `icons_fix`, `icons_fix2`, `icons_fix3`, `icons_fix4a`, `icons_fix4b` and `icons_fix5`; areas have `_fix` scripts too.
- **The churn is high.** 153 commits touched art scripts or art assets since 1 Nov 2026. On 28 Nov alone, icons
  were redrawn in four rounds, and two redraws were dropped because the old ones "read better in the blind test".
- **Agents make the art.** 126 of those 153 commits are co-authored by Claude. An agent cannot hold a pencil in Aseprite:
  for an agent, code (or text) *is* the pencil.
- **The count grows fast where variants multiply.** 50 bodies × 5 heights × skins × hair × 4 outfits, and soon
  animation frames (about 5,750 body frames for 23 moves, see the animation proposal).
- **The count stays small where art is one of a kind.** About 60 icons, 5 area scenes, 23 move icons.

## The four positions

### 1. FOR: build a real engine

> "We already pay for an engine; we just pay for it badly."

- The look lives in one place: palette, 5-tone ramps, the 1-px ink outline, rim light, sizes. Today each script
  re-decides them, so pictures drift apart and need fix passes.
- It is the only way through the variant count: bodies × heights × looks × outfits × animation frames.
  Nobody draws 23,000 frames.
- It fits who does the work: agents write code well and draw badly by hand. One engine with a review board
  (generate → contact sheet → blind test) turns their strength into consistent art.
- New content gets cheap: a new skin tone is one palette row, a new outfit is a layer cut by the same masks,
  a new move is a JSON of joint angles.
- `art_check.mjs` already checks sizes; an engine can also check palette use, outline gaps and contrast.

### 2. AGAINST: draw it by hand

> "Code-drawn art looks like code."

- Today's icons are built from discs, rectangles and lines in code. That gives "programmer art": even curves,
  no hand-placed clusters, no selective outline. The blind test already caught redraws that read worse.
- The quality ceiling of pixel art is a person placing pixels. The art people remember (Celeste, Eastward,
  Hyper Light Drifter) is hand-placed.
- One-of-a-kind art is small: 60 icons and 5 scenes are a few weeks for one pixel artist, or the owner in
  Aseprite, with layers, onion skin and sheet export built in.
- An engine is a second product to build and keep alive. 8,200 lines of art code is already more than many
  screens of the app.

### 3. AGAINST: buy or adopt, then adapt

> "Don't make what you can take."

- CC0 and free-use packs exist for icons, effects, loot and backgrounds (12 CC0 and 13 others on the finds page).
  Recolour them to our palette and ship.
- Paid packs are cheap ($3 to $5) next to days of engine work.
- Weak spots: nothing matches our lifter (front view, fat and muscle sliders), nothing free shows real lifts, and
  mixed packs drift in style. The look stops being ours.

### 4. MIDDLE: a narrow engine for variants, hand-made sources for everything else

> "Generate the multiplication, draw the originals."

- The engine does only the jobs where the count explodes: index colours and palette swap, the layer stack
  (body, beard, outfit, prop), the rig and animation (route B of the animation proposal), height rows, the post
  passes (outline, rim light, palette snap), and checks.
- Originals are **pixel files, not formulas**: a body cell, an icon, an area layer is an indexed PNG (or a text
  pixel grid that a script turns into a PNG). A person can open it in Aseprite; an agent can edit it as a grid of
  palette letters. Both edit the same source; neither writes `disc(12, 9, 4.5)` again.
- An **override folder** lets a hand-fixed frame win over a generated one.
- One review board for everything the engine makes (contact sheet at 1x and 3x on the app's grounds), so the
  blind test is a habit, not a rescue.

## Scorecard

Scores 1 (bad) to 5 (good), my judgement.

| | 1 engine | 2 by hand | 3 adopt | 4 narrow engine |
|---|---|---|---|---|
| Quality ceiling | 3 | **5** | 3 | 4 |
| Same look everywhere | **5** | 3 | 1 | **5** |
| 50 bodies × looks × outfits × frames | **5** | 1 | 1 | **5** |
| Cost of the first result | 2 | 4 | **5** | 3 |
| Cost of each new piece | **5** | 2 | 4 | 4 |
| Agents can do it | **5** | 1 | 3 | 4 |
| Owner or an artist can do it | 1 | **5** | 4 | 4 |
| Upkeep | 2 | 4 | 4 | 3 |
| **Total** | 28 | 25 | 25 | **32** |

## Where they agree

1. The **variant count** (bodies, looks, outfits, frames) can only be met by generating. Even position 2 agrees
   it would not hand-draw 50 bodies per frame.
2. The **current pile of scripts** is the worst of both: code-drawn look *and* no shared engine. Doing nothing
   is not one of the options.
3. **Palette and ramps** must live in one file that every tool reads (`docs/moodboard/palette.json` is the start).
4. A **review board and blind test** stays, whatever makes the art.

## Verdict

**Build the narrow engine (position 4). Do not build a general "draw anything" engine.**

- Yes to the engine for variants and animation: the count makes it the only way, and agents can run it.
- No to more formula-drawn originals: move icons, scene layers and body cells to pixel files (indexed PNG or
  text grids) that a person or an agent edits directly, so the quality ceiling is a hand-placed pixel, not a disc.
- Adopt packs only as references or for small extras (effects, loot) after a palette pass.

## Steps, if the owner agrees

1. **Core (about 2-3 days):** one `tools/art/` module: palette and ramps from `palette.json`, indexed PNG
   read/write, layer stack, outline / rim / palette-snap passes, contact-sheet board. Port `lib_px.mjs` and
   `poses.mjs` into it; the 7 icon scripts become one.
2. **Sources:** export today's icons and body cells as indexed PNG sources once; from then on the scripts read
   them and no longer draw them.
3. **Variants:** palette swap for skins and hair (in the engine, and later as a Flutter shader), then the rig
   for animation (animation proposal, route B).
4. **Checks:** `art_check.mjs` also checks palette use and outline gaps.

## Questions for the owner

- Who should draw originals from now on: agents (text pixel grids), you in Aseprite, or a hired pixel artist?
- Is a hand-drawn look for icons and scenes worth more than speed of new art?
- Are bought or free packs welcome in the app, or must every picture be PUMPLEX-made?
