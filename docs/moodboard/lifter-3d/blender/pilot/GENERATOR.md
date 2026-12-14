# GENERATOR: all 50 bodies from real data, in one pass

Plan only (13 Dec 2026). Engine-independent: this file says how a body is made; the lift engine only reads its outputs.
Replaces the row-by-row method of SHAPE-RULE.md (2D art widths + depth rules, rounds 1 to 5). Round 5 was not built; its aims (balance, real proportions) are part of this plan.
Prototype, run, no Blender: `pilot/generator/gen_proto.mjs` -> `gen_proto_out.txt` (sections, volume, centre-of-mass height for the 50 bodies from ANSUR II in 6 ms). Nothing else is built.

## 0. What the prototype already shows

- ANSUR II gives every section we need per sex, as a straight line in BMI (`measure / stature = a + b x BMI`), from 1986 women and 4082 men.
- **Heights agree with today's skeleton where it matters:** knee Z -105 (today -104.5), navel -65 (belt joint -67.5), shoulder -40 (today -39 to -44), neck -34 (set).
- **Heights differ at the legs:** real thigh and shin are 29 px each and the foot 5 px high; today's are 19, 19 and a 21 px tall shoe. Today's figure has short legs and big boots. That is a style choice, kept as ONE table (section 2), with the real heights as a switch on the page.
- **Fat maps cleanly:** one fat level = 7 BMI points makes the data's waist step 5.2 px and thigh step 2.7 px, against today's 6 and 3.
- **One breadth factor cannot give today's lower legs.** Trunk and thigh need about x 1.65 of life; today's knee, calf and ankle are x 2.1 to 2.6 (columns). With one factor the lower legs come out slimmer than today (M00 knee 12, calf 12.6, ankle 8.3 px against 15.6, 16, 13). This is the main visible change, M04 included.

## 1. Inputs

| Input | What it gives |
|---|---|
| `shape_plan/balance/ansur/*.csv` | per sex: `a`, `b` of every measure / stature against BMI (fitted once, saved as `generator/fits.json`) |
| Body code | sex, fat 0..4, muscle 0..4 |
| `generator/style.json` | the few style numbers of section 2 (global, not per body) |
| `generator/steps.json` | what a muscle level adds per section (today's steps, measured once) |
| Today's art | head and face, hair layers, palette, outfit masks (section 6) |

### Fat and muscle levels (the owner's five steps stay)

- **Fat level f -> BMI = 20 + 7 f** (20, 27, 34, 41, 48). 7 is the one calibration number: it is the BMI change whose real waist growth matches today's waist step. Every section then grows by the data's own slope. Levels 3 and 4 are past most of the data (few people over BMI 35): the straight line is extended, said plainly.
- **Muscle level m adds today's step**, per section, from `steps.json` (px of breadth a level adds, depth = 0.75 x that). Real data has no "muscle level" and the lifter's level 4 is far outside it (shoulders .47 of height against .29), so muscle is style, kept exactly as today.
- Fat and muscle add up (today's art already does: thigh 17, +6 for muscle 4, +12 for fat 4 = 35).

What one fat level adds, today against the data (px of breadth):

| Section | Today (art / round 4c) | Data, men / women |
|---|---|---|
| Waist | 6 | 5.2 / 5.7 |
| Thigh top | 3 | 2.7 / 3.1 |
| Calf | 1.5 | 1.3 / 1.4 |
| Knee | 2 | 1.3 / 1.5 |
| Hips | 6 | 3.2 / 4.3 |
| Chest | 6 | 2.0 / 2.5 |
| Ankle | 1.2 | 0.2 / 0.2 |

- Waist, thigh, calf: today's step within 15 %. Chest, hips, ankle: today's art adds 2 to 6 times what real bodies add in breadth (real fat goes into chest DEPTH: +2.6 to 3.1 px a level).
- **Default: the data's steps** (five equal steps a level, the same count and order as today, sizes as above). **Switch on the page: "today's steps"** (the left column for every section). The owner picks by looking; no other difference between the two builds.

What one muscle level adds (today, from the male corner bodies; exact table = builder step 2): shoulders (outer) 10.5, chest 3.8, hips 3.3, waist 1.5, thigh 1.5, calf 1.5, ankle 1.5 px.

## 2. Style: the only numbers that are not data

| Name | Value | Meaning |
|---|---|---|
| `KB` | 1.65 | breadth factor on life at the game's height (the figure is wide and boxy) |
| `KD` | 0.70 | depth factor on top of KB (the figure is flat) |
| `N` | 2.6 trunk, 2.3 limbs | superellipse exponent (boxiness of a cross-section) |
| Heights | table below | where the landmarks sit in game px |
| Head, shoe | from art | big head (27 px), big shoe (29 x 21 px), same on all bodies |
| Min size | 6 px | no section thinner than this (readable at 1 px = 1 cube) |

Heights (Z, px; floor -142; the same for all 50 bodies, sexes within 1 px by the data):

| Landmark | Today (default) | Real proportions (switch) |
|---|---|---|
| Neck base | -34 | -34 |
| Shoulder | -42 | -40 |
| Chest (bust) | -50 | -49 |
| Belt / navel | -67.5 | -65 |
| Hip joint | -85.5 | -76 |
| Crotch | -84 | -80 |
| Knee | -104.5 | -105 |
| Ankle | -123.5 | -134 |

No per-row and no per-body number exists anywhere else. `KB`, `KD` and the heights switch are on the page for the owner.

## 3. The body: 18 cross-sections

Legs (each): ankle, calf, knee, low thigh, mid thigh, high thigh. Trunk: hips / buttock, iliac crest, waist (navel), tenth rib, chest / bust, shoulder, neck. Arms (each): deltoid, biceps, elbow, forearm, wrist.

For a section s of body (sex, f, m):

`breadth = KB x scale x P_b(s, sex, BMI(f)) + m x step_b(s)`
`depth   = KB x KD x scale x P_d(s, sex, BMI(f)) + m x 0.75 x step_b(s)`

- `P` = the fitted measure / stature; `scale` = px of neck-base height / real cervicale height (the body from the neck down is the real body; the head sits on top from the art).
- ANSUR measure per section (`gen_proto.mjs`, `SEC`): girth / pi for limbs and neck; hip breadth and buttock depth; waist breadth and depth; chest breadth and depth; bimalleolar breadth; biacromial and bideltoid breadth. Five sections have no direct measure and are set between neighbours by a fixed share (knee, mid thigh, tenth rib, iliac depth, shoulder depth): listed in the script, to be reviewed in step 1.
- **Front / back shape.** Each section is two half superellipses, front reach F and back reach B, `F + B = depth`. The split is one table of 7 numbers (share in front at fat 0 -> fat 4): chest .58 -> .62, bust (women) +.04, tenth rib .55 -> .65, waist .55 -> .70, iliac .50 -> .60, hips .40 -> .42, thigh .50, calf .40. Belly forward, buttock and calf back; data-shaped (waist depth grows faster than buttock depth), sizes are mine and shown on the page.
- **Between sections:** monotone cubic through the 18, so no bump that is not a section. Muscle bulges (calf, quad, biceps, pec, glute) are extra half-sine bumps on the back / front reach between two sections, height = `m x bulge(s)` from `steps.json`; fat adds none (soft).
- **Rows are whole px:** every row's breadth is rounded to an even number of cells (the axis is on a cell edge; Round 3c).

### Balance and posture (Round 5's aims, built in)

1. **Stacking:** each trunk section is centred so its own area centre lies on the body line (centre offset = -(share in front - 0.5) x depth). The belly then sticks out in front and the buttock behind without moving the mass: no stagger by construction.
2. **Lean:** the body line is straight from the ankle and leans forward so the whole centre of mass sits 3.0 deg ahead of the ankle (2.5 to 3.5 in life). Solved per body in closed form from the section volumes (prototype: 3.2 to 3.4 px ahead at the mass height). It is the REST POSE (ankle angle in the skeleton json); the mesh rows are built upright.
3. **Legs:** hip joint X = half the high-thigh breadth + 1; ankle X = 0.963 x hip X; female knee toward the middle by 4 deg more than the male (Q angle). Stance and the thigh gap follow.
4. **Arms:** hang from the shoulder joint, abducted just enough to clear the hips (computed, as Round 2 R9).

## 4. Voxels and meshes, outside Blender

- `generator/gen_body.py` (numpy; Blender's bundled python runs it without Blender): sections -> rows -> filled cells per part, 1 px = 1 cube.
- **Parts** as today (head, chest, belly, shorts / pelvis, thighs, shins, shoes, shoulder caps, upper arms, forearms, hands, traps, blades), cut at the skeleton's joint rows.
- **No cracks, by construction:** at every joint the child part carries a ball (radius = the smaller half size of the joint's section) that sits inside the parent; the parent's end row is solid. The chest / belly cut and the trap / blade cut reuse today's rules (overlap rows, skin weights 0 on the cut planes), ported to numpy.
- **Mesh:** faces between a filled and an empty cell, merged per part; written as `<Body>/<part>.npz` (vertices, quads, per-face code). Check outside Blender: every edge used an even number of times.
- **Blender only imports and renders** (`import_body.py`: npz -> mesh objects, parent to the joints, save the blend; `render_body.py` as today).

## 5. Outputs for the lift engine (same formats)

- `engine/skeletons/<Body>.json`: same keys (`joints`, `landmarks`, `bones`, `parts` with boxes and voxel counts, `total_voxels`, `com`, `metrics`, `rules_used`, `flags`); joints from the heights table and the section centres; `rules_used` names this generator and the style numbers; new key `rest_pose` (the ankle lean).
- `shape_report.json` per body: part boxes, voxel counts, mass share, feet, traps, blades centre, balance, the checks of section 7.
- **M04 is regenerated like the others** and is no longer a fixed reference; its byte-identity tests end. The old M04 files stay in `pilot/M04/` for the before / after page.
- **The 50 are re-solved** by running the engine's own solve over the 50 new skeleton files (engine side, one batch, no change to engine code). Anything in the engine that holds an M04 number (not the skeleton) is listed by the engine side before that batch.

## 6. What stays from the art, and how it attaches

| Kept | Attaches by |
|---|---|
| Head and face | built as today from the body's front head picture (G1 zones); sits on the neck section: neck width = the data's neck breadth, even; neck socket radius = half of it |
| Hair | shells and blobs on the skull (G2); sized from the hair layer of that body's cell |
| Palette ladders | from the palette rows (G4.2); tones by the render light |
| Outfit masks (D203) | each 2D mask cell is read in body coordinates: row -> share of the way between two landmarks, column -> share of the row's half breadth. The same shares on the generated body give the covered surface; runs that touch the outline go round as rings (G3.2). No mask is redrawn |
| Shoes, hands | today's parts, placed at the ankle and wrist sections |
| Detail marks (navel, knee crease, pec line) | the mark's landmark-relative position, as for masks |

## 7. Checks (every run, all 50, printed in one table)

1. **Data ratios:** depth / breadth of chest, waist, hips divided by KD inside the real range of that sex and BMI class (+-10 %); hip / shoulder breadth and waist / hip within the class range at muscle 0.
2. **Balance:** centre-of-mass line 3.0 deg +- 0.25 in the rest pose; stagger of trunk centres <= 1 px; rear point behind the heel and front point past the toe reported.
3. **Steps:** for every section, breadth, depth and volume rise with each fat level and each muscle level (never fall), and each level's step is within 20 % of the level before (even steps).
4. **Closed and whole:** odd edges 0 on every part; the crack test (hole that stays with head and arms left out) 0 on the 4 scapula poses, run on 8 bodies.
5. **Readable:** no section under 6 px; front outline mirror-exact; side view shows chest over waist, glute over waist-back and over thigh by >= 2 px (>= 3 from fat 2).
6. **Outfits:** 0 skin gap in any ring (waistband, hem, shoe top) at 16 angles, on 8 bodies x 4 outfits.
7. **Run time:** printed. Target: all 50 generated (sections, voxels, meshes, json) in under 2 minutes without Blender; import + front and side render under 15 minutes for the 50, one Blender at a time.

## 8. Builder steps (Sonnet), each with a PASS test

1. **Fits.** `fit_ansur.py` -> `fits.json` (per sex, per measure: a, b, lean-class mean, n). PASS: reproduces `ansur_ratios_out.txt` to 3 digits; the five in-between sections listed with their shares.
2. **Steps table.** Measure today's muscle step and fat step per section from the 2D art of the 25 male bodies (rows nearest each landmark) -> `steps.json`. PASS: the corner values above (shoulders 10.5, chest 3.8, thigh 1.5; fat waist 6, thigh 3) come out within 0.3 px; steps are even across levels within 20 %, else the section is named.
3. **Sections.** `sections.py`: body code -> 18 sections (breadth, depth, front share, height, centre). PASS: equals `gen_proto_out.txt` for M00, F00, M04, M40, F44 within 0.1 px when run with the prototype's style numbers; check 3 passes on all 50.
4. **Skeleton + balance.** Joints, cut rows, centre of mass, rest lean -> skeleton json and report. PASS: json loads with the engine's `fk.load_skeleton` unchanged; check 2 on all 50.
5. **Voxels + meshes** (`gen_body.py`). PASS: odd edges 0 on every part of all 50; volume within 2 % of the sections' integral; all 50 in under 2 minutes.
6. **Import + traps and blades.** PASS: crack test 0 on M00, F00, M04, F04, M40, F40, M44, F44; joints in the blend = the skeleton json (0.000).
7. **Head, hair, outfits, palette** (section 6). PASS: check 6; the head's neck meets the trunk with 0 background px at rest; front render of the 4 outfits shows every mask run of the 2D cell (count of runs per row equal).
8. **Checks table + engine batch.** PASS: section 7 table for the 50, every line inside or named; the engine's solve runs on the 50 new skeletons (engine side).
9. **Page.** `pilot/generator.html`: all 50, front and side, in a 5 x 5 grid per sex, with switches: fat steps (data / today's), heights (today / real), KB (1.5 / 1.65 / 1.8), KD (0.6 / 0.7 / 0.8), and before (round 4c pilots) / after. The check table under it. Wait for the owner's look.

Estimated build: steps 1 to 5 one builder session (no Blender), steps 6 to 9 a second one. One full run of the 50 with front and side renders: under 20 minutes.

## 9. Open for the owner (shown as switches, not asked in chat)

1. Lower legs: slimmer than today's (one breadth factor), or keep today's columns (that would be a second style number for the legs)?
2. Fat steps: the data's, or today's (chest, hips, ankle grow 2 to 6 times more in the art)?
3. Heights: today's short legs and tall shoes, or the real ones?
4. KB and KD.

## 10. Study of the built generator (13 Dec 2026): what makes the bodies less real, and the ranked fixes

Looked at: the 16 generated frames (`generator/frames/<Body>/front|side.png`), today's frames (M04, M00_FLAT, F40_FLAT this round; the other five in rounds 3 to 5), `sections.py`, `gen_body.py`, `out/<Body>/sections.json`, `out/checks.md`, and the ANSUR files. Prototype (read only, Node): `shape_plan/gen2/study.mjs` -> `study_out.txt` (55 measures per stature, by sex, with the BMI slope; head and neck included), `shape_plan/gen2/muscle.mjs` -> `muscle_out.txt` (where muscle goes). Nothing in `generator/` was edited. All px below: KB 1.65, scale 122 px per stature, so 1 % of stature = 2.0 px of breadth.

### 10.1 Findings (what is seen, and its cause in the code)

| # | Seen in the frames | Cause | Real (ANSUR) |
|---|---|---|---|
| A | F40, F44: the hands are a few loose pixels; M40: arms half buried | arms are filled with `overwrite=False` at x = biacromial/2, so every arm cell inside the hips or chest is dropped | the arm sits outside the trunk: bideltoid grows 20 % per 14 BMI, biacromial 4 to 6 % |
| B | fat bodies: legs are wide columns in front, thin in the side view; shoes of M44 are slabs that touch | today's fat step adds 3.0 px per level to the BREADTH of knee, calf and ankle, depth comes from data: M40 ankle 20.3 x 7.6, calf 24.7 x 13.1; shoe width = 1.25 x ankle + 4 | calf +24 %, ankle +15 %, foot breadth +7 % per 14 BMI; limbs are round |
| C | all bodies: legs and arms thin from the side | KD 0.70 (the trunk's flattening) is also applied to limbs: thigh 18.1 x 14.3, calf 12.7 x 8.9, biceps 10.3 x 7.2 | limb depth / breadth is 0.9 to 1.1 |
| D | M04 is pear shaped, not muscular: hips 48.7, chest 40.7, waist 39.0 | muscle steps measured on art rows: hips 3.25, waist 2.0, ankle 1.5, wrist 1.12 per level; depth = 0.75 x breadth everywhere | muscle goes to shoulders, chest depth, arms, thighs; waist 0, hips little (10.3) |
| E | side view is a straight tube: no buttock, no lumbar hollow, no chest or bust in front, belly is symmetric | `centre=True` moves EVERY trunk row onto the body line (stagger 0.9 px by construction); legs have front share 0.5 and no centre offset | buttock and upper back behind, chest and belly in front; a real standing body staggers a few px (M04 today 2.5) |
| F | shoulders: a straight slope from neck to arm (a cone), no trapezius, no round cap | only two sections (neck -34, shoulder -42) joined by one curve; the cap is 0.8 x deltoid, 3 px above the joint | neck column, then neck base (wider), then acromion 5.6 px below the cervicale; the deltoid is the widest point |
| G | fat bodies: thin neck under a wide head | neck has no fat step (M00 and M40 both 13.1); the art head grows (24 -> 28) | neck girth +20 % per 14 BMI; the skull +1 to 4 % |
| H | legs are straight posts: no knee, no calf | knee = 0.93 x mean(lower thigh, calf) so knee 12.0, calf 12.7 (M00); calf 7 px under the knee; one exponent 2.6 for all parts; legs symmetric front to back | calf belly is behind and inside, knee is narrower than the calf, the shin front is straight |
| I | trunk has a notch at the waist; long empty spans | iliac (-67.8), waist (-67.5), rib10 (-63.8) sit within 4 px; nothing between hips and waist (13 px) or rib10 and chest (14 px) | waist (navel) and iliac crest ARE at the same height (0.609, 0.606): one section is enough; buttock 0.508, axilla 0.757 are missing |
| J | lower leg is a stub above a tall boot | today's heights: ankle joint 18.5 px above the floor (real 4.9 + sole), shin 19 px (real 29), thigh 20.5 (real 25.5) | malleolus 0.040, knee 0.278, crotch 0.487 of stature |
| K | hands: a blob (M04 15 px wide) or tiny; 9 px long | hand = 1.35 x wrist, 9 px | hand length 0.109 (13 px), breadth 0.049 (9.8 px); muscle adds 0.3 of the biceps step |
| L | 12 lines OUT (chest, waist, waist/hip on fat 2 to 4) | today's fat steps on breadth, data on depth | 10.2 |
| M | fat 3 and 4 are outside the data | BMI = 20 + 7f gives 41 and 48; ANSUR: 99 % are below 34.8 (F), 38.2 (M), max 40.8 / 43.5 | 10.2 |
| N | shirt reads as a tube top, shorts end at the crotch | one default outfit by landmark heights (D203 masks deferred) | not a proportion fault; listed so it is not mistaken for one |

### 10.2 Fat: five levels, new step sizes (owner: sizes may change, the number of levels stays)

Rule: fat steps = the data's (`fat = data`, already in the code), so every ratio is real at every level by construction. What is left to choose is ONE number, the BMI per level. Three variants to show side by side:

| variant | BMI at fat 0..4 | inside the data? | waist breadth at fat 4 (M, today 57) |
|---|---|---|---|
| V5 | 20, 25, 30, 35, 40 | all five measured | 47.8 |
| **V6 (proposed)** | 20, 26, 32, 38, 44 | fat 3 = the heaviest 1 %, fat 4 = one step past the heaviest man measured | 51.2 |
| V7 | 20, 27, 34, 41, 48 (today's levels) | fat 3 and 4 are straight-line guesses | 54.5 |

Steps per level in V6, px (breadth; depth after KD), against today's:

| section | M data | F data | today (M) |
|---|---|---|---|
| waist breadth / depth | 5.0 / 3.6 | 5.5 / 3.9 | 6.5 / data |
| chest breadth / depth | 1.0 / 2.7 | 1.2 / 3.2 | 5.0 / data |
| hips breadth / buttock depth | 1.6 / 2.8 | 2.1 / 3.1 | 5.75 / data |
| shoulders incl. arms (bideltoid) | 2.3 | 2.4 | 4.0 + arms |
| thigh, lower thigh, calf, ankle | 1.4, 0.7, 0.6, 0.25 | 1.6, 0.9, 0.7, 0.25 | 3.0 each |
| biceps, forearm, wrist | 0.8, 0.45, 0.1 | 0.9, 0.45, 0.1 | 0.62, 0.62, 0.38 |
| neck | 0.55 | 0.45 | 0 |
| face breadth | 0.3 | 0.3 | art: about 1 |

What each level looks like: fat 0 lean (BMI 20), fat 1 average soldier, fat 2 overweight (the top 10 %), fat 3 obese (top 1 %), fat 4 very obese. Effect: the fat goes where it really goes, to the belly and the chest and buttock DEPTH. Front view at fat 4: men become apple shaped (waist 51 wider than hips 42 and chest 35), women keep hips wider than the waist; legs and ankles stay slimmer (thigh +5.6 px instead of +12, ankle +1 instead of +12). Trade-off: fat 4 is narrower in front than today's art (waist 51 against 57, hips 42 against 59) and deeper from the side; the "everything inflates" look of the art is gone. If fat 4 must be as wide as today's, take V7 (and accept guessed levels), not today's steps.

Not proposed, and why: fitting fat on waist girth with a second marker for muscle. It makes fat add nothing to the limbs (calf +5 %), because the muscle marker soaks up general size. Fat stays on the BMI fits.

### 10.3 Muscle: where it goes (needs the owner's OK: it changes muscle step sizes, not the number of levels)

ANSUR has no muscle axis; the nearest thing is the gain per unit of forearm girth at the SAME waist girth (two-marker fit, `muscle_out.txt`). Honest limit: the forearm also follows frame size. Relative to the biceps (= 1.00), men / women:

shoulders across (bideltoid) 1.73 / 1.69, shoulder girth 1.39 / 1.20, back across (interscye) 1.27 / 0.95, chest girth 1.05 / 0.82, chest depth 0.83 / 0.78, chest breadth 0.49 / 0.48, forearm 0.82 / 0.94, thigh 0.72 / 1.10, buttock depth 0.59 / 1.17, calf 0.51 / 0.85, lower thigh 0.47 / 0.98, neck 0.51 / 0.48, hips breadth 0.28 / 0.70, ankle 0.23 / 0.38, wrist 0.19 / 0.25, waist breadth -0.11 / -0.27, waist depth 0.03 / 0.34, head breadth 0.32 / 0.24.

Proposal "muscle = data shaped": keep today's biceps step (1.88 px per level) as the anchor and the five levels; every other section = 1.88 x its ratio, breadth and depth separately (no more 0.75 rule). Per level (M): shoulders across 3.25, chest 0.9 wide / 1.6 deep, waist 0, hips 0.5 wide / 1.1 deep, thigh 1.35, calf 0.95, ankle 0.45, forearm 1.55, wrist 0.35, neck 0.95. Effect: M04 gets a V (shoulders and chest grow, waist stays), thin ankles and wrists that make the muscle read; women gain more in thighs and buttocks than men. Size check: 4 levels = +73 % biceps; the soldiers' 2 % to 98 % span is +37 %, so muscle 2 = the most muscular soldiers, 3 and 4 = bodybuilder (a style choice, as today). Trade-off: M04's hips and waist get narrower than today's art (hips 48.7 -> about 38).

### 10.4 Head and neck (now in the checks)

Game against real, per sex (head height without the neck stub = 25 px, from the skeleton metrics; widths from the 8 pilot heads):

| measure | real M / F (lean -> BMI 34) | game M00, M04, M40, M44 | game F00, F04, F40, F44 |
|---|---|---|---|
| body height in heads | 7.7 -> 7.5 / 7.5 -> 7.3 | 5.5 on all | about 5.8 on all |
| head breadth / shoulders across | 0.33 -> 0.285 / 0.35 -> 0.30 | 0.42, 0.38, 0.37, 0.35 | 0.36, 0.37, 0.34, 0.35 |
| head breadth, px | skull +1 to 4 %, face +6 to 8 % per 14 BMI | 24, 30, 28, 34 | 20, 26, 24, 30 |
| head breadth / height | 0.66 / 0.68 | 0.96, 1.2, 1.1, 1.4 | 0.85 to 1.3 |
| neck girth / head breadth | 0.76 -> 0.87 / 0.67 -> 0.77 | 0.55, 0.57, 0.47, 0.50 | 0.61, 0.62, 0.51, 0.54 |
| neck length (chin to chest top) | 6.7 -> 5.3 px (shortens 21 % per 14 BMI) | art, the same on all | same |
| F head / M head, same stature | breadth 1.05, height 1.02 | F is 0.83 wide, 0.94 tall | |

Reading: the big head is the game's style (height x 1.57, breadth x 2.3 for M00) and that is fine as one factor. What is NOT one factor today: the art head grows 25 % with muscle and 17 % with fat (real: almost nothing), so big bodies get wide flat heads on unchanged necks; and the female head is 17 % narrower than the male where the real one is 5 % wider per stature.

Proposal, as variants on the page (one global style pair KHH, KHW; no per-body fixes):
- **H-today**: art head per body (as now).
- **H-data (proposed)**: head height = KHH x scale x head height(sex), KHH 1.57 (25 px, today's); head breadth = KHW x KB x scale x head breadth(sex, fat, muscle), KHW 1.25, rounded to an even px: M 22 (lean) to 26 (M44), F 22 to 26. Head / shoulders then falls from 0.39 (M00) to 0.27 (M44), the real direction: thin bodies look thin, big bodies look big.
- **H-half**: half of today's head growth (M 24 to 29).
- Neck in all variants: girth from the data with its fat step (10.2) and muscle step (10.3): M00 13, M40 15, M04 17, M44 19; visible length = scale x neck length(BMI), 7 px at fat 0 to 4 px at fat 4.

Effect on the art: no new face or hair art is needed. The art heads already exist in widths 20 to 34; the generator picks, per sex, the existing art head whose width is nearest the target (H-data uses the 24 and 26/28 heads; the widest and the 20 px one are no longer used). Face, hair and headband are drawn on those heads, so they come along unchanged; hair stays a shape relative to the head box (G2). Outfits: the collar and neck hole follow the NECK section, which now comes from data, so shirts need the neck width from the section, not from the head; hats and headbands are part of the head art. Engine: the head part box and mass change, so the centre of mass and the rest lean are recomputed (automatic); the neck joint does not move.

### 10.5 Ranked improvements (look effect, PASS test)

| rank | change | effect on the look | PASS (all 50 unless said) |
|---|---|---|---|
| 1 | Arms in their own grid, never clipped by the trunk; arm centre x = max(biacromial/2, trunk half width at that row + arm breadth/2 - 1); rest abduction as now | hands and forearms whole on fat bodies; fat pushes the arms out | every part is ONE connected piece; hand voxels within 10 % of its sections' volume; shoulders across = KB x bideltoid(BMI) + muscle, within 2 px |
| 2 | Fat steps = data, levels V6 (10.2); limb fat from girths | legs and ankles of fat bodies real; belly deep; 12 OUT lines gone | chest, waist, hips d/b and waist/hip within 10 % of the class mean on 200 of 200 lines; ankle fat 4 / fat 0 at most 1.35; shoe width equal on all bodies of a sex within 2 px |
| 3 | Limbs round: own depth factor KDL 0.90 for arm and leg sections (KD 0.70 stays for the trunk), exponent 2.0 for limbs, 2.6 trunk | sturdier legs and arms from the side, less boxy from the front | limb depth / breadth between 0.85 and 1.10 at every limb section (wrist: 0.65 to 0.80) |
| 4 | Trunk side profile: centre the three masses (hips, waist, chest section), not every row; front and back reach interpolated separately; add a buttock section (0.508, back share 0.62) and keep the lumbar back reach small; female chest front share 0.66 at the bust height (0.723, falls with fat) | buttock, lumbar hollow, chest and belly in front; a female side view that reads | the three mass centres within 1 px of the line; row stagger 1.5 to 4 px; rearmost point of the trunk is in the buttock rows, foremost in the chest rows (fat 0, 1) or belly rows (fat 3, 4); balance lean still solves to 3.0 deg |
| 5 | Muscle data shaped (10.3), on the owner's OK | V torso, muscle readable at M04 | M04: hips breadth / chest breadth at most 1.0 (generator now 1.20); shoulders across / waist at least 2.0; waist breadth equal for muscle 0 and 4 within 1 px |
| 6 | Shoulder line: add neck base (neck base girth, at the cervicale), acromion (biacromial at acromial height, 5.6 px under the cervicale) and axilla (chest breadth at 0.757); neck is a straight column for its length; deltoid cap is a half ball of the deltoid breadth reaching the acromion height; neck gets fat and muscle steps | shoulders with a neck, a trapezius slope and a round cap, not a cone | neck column at least 3 rows of equal width; the slope from neck base to acromion is concave (second difference at most 0); widest row of the body is the deltoid row |
| 7 | Leg shape: knee = 0.88 x calf at fat 0 (anatomy constant; ANSUR II has no knee breadth: flagged), calf peak at 0.72 of the tibial height, front shares thigh 0.55, knee 0.55, calf 0.32, ankle 0.45 (anatomy), leg centre curve through the sections; merge iliac into waist | knee and calf visible in both views; no waist notch | fat 0, 1: knee narrower than calf by at least 1 px in front; calf rearmost point at least 1.5 px behind the ankle's; no two sections closer than 3 px |
| 8 | Head and neck (10.4), variants H-today / H-data / H-half | head no longer swells with the body; neck matches the body | head rows of the checks table: head/shoulders, head breadth/height, neck/head within 10 % of real x the one style pair, on all 50; F head breadth / M head breadth 1.0 to 1.1 at the same cell |
| 9 | Hands and feet: fist = hand breadth x KB wide, 0.62 x hand length x KHH tall, muscle 0.3 of the biceps step, no fat step; shoe width from foot breadth (+7 % per 14 BMI), not from the ankle | fists that can hold a bar on every body; no slab shoes | fist breadth 9 to 13 px on all 50; fist at least as wide as the wrist + 2 |
| 10 | Heights, three variants on the page: today (ankle joint 18.5 px up), low shoe (12), real (8) | a lower leg with room for the calf; needs the owner's choice, moves the ankle joint for the engine | shin / thigh = real 1.15 within 10 % in the "real" variant; skeleton jsons still load |
| 11 | Checks table: add limb d/b, head rows, V ratio, connected parts, section spacing; then the deferred items (crack test, traps and blades, D203 masks) | faults show in the table before anyone looks at a frame | the new columns exist for all 50 |

Order for the builder: 1, 2, 3 (small, data already in fits.json), then 4, 6, 7 (new sections), then 5, 8, 10 on the owner's choice. New fits needed in `fit_ansur.py`: neck base, biacromial at acromial height, axilla height, buttock height, head breadth / length / height (tragion to top + 0.82 x menton to sellion), face breadth, hand breadth and length, foot and heel breadth, and the muscle ratios of 10.3.

### 10.6 For the owner (switches on the page, no chat questions)
1. Fat levels: V5 / V6 / V7 (10.2).
2. Muscle: today's steps / data shaped (10.3).
3. Head: H-today / H-data / H-half (10.4).
4. Heights: today / low shoe / real (rank 10).
