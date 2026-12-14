---
title: Keeping pixel art stable when a 3D model turns
type: wayfinder:research
status: closed
claimed:
blocked_by: []
---

## Question

How do games and tools keep low-resolution pixel art from a 3D model stable (no shimmer, no flicker of thin parts, clean outlines) while it turns and animates? Cover: render small then scale up by whole numbers, snapped camera and angle steps, material ID and normal passes into a palette lookup, outline passes, thin-feature thickening, and baking sprite sheets at run time on the device. Which of these fit a phone shader that writes the app's palette codes (red = group, green = column, blue = opacity)?

## Resolution

- Stability comes from no-smoothing small renders, whole-number upscale, a fixed ortho camera and light, fixed angle steps, and ID plus threshold lookups.
- Live in a shader: ID to group, light thresholds to columns, a 1 px inside outline (second pass). Offline only: exact majority supersample, thin-part thickening, 2 px band cleanup, mitten hands.
- Pops at band edges and flicker of thin parts are unsolved in every source (Dead Cells accepted them).

Findings: [research-04-stable-pixel-art-from-3d.md](research-04-stable-pixel-art-from-3d.md)
