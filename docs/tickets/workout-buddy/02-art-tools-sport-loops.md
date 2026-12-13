---
title: Art tools for sport scenes and buddy loops
labels: [wayfinder:research]
status: closed
assignee: claude-research
parent: MAP.md
blocked_by: []
---

# Art tools for sport scenes and buddy loops

## Question

Can the existing art tools (the lifter art tools and the 3D lifter phase 0, merged in `4815a9f`; the boxy NEW lifter, D226) make, for the NEW boxy lifter: one move loop and one idle loop for run, walk, cycle, home cardio and climb, plus one scene per sport (track, road, mat, wall) recoloured by the area palette (D247)? What exists, what is missing, and about how much work each sport is. Include the bike as a prop and the climbing wall as a vertical scene.

## Resolution (13 Dec 2026)

Findings: `docs/research/art-tools-sport-loops.md` on branch `research/art-tools-sport-loops` (not merged).

- The art tools move the arms only: `tools/art/lifter_moves.mjs` and the 3D lifter keep the legs still; the 3D leg step is only planned.
- The NEW parts have leg pivots but no leg seam pixels, and the app has an arm-frame channel only (`MoveAnim`). Every sport needs a shared leg rig first (medium to large, once), plus a leg channel in the app.
- Existing frames do not help: only the curl ships; the squat is a trick; the old frames are for the OLD bodies.
- The lifter has a front view only. Run, walk and cycle read best from the side, climb from the back. Front loops work only if a stylised look is accepted. No bike or wall prop exists.
- Scenes are hand-made PNGs per area (175 x 150); an area has 3 colours; there is no scene recolour tool. A moving ground and a vertical wall scene need new layout code, plus a one-time scene palette step (medium).
- Effort per sport after the leg rig: home cardio small; walk medium; run medium (front) or large (side); climb large; cycle large. Scenes: mat small, track small to medium, road medium, wall medium to large.
