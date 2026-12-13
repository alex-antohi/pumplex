---
title: Sport scenes and buddy loops: the look
labels: [wayfinder:prototype]
status: closed
assignee: wb-12
parent: MAP.md
blocked_by:
  - 02-art-tools-sport-loops.md
---

# Sport scenes and buddy loops: the look

## Question

What does each sport's scene show, and how do the buddy's move and idle loops look, for run, walk, cycle, home cardio and climb (D247)? A mockup page in `docs/moodboard/workout-buddy/` first. The owner reviews the art.

Also decide (from the art-tools research): front view for all sports (stylised) or new side and back views; which sports get art in v1 and which wait (cycle and climb are large); and whether scenes get a palette recolour step or stay hand-made per area.

## Resolution (13 Dec 2026)

Mockup: `docs/moodboard/workout-buddy/12-scenes-loops/` (open `index.html`; `node .../make.mjs` makes `loops.js` again). Owner answered "yes to all". Decisions D294–D299.

- View: front only (D294). All five sports get a move and an idle loop; cycle and climb last, with a second art check (D295).
- Scene: area background plus one sport layer in the area's colours (D296): path, track, road, mat, wall.
- Legs: whole-row moves, no leg rig (D297). This replaces the "shared leg rig first" of ticket 02.
- When the loops play, and the breath as idle (D298). Object and set marks hidden outside lifting (D299).

For the spec:

- One leg-row player, a per-leg form of `squatSteps` / `squatLegRows` (`lib/views/lifter_anim.dart`), plus the legs-apart shift. A loop is data (arm frame and leg rows per tick), not a baked sheet, so a partner's buddy (ticket 10) plays from look and sport.
- Arms: the mockup uses the `curl_side` and `press_p3` frames of `docs/moodboard/lifter-anim/moves/`, made for 2 trial bodies only. The app holds the curl and an older press (off, D227), not these two sets. The build makes these arm sets for all 50 bodies and mixes a left and a right frame.
- Open for the spec: in home cardio the move loop plays while the clock runs (D298), so what ROUND DONE's "one move" (D266) adds on top is not decided.
- New art: the bike prop, the five sport layers (the path, track and road move toward the player; the wall moves down).
- Scale: the buddy at the workout scale (D220). The mockup draws the layers at the scene's pixel.
- Not proven: only bodies M04 and F44 are drawn in the mockup; height stops and fat bodies are not checked.
