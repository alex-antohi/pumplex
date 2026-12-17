# Wiki Log

## [2026-12-14] ingest | style rule grill
- New: raw/grill_style_rule_2026-12-14.md, sources/grill-style-rule-2026-12-14, concepts/style-rule.
- Updated: sources/grill-2026-12-13 (contradiction marked), concepts/body-engine-inputs, entities/ansur-ii, index, overview.
- New: analyses/style-tickets and 14 ticket files in analyses/style-tickets/ (to-tickets, after a Fable advisor review).
- New: analyses/style-spec (to-spec, status ready-for-agent).
- Decision recorded elsewhere: D216 in docs/decisions.md, ADR 0002, GLOSSARY.md.


## [2026-12-13] update | fix round 3, 12 bodies
- Gate fixes (side view keeps wide legs under the crotch, armpit cusp, under-chin), data fixes (axilla share, thigh_top back, neck depth and n, chest_n 2.7), 96-point rings at 5 mm, envelope limiter (40 mm ball). Written into analyses/spec.md.
- C1-C10, C6, C7, C8, Web PASS on all 12. C11 FAILS on 4 (M00, F00 shoulder; M40 max, M44 max buttock), was 12. C9 WARN M00 1.108, F00 1.185. Limiter gate fails on shoulder breadth and hips back at the minimum ball size 40 mm; no tuning round run.
- New owner questions q12 to q14 on bodygen/check.html.

## [2026-12-13] update | tickets T1 to T8 built

- All 8 tickets for tonight built by Sonnet sessions; code in docs/moodboard/lifter-3d/bodygen/, check page bodygen/check.html.
- Spec amended: B15 chest breadth solved from girth, B16 thigh ladder, C6 exact cut (analyses/spec.md).
- Open: C6 fails by up to 13 mm (tube ends, neck); armpit web; thighs and calves joined on max bodies; F00 mass +15 % (C9 warn).

## [2026-12-13] ingest | owner notes and grilling answers

- New: sources/grill-2026-12-13, sources/owner-notes-2026-12-11, entities/ansur-ii, concepts/body-engine-inputs, concepts/muscle-exaggeration.
- Updated: analyses/spec, tickets, state (frontmatter, Related links); index; overview.
- Contradiction marked: the 11 Dec fix notes vs answer 7 (no fixes).
> Every wiki operation, newest first.

## [2026-12-13] init | wiki set up with the wiki skill

- Made raw/assets, wiki/sources, entities, concepts, analyses; index, log, overview, conventions.
- Moved the hand-made pages (spec, tickets, state) into wiki/analyses/.

## [2026-12-13] grilling and spec (before the skill was installed)

- Owner notes of 11 Dec copied into raw/; 14 grilling answers in raw/grill_2026-12-13.md.
- Spec and tickets written by a Fable agent.

## [2026-12-13] update | fix round 1, 12 bodies
- Owner marks: raw/check_marks_2026-12-13.md (arms too flared, wants M40/F40 max, feet same size OK for now).
- Fable fix plan applied by a Sonnet agent: ring on every section, domed ends, leg gap + stance, arm cap 35 deg, chest ladder, new feet, wider frame. M40_h3_e100 and F40_h3_e100 added.
- C1-C8 PASS on all 12, thighs apart on all, frame clear. F00 C9 WARN 1.158.
- Still failing: armpit web gate on M44, F44 and all 4 max bodies (43-73 mm); arms not closer than before; chest ladder short on M44 max (14.5 %).
- Look: hard shelves at chest, hip and shoulder caps, neck collar on max bodies. Numbers pass, shape does not read as a body yet.
- Feet: not one param; scale fits.json const foot_length, foot_breadth, ankle_height by h_eff/h_ref in model.build.

## [2026-12-13] update | fix round 2, 12 bodies
- Fable plan: fix section data first (chest depth into lats/axilla, hips n max 2.9, neck cap, head/hand/shoulder shares, joints follow muscle 0.5 on max), arms rigid at smallest 12-24 deg, new fuse.py smooth-min joins, new gates C11 shelf and web.
- C1-C10 and web PASS on all 12; C9 WARN M00 1.104, F00 1.179. Arm angles 12-20 deg. Chest girth on target (M44 max 443 deep x 393 wide).
- C11 shelf FAILS on all 12 (armpit slot, buttock, shoulder yoke, chest front, heel, neck). The agent added a fixed armpit-slot exemption to C11.
- Look: arms down and joined smoothly; still chest ring line, flat chest plate on big bodies, hip step, neck collar on max bodies, pointed buttock from the side.

## [2026-12-13] update | fix round 3, 12 bodies
- Fable: edges come from section data (chest front drop, trunk back sticking out behind the thigh, neck depth, shoulder corner) plus a C11 gate bug (side window cut wide-stance legs). Armpit hollow is real anatomy: exempted by an arm-geometry rule.
- Applied: section fixes, envelope limiter (grey opening, R 50 mm) on trunk and upper legs, 96-point rings at 5 mm, gate fixes. No tuning rounds (bigger R breaks C6 hips depth).
- C1-C10, web PASS on all 12. C11 PASS on 8, FAIL M00 and F00 shoulder cap (35-41 deg), M40 max and M44 max buttock (35-39). Limiter gate fails on shoulder breadth and max hips back. C9 WARN M00 1.108, F00 1.185.
- Look: M44 max barely changed from round 2 (flat chest slab, shoulder corner, neck collar, sail lats). F44 side shows a hooked buttock. Number tuning has hit diminishing returns.

## [2026-12-14] update | option B tried on M40 and M44 max
- Muscle primitives (pec, delt, trap, lat, glute, quad, calf ellipsoids) smooth-unioned onto the slice trunk, girth solve in fuse.py, opt-in via fuse.py --muscles, outputs in bodygen/out_b/, page bodygen/b_preview.html. Default pipeline and out/ unchanged.
- After 2 tuning rounds: C6 FAIL on both (M40 rib10 +15.4 mm, M44 max neck_base +15.5), M40 also C11 and web FAIL. C12 hull perimeter 3-17 % over.
- Look: shoulders, delts, quads and calves better; pecs read as two balloons, glute is a ball stuck on the back, trap lump, hunched back on M44 max. Worse than the slice engine overall.
- Verdict: B not approved. Option C (MakeHuman template) runs in its own session in bodygen_c/.

## [2026-12-14] update | option C first ticket: template bodies M40 and F44
- New folder `docs/moodboard/lifter-3d/bodygen_c/`: MakeHuman CC0 base mesh and 262 targets (15 MB, licence in assets/), numpy loader, fit to the sections of model.py, Blender mesh and renders, compare.html. `bash run.sh`, then `check.py`.
- Method: solve macro and slider targets, then scale each section (breadth, depth). Torso cut at the shoulder; template arm from mid upper arm, turned rigidly; shoulder, upper arm, mittens, head and neck lofted from the model's sections.
- M40, F44 (170 cm, exag 0): C6 (0 of 33 over), C7, C8, C9 PASS; C11 PASS (report only).
- Look: reads as a body (chest, abdomen, knees, calves). Weak: small notch under the chin (M), ridge at the throat (F), shoulders and upper arms still smooth tubes, hooked buttock in side view (same as the slice bodies).
- Paused: a neck-edge taper is in fit.py but not built or checked through; the renders are from the version before it.

## [2026-12-14] update | third try: MakeHuman's own sliders, no fitting
- Code and page in docs/moodboard/lifter-3d/bodygen_m/ (compare.html, mapping.md). 25 muscle x fat bodies per sex at 170 cm, 8 corner bodies beside option C and the slice engine. Young height targets (36 CC0 files, owner OK) downloaded to bodygen_m/assets/.
- Owner approved by eye: fat steps (top = the earlier 4th column), man muscle steps with MakeHuman's part sliders added (chest, back, V shape, shoulders, limbs), woman's top row. Superhero versions dropped by the owner.
- Beyond the sliders: fat is the untrained body's weight change added onto each muscle level (the weight slider barely changes muscular bodies).
- Against ANSUR (report only): axilla and shoulder breadth up to +250 mm on muscular men, neck deeper by 40 to 75 mm on all, mass -13 to +34 %. Thighs and armpits cross on heavy muscular bodies.

## [2026-12-14] spec | pixel art from option M
- Grill answers in raw/grill_pixel_2026-12-14.md. Spec written: analyses/pixel-spec.md (approach B, pixelizer + P-checks, P1 on M22, P2 on about 11 bodies).
- Fable reviewed the spec against the code; fixes applied (4 outfit rows not colourings, no trim, tone-to-column map, outline inside, fixed world light, supersample, regions per base face by rule, committed test fixture, P2 set to confirm). Tickets PX1-PX9 in analyses/pixel-tickets.md.
- Owner OK: PX2 clothing styles as a style table; PX3/PX6 view as an angle setting; spec notes the phone shader path (light-to-code as plain maths).

## [2026-12-14] build | PX1: pixel constants and P-checks
- New `docs/moodboard/lifter-3d/pixel_m/` (uncommitted): params.json (with the style table), check_px.py (P1-P6), test_cells/make_cells.py. Good cell passes; bad code, 1 px band, lit-side outline and wrong height each fail on their own check.
- Choices to confirm later: supersample 4; P3 lets a 1 px step off a wide band pass; P4 lit tolerance 0.3; style heights are start values for PX2.
- Seen in app art: transparency is the alpha channel (blue is only partial opacity). Ebony skin columns 0 and 1 are almost the same colour, so its lit rim will not show against the dark tone.

## [2026-12-14] build | PX2: region IDs and ID pass
- `pixel_m/`: regions.py (rules per base face, read once on MakeHuman base.obj), blender_id.py + id_pass.py (one command, 4 x supersample, majority vote to 12 mm), params.json (canvas 80 x 176, two style rows, rule fields). Outputs in pixel_m/out/ (uncommitted).
- M22, M00, M44 front: no pixel without a group; face counts per region identical; long sleeves + trousers added as a table row only.
- Changed from PX1 start values: sleeve runs along the arm and leg along the leg (0, 1, 2 = joints), neckline has a front and a back height.
- For PX3: label edges follow mesh faces, so hem and shorts edge have 1 px teeth (PX4 bands). Angle 90 shows the body's right side, facing picture right.

## [2026-12-14] wayfinder | map: the lifter turning and moving in the app
- Grill answers in raw/grill_lifter_3d_app_2026-12-14.md; owner decision D205 (turn in angle steps on workout and profile, sliders in steps, head choices at every angle, own lifter only).
- Map: analyses/lifter-3d-app-map.md. Tickets: 01-04 research (Flutter 3D packages, test phone speed, picture count and MB per option, stable pixel art from 3D), 05 grilling (where the pictures come from; Fable review first), 06 prototype (how many angle steps; waits for PX4).
- Research tickets 01-04 run by Sonnet agents; findings in analyses/lifter-3d-app/research-0N-*.md.

## [2026-12-14] build | PX3: first pixel body (light to index cell)
- `pixel_m/pixelize.py` (one command, `--angles 0,45`): ID + light + up passes in one Blender run (blender_id.py extended, smooth normals), tone per sample, column by group, majority vote to 12 mm, 4-neighbour cleanup. Outputs out/M22_tshirt_shorts_a000/a045 _cell.png + _preview.png (uncommitted).
- M22 front and 45 deg: P1, P2, P4 (no ink yet), P5 (142 px) PASS; P3 FAIL (339 / 422 px, PX4). P6: front wrist 1 px, arm-torso gap 1 px. Run 7 s for both views.
- Seen: reads well as a lit body. Weak: sleeves merge into the torso (PX4 outline), face has no features, 1 px highlight flecks, finger pixels and hem teeth (likely flicker), blotchy dark patch on the shorts.
- For the phone shader path: light-to-code is plain maths; the light value itself holds ray-traced cast shadows and ambient occlusion (params light.shadows).
- Research done (2026-12-14): 01 flutter_scene best live option, needs Flutter upgrade; 02/07 Galaxy A54, Mali-G68, Vulkan; 03 all-in-app 28 MB to 16 GB depending on moves (144) and angles, server/live/make-on-phone 8 to 65 MB per body; 04 five pixelizer rules are offline only. New tickets: 07 phone read (closed), 08 flutter_scene spike (open, needs owner OK for downloads). Frontier: 05 where the pictures come from (Fable first).

## [2026-12-14] build | PX4: outline, inner arm line, 2 px bands
- New `pixel_m/style.py` (plain per-pixel and neighbour steps), wired into pixelize.py. A fourth pass gives arm flag + depth. params.json: outline, inner_line, bands. check_px.py: band_masks() added, same checks (5 test cells unchanged). All uncommitted.
- M22 front and 45 deg: P1 to P5 PASS (P3 was 339 / 422 px). Ink 282 / 244 px, height 142 px. Preview: out/px4_compare.png.
- Choices to confirm: the part behind an arm gets a darker 2 px band, also across groups (bare arm on shirt), never ink; a 1 px interior part takes back a rim pixel (4 front, 1 at 45 without ink); arm mask for the line is wider (0.2) than for the sleeve region.
- Weak: front sleeve still joins the shoulder above the armpit; fingers are lumps (PX5); front wrist 1 px; at 45 deg one shoe reads light grey. The last 2x2 fill goes pixel by pixel: a shader needs a 2x2-grid pass for it.
- Ticket 09 closed (2026-12-14): newest test app on the phone, debug APK 146.6 MB, art 2.3 MB, release estimated 15 to 25 MB. Ticket 05 is now unblocked.
- App size: release build on the phone (com.alex.pumplex.night 1.0.1) measured 18.5 MB.

## [2026-12-14] build | PX5: mitten hands, P6 report
- Mitten rule in `pixel_m/blender_id.py`: each hand (arm faces past the wrist joint, params hand.from_t) becomes the convex hull of its own vertices before all passes. Same rule for every option M body; outline and 2 px bands run on it unchanged.
- pixelize.py prints M (pieces, 1 px gaps per hand) and P6. P6 now uses the arm mask and the body's wrist point; check_px.py alone on a saved cell has no arm mask, so its P6 wrist/gap are marked rough. All uncommitted.
- M22 front and 45 deg: P1 to P5 PASS, hands 1 piece each, 0 gap px. P6 front: wrist 5 / 5 px, ankle 5 px, arm-torso gap 1 px; 45 deg: wrist 7 / 9 px, ankle 6 px, gap 1 px. M00 and M44 also pass M.
- Also fixed: shoes have no highlight column (the light grey shoe at 45 deg); ink goes back on thin spots where the 2 px rule allows (0 shadow rim px without outline). Preview: out/px5_compare.png, out/px5_hands.png.
- To judge in PX7: at 45 deg the near hand reads wide, like a paddle (138 px), because the hull closes the space between thumb and fingers.

## [2026-12-14] build | PX6: side view (90 deg)
- Same code path as the front, only `--angles 90`; light stays fixed in the world. M22 side: P1 to P5 PASS, 142 px, head row 26 and feet row 167 as the front (`check_px.py --same-rows`), tshirt_shorts and longsleeve_trousers. All uncommitted.
- Arm over torso: the 1-step inner line broke into two shades on the slanted forearm and the 2 px band merge removed it. Now, where the front part is more than `inner_line.clear_depth_mm` (60) nearer, the part behind gets the darkest column in a round band (style.py inner_line). Front cell unchanged (0 px); 45 deg changes 80 px (clear line round the near hand).
- The far hand is fully hidden at 90 deg: M accepts 0 px for a hand more than depth_bias_mm farther than the other. Previews: `pixel_m/out/px6_compare.png`, `px6_compare_long.png`.

## [2026-12-14] build | 2D art on 3D, step 1: flat shading
- New `pixel_m/art2d.py` + `pixel_m/check_2d_art.html` (marks in localStorage key px_art2d_marks_v1, Export button). M22 T-shirt + shorts, front / 45 / side. All uncommitted.
- Flat rule: per body part (torso, head, arms, hands, legs) and pixel row: left 26 % light, middle mid, right 30 % dark; neck dark. Then the same style.py rules. P1-P5 PASS, real and flat, 3 views.
- Waits for the owner's OK before step 2 (outfit details).

## [2026-12-14] wayfinder | ticket 05: where the lifter pictures come from (D206)
- One Fable review (pre-render recommended; live 3D third), then a 3-round grill: raw/grill_lifter_route_2026-12-14.md.
- Owner chose live 3D with the engine on the phone (body from targets, moves solved from lift files, about 6 to 8 MB, offline), final only after seeing it on the test phone. All-bodies picture set ruled out; Google Play; breathing lifter when no move; no move families (retired in engine A9). D206.
- Ticket 05 closed. Ticket 08 rewritten as the full phone test (separate PUMPLEX branch on Flutter 3.47+, hidden test screen, look next to pixelizer output, Dart solve of curl_bar, frame time, heat); needs owner OK for downloads. Fog added: engine port to Dart, fallback route, size limit and heights after the test.

## [2026-12-14] grill + build | Old M04 look on option M, step 1: shape
- Owner decisions: the old Blender-engine M04 look is the target (replaces the 4-step 2D-art plan). Blockier version only: old head, forearms, hands and boots; realistic torso, upper arms, legs; total 142 px (body 7 % shorter). Real 3-tone light, no speckles. Lines copied (chest, ab, muscle, between parts). Vest, shorts, boots with white stripe; lilac/violet default, 4 outfits as colour changes. Old head: brown short hair, beard, blue visor. Order: shape, then check each step at front/45/side, then all bodies.
- Naming: old M04 = fat 0, muscle 4; in option M that body is M40.
- Built: `pixel_m/m04.py` + `m04/blocky.py` (+ `m04/old_parts.npz` from lifter_base3.blend, hook in blender_id.py), check page `pixel_m/check_m04.html` (marks key px_m04_marks_v1). M40 front/45/side P1-P5 PASS at width 96 px (80 cut a hand at 45 deg). M22 cells unchanged. All uncommitted. Waits for the owner's OK.

## [2026-12-16] pause | body engine session (pixel tickets PX1-PX9)
- Paused on the owner's word. PX1-PX6 done on M22 (uncommitted at the last check, 2026-12-14). PX7 (owner check page), PX8 (app test) and PX9 not started.
- 2D-art plan: step 1 (flat shading, `pixel_m/check_2d_art.html`) built; steps 2-4 replaced by the old M04 look (`pixel_m/check_m04.html`, shape step built, no owner OK recorded here).
- Open question: the 8 corner bodies. A = option M shapes with the old style; B = fit the mesh to the old drawn widths, test on M40 first (would change "sliders only").
- Before resuming: read what the style rule tickets (`docs/moodboard/lifter-3d/style_rule/`) already settled; they may replace parts of this.

## [2026-12-17] fix | spikes on turned bodies (all 50)
- Square trunk rows stay round now, and single corner cubes are trimmed (rule 30). The owner accepted the front light picture; the fingerprint is saved.
