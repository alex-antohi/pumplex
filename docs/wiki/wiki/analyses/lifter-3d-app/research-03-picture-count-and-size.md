---
title: "Research 03: how many lifter pictures, and how many MB"
type: analysis
label: wayfinder:research
created: 2026-12-14
tickets: [03-picture-count-and-size.md]
---

# How many lifter pictures, and how many MB

Numbers for the four routes of D205. Measured numbers are marked (measured). Everything else is an assumption, said in the line it is used.

## 1. Counts from the repo

| Item | Number | Source |
|---|---|---|
| Bodies per height step | 50 = 5 fat x 5 muscle x 2 sexes | docs/app-brief.md, D205, bodygen_m/mapping.md |
| Height steps | 1, 3 or 5 (bodygen_m has 5: 150 to 190 cm) | mapping.md |
| Bodies B | 50, 150, 250 | 50 x height steps |
| Exercises | 533 | assets/exercises/exercises.json (measured) |
| Moves (one `base` each) | 144 | ENGINE-PROPOSAL.md, counted again: 144 distinct `base` (measured). 14 families. 533 / 144 = 3.7 exercises share a move. |
| Moves built today | 10 lift keys (9 lift files) | blender/engine/lifts. They cover about 73 exercises (Bicep Curl 16, Hammer Curl 7, Shoulder Press 20, Lateral 12, Front Raise 6, Shrug 5, Upright Row 7; matched by name, rough). |
| Frames per rep | 12 or 24 (the engine uses 24; up and down share one path) | PROGRESS.md |
| Angles A | 8, 16, 32 | ticket |
| Hair styles | 8 (buzz, crop, mohawk, spikes, afro, long, bun, pigtails) plus a back layer for long hair | lib/game/rules.dart |
| Beards | 5 plus none | rules.dart |
| Hair, beard colour, skin, outfit | palette rows at run time, no extra pictures (D203, D204) | pixel-spec.md |

Pictures for a body = M x F x A. Plus A standing cells (profile). Rule: pictures are one per (body, move, frame, angle).

## 2. Bytes of one cell (measured)

- The real pixelizer cells (`docs/moodboard/lifter-3d/pixel_m/out/*_id.png`) are 80 x 176 RGBA PNGs, 870 to 930 bytes each (measured). The body inside is 142 px tall, about 54 px wide, and 5 distinct codes.
- Cropped to the body and stored as 8-bit index (my scratchpad test): PNG 1.1 to 1.2 KB, raw deflate 0.28 to 0.38 KB, xz 0.32 to 0.38 KB per cell.
- Today's app art for scale: `assets/body/index/body.png` is 38.7 KB for the whole 52 x 64 atlas (measured).
- Moving frames are busier (arms, bar). Test: 24 frames of curl_bar M04 (`frames_look`, side view), cut to a common window, reduced to 176 px tall, 20 colours, no dither. This is noisier than real hard-banded art, so it is an upper bound:
  - one PNG per cell: 1.9 KB
  - the 24 cells in one atlas, one PNG: 0.61 KB per cell
  - the 24 cells in one xz stream: 0.46 KB per cell
  - frame-to-frame difference then xz: 0.59 KB (no gain)
- Used below: **0.6 KB per cell** as a packed atlas (one stream for all frames of a move and body). Range 0.4 KB (clean banded art, xz) to 1.2 KB (one PNG file per cell). If every cell is its own PNG file, double the MB.
- Why this works: few codes, hard bands, no dither. The APK zips again but PNG is already packed, so shipped size = file size.

## 3. Option (a): everything made in Blender and shipped

Pictures = B x M x F x A + B x A (standing). MB at 0.6 KB per cell. Heads are extra, see 3.2.

### 3.1 Body pictures (thousands of pictures; MB)

M = 144 (all moves, the real goal):

| A | F | H=1 (B=50) | H=3 (B=150) | H=5 (B=250) |
|---|---|---|---|---|
| 8 | 12 | 0.69 M pics, 405 MB | 2.07 M, 1,216 MB | 3.46 M, 2,026 MB |
| 8 | 24 | 1.38 M, 810 MB | 4.15 M, 2,431 MB | 6.91 M, 4,051 MB |
| 16 | 12 | 1.38 M, 810 MB | 4.15 M, 2,431 MB | 6.92 M, 4,052 MB |
| 16 | 24 | 2.77 M, 1,620 MB | 8.30 M, 4,861 MB | 13.8 M, 8,102 MB |
| 32 | 12 | 2.77 M, 1,621 MB | 8.30 M, 4,863 MB | 13.8 M, 8,105 MB |
| 32 | 24 | 5.53 M, 3,241 MB | 16.6 M, 9,723 MB | 27.7 M, 16,205 MB |

M = 10 (moves built today, about 73 exercises):

| A | F | H=1 | H=3 | H=5 |
|---|---|---|---|---|
| 8 | 12 | 48 k, 28 MB | 145 k, 85 MB | 242 k, 142 MB |
| 8 | 24 | 96 k, 57 MB | 289 k, 170 MB | 482 k, 282 MB |
| 16 | 12 | 97 k, 57 MB | 290 k, 170 MB | 484 k, 284 MB |
| 16 | 24 | 193 k, 113 MB | 578 k, 339 MB | 964 k, 565 MB |
| 32 | 12 | 194 k, 113 MB | 581 k, 340 MB | 968 k, 567 MB |
| 32 | 24 | 386 k, 226 MB | 1.16 M, 678 MB | 1.93 M, 1,130 MB |

Reading: all 144 moves in the app is at least 405 MB (8 angles, 12 frames, 1 height) and 16 GB at the top. Even M = 10 is 28 MB at the lowest and over 100 MB at 16 or 32 angles. Pictures per exercise instead of per move (no sharing) would be 3.7 x more. Today's whole app assets are 2.9 MB (measured).

Assumptions: cells 0.6 KB; one outfit shape (a second clothing shape such as long sleeves multiplies body pictures by 2); no mirroring (the light is fixed in the world, so a mirrored left side would be lit wrong); the engine's 24 frames go up and down on one path, so 12 unique frames could drive 24 playback frames (the 12-frame rows already count that); gear and props are in the cell.

### 3.2 Body and head layers: avoid body x head

- Draw the body cell without hair and beard (bald head). Hair, beard and face-hair are separate small layers laid on top at the head position. Pictures: (8 hair + 1 long-hair back + 5 beards) x A x 2 sexes x about 5 head-size classes, each about 30 x 30 px, 0.3 KB: **0.33 MB (A=8), 0.66 MB (A=16), 1.3 MB (A=32)**. Colours by palette row.
- The head does not need a layer per move frame. Ship the head position per frame (2 small numbers per frame, a few KB for all moves) and place the layer there. This only works while the head stays upright. If a move tilts the head more than a pixel or two (deadlift, squat), keep a few tilt steps (about 3x the head pictures, still under 4 MB).
- Without the split, body x 8 hair x 6 beards = 48 x the body pictures. With it, head layers cost 1 to 2 MB total. Props (bar, dumbbell) could be layers the same way, but the hands cover the bar at some angles, so keep them in the body cell.

## 4. Option (b): server download

Per user body, one archive of all moves (M = 144) for the chosen height and body:

| A | F | Pictures | MB per user body | + heads |
|---|---|---|---|---|
| 8 | 12 | 13.8 k | 8.1 MB | 0.3 MB |
| 16 | 24 | 55.3 k | 32 MB | 0.7 MB |
| 32 | 24 | 110.6 k | 65 MB | 1.3 MB |

M = 10 moves: 0.6 MB (A8 F12), 2.3 MB (A16 F24), 4.5 MB (A32 F24). The user pays one download when the body changes.

Hosting cost (one archive per body, so a download is one request; assumed: all users download once in the same month, which is the worst month):

- Cloudflare R2: storage $0.0185 per GB-month, 10 GB free, internet egress free, class B reads $0.36 per million, 10 million free ([R2 pricing](https://developers.cloudflare.com/r2/pricing/)). Stored data for all bodies, M=144: H=1 0.4 to 3.2 GB, H=3 1.2 to 9.5 GB, H=5 2.0 to 15.8 GB (smallest to largest option). Monthly cost: $0 for all but the largest case, which is $0.11. Download traffic: 1k users x 8 to 65 MB = 8 to 63 GB; 10k users = 79 to 633 GB: egress $0. Requests: 10k archive reads is far inside the free tier. **Cost for 1k and 10k users: $0 to about $0.11 a month.** (Page says accounts started before 2027 keep $0.015 per GB until March 2027; not used.)
- Firebase Hosting (Blaze): 10 GB stored free, then $0.026 per GB; transfer 360 MB per day free, then $0.15 per GB ([Firebase pricing](https://firebase.google.com/pricing)). Transfer free part is about 10.8 GB a month. 1k users: A8 F12 about $0, A16 F24 $3, A32 F24 $8. 10k users: $10, $46, $93. A billing account is needed (not made here).
- Google Play Asset Delivery: free to use, packs hosted and served by Google Play, no CDN needed ([PAD overview](https://developer.android.com/guide/playcore/asset-delivery)). Limits ([Play size limits](https://support.google.com/googleplay/android-developer/answer/9859372)): 1.5 GB per pack, 30 GB for all on-demand and fast-follow packs together, **at most 100 asset packs per bundle**. The 100 pack cap means a pack per body works only for H=1 (50 packs). H=3 (150) or H=5 (250) bodies cannot each be a pack. Option: packs per sex x muscle (10 packs), each holding the fat steps and heights: the user then downloads 5 to 25 x more than needed. The 30 GB total also rules out the largest set (16 GB fits, 3 x more does not). PAD needs an app bundle and a Play account (the owner's decision, not touched). Cost: $0.
- Cheapest route: R2 or PAD. The needed changes in the app: the app is offline today (app-brief.md); it would need a first download after setup and a fallback picture. This is a product change, not a number.

## 5. Option (c): live 3D on the phone

Measured in `docs/moodboard/lifter-3d/bodygen_c/assets`, `bodygen_m/assets`, `bodygen_m/out/*`, `blender/engine/tracks`.

| Part | Size | Note |
|---|---|---|
| Base mesh | `base.obj` 1.75 MB text (19,158 vertices, 18,486 quads, includes helper geometry); packed (half-float positions, 16-bit quad indices) about 0.3 MB | measured count, packed is my estimate |
| Subdivided mesh of one body (as the engine makes it) | `mesh.npz` 1.0 MB for 53.5 k vertices, 107 k triangles | measured. Subdivide on the phone instead of shipping this |
| MakeHuman targets used by the body engine | 298 `.target` text files, 29.0 MB raw, 8.5 MB gzipped, 1.43 M rows; packed binary about 11 MB, about 4 to 6 MB zipped | measured raw and gz; packed is an estimate (8 bytes a row). Not every file is used, so this is an upper bound. Licence files are in the folders (CC0) |
| Skin weights (17 joints) | about 0.15 MB | estimate |
| Animation tracks, per body per move | JSON 165 KB, 26 KB gzipped (curl_bar M04); the drive values are about 19 numbers x 24 frames, **about 1 KB** as 16-bit numbers | measured JSON; 1 KB is an estimate |
| Tracks for all moves | 144 moves x 1 KB = 144 KB per body; **7 MB for 50 bodies, 22 MB for 150, 36 MB for 250** | The engine solves the arm per body, so tracks differ per body (ENGINE-PROPOSAL.md). The phone has no solver. |
| Head layers as 3D (8 hair + 5 beards) | under 1 MB | estimate |

Two ways to get the body:
- Targets on the phone: mesh + weights + targets about 5 to 7 MB, plus tracks 7 to 36 MB for the bodies it must cover = **about 12 to 45 MB** in the app. The build code is Python (numpy, scipy) today and would be ported to Dart.
- 50 baked bodies: 13.4 k to 19.2 k vertices x 6 bytes = 80 to 115 KB each, **4 to 6 MB (H=1), 12 to 17 MB (H=3), 20 to 29 MB (H=5)**, about half when packed as deltas from a mean body. Plus tracks as above: **about 11 to 65 MB** in the app.

The live route also needs a small 3D rasterizer plus the palette lookup (Flutter side, see ticket 01). Its code size is not counted here.

## 6. Option (d): the phone makes the pictures once and keeps them

- Needs everything from (c) first, then renders cells for the chosen body only. Cells per body: M x F x A. Storage: 8.1 MB (A8 F12), 32 MB (A16 F24), 65 MB (A32 F24) for M = 144, at 0.6 KB per cell. For M = 10: 0.6, 2.3, 4.5 MB. Stored heads: 0.3 to 1.3 MB. On disk after the first run. The app size is the (c) size plus this.
- One-time make time (a guess, not measured; assumed 30 ms per cell with the GPU, 300 ms per cell with Dart code on the CPU, 4 x supersample, palette lookup included):

| A x F, M=144 | Cells | At 30 ms | At 300 ms |
|---|---|---|---|
| 8 x 12 | 13.8 k | 7 min | 69 min |
| 16 x 24 | 55 k | 28 min | 4.6 h |
| 32 x 24 | 111 k | 55 min | 9.2 h |
| one move only, 32 x 24 | 768 | 23 s | 3.8 min |

- Better: make each move the first time the user plays it. One move at 32 x 24 is 0.4 MB and 23 s to 4 min. A cache of the moves the user has used stays small.
- Changing the body (grid step) means making the cells again.

## 7. Today's app size

No built apk or aab exists in `build/` (it holds only `native_assets`, `test_cache`, `unit_test_assets`), and I did not build. Measured: `assets/` is 2.9 MB (body art 38 KB atlas + parts + fonts, areas, exercises.json, i18n). The full apk size is not known. The Flutter engine adds on top; check with `flutter build apk --analyze-size` when the owner wants the real figure.

## 8. Summary (a to d)

1. (a) All pictures shipped: 28 MB at best for the 10 built moves (8 angles, 12 frames, 1 height), but 405 MB to 16 GB for all 144 moves. Not workable at 144 moves or at more than 8 angles; body x head is solved by head layers (1 to 2 MB).
2. (b) Server: 8 to 65 MB per user body (all 144 moves), R2 or Play Asset Delivery cost $0 to about $0.11 a month for 1k to 10k users; Firebase would be $0 to $93. Play packs cap at 100, so only 50 bodies fit as one pack each. The app stops being fully offline.
3. (c) Live 3D: about 12 to 45 MB in the app (targets route) or 11 to 65 MB (baked bodies), mostly the per-body animation tracks and the targets; most work on the app side.
4. (d) Phone makes and keeps: (c) size plus 0.6 to 65 MB of stored cells per user, one-time 7 min to 9 h for all moves (guess), or 23 s to 4 min per move if made when first played. Smallest download, most phone code.

## Open numbers to confirm

- Cell bytes for hair, beard and moving frames from the real pixelizer (only static front, side, back cells exist: 0.28 to 0.38 KB deflated).
- Phone render time per cell (not measured).
- Real apk size.

## Today's app size (2026-12-14, ticket 09, read-only adb)

Installed `com.alex.pumplex` 1.0.2 (versionCode 4), debug build of main 2587e880: base.apk 146.6 MB. Inside (zipped MB):
- Flutter engine for 3 CPU types: 37.5 (x86_64) + 36.4 (arm64) + 30.9 (armv7). A release build for one phone type has one engine, much smaller (release libflutter is about 10 MB, not measured here).
- Debug-only files: kernel_blob.bin 15.5, isolate_snapshot_data 4.2, Vulkan validation layer 14.8. Not in a release build (release adds the compiled app code, libapp.so, a few MB).
- Java code (dex) about 4.2. App art, sounds and fonts: 2.3 in total; today's lifter art (`assets/body`) 0.6.
- Estimate (not measured, no release build made): a release download for an arm64 phone is about 15 to 25 MB.

What each route adds on top of that (from the tables above): (a) all pictures in the app: 28 MB for 10 moves, up to 405 MB to 16 GB for all 144 moves; (b) server: about 0 in the app, 8 to 65 MB downloaded per body; (c) live 3D: 11 to 65 MB, plus the Flutter upgrade; (d) make on phone: as (c), plus 0.6 to 65 MB stored on the phone. So (a) with all moves is 15 to 600 times today's app; the others are 0.5 to 3 times.
- Measured release size (2026-12-14, read-only adb): the phone also holds `com.alex.pumplex.night` 1.0.1 (versionCode 2003, 30 Nov 2026), a release build (not debuggable): base.apk 18.5 MB. This confirms the 15 to 25 MB estimate. The newest `com.alex.pumplex` 1.0.2 on the phone is still the debug build (146.6 MB).
