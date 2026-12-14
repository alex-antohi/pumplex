# Grill: pixel art on body engine option M, 2026-12-14

Owner answered "yes" to every recommendation.

1. Pilot uses an option M body (MakeHuman sliders only), body M22. Final engine (M or C) still open.
2. Sprite size: 12 mm per pixel, about 142 px tall for 170 cm. The app needs a bigger cell later.
3. Realistic proportions for the pilot, not the big-head style. Style decided after seeing it.
4. Clothes are painted regions on the body (top, bottom, shoes as material IDs), not 3D clothing assets.
5. Hands are mittens or fists.
6. The pilot starts only after the owner accepts option M's muscle/fat grid, and uses the final M22.
7. Pilot shows one existing app outfit in all outfit colourings and all 5 skins, swapped by palette row only.

Approach: B (ID/normal/light passes, own ramp lookup to app palette codes, reusing blender/light_render.py). Online search found no free project that outputs palette codes; image-space tools (PixelOE, pyxelate) are RGB only.

Open, after the pilot: head/hair/face layers, skin weights (T10) and skeleton export (T11), views, frames per rep and baked size, whether the new lifter replaces today's atlas.
