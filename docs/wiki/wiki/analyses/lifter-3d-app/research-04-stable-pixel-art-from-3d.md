---
title: Research 04, stable pixel art from a turning 3D model
type: research
date: 2026-12-14
ticket: 04-stable-pixel-art-from-3d.md
---

# Stable pixel art from 3D: what games do, and what fits our phone shader

Short answer: stability comes from three habits. Render at the final pixel grid with no smoothing. Never let the grid slide against the object. Decide the code of each pixel from IDs, not from blended colour. Our own pixelizer rules fit this. Most of them can run live if the model is pinned to the pixel grid and the lighting is a table lookup. The majority-of-supersample rule and the 2 px band rule are the hard ones.

Source quality: I read the pages named below. I could not fetch t3ssel8r's videos (video, no text), the Blender Studio post (blocked, 403), or the GDC talks for A Short Hike and Dead Cells (no text found). Those points are marked "secondhand" or "not verified".

## What the sources say

**Render small, then upscale by whole numbers.**
- A Short Hike: described as a low-res render texture shown with no smoothing. Source is secondhand (a 2020 blog and forum posts); the GDC talk was not read. See [arcadeflight write-up](https://j-red.github.io/arcadeflight).
- ProPixelizer docs: a non-whole upscale gives uneven pixel sizes and moire shimmer. The full fix is each pixel being a whole number of screen pixels. [ProPixelizer artefacts](https://propixelizer.github.io/docs/tips_and_tricks/artefacts).
- Our case: the app already draws the cell at 1:1 into an image and scales by whole numbers (3x, 4x, 6x). Same rule. Done.

**Pixel creep and snapping.**
- Shimmer ("pixel creep") happens because how many pixels an object covers changes as it moves against the grid. [ProPixelizer, eliminate pixel creep](https://propixelizer.github.io/docs/usage/eliminate-pixel-creep).
- Fix for orthographic cameras: snap the camera (or object) to the pixel grid before rendering, then shift the output back by the snap error so motion stays smooth. [David Holland, 3D pixel art rendering](https://davidholland.netlify.app/articles/3d-pixel-art-rendering) (a Godot write-up of the t3ssel8r method).
- With a perspective camera this cannot be fully solved. No single snap fits all depths. [ProPixelizer](https://propixelizer.github.io/docs/usage/eliminate-pixel-creep), [arXiv 2603.14587, texel splatting](https://arxiv.org/html/2603.14587v1).
- Rotation is the weak spot. Snapping handles movement, not turning. ProPixelizer offers angle snapping to a chosen step, so a turning object jumps between fixed angles instead of sliding. The arXiv paper reaches rotation stability only by rendering into a cubemap and splatting texels, which costs a compute pass (reported 40 fps on an iPhone 15 at 384 x 384 texels per face).
- Our case: orthographic camera, fixed world light, body always centred on its own cell. Movement shimmer is not a problem. Turning is: a turntable needs fixed angle steps (the 3D engine already renders fixed views). Between steps, pick the nearest pre-rendered angle. This is what the spec already says ("more pre-rendered angles").

**Material ID and normal passes into a palette lookup.**
- Dead Cells (developer article, [Game Developer, Vasseur](https://www.gamedeveloper.com/production/art-design-deep-dive-using-a-3d-pipeline-for-2d-animation-in-i-dead-cells-i-)): characters about 50 px tall, a small homebrew tool renders the mesh at that size with no antialiasing. Each frame is exported with a normal map and lit later by a toon shader. The author says flickering pixels stayed an unsolved problem that they chose not to clean up.
- Godot snapped-UV cel shading: snap UV to the texel, read the normal, dot with light, floor into levels, nearest filtering. [Godot forum thread](https://forum.godotengine.org/t/pixel-perfect-cell-shading-with-normal-maps/103199). That is the same maths as our "3 tones + highlight by hard thresholds".
- Our case: this is exactly our pass design (ID, light, up-normal into a code table). It is plain per-pixel maths, so it fits a fragment shader.

**Outline and edge passes.**
- Standard method: edge detect on depth and normal textures. Depth gives silhouette and object outlines. Normals give inner edges. Sample only the four neighbours (up, down, left, right) to keep the line 1 px. [David Holland](https://davidholland.netlify.app/articles/3d-pixel-art-rendering).
- ProPixelizer says its kernels are tuned to give clean 2:1 staircases. [artefacts page](https://propixelizer.github.io/docs/tips_and_tricks/artefacts).
- The Holland article did not cover ID-buffer outlines. Using object ID to find group borders is common sense but I have no primary source in this batch.
- Our case: our outline is "inside, shadow rim only". That is a 4-neighbour test on the final code image: pixel is opaque, one neighbour is transparent (or other group), and its light tone is the shadow tone. It needs the neighbour's result, so it is a second pass (two shader passes or a texture read of the first pass). Fits a phone shader if done as pass 2 over the pass-1 code image.

**Thin-feature thickening.**
- Found no game with a published fix. Dead Cells accepted the flicker. ProPixelizer and Holland do not cover it. The spec already names the idea (thicken thin parts before downscale, own code).
- Our practical options: (1) rely on majority-of-supersample, which removes on/off flicker between bodies but also deletes parts under half a pixel; (2) offline, grow thin parts (wrists, fingers) in the mesh or in the mask before the downscale; (3) use mitten hands (already in spec).

**Temporal stability while animating.**
- Snap, fixed angles, and a light fixed in the world (not the camera) are the standard ways. Smoothing light attenuation and noise on normals were used in a 3D game to stop shadow popping, but those are for moving lights. Our light is fixed. [David Holland](https://davidholland.netlify.app/articles/3d-pixel-art-rendering).
- Tone bands from a hard threshold on a smoothly changing normal will still pop at band edges as a limb rotates. Nothing in the sources removes this. It is accepted in all the games above. A 2 px band rule reduces ugly one-pixel pops but does not stop pops.

**Baking sprite sheets on the device at run time.**
- Dead Cells bakes offline (PNG plus normal map per frame, lit at run time). A Short Hike renders live. No source in this batch describes an on-device bake of a sheet.
- Our case: possible. Render the body at a set of angles and poses into a small texture once, cache it, then play it back through palette.frag. Cost: one render per frame of the sheet. The expensive part is not the shader but having a 3D renderer in the app at all (Flutter has no built-in 3D; this ticket does not cover that).

**Aseprite, Pixel Composer, Unity/Godot assets.**
- Not checked in depth. Image-space tools only output colours, not our codes (already noted in the spec).

**Octopath-style HD-2D.**
- Hand-drawn 2D sprites inside a 3D scene, not 3D to pixel. Not relevant for stability of a rendered body. [Unreal spotlight](https://www.unrealengine.com/spotlights/octopath-traveler-s-hd-2d-art-style-and-story-make-for-a-jrpg-dream-come-true) (via search summary only).

## Fit to the phone shader and the app's codes

palette.frag reads a code image (red = group, green = column, blue = opacity) and looks up the colour. Everything that happens before that is ours. A live path would be: pass 1 writes group (from a per-face ID) and column (from a light threshold table). Pass 2 adds the inside outline. palette.frag then colours it unchanged. Two cautions:
- Colour-writing targets must be exact 8-bit and no antialiasing or filtering. Any blending corrupts codes (the shader already samples texel centres only).
- Super-sampling and the majority vote need more than one sample per pixel. Fine for a fragment shader, but the vote across IDs is a second pass reading a larger texture.

## Rules by where they can run

Only works offline (Blender or Python):
- Majority code per pixel from a high supersample (it can be approximated live, see below, but exact majority over many samples is cheaper offline).
- Filling the hand region into mittens, per-face clothing regions set from mesh rules on the base mesh.
- Thickening thin features by growing the mask or mesh before downscale.
- Cleanup of narrow bands with a 4-neighbour fix-up repeated until stable (the 2 px band rule is an iterative rule, not one pass).
- P-checks (counting narrow bands, invalid codes). These are tests, not rendering.

Works live in a shader (one or two passes):
- Render small with no smoothing, then whole-number upscale.
- Fixed camera, fixed world light, fixed angle steps (snap angle to a table).
- Per-pixel group from an ID target.
- Hard-threshold light into 3 tones + highlight, then a table lookup to column.
- Palette lookup itself (already live in palette.frag).
- Inside outline on the shadow rim (needs a second pass over the code image, 4 neighbours).
- A cheap majority: 2 x 2 or 3 x 3 samples per pixel with a vote is possible, not a deep one.

Unsolved in every source (expect it live and offline):
- Pops at tone-band edges while a limb rotates.
- Thin parts vanishing or flickering between angles.
- Perspective cameras. We use orthographic, so this is avoided.

## Bottom line for the ticket

- Pre-render angles offline (Blender) and play them back through palette.frag. This keeps every rule, including 2 px bands and exact majority.
- A live shader can match 1 px outline, light tones, ID to group, whole-number scale. It can not enforce the 2 px band rule in one frame without an extra iterative pass.
- Open: the t3ssel8r method (snap plus subpixel shift) was only read through a Godot write-up. If live turning is wanted, read the original source before building.
