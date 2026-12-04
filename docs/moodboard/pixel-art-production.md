# PUMPLEX pixel art production: how to make many variants with little drawing (proposal)

Date: 4 Dec 2026, reworked the same day after the owner's answers (D167–D170). Status: proposal, nothing built.
`docs/decisions.md` wins.

Written from a pixel art production view. It **adds to** three earlier proposals and does not replace them:
`art-engine-debate.md` (verdict: a narrow engine plus hand-editable sources), `art-kit-proposal.md` (sockets,
recipes, catalog) and `animation-pipeline.md` (the rig). Those cover *what the engine does*. This file covers
*how the art is made, stored and moved*: the source format, the colour system, where the drawing comes from,
lifter and area animation, cosmetic rewards and icons.

## 0. The owner's answers (4 Dec 2026)

| # | answer | decision | what it changes here |
|---|---|---|---|
| Q1 | All art comes from agents, or from free art online that may be used and is revamped to the app's style. | D167 | No paid tools, no hired artist. Section 3 (sources) is built for agents; section 4 is a revamp pipeline for free art. |
| Q2 | Areas do not change with time of day or seasons. | D168 | No time, season or weather variants. Areas still move inside (loops, particles, colour cycling). |
| Q3 | The lifter has animations. | D169 | Idle motion and lifts are in scope (section 5). |
| Q4 | Cosmetics are discussed as rewards. | D170 | The system plans for cosmetic rewards (section 7). **D38 still holds** (no items, no unlocks, nothing on the character) until the owner changes it. |

Fixed points it also respects: Flutter with no new packages without the owner's OK (D26), whole-number scale and
nearest neighbour, the 52 × 64 body cell (104 × 128 at 2x), 175 × 150 area scenes, 5 heights by row cut (D64),
no sound (D41), reduced motion.

## 1. The rule: multiply, don't draw

Every variant should come from one of four **multipliers**. New drawing is only for new *shapes*.

| multiplier | what it gives | cost of one more |
|---|---|---|
| **Palette rows** | skin, hair, cloth colourways, class tints, zone colours, cosmetic tiers | 1 row of colours |
| **Layers (paper doll)** | hair, beard, clothes, accessories, props on any body | 1 small sprite |
| **Kits + recipes** | areas from shared pieces, icons and badges from shared parts | 1 JSON |
| **Code motion** | bob, blink, breathe, parallax, particles, colour cycling | 0 art |

Example of what this gives for the lifter: 8 skins × 10 hair colours × 12 hair styles × 6 beards × 20 tops ×
12 colourways × 15 bottoms × 30 accessories is far over a billion looks, from about 120 small drawings plus a
palette file. For an agent-only team (D167) this matters most: agents are good at systems and repetition, so the
art should be few originals and many rules.

## 2. Solution 1: one colour system for everything (palette-index shader)

The most useful single piece. It makes colour variants **and** a class of animation free.

### How it works

1. Every source sprite is drawn with **index colours**, not final colours. Each pixel says *which ramp* and *which
   tone*: "cloth ramp A, tone 3". In the PNG: red channel = ramp slot, green channel = tone (0-4), alpha as usual.
2. The app holds one small **palette texture**: each row is one ramp of 5 tones (`skin_03`, `hair_red`,
   `cloth_pink`, `metal_gold`, `rustbelt_sky`). 300 ramps fit in a 5 × 300 PNG under 3 KB.
3. A **per-sprite mapping** says which ramp each slot uses: "slot A → cloth_lime, slot B → metal_gold".
4. One Flutter fragment shader (`FragmentProgram`, part of Flutter, no package) reads the index pixel, looks up the
   mapping and the palette row, and writes the final colour. It samples at texel centres, so colours never blend.

### What it gives

- **Lifter looks:** skin, hair, beard and every clothing colourway are rows. A red shirt and a lime shirt are one
  drawing. The per-look body sheets (`body_<skin>_<hair>.png`) go away.
- **Zone colours** on move cards (D166): the top's slot maps to the zone's ramp.
- **Cosmetic tiers** (section 7): a common, rare and legendary version of one item are three rows.
- **Free art in our colours** (section 4): imported art is snapped into index colours once, then it obeys the same
  palette as everything else.
- **Colour cycling** (section 6): shifting the tone index over time makes water flow and neon pulse, no frames.
- **Flash, silhouette, lock:** all slots to "white" for 1 frame on a hit; to "ink" for a locked cosmetic.

### Rules that keep it clean

- **5 tones per ramp** everywhere (shadow 2, shadow 1, base, light, highlight), as the HD art does. Shared slots:
  `ink`, `skin`, `hair`, `cloth_a`, `cloth_b`, `metal`, `accent`, `fx`. At most 4 remappable slots per sprite.
- **Hue-shifted ramps:** shadows cooler and more saturated, lights warmer. This one habit is what separates pixel
  art from "programmer art", and it is a rule an agent can follow exactly.
- Every new ramp passes a contrast check against the dark grounds of `palette.json`.
- A **palette board** shows every ramp on the reference lifter and on each area ground.

## 3. Solution 2: source files made for agents

D167 makes agents the main artists. Agents cannot use a pixel editor, so the source format must be plain files
an agent can read, write and check, and that git can show as changes.

### The source format (the truth)

A folder per sprite, plain files only:

```
art/sources/hair/mohawk/
  sprite.json      size, pivot, slot mapping, layer order, animation tags and frame times, sockets, licence
  front.png        index-colour layer (a strip when animated: one frame after the other)
  back.png
  hat.png          what is left when a hat covers it
  front.px         optional: the same layer as a text pixel grid
```

- `sprite.json` holds the **tags** (animation names, frame ranges, times), **sockets** (named points with a pivot:
  hand, head, hairline) and **hit boxes**, written by hand, so the engine never guesses them from pixels.
- **Text pixel grids** (`.px`): one letter per slot and a digit per tone, one line per pixel row. Agents write
  small sprites (icons, accessories, hair, under about 48 × 48) this way, because a grid is easy to reason about
  and to edit by row. The engine turns `.px` into the PNG; the PNG ships.
- `licence` in `sprite.json` is `own` for agent-made art, or the source, author and licence for free art.

### How an agent draws well (no human artist)

Agent art fails in known ways: even curves, pillow shading, outlines everywhere, no clusters. Turn the craft into
rules and checks the agent must pass:

1. **Templates**, not blank grids: a reference head, torso, hand and foot per body group; an icon keyline per size;
   a kit tile with its edges. The agent starts from the template.
2. **A style guide in rules:** light from the top left; selective outline (ink only on the outside and on shape
   breaks, inside lines in the darker tone); clusters of at least 2 px; no single stray pixels; no "jaggies"
   (stairs of uneven steps in a line); dither only in skies and big gradients.
3. **Free art as a reference** (section 4): before drawing a new kind of thing, the agent studies a free piece of
   the same kind for cluster shapes and proportions, then draws its own.
4. **Machine checks** (`check.mjs`): only palette colours, outline closed, no orphan pixels, no forbidden tone
   pairs side by side, silhouette readable at real size, fits its cell or socket.
5. **The review board** (contact sheet at 1x and 3x on the app's grounds) and the **blind test** stay the gate: a
   second agent compares new against old without knowing which is which. The owner looks at the board on the phone.

### The owner's door (free tools, optional)

The owner can open the PNGs in a free editor (Pixelorama, LibreSprite, or Piskel in a browser) to fix a pixel.
The index colours look odd there, so the engine writes a `palette-index.gpl` and a preview PNG in final colours
next to each sprite. Nothing in the pipeline needs an editor.

## 4. Solution 3: free art, revamped to the PUMPLEX look

D167 allows free online art if it may be used and is revamped to match. A repeatable pipeline, so imported art
looks like ours and stays legal:

### Licence gate (first, always)

| licence | use? | what to do |
|---|---|---|
| CC0, public domain | yes | record the source anyway |
| CC-BY | yes | credit the author in `assets/CREDITS.md` and in the app's about screen |
| CC-BY-SA | avoid | the share-alike can reach the whole app; ask the owner first |
| "free for commercial use" custom licences | read each one | many forbid re-selling assets, some forbid AI or code-made projects (Mana Seed), some forbid redistribution in open repos |
| NC (non-commercial), no licence stated, "free to download" | no | not usable if the app is ever sold or shows ads |

`art/sources/**/sprite.json` must carry `licence`, `source` (URL) and `author`. `check.mjs` fails the build on a
missing or unknown licence, and writes `assets/CREDITS.md` from the sources. The finds on
`free-pixel-art/index.html` go through this gate before any use.

### The revamp steps (the engine does most of them)

1. **Cut** the piece out of its sheet; keep only what is needed.
2. **Rescale** to our grid with whole-number steps only (never 1.5x); if it does not fit, redraw at our size using
   the original as a reference.
3. **Palette snap** into index colours: each colour goes to the nearest tone of the nearest ramp, then an automatic
   fix pass merges stray tones into clusters.
4. **Re-outline** with our ink, selective outline rules; **re-light** from the top left with our rim light.
5. **Proportion pass** to our style: chunky, thick limbs, big heads (the lifter's look), neon accents.
6. **Board check** next to our own art: if a piece still looks foreign, it becomes a reference only.

Good uses: effects (sparks, smoke, dust), small props, area kit pieces, item ideas for cosmetics. Weak use: the
lifter itself (no free pack matches the front view with fat and muscle sliders), so the lifter stays agent-made.

## 5. Solution 4: lifter animation (D169)

Pixel animation reads through **timing and holds**, not frame count. Stack cheap motion; draw frames only where
nothing else works.

| motion | how | art cost |
|---|---|---|
| **idle breathing** | the torso rows rise 1 px on a 1.2 s cycle; head and arms follow their part | 0 (code, on the rig's parts) |
| **blink** | eye layer swaps to a closed frame for 120 ms every 3-6 s, at random | 1 tiny frame per eye style |
| **look around** | pupils move 1 px left or right now and then during idle | 0 |
| **secondary motion** | hair and belly rows lag the torso by 1 frame; a cape or towel swings 1 px | 0 |
| **idle fidgets** | every 10-20 s one short action: roll the shoulders, stretch an arm, wipe the brow, chalk the hands | 1 pose JSON each (rig) |
| **strain face** | head swap on the hardest frame of a rep | 1 frame per face style |
| **the lifts** | the rig's key poses (`animation-pipeline.md`, route B), 4-7 poses per motion family, held keys, "down slow, up fast" | 1 pose JSON per family |
| **props** | bar, dumbbell, kettlebell at the hand sockets; the bar bends 1 px on heavy sets | 1 sprite per tool |
| **set logged** | a small nod or fist pump with squash and stretch (1 px), and the area's burst | 1 pose JSON |
| **level up** | a jump with a 1-frame stretch, confetti particles | 1 pose JSON |
| **sweat, breath puff** | fx sprites at the head socket | 3-4 frames shared by all |

How it is built:

- **The rig** from `animation-pipeline.md` (route B) does the posed motion: body parts cut by masks, rotated with
  RotSprite, outlined again. Every layer (hair, clothes, accessories, cosmetics) is cut by the same parts and moves
  with them, so every cosmetic animates with no extra drawing.
- **Code motion** (breathing, blink, lag, squash) runs in the app on the parts, in **whole art pixels**, on one
  shared clock (one `Ticker` for the scene), so lifter, area and particles step together and never shimmer.
- **Reduced motion:** idle motion and fidgets stop; lifts and feedback show only their key pose.
- **Pose library:** poses are JSON files any agent can write. A new fidget or celebration is a JSON, never new code.

## 6. Solution 5: areas that move but always look the same (D168)

No time, season or weather variants. Areas stay one fixed look and get life from motion inside the scene:

| technique | good for | art cost |
|---|---|---|
| **Colour cycling**: a band of pixels uses tones 0-4 in order; the shader rotates the tone index each tick | water, waterfall, neon signs, arcade lights, lava, heat shimmer, snow glitter, conveyor belts | 0 frames: draw the band once as a tone gradient |
| **Parallax**: 2-4 background layers slide at different speeds, in whole pixels, on world transitions (D23) and a slow idle drift | sky, clouds, mountains, sea | split the background into layers |
| **Ambient loops**: props with 3-6 frames on their own timers | flag, torch, palm, blinking sign, gull, steam pipe | 1 short strip per prop, shared within a kit |
| **Particles in code**: pixel squares or 2-4 frame sprites with simple rules | dust, snow, bubbles, sparks, leaves | 0-4 frames per kind, shared by all areas |
| **Reactive props**: the area object (`object_idle/tap/hit`) and bursts, as today | feedback on a logged set | as today |
| **Dither dissolve** for transitions: a 4 × 4 Bayer pattern reveals the next scene | the "one screen" feel of D23 | 0 frames |

A 4-layer area with colour cycling, two ambient loops and one particle kind looks alive with about **10 drawn
frames**. All of it stops or slows under reduced motion.

**New areas** come from kits plus a recipe (`art-kit-proposal.md` section 4), with one addition: **seeded layout**.
A recipe may say `"props": { "pick": 4, "from": ["crate", "tire", "drum", "sign"], "zone": [20, 100, 150, 120],
"seed": 7 }`. The board shows 6 seeds side by side; the agent or owner keeps one, and it is baked, so every user
sees the same area. A biome kit is about 5 back pieces, 1 floor tile with edges, 4-6 props, 2 ambient loops and 1
object with idle, tap and hit frames. Free kits (section 4) are the fastest seed for a new biome.

## 7. Solution 6: cosmetics as rewards (D170)

What the art system needs so cosmetics can become rewards, without deciding the reward rules (D38 still holds;
D110 mark colours are today's only reward of this kind).

### Kinds of cosmetics, cheapest first

| kind | made by | art cost per item | fits D38 today? |
|---|---|---|---|
| **colourways** of existing items (a gold tank top, a neon headband) | a palette row | 0 drawing | depends: it is on the character |
| **mark colours and mark styles** (D110 and more) | a palette row or a small mark sprite | 0-1 drawing | yes, like D110 |
| **area extras**: a banner, a trophy, a pet beside the lifter, a special burst | a sprite or particle preset | small | likely, nothing on the character |
| **name plates, frames, titles** on the profile and cards | 9-slice frame + palette row | small | yes |
| **hair, beard styles** | paper-doll layer | small | no, on the character |
| **accessories**: caps, headbands, glasses, wraps, belts, chains, capes | paper-doll layer at a socket | small | no |
| **clothes**: tops, bottoms, shoes, class outfit variants | recipe + detail sprites | medium | no |
| **animation cosmetics**: a victory pose, an idle fidget, a burst style | a pose JSON or particle preset | small | depends |

If D38 stays, the first rows already make a real reward track. If D38 is lifted, the paper-doll layers are ready.

### What the art system adds for rewards

- **Catalog fields** in `catalog.json` for each cosmetic: `id`, `kind`, `slot`, `tier` (common, rare, epic,
  legendary), `source` (level, bounty board, new game+, class, event), `set` (items that belong together), name key.
  The reward rules can then point at items without art changes.
- **Tiers by palette:** each tier has its own ramp family (common: muted cloth; rare: sky; epic: violet; legendary:
  gold with a colour-cycled shine band). One drawing, up to 4 tiers.
- **Themed sets** per class and per area: a Rustbelt set, a Frostbite set, a Cablemancer set. Sets reuse the area's
  kit palette and motifs, so they feel earned in that place.
- **Locked look:** a locked item shows as an ink silhouette with a lock, by the shader, so no extra art.
- **Reveal art:** a reward card with the item on a light burst, the tier ring and a 6-frame shine sweep. One
  template for every reward; the item is placed at its socket on a preview lifter.
- **Preview on your own lifter:** the creator draws a cosmetic on the user's lifter in an idle loop (section 5),
  because a cosmetic sells itself in motion.
- **Animated cosmetics** cost almost nothing: all layers follow the rig, and a legendary item can carry a
  colour-cycled band or a 1-particle trail.

### Size and pace

About 1 KB per placed item (hair, accessory), about 25-30 KB per fitted clothing item (50 bodies), 0 KB for a
colourway. A track of 100 cosmetics stays under 2 MB. An agent can make a placed item plus its 4 tiers in one
session, which keeps a reward track fed.

## 8. Solution 7: an icon system, not single icons

About 60 icons, 23 move pictures and 13 tool pictures today, plus badges, reward icons and cosmetic thumbnails.

### Grid and craft rules

- **Fixed sizes** at the base grid: 16 × 16 (inline, lists), 24 × 24 (buttons, move tiles; D166 shows them at
  48 dp), 32 × 32 (rewards, cards). Never scale one icon to another size: each size is its own drawing or its own
  icon-pass output.
- **One keyline template per size**: safe area, circle, square and tall-shape limits, light from the top left, 1 px
  ink outline, 1 px drop shadow down-right. Every icon is drawn on the template, so they share weight and size.
- **Two to three tones per shape at 16 px**, the full 5-tone ramp only from 32 px.
- **Silhouette test**: every icon must read as solid ink at its real size; the board shows both versions.

### Icons from parts

```
badge     = frame (round, shield, star) + plate (tier row) + symbol (move, tool, number) + ribbon (optional)
cosmetic  = item sprite on a preview socket + tier ring + tier row
move card = lifter key pose + tool + zone colour (art-kit-proposal.md section 5) + icon pass
```

`badges.json` lists combinations; the engine writes PNGs at 1x, 2x and 3x into `assets/icons/`, `2.0x/` and
`3.0x/` as `assets/ART.md` asks. 10 frames × 4 tiers × 23 symbols is 920 badges from 33 drawings (the tiers are palette rows). Cosmetic
thumbnails are made from the item itself, so a new cosmetic needs no separate icon.

### Interface pixel art

- **9-slice frames** for panels, buttons, cards and name plates: one 12 × 12 drawing per style, corners fixed,
  edges repeat. Flutter's `centerSlice` on an image does it with no package.
- A **pixel font** for numbers in the scene (reps, weights, levels), a sprite sheet of fixed-width digits. App text
  keeps the current fonts.

## 9. In the app (Flutter, no new packages)

- **Draw:** `Canvas.drawAtlas` draws many sprites from one atlas image in one call (lifter layers, particles,
  props). `FilterQuality.none` everywhere; positions rounded to whole art pixels, then scaled by a whole number.
- **Colour:** one `FragmentProgram` shader with the palette texture and the slot mapping as inputs (section 2),
  listed under `flutter: shaders:` in `pubspec.yaml`; Flutter compiles it for Android and iOS.
- **Animation:** one scene `Ticker`; frame times, poses and colour cycles come from `anim.json`.
- **Cache:** the user's composed lifter (body + layers + colours) is drawn once into an image per pose frame and
  reused; it redraws only when the look changes.
- **Flame** (a Flutter game package) would give sprites, animation and particles ready-made, but it is a new
  package (D26) and the app does not need a game loop. Not proposed.

## 10. Order of work

Fits around the order in `art-kit-proposal.md`:

1. **Palette-index shader + palette texture** (2 days): one lifter in index colours, 3 skins and 3 shirts by rows,
   one area with a colour-cycled band. Proves the biggest multiplier first.
2. **Source folder format, `.px` grids, templates and checks** (3 days): port 5 icons and the reference body;
   the style rules of section 3 become `check.mjs` checks.
3. **Lifter idle motion** (2 days): breathe, blink, look, secondary lag, reduced motion (D169).
4. **Free art pipeline** (2 days): licence gate, `CREDITS.md`, palette snap and re-outline; test it on 3 finds.
5. **Area motion kit** (3 days): parallax split of one area, colour cycling, 2 particle kinds, dither transition.
6. **Icon templates + badge composer** (2 days).
7. **Rig and lifts** (`animation-pipeline.md` route B), then paper-doll items and cosmetic catalog fields
   (`art-kit-proposal.md`), as far as D38 allows.

## 11. Risks

- **Agent art looks like code.** Fix: templates, the craft rules as checks, free art as references, the blind test.
- **Free art licence trouble.** Fix: the licence gate fails the build; no NC, no unstated licences; credits written
  from the sources.
- **Imported art looks foreign.** Fix: the revamp steps; a piece that still clashes becomes a reference only.
- **Index colours are hard to read in an editor.** Fix: a final-colour preview PNG next to every source.
- **Code motion turns floaty.** Fix: whole-pixel steps, held frames, the timing rules of `animation-pipeline.md`.
- **Many variants, few checked.** Fix: the board shows random samples of new combinations on every build.

## Questions for the owner

- D38 says nothing goes on the character. Should cosmetic rewards include items on the lifter (hair, clothes,
  accessories), or only things around it (mark colours, area extras, name plates, poses)?
- Which comes first in the work: the colour shader and idle animation, or the free art pipeline?
