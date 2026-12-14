---
title: "Map: the lifter turning and moving in the app"
type: analysis
label: wayfinder:map
created: 2026-12-14
updated: 2026-12-14
tags: [wayfinder, lifter-3d, pixel-art, app]
sources: [../../raw/grill_lifter_3d_app_2026-12-14.md]
---

# Map: the lifter turning and moving in the app

Tracker: local markdown (no issue tracker set up). Tickets are files in [lifter-3d-app/](lifter-3d-app/). A ticket is claimed by writing `claimed: <session>` in its frontmatter; closed by `status: closed` plus a `## Resolution` section. Blocking is the `blocked_by` list.

## Destination

A spec, ready to cut into tickets, for how the app draws the user's lifter so that he turns in angle steps (workout screen while the lift move plays, profile while standing) and keeps the approved pixel-art look (D205).

## Notes

- Owner rules: low cost; Haiku or Sonnet agents for search and code; one read-only Fable agent before the hard decision; project knowledge in docs/wiki; owner decisions in docs/decisions.md; no commits, downloads, accounts or terms without the owner's OK.
- Phone: only `com.alex.pumplex` (test data). Never touch `com.alex.gym_app.anca`.
- Planning only: no app code, no edits to `bodygen*/` or `pixel_m/`.
- Given (D205, grill): only the user's own lifter; sliders move in grid steps; head editor choices at every angle and frame; app works offline today (docs/app-brief.md).
- Inputs from other work: the pixelizer spec and tickets ([pixel-spec](pixel-spec.md), [pixel-tickets](pixel-tickets.md)); the view is already an angle setting and light-to-code is plain maths.
- Skills for grilling tickets: grilling, domain-modeling.

## Decisions so far

- [Flutter 3D packages for a skinned, animated lifter](lifter-3d-app/01-flutter-3d-packages.md): flutter_scene (MIT) is the only package with skinned glTF and frame capture for palette.frag; needs Flutter 3.47+ (app is 3.35); release-build GPU flag and capture call unproven. Fallbacks: model-viewer WebView, Thermion.
- [Test phone: GPU, Impeller and 3D speed](lifter-3d-app/02-test-phone-speed.md): Flutter 3.35.4, Impeller on by default; live lifter estimated 0.3 to 1.5 ms GPU per frame (not measured).
- [Read the test phone's GPU and Vulkan](lifter-3d-app/07-read-test-phone.md): Galaxy A54 5G, Android 16, Exynos 1380, Mali-G68, Vulkan 1.4, 8 GB.
- [How many lifter pictures, and how many MB](lifter-3d-app/03-picture-count-and-size.md): about 0.6 KB per cell. All in the app: 28 MB (10 moves, 8 angles, 12 frames, 1 height) up to 405 MB to 16 GB for all 144 moves. Server: 8 to 65 MB per body, about $0 hosting. Live 3D: 11 to 65 MB. Make on phone: live size plus up to 65 MB stored. Head layers split off cheaply.
- [Read today's app size on the phone](lifter-3d-app/09-read-app-size-on-phone.md): debug APK 146.6 MB, app art only 2.3 MB; release build measured 18.5 MB (pumplex.night 1.0.1). All 144 moves pre-rendered would be 15 to 600 times that.
- [Keeping pixel art stable when a 3D model turns](lifter-3d-app/04-stable-pixel-art-from-3d.md): live shader can do ID to group, light to column and a 1 px outline; majority supersample, thin-part thickening, 2 px bands, mittens and regions are offline only. Pre-rendering keeps every pixelizer rule.

- [Where the lifter pictures come from](lifter-3d-app/05-where-pictures-come-from.md): goal is live 3D with the engine on the phone (body built from targets, moves solved from lift files, about 6 to 8 MB, offline); final only after the owner sees the phone test (08). No all-bodies picture set in the app; Google Play; breathing lifter when no move (D206).

## Not yet specified

- The engine on the phone: porting the body builder and the lift solver (Python, numpy) to Dart; the Python engine is still changing (step 5 FAIL on press), so when to port.
- The fallback route if the phone test fails (owner decides after seeing it).
- App size limit, heights at launch, and whether D205 (3) "exactly like the approved art" holds for live 3D: asked again after the phone test.

- Head, hair, beard and face layers at every angle and frame, and gear slots (D21: head, top, bottom, shoes, weapon). How they are made depends on the route.
- Frames per rep and playback speed for each move (each move is its own lift file; no families, D206).
- The profile and no-move breathing loop (D206 makes it the fallback pose).
- How moves reach option M bodies (skin weights, skeleton export; the body engine's T10 and T11).
- App cell size and scale: the new body is about 142 px tall at 12 mm per px; D202 sets whole-number lifter scales in the workout scene.
- Whether the new lifter replaces today's 52 x 64 atlas everywhere (class card, area card, head editor).
- Drag feel: how far a drag turns him, whether he springs back to the front.

## Out of scope

- Bodies between slider steps (D205: sliders move in steps).
- Showing other users' lifters or a gallery of bodies (D205: only the user's own lifter).
- All pictures for all bodies and moves inside the app (D206: 405 MB to 16 GB, 49 of 50 bodies never used).
