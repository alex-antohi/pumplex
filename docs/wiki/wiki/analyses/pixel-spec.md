---
title: Pixel art from body engine option M (spec)
date: 2026-12-14
status: ready-for-agent
sources: [../../raw/grill_pixel_2026-12-14.md, ../../raw/grill_2026-12-13.md]
---

# Pixel art from body engine option M

## Problem Statement

The owner now has a body engine (option M: the CC0 MakeHuman base mesh shaped only by MakeHuman's own sliders, arms down, our 17-joint skeleton) that makes realistic grey mannequins for any sex, height, muscle, fat and superhero setting. The app's lifter is pixel art: small index-colour cells where every pixel is a code (group + palette column), coloured at runtime so skins (D204) and outfits (D203) are a palette row swap. Today's art is rule-built, 52 x 64 px, front view only, big-head style.

There is no way yet to turn an engine body into app pixel art. Converting bodies by hand is impossible: 50+ bodies, later several views and many move frames. The owner wants to know whether an engine body reads well as pixel art, and wants the conversion to be automatic so that the engine makes pixel-art bodies directly.

## Solution

A "pixelizer" step that takes any option M body and a view and outputs an app-ready index cell (same code format as today's lifter art), plus a coloured preview. It renders the body in passes (material ID, light, up-normal) and looks up each pixel in the app's own palette ramps (approach B), reusing the existing light-band rules (3 tones + highlight, hard steps, no dither, 2 px minimum bands, ink only on the shadow rim).

Everything that is not shape (clothing regions, mitten hands, light, camera, scale, ramps) is set once on the shared MakeHuman mesh, so it carries to every body. Per body there is no hand work: if a body looks wrong, the recipe is fixed, not the picture.

Rollout in three steps:
1. P1: body M22, front and side, standing still, in all 4 app outfits (one palette row each) and the 5 skins of D204.
2. P2: about 11 bodies (the four corners 00/04/40/44 for both sexes, one superhero, the shortest and the tallest).
3. All bodies.

## User Stories

1. As the owner, I want any option M body turned into pixel art by one command, so that I never draw or retouch bodies by hand.
2. As the owner, I want the pixel body to use the same pixel codes as today's lifter art, so that the app's skin and outfit colouring keeps working unchanged.
3. As the owner, I want to see one body (M22) in pixel art first, so that I can judge whether a realistic MakeHuman body reads well as pixel art before anything else is built.
4. As the owner, I want the pilot body shown in all 5 skins, so that I can see each skin works on the new body.
5. As the owner, I want the pilot body shown in all 4 app outfits, so that I can see outfits swap by palette row only (the app has one row per outfit, not several colourings of one outfit).
6. As the owner, I want the pilot shown at 3x, 4x and 6x next to today's lifter, so that I can compare at the sizes the app really uses (D202).
7. As the owner, I want front and side views, so that I can judge the body from the two views the 3D engine already uses.
8. As the owner, I want the body about 142 px tall at 170 cm (12 mm per pixel), so that a realistic body has enough pixels and matches the 3D move frames (176 px).
9. As the owner, I want realistic proportions in the pilot, so that I can decide on style after seeing it.
10. As the owner, I want clothes painted as regions on the body (top, bottom, shoes), so that no 3D clothing assets or new licences are needed.
11. As the owner, I want mitten or fist hands, so that hands read cleanly where fingers would be under 2 px.
12. As the owner, I want tone bands at least 2 px wide and no dither, so that the new art follows the lifter style rules.
13. As the owner, I want an outline only on the shadow rim, so that the body edge looks like today's art.
14. As the owner, I want a check page where I can mark each picture PASS or FAIL with a note, and my marks survive reloads and rebuilds, so that my feedback is never lost.
15. As the owner, I want the step to rerun automatically when option M sliders change, so that I can keep tuning bodies without redoing pixel work.
16. As the owner, I want P2 to cover the extreme bodies (lean, fat, superhero, shortest, tallest, both sexes), so that problems like vanishing wrists, merged arms or hidden waistbands show up before all bodies are made.
17. As the owner, I want each check result reported in plain numbers (invalid codes, narrow bands, recolour errors), so that I know a picture is right without inspecting pixels.
18. As the owner, I want the pixel step to keep working for future moves and views, so that the pilot is not throwaway work.
19. As a developer agent, I want the clothing regions defined once on the shared mesh, so that every body gets the same regions with no per-body work.
20. As a developer agent, I want the step to refuse to write a cell with any pixel outside the valid codes, so that broken art can never reach the app.
21. As a developer agent, I want the step to print per body what it produced and how long it took, so that cost stays visible.
22. As the app, I want the new cells to decode with the existing palette atlas rules, so that no app change is needed for the pilot.

## Implementation Decisions

- Approach B (render passes + own ramp lookup). Image-space tools found online (PixelOE, pyxelate) only produce RGB, so they cannot keep palette codes; not used. Borrow one idea if P1 shows thin parts vanishing: thicken thin features before downscale, written in our own code.
- New module "pixelizer": input = an option M body (its mesh/blend and body description) + view (front or side) + scale (mm per px); output = an index cell (red = group, green = palette column, blue = opacity, as the app's palette atlas expects) and a coloured preview made through the app's palette rows. It reuses the existing light-render rules (fixed world light, three tones + highlight, hard thresholds, 4-neighbour cleanup), but writes codes instead of colours.
- Groups used by the pilot: skin, top, bottom, shoes (and outline/fixed). No trim group (trim columns differ per outfit). Hair, beard and face groups are not produced yet.
- Code layout (checked): red = group, green = palette column, blue = opacity (0 = opaque). Skin ramps run dark to light over 5 columns; outfit ramps run light to dark over 5 columns. A constants file maps each light tone to a column per group; the lit rim uses the group's darkest column (STYLE.md rule 3).
- The existing light renderer is a starting point, not reused as is: it writes colours, finds materials by flat colour, draws ink 1 px outside the whole silhouette and has no 2 px band rule. The pixelizer reads material IDs directly, draws the outline inside the silhouette on the shadow rim only, and enforces 2 px bands.
- Light: fixed in the world for both views (as the move engine does), so the side view is lit from the front-left like the front view.
- Views: the view is an angle setting, so any number of angles can be rendered later (more pre-rendered angles, or reference pictures for a live 3D phone renderer). The pilot renders front and side only.
- Phone path kept open: the light-to-code step stays plain per-pixel maths (thresholds + table lookup, no Blender-only tricks), so a later in-app 3D renderer can do the same in a shader and feed the app's existing palette shader.
- Clothing styles: a style table (one row per style: top, bottom and shoe boundaries). Adding a tight style (long sleeves, tank top, leggings, trousers) is a new row. Loose clothes (hoodie, wide pants, skirt) need 3D clothes and are out of scope.
- Rendering: supersample (render larger, then take the majority code per 12 mm pixel), so thin parts do not flicker on and off between bodies.
- Clothing regions: a material index per base-mesh face, set by rules (height bands along the body for hems, neck line, shoe line) before subdivision, so every option M body (same faces, same order) gets the same regions. Rules, not hand painting, because agents run headless.
- Hands: mitten by rule (the hand faces of the shared topology are known; per body the fingers are merged, e.g. by filling the 2D hand region), no per-body hand work.
- Scale: 12 mm per pixel; about 142 px for 170 cm. Height changes the pixel count naturally (this differs from D64's add/remove rows; that is decided later).
- Camera, light direction and ramps are fixed constants shared by all bodies and views, so bands do not jump between bodies more than the shape requires.
- No rig, skin weights or moves in this spec. The skeleton stays as option M builds it.
- No app code changes. The cells are new art outside today's 52 x 64 atlas; the app cell size is decided later.
- The step runs headless (Blender for the passes, Python for the lookup), via the project's usual uv and Blender commands.
- Pilot outputs and the check page live next to option M's outputs, not in the app's assets.

## Testing Decisions

- A good test checks what the owner and the app see (the output cell and preview), never how the pixelizer works inside.
- Seam 1 (main): the pixelizer's output, checked by a "P-checks" script in the style of the body engine's C-checks:
  - P1 every opaque pixel is a valid (group, column) code;
  - P2 recolouring by palette row swap alone gives every skin and outfit colouring, with no pixel changing group;
  - P3 no tone band narrower than 2 px, except the outline;
  - P4 outline only on the shadow rim;
  - P5 body height in px matches height / 12 mm within 1 px; head and feet rows stable across bodies of the same height;
  - P6 report only: thinnest wrist and ankle width, arm-to-torso gap, per body.
- Seam 2 (app): the existing palette atlas test style is the prior art. A small app-side test loads a pilot cell (a committed test fixture, since pilot outputs are not tracked) and colours it through the app's own recolour code with each skin and outfit row.
- Prior art: the body engine's check scripts and checks page (C1-C11, PASS/FAIL marks kept in the browser), and the app's palette atlas test.
- The owner's PASS/FAIL marks on the check page are the final gate for P1 and P2.

## Out of Scope

- Moves, animation frames, skin weights (T10), skeleton export to the move engine (T11).
- Views other than front and side.
- Head, hair, beard and face layers (decided after P1).
- Replacing today's lifter atlas in the app, the app cell size, D64 height rows.
- Shipping all pixel bodies vs making them on the phone.
- Option C and the slice engine.
- 3D clothing assets.

## Further Notes

- Option M's slider mapping is still being tuned with the owner; body work (T2 on) starts only after the owner accepts the grid, then uses the final M22.
- P2 body set: option M currently builds height step 3 only, and its superhero bodies were reworked; the P2 set is confirmed with the owner when P2 starts.
- Re-rendering after slider changes is automatic; no pixel work is lost.
- MakeHuman assets are CC0 (commercial use allowed); its app code (AGPL) and MPFB2 (GPL) are not used.
- Effort estimate from Fable: P1 about 6 to 8 agent hours of work (real time likely 1 to 2 hours).

Related: [grill](../../raw/grill_pixel_2026-12-14.md), [build options](build-method-options.md), [body spec](spec.md)
