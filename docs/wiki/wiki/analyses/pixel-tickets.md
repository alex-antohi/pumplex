---
title: Pixel art tickets (PX1 to PX9)
type: analysis
created: 2026-12-14
updated: 2026-12-14
tags: [pixel-art, tickets, option-m]
sources: [grill_pixel_2026-12-14.md]
---

# TICKETS: pixel art from option M (14 Dec 2026)

Spec: [pixel-spec.md](pixel-spec.md). Review by Fable before cutting (fixes applied to the spec).

Rules for every builder:
- Code folder: `docs/moodboard/lifter-3d/pixel_m/` (new). Read option M from `docs/moodboard/lifter-3d/bodygen_m/`; do not edit it (copy a script if needed). Do not edit `bodygen/` or `bodygen_c/`.
- Python: `uv run --with numpy --with scipy --with scikit-image python <script>` (uv at `%LOCALAPPDATA%\Microsoft\WinGet\Links\uv.exe`). Blender: `blender.exe -b -P <script> -- <args>` (in `%LOCALAPPDATA%\Programs\Blender\blender-5.3.1-windows-x64`). One Blender at a time.
- No number hidden in code: constants go in `pixel_m/params.json` (edit key by key).
- App files (`lib/`, `assets/`, `shaders/`) are read only, except PX8's test and fixture.
- No commits, no `dart format`, never the whole `flutter test` suite. Short report: PASS / FAIL per done-when line.
- Check pages keep the owner's marks (same storage keys across rebuilds).

## Order

| Wave | Tickets | Note |
|---|---|---|
| 1 | PX1 | no body needed; can start now |
| 1 | PX2 | Blender; waits for the owner's OK on option M's grid |
| 2 | PX3, PX5 | need PX2 (PX3 also PX1); one Blender at a time |
| 3 | PX4, PX6 | PX4 needs PX3; PX6 needs PX3 |
| 4 | PX7, PX8 | PX7 needs PX4, PX5, PX6; PX8 needs PX4 |
| later | PX9 | P2; only on the owner's OK after marking PX7 |

## PX1. Constants and P-checks on a hand-made cell
- Goal: the shared constants and the checker, proven before any body exists.
- Content: `params.json` with scale 12 mm/px, supersample factor, light direction (fixed in world), tone thresholds, tone-to-column map per group (skin dark-to-light, outfit light-to-dark, 5 columns; lit rim = darkest column), skin rows for D204's 5 skins, the 4 outfit rows (read from `lib/views/palette_atlas.dart` and `assets/body/lifter/palette.png`). `check_px.py` runs P1-P6 of the spec on any index cell.
- Done when: on a small hand-made test cell the checker passes, and on 4 broken cells (bad code, 1 px band, outline on lit side, wrong height) it fails with the right check named.
- Size: S. Blocked by: none.

## PX2. Region IDs and the ID pass for M22 front
- Goal: every pixel knows its group (skin, top, bottom, shoes).
- Content: each clothing style is its own rule in a style table (data, not code): where the top ends (neck, sleeve, hem), where the bottom ends (waist, leg), where the shoes end. Pilot style: T-shirt + shorts. Region rules per base-mesh face, set before subdivision; render an ID pass of M22 front at the supersampled size; majority vote down to 12 mm per px.
- Done when: a flat ID picture of M22 front exists, every body pixel has one of the 4 groups, regions match the outfit's top/bottom/shoes split, the rule gives the same regions on M00 and M44 (same face counts per region), and a second test style (long sleeves + long trousers) added only as a table row gives correct regions with no code change.
- Size: M. Blocked by: owner OK on the option M grid.

## PX3. Light to index cell and preview, front
- Goal: the first real pixel body.
- Content: light and up-normal passes, tone per pixel from the constants, index cell (red group, green column, blue opacity) and a coloured preview through `palette.png` rows. The view is a setting (any angle around the body, camera and light from the constants), not hardcoded front/side. The light-to-code step is plain per-pixel maths (thresholds and a table lookup) so it can later be copied into a phone shader.
- Done when: P1 and P2 pass on M22 front; preview PNG written; run time printed; one extra angle (45 deg) renders without code change.
- Size: M. Blocked by: PX1, PX2.

## PX4. Outline and 2 px bands
- Goal: the lifter style rules.
- Content: outline inside the silhouette on the shadow rim only, lit rim in the group's darkest column (STYLE.md rule 3); bands narrower than 2 px merged into a neighbour; 4-neighbour cleanup.
- Done when: P3, P4, P5 pass on M22 front.
- Size: M. Blocked by: PX3.

## PX5. Mitten hands and the P6 report
- Goal: hands read as mittens; thin parts are measured.
- Content: mitten rule (merge the hand region per body), P6 report of thinnest wrist and ankle width and arm-to-torso gap.
- Done when: M22 hands are one solid shape per side with no 1 px gaps; P6 numbers printed for M22.
- Size: S. Blocked by: PX2.

## PX6. Side view
- Goal: same body from the side, same fixed light, using PX3's angle setting (90 deg), not a separate code path.
- Done when: P1 to P5 pass on M22 side; head and feet rows equal to the front view.
- Size: S. Blocked by: PX3.

## PX7. Pilot sheet and check page
- Goal: the owner judges P1.
- Content: M22 front and side in the 5 skins x 4 outfits, at 3x, 4x and 6x, next to today's lifter at the same scales; PASS/FAIL + note per picture, marks kept in the browser and exportable; served over http on port 8139.
- Done when: page loads with 0 broken images; marks survive reload.
- Size: S. Blocked by: PX4, PX5, PX6.

## PX8. App test with a committed fixture
- Goal: prove the app can colour the new art.
- Content: copy one pilot cell into the test fixtures; a small test in the style of `test/palette_atlas_test.dart` colours it with each of the 5 skins and 4 outfit rows through the app's own recolour code.
- Done when: that one test file passes (`flutter test <file>`), and `flutter analyze lib test` is clean.
- Size: S. Blocked by: PX4.

## PX9. P2: extreme bodies (LATER, owner OK)
- Goal: catch what breaks on lean, fat, superhero, short and tall bodies.
- Content: confirm the body set with the owner (option M builds height 3 only now; superhero was reworked); build missing bodies; run the pixelizer and checks on all; P6 table; add them to the check page.
- Done when: all chosen bodies render; P1 to P5 results and the P6 table are on the page for the owner to mark.
- Size: M. Blocked by: PX7 and the owner's OK.
