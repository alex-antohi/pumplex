---
title: Where the lifter pictures come from
type: wayfinder:grilling
status: closed
claimed: local_34fc9ebe-wayfinder-05 (2026-12-14)
blocked_by: [01-flutter-3d-packages, 02-test-phone-speed, 07-read-test-phone, 03-picture-count-and-size, 04-stable-pixel-art-from-3d, 09-read-app-size-on-phone]
---

## Question

How does the app get the lifter's pictures for every angle step and move frame: (a) all made in Blender and shipped inside the app, (b) downloaded for the chosen body from a server, (c) drawn live on the phone in 3D, or (d) made once on the phone for the chosen body and kept? Decided by the owner with the research numbers (size, phone speed, tool maturity, licences, look). One read-only Fable agent reviews the options before the owner decides.

## Resolution

Owner, 2026-12-14 (D206; answers in [grill_lifter_route_2026-12-14.md](../../../raw/grill_lifter_route_2026-12-14.md)):

- Goal route: **live 3D with the engine on the phone**. The phone builds the user's body from the body targets, solves each move from its one-line lift file and the engine rules, keeps the solved move (about 1 KB), and draws the lifter live in 3D with the palette shader. No pictures are stored. Estimate: 6 to 8 MB for all bodies, all 144 moves, every angle, offline.
- Not final: the owner decides after seeing it run on the test phone ([08 flutter_scene spike](08-flutter-scene-spike.md), now the full phone test, including the look next to the full pixelizer output). If it fails, the owner decides the fallback then (options on the table: pictures from the pixelizer with a Play pack per body; live 3D with moves solved on the PC).
- Ruled out: all pictures for all bodies and moves inside the app (405 MB to 16 GB; 49 of 50 bodies never used).
- The app goes on Google Play; any later download uses Play asset packs (no server, no account).
- An exercise with no move yet (or a move still being solved) shows the breathing lifter.
- No move families: each move is its own lift file (families retired in engine round A9).
- Open, asked again after the phone test: largest app size, heights at launch, exact-look rule of D205 (3) for live 3D.

Fable review (advisory, recommended pre-rendering; the owner chose live 3D): side-session notes, summarised in the grill file.
