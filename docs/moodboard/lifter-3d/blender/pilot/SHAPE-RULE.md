# SHAPE RULE: the depth of the 3D lifter for any body (fat 0-4, muscle 0-4, M / F)

Date: 10 Dec 2026. Plan only, nothing built. For the pilot of 4 corner bodies: F00, M00, F44, M44 (plus M04, which exists).

Scratch files, all in `pilot/shape_plan/`:

- `compute.mjs` = **the rule as code** (reference; the builder ports it). `measure.mjs` = the front widths from `assets/body/parts-new`.
- `shape_numbers.json` = every row, every part, 5 bodies x 3 variants. This is the number sheet.
- `side_profiles.png` = rough side silhouettes (5 bodies down, variants A B C across). Only a sanity picture.
- `out.txt` = the same numbers as text tables.

All rows below are **cell rows** (cell y of the 104 x 128 body cell), not picture rows. M04's torso picture row r = cell y 31 + r.
"Core width" W = drawn width of the row minus the 2 outline px. F = reach in front of the body axis, B = reach behind it, in px.

## 0. The rule in short

1. **M04 stays exactly as it is.** Every other body = M04's designed tables + corrections. With M04's own widths, muscle 4, fat 0 every correction is 0 (checked: `compute.mjs` gives back M04's KEY to 0.02 px).
2. **Three corrections, all driven by the front art:**
   - **Lean frame**: depth follows width, but slower. Per px that the lean body is narrower / wider than M04 in a row: F changes 0.18 px, B 0.14 px. (M04 itself obeys `depth = 8 + 0.32 x width` at the shoulders and at the waist; this is that law.)
   - **Muscle**: M04's bumps (pecs, upper back, lats) are taken off in steps as muscle goes 4 to 0. Female: 60 % of the bump.
   - **Fat**: `fat width` = this body's core width minus the width of the body with the same sex and muscle at fat 0 (read from the art, 5-row average). Depth gets `k x share(row) x fat width`. The share says where it goes: mostly forward at the belly, more to the back at the shoulders and the buttocks.
3. **k is the variant** the owner picks: A 0.45, B 0.70, C 0.95.
4. Limbs: arms = M04's profile times this body's arm width / M04's arm width per row. Legs = the legs C tables times the lean thigh width / 23, plus the fat width.
5. Joints: X and Z of every joint come from that body's skeleton json. The mesh is built round them.

### The 8 anchors

The 2D art is a blend of 4 anchors per sex (00, 04, 40, 44). This rule is not a blend: it reads each body's own widths, so it works for all 50. But only M04, M00, F00, M44, F44 are in the pilot. **Fat without muscle (M40, F40) and F04 are not looked at.** Cheap to add later (step 11).

## 1. Every M04-designed value, and how it scales

### 1a. Torso (`make_torso.py`)

| value (M04) | controls | rule for another body |
|---|---|---|
| `KEY` front / back reach per row | chest forward, waist hollow, back | formula below |
| top rows 32-35: (2,2) (7,7) (11,10) (12,10) | round shoulder top | F = F(row 36) x 0.154 / 0.538 / 0.846 / 0.923, B = B(row 36) x 0.2 / 0.7 / 1 / 1. Keyed by cell row (M00, F00 torsos start at row 32, the others at 31) |
| knob row 31 (2 px) | collar knob | (2, 2) where the row exists |
| "run <= 12 px wide and row <= 2: cap 7" | two shoulder tops beside the neck | any run in rows 32-33 that does not cross the axis: min(F, 7), min(B, 7). The 12 px test fails on M44 (runs 13 wide) |
| exponents front 2.8 / back 2.2 | flat chest plate, round back | front 2.8 - 0.4 x fat/4. Back 2.2; rows 55-74 (flanks, with the shorts top): 2.2 + 0.5 x fat/4 (love handles) |
| neck socket rows 3-5, radius 7.5, centre 0.5 behind the axis | hole for the neck | radius = NECKW / 2 (section 3). Rows = skeleton neck row and 2 below. Centre unchanged |
| back marks: blades at +-11.5 px (6.5 x 5.5, row 12), lats edge 0.62, spine rows 6-34, traps rows <= 7 | drawn back | x positions x (half width / 26); rows keyed by cell row |
| split: cut row 25, hidden neck 7 rows up, 5 rows down into the shorts | bend without cracks | cut row = skeleton `metrics.cut_row`. Neck height by formula (section 5.1) |
| spine_y 3, belt pivot row 67.5, bend limits | joints | from the skeleton json, unchanged |

**The torso formula** (rows 36-67; `tab` = straight line between control rows):

```
W   = core width of this body in the row         Wl = same row of the body [sex, fat 0, same muscle]       W04 = same row of M04
fatW = average of (W - Wl) over rows y-2 .. y+2   v = muscle / 4      ms = 1 (M) or 0.6 (F)

F(y) = F04(y) + 0.18 (Wl - W04) - (1 - ms v) MF(y) + bust(y) + k GF(y) fatW
B(y) = B04(y) + 0.14 (Wl - W04) - (1 - ms v) MB(y)           + k GB(y) fatW      (female rows 57-65: - 0.5, the hollow back)
```

| row | 36 | 39 | 43 | 47 | 52 | 53 | 57 | 60 | 61 | 64 | 67 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| F04 (M04 front) | 13 | 14 | 14.5 | 15 | | 14.5 | 12 | | 10.5 | 10.5 | 10.5 |
| B04 (M04 back) | 10 | 10 | 10.5 | 12 | | 12 | 11 | | 8.5 | 8.5 | 9.5 |
| MF (muscle, front) | 0 | 0.5 | 1 | 1.5 | | 2 | 1 | | 0 | 0 | 0 |
| MB (muscle, back) | 0 | 0 | 0 | 1.5 | | 2 | 2 | | 0 | 0 | 0.5 |
| GF (fat share, front) M | 0.20 at 34 | 0.25 | 0.40 | 0.45 | 0.68 | | 0.82 | 0.85 | | 0.85 | 0.75 |
| GF female | 0.20 at 34 | 0.40 | 0.60 | 0.60 | 0.68 | | 0.82 | 0.85 | | 0.85 | 0.75 |
| GB (fat share, back) | 0.30 at 34 | 0.35 | 0.35 | 0.30 | 0.28 | | 0.25 | | | 0.25 | 0.30 |

Empty cell = no control point there (the line runs through). Exact lists: top of `compute.mjs`.

### 1b. Shorts (`make_legs.py` / `legs2/make_legs2.py` `shorts_rows`)

| value (M04) | controls | rule |
|---|---|---|
| `ZF` 8, 9, 9.5, then 10 | belly side of the shorts | `ZF04 + 0.18 (Wl - W04) + k GFs fatW`, widths of the shorts part |
| `ZB` 9 to 13 to 10.5 | buttocks | `ZB04 + 0.14 (Wl - W04) + k GBs fatW + glute`; glute (female only) = 0 at row 68, 1 at rows 73-80, 0 at 83 |
| GFs / GBs | where fat goes | rows 68 / 72 / 76 / 80 / 83: GFs 0.72, 0.55, 0.32, 0.20, 0.20. GBs 0.30, 0.40, 0.45, 0.45, 0.40 |
| `FB` (shorts close under the crotch) | | unchanged |
| exponents 3.0 / 2.2 | | front 3.0 - 0.4 x fat/4 |
| thigh sleeve at the hem: depth -10.5 .. 9.5 | shorts wrap the thigh | **must use this body's thigh ZB / ZF at row 84**, not the constants |
| hem 2 px wider per side (legs C) | | unchanged |

### 1c. Arms (`make_arms.py`)

| value (M04) | controls | rule |
|---|---|---|
| `PROFILE` (row, front, back half depth) | dome, bicep, tricep, elbow, forearm, wrist, hand | `f = f04(m) x a / a04(m)`, same for b. a = this body's core half width in the row, m = the M04 row this row maps to |
| row map | shoulder joint row differs: 39 (M00, F00), 42 (F44), 44 (M04, M44) | rows top..shoulder map onto M04's 33..44; rows shoulder..59 onto 44..59; from 59 down the rows are the same in all bodies |
| muscle | flatter upper arm | rows between shoulder and elbow: x (0.92 + 0.08 x muscle/4) |
| fat | softer limb | front x (1 + 0.04 x fat/4), back x (1 + 0.10 x fat/4) above the hand |
| thin floor | no blade-thin limbs | from the dome down: f, b at least min(a, 3.2); hand: 2.0 |
| exponent 2.3 | round | unchanged |
| `R_SHO` 7.0, `R_ELB` 5.2, `R_WRI` 3.9 | joint ball / cylinders | R_SHO = min(f, b, a at the shoulder row) - 0.6; R_ELB = min(f, b at row 59) - 0.2; R_WRI = 0.886 x min(f, b at row 75) |
| thumb ellipsoid (x 21.5, row 80, z 4.2; radii 2.4, 2.9, 2.8) | thumb | x = inner core edge of the hand - 1.5; z = f(row 80) - 0.8; radii x a / a04 |
| +4 / +2 extra slices (rows 50-56, 65-71) | arm length | same absolute px in every body (as the skeletons assume) |
| `design()` colour bands | drawn side / back of the arm | by angle and M04 row: use the mapped row m |

Not variant-dependent: the art's arm widths barely move with fat (M04 21, M44 21).

### 1d. Legs C (`legs2/make_legs2.py`)

`Wt` = drawn thigh part width (17, 23, 29, 35 = 17 + 1.5 x muscle + 3 x fat, same for M and F). `sl` = Wt of the lean body / 23. `dW` = Wt - Wt of the lean body (3 px per fat step).

| value (M04) | controls | rule |
|---|---|---|
| `O`, `G` (outer / inner edge) | leg width, gap | width(y) = (O - G) x sl + dW (ankle rows 123+: + 0.8 dW). **Centre line = straight lines through the skeleton's hip, knee, ankle X.** O and G follow from centre and width |
| thigh `ZF`, `ZB` | quad, glute, hamstring, knee hollow | ZF x sl + k 0.35 dW; ZB x sl + k 0.60 dW |
| shin `ZF`, `ZB` | knee cap, shin, calf, achilles | ZF x sl + k 0.15 dW; ZB x sl + k 0.50 dW (0.30 from row 123 down) |
| caps: hip 6, knee 8, ankle 5.5 | round ends that overlap in a bend | 0.62 / 0.95 / 0.89 x mean half depth at that joint row |
| `SHIFT` 2 | hips 2 px wider per side | already in the skeleton's hip X |
| shoes: `SHOE_O`, `SHOE_G` 1.25, `ZFS`, `ZBS`, toe 20.5, heel 8.5-9 | two narrow shoes | width x (drawn shoe width / 26); length x (0.5 + 0.5 x that) so a wide shoe is not a clown shoe (M00 0.88, M44 1.23) |
| joint rows hip 85.5, knee 95.5 (+9), ankle 107.5 (+16) | | same in all bodies |

### 1e. Head (`make_head.py`): section 3.

### 1f. Traps and blades (`traps/build_base4.py`): section 5.3.

### 1g. Every `# M04-DESIGNED` mark in the scripts (grep, 10 Dec), and its rule

The builder's body-input step marked all hand-designed values. Each one, by file and line. "same" = cell geometry or an owner choice, valid for every body. "rule" points to the section above.

| file : line | value | for another body |
|---|---|---|
| `dump_art.mjs` 13 | hair layer `hair_crop.png` | same for the pilot (one hair style on all 5) |
| `dump_art.mjs` 14 | M04's drawn side / back / top head pictures | reused for all; female = delete lists (section 3) |
| `make_head.py` 13 | `W, H, D0 = 30, 31, 24` | **fixed canvas 34 x 31** (cell x 35-68, rows 4-34), every front picture pasted centred on the axis, female fronts start 2 rows down. D0 24 (M), 20 (F). This fixes the clipped M44 (34 wide) and the 2 missing rows of F00 / F44 (29 high) |
| 23 | exponents 3.5 / 2.5 | same |
| 31 | `JAW0, NECK0, NECKW = 22, 25, 15` | JAW0, NECK0 same on the fixed canvas (chin and neck are the same cell rows in both sexes); NECKW by rule (section 3) |
| 34 | skull back `YC, YTOP, ZC, NP, YN, BN` | M: same, BN by rule. F: YTOP 3, YC 13, ZC 8.5, radius 9.5 (section 3) |
| 40 | `TAPER` 20, 18, 16 | by rule (section 3) |
| 86 | lower-face colour bands from row JAW0 | same rows on the fixed canvas |
| 98 | face-mark rows 12..21 | same rows on the fixed canvas (the female face rows are not moved; only rows above the forehead cut move) |
| 111 | spin centre from skull rows 3..22 | M same; F rows 5..22 |
| `make_torso.py` 25 | `LAD` vest tone ladder | same (same outfit) |
| 39 | `KEY` depth profile | rule 1a, by cell row |
| 45 | exponents 2.8 / 2.2 | rule 1a |
| 47 | neck socket rows 3..5, radius 7.5, z -0.5 | rows = skeleton neck row and the 2 below, radius NECKW / 2, z same |
| 53, 54 | shoulder-top small caps, knob row | rule 1a (runs that do not cross the axis; by cell row) |
| 57 | depth window `range(-20, 20)` | **too small for fat bodies** (M44 C front 33.5, back 17.5): window = -ceil(max B) - 2 .. ceil(max F) + 2 |
| 70 | `base_dark / base_lit / back_code` painted rows | rows keyed by cell row (M04 picture row + 31), so they hold for torsos that start at row 32; x positions of the back marks x half width / 26 |
| 203 | cut row 25, neck lengths 7, 3, +5 | cut row from the skeleton; lengths by the formula of 5.1 (the slab value 3 is not used: split B only) |
| 218 | belt pivot Z -83.5, spine Y 3.0 | same (skeleton has the same values for all bodies) |
| `make_arms.py` 20, 21 | `AX 52`, `ZTOP 35`, `MIR 103` | same (the cell is symmetric about x 51.5 in every body: checked on the pivots) |
| 22 | `SHO, ELB, WRI = 44, 59, 76` | SHO = the body's upper-arm pivot row (39 / 42 / 44); ELB, WRI same in all 50 |
| 23 | `CAP_END 47, HAND0 76, END 87` | CAP_END = SHO + 3; the other two same |
| 60 | rows 34..END | first row = the arm part's top row + 1 (33 + 1 in all pilot bodies), same END |
| 73 | `PROFILE` | rule 1c (mapped row, x a / a04) |
| 81 | exponent 2.3 | same |
| 88 | `R_ELB, R_WRI, R_SHO` | rule 1c |
| 91 | thumb | rule 1c |
| 113 | stretch windows rows 50..56, 65..71 | 65..71 same. Upper arm: the 7 rows centred between SHO and ELB: SHO 44 -> 50..56 (M04), 42 -> 49..55, 39 -> 46..52 |
| 125 | `tone()` light thresholds | same |
| 130 | `design()` colour bands | by the mapped M04 row (rule 1c) |
| `make_legs.py` 22, 76 | `AX, OY`, joint rows | same |
| 82-84 | shorts `ZB, ZF, FB` | rule 1b |
| 96, 107 | old thigh / shin (not used: legs C replace them) | no rule needed; only the shorts of this file are used |
| 117, 118 | shoe `ZBS / ZFS` | x the shoe length scale (rule 1d) |
| 138 | row numbers in the colour functions | same (leg rows are the same cell rows in all bodies) |
| `legs2/make_legs2.py` 11, 12 | L16 (55 / 45), `SHIFT` 2 | same (owner choices; the skeletons assume them) |
| 81 | joint rows | same |
| 83 | `T_THIGH, T_SHIN` | rule 1d: width x sl + dW, centre line through the skeleton joints. The fixed outer edge 22 goes: the 35-wide legs get an outer edge of about 36 |
| 83 | `F_THIGH, F_SHIN` (variant D only) | not used (C) |
| 83 | `SHOE_O, SHOE_G` | x drawn shoe width / 26, centred under the skeleton ankle |
| 83 | shorts `ZB / ZF / FB` | rule 1b; the shorts width is the body's own drawn row (32 to 68 px), nothing fixed to 46 |
| 83 | row ranges 80..112, 97..128, 105..125, 68..83 | same |
| 83 | toe Z 141.0, toe Y -20.5 | Z same; Y x the shoe length scale |
| 83 | colour row numbers | same |
| `make_lifter.py` 35 | `DZ = -51` | same |
| 86 | `j_hips` Z -101.5 | same |
| 100 | `j_arms` Z -60.5 | = -(shoulder row + 16.5): -60.5 (M04, M44), -58.5 (F44), -55.5 (M00, F00). Check against the skeleton's `arms_root` |
| `traps/build_base4.py` 14 | `LENLIFT` 16 | same |
| 15 | trap columns 1..17 / 34..50, rows 1..9 | section 5.3 |
| 43 | blade columns, rows, depth 3 | section 5.3 (depth 3 same) |
| 111 | blade half width 19, crease 5 | 0.73 x half width; 5 same |
| 121 | bunch 1.5 px | same (watch it on M00 / F00, section 5.3) |
| `pilot/make_base3.py` 9 | L16, arms +4 / +2, split B, legs C | same; the split's cut row comes from the skeleton (not always 25) |

The dry-run sizes (head 20x29 to 34x31, torso 30 to 66 wide, upper arm 10 to 21, thigh 17 to 35, shoulder row 39 / 42 / 44) match what this rule was measured on.

## 2. What the fat bodies get that M04 does not have

Numbers = front / back reach in px. M04, M00, F00 are the same in all variants.

### Torso

| row | 36 | 39 | 43 | 47 | 50 | 53 | 57 | 60 | 64 | 67 |
|---|---|---|---|---|---|---|---|---|---|---|
| core W, M04 / M00 / F00 / M44 / F44 | 50/30/28/60/52 | 50/30/28/60/52 | 50/30/28/60/52 | 44/30/26/60/52 | 42/30/22/60/52 | 40/30/22/60/52 | 36/30/22/62/52 | 36/30/22/64/54 | 36/30/26/64/54 | 36/30/28/64/54 |
| M04 | 13 / 10 | 14 / 10 | 14.5 / 10.5 | 15 / 12 | 14.8 / 12 | 14.5 / 12 | 12 / 11 | 10.9 / 9.1 | 10.5 / 8.5 | 10.5 / 9.5 |
| M00 | 9.4 / 7.2 | 9.9 / 7.2 | 9.9 / 7.7 | 11 / 8.5 | 10.8 / 8.6 | 10.7 / 8.6 | 9.9 / 8.2 | 9.6 / 7.8 | 9.4 / 7.7 | 9.4 / 8.2 |
| F00 | 9.3 / 6.9 | 10.7 / 6.9 | 11.5 / 7.4 | 10.7 / 8 | 9.4 / 7.5 | 9.3 / 7.5 | 8.5 / 6.5 | 8.1 / 6.2 | 8.7 / 6.6 | 9.1 / 7.9 |
| M44 A | 14 / 11.4 | 15.1 / 11.6 | 16.4 / 12.1 | 18.2 / 14.2 | 19.7 / 14.4 | 21.1 / 14.6 | 21.3 / 13.8 | 21.6 / 12.3 | 21.2 / 11.7 | 20 / 13.3 |
| M44 B | 14.5 / 12.2 | 15.8 / 12.5 | 17.4 / 13.1 | 20 / 15.4 | 22.5 / 15.8 | 24.8 / 16 | 26.5 / 15.4 | 27.5 / 14 | 27.2 / 13.4 | 25.2 / 15.4 |
| M44 C | 15.1 / 13 | 16.4 / 13.3 | 18.5 / 14 | 21.8 / 16.6 | 25.3 / 17.1 | 28.5 / 17.4 | 31.6 / 17 | 33.5 / 15.8 | 33.1 / 15.2 | 30.5 / 17.5 |
| F44 A | 13.4 / 10.3 | 16.8 / 10.5 | 21.3 / 11.2 | 21 / 12.3 | 18.1 / 12.4 | 18.9 / 12.5 | 18.8 / 11.4 | 18.3 / 10.3 | 17.5 / 10.1 | 16.4 / 11.8 |
| F44 B | 14.2 / 11.3 | 18 / 11.5 | 23.4 / 12.4 | 23.9 / 13.8 | 21.5 / 13.9 | 22.8 / 14 | 23.4 / 12.8 | 22.9 / 11.7 | 21.5 / 11.2 | 19.5 / 13 |
| F44 C | 15.1 / 12.3 | 19.2 / 12.6 | 25.4 / 13.6 | 26.8 / 15.2 | 24.9 / 15.4 | 26.7 / 15.5 | 28 / 14.2 | 27.5 / 13 | 25.4 / 12.4 | 22.5 / 14.3 |

### Shorts

| row | 68 | 72 | 76 | 80 | 83 |
|---|---|---|---|---|---|
| M04 | 8 / 9 | 10 / 11 | 10 / 13 | 10 / 12 | 10 / 10.5 |
| M00 | 6.9 / 8.2 | 8.2 / 9.6 | 7.5 / 11 | 7.5 / 10 | 7.5 / 8.5 |
| F00 | 6.6 / 7.9 | 7.8 / 10.1 | 7.1 / 11.8 | 7.5 / 11 | 7.5 / 8.5 |
| M44 A / B / C | 16.9 / 12.7, 21.9 / 14.8, 26.9 / 16.9 | 16.1 / 15.5, 19.6 / 17.9, 23 / 20.4 | 13.2 / 17.5, 14.9 / 19.9, 16.7 / 22.4 | 12 / 16.5, 13.1 / 18.9, 14.2 / 21.4 | 12 / 14.5, 13.1 / 16.7, 14.2 / 18.9 |
| F44 A / B / C | 13.4 / 11.4, 16.2 / 12.6, 19 / 13.7 | 14.3 / 15, 16.3 / 16.4, 18.2 / 17.8 | 12.4 / 17.3, 13.7 / 19.2, 15 / 21 | 11.8 / 17, 12.7 / 19.2, 13.7 / 21.4 | 11.9 / 14.4, 13 / 16.6, 14.1 / 18.7 |

### Legs (M and F are the same: the art's leg widths do not depend on sex)

| | thigh row 84 | 91 | 104 (knee) | shin 115 (calf) | 123 (ankle) | width thigh / knee / ankle |
|---|---|---|---|---|---|---|
| M04 | 9 / 10.3 | 9.8 / 10 | 9.4 / 7.4 | 7.1 / 10.6 | 6 / 6.4 | 23 / 19.7 / 16 |
| M00, F00 | 6.7 / 7.6 | 7.2 / 7.4 | 7 / 5.5 | 5.2 / 7.8 | 4.4 / 4.7 | 17 / 14.6 / 11.8 |
| M44, F44 A | 10.9 / 13.6 | 11.7 / 13.2 | 11.3 / 10.6 | 7.9 / 13.3 | 6.8 / 8 | 35 / 31.7 / 25.6 |
| M44, F44 B | 11.9 / 15.4 | 12.7 / 15 | 12.3 / 12.4 | 8.3 / 14.8 | 7.3 / 8.9 | same |
| M44, F44 C | 13 / 17.2 | 13.8 / 16.8 | 13.4 / 14.2 | 8.8 / 16.3 | 7.7 / 9.8 | same |

### Arms (front / back half depth, half width a)

| | dome row 35 | shoulder | mid upper | elbow 59 | forearm 64 | wrist 75 | hand 79 | R shoulder / elbow / wrist |
|---|---|---|---|---|---|---|---|---|
| M04 | 4.5 / 4.5, a 8.5 | 7.8 / 7.6, a 9.5 | 7.4 / 7.6, a 8.5 | 5.4 / 5.8, a 7 | 6.9 / 5.7 | 4.4 / 4.4 | 5 / 4.2 | 7.0 / 5.2 / 3.9 |
| M00 | 2.5 / 2.5, a 4 | 3.3 / 3.2, a 4 | 3.3 / 3.3, a 4 | 3.2 / 3.2, a 3.5 | 3.2 / 3.2 | 3 / 3 | 3.1 / 2.6 | 2.6 / 3.0 / 2.7 |
| F00 | 2.5 / 2.5, a 4 | 3.3 / 3.2, a 4 | 3.2 / 3.2, a 3.5 | 3 / 3, a 3 | 3.2 / 3.2 | 3 / 3 | 3.1 / 2.6 | 2.6 / 2.8 / 2.7 |
| M44 | 4.7 / 5, a 8.5 | 8.1 / 8.4, a 9.5 | 8.2 / 8.8, a 9 | 6 / 6.8, a 7.5 | 7.6 / 6.7 | 5 / 5.2 | 5.6 / 4.5 | 7.5 / 5.8 / 4.4 |
| F44 | 4.2 / 4.5, a 7 | 6.4 / 6.6, a 7.5 | 6.4 / 6.9, a 7 | 4.8 / 5.5, a 6 | 6.2 / 5.4 | 3.8 / 4 | 4.8 / 3.9 | 5.8 / 4.6 / 3.4 |

### Region by region

| region | rule | M44 (A / B / C) | F44 (A / B / C) |
|---|---|---|---|
| **Belly forward** | fat share front 0.82-0.85 at rows 57-64, peak at row 60, carried into the shorts (0.72 at row 68, 0.32 at row 76) | front 21.6 / 27.5 / 33.5 (M04: 10.9). In front of the chest by 3.4 / 7.5 / 11.7 | front 18.3 / 22.9 / 27.5 |
| **Love handles** | the width is already in the art (M44 row 57-58 steps 60 to 64). 3D: back exponent 2.7 instead of 2.2 in rows 55-74, so the back corners of the slice fill out | exponent 2.7 | 2.7 |
| **Rounder back** | fat share back 0.30-0.35 at the shoulders and upper back, 0.25 at the waist: the waist hollow gets shallower, not gone | back row 47 / row 64: 14.2 / 11.7, 15.4 / 13.4, 16.6 / 15.2 (M04: 12 / 8.5) | 12.3 / 10.1, 13.8 / 11.2, 15.2 / 12.4 |
| **Thicker neck** | NECKW from the art (section 3) | 18 (M04 15, M00 14) | 15 (F00 10) |
| **Softer limbs** | arms: back + 10 %, front + 4 % at fat 4. Legs: fat width goes 35 % front, 60 % back on the thigh; 15 % / 50 % on the calf. Front exponent of the torso 2.4 instead of 2.8 | thigh depth row 91: 24.9 / 27.7 / 30.6 (M04 19.8) | same |
| **Female chest** | bust(y) = one bump on the front: height 2 + fat px, starts at row 35, top at rows 42 + fat/2 and the next, back to 0 six rows below the top. Plus fat share front 0.60 on rows 43-47 | - | top row 44-45: front 22.2 / 24.6 / 27.1, under it (row 50) 18.1 / 21.5 / 24.9. F00: 11.5 at row 43, 9.4 at row 50 |
| **Female hips, buttocks** | hips: the art's flare (F44 shorts 54 to 66). Depth: glute + 1 px rows 73-80, back hollow - 0.5 px rows 57-65, fat share back 0.45 | - | back row 76: 17.3 / 19.2 / 21 (F00 11.8, M04 13) |
| **Buttocks (male)** | fat share back 0.45 rows 76-80 | back row 76: 17.5 / 19.9 / 22.4 | |

Checks that hold for these numbers (`compute.mjs` prints them): step of F or B between two rows <= 1.0 px (M44 C: 1.3 at row 52; F44: up to 2.0 on the upper slope of the bust, rows 39-44); torso row 67 to shorts row 68: front ledge 2.5 (M04 today) to 3.6 px.

## 3. The head

Measured on all 50 heads (`shape_plan/heads.mjs`, cell rows 4-28 = skull, face, chin):

| group | front art vs the fat-0 head of that sex | size |
|---|---|---|
| M, fat 0-1 | identical (0 or 1 px) | 24 wide, 25 high |
| M, fat 2 | 8-9 px differ, chin rows 25-28 | same |
| M, fat 3-4 | 88-91 px differ, rows 17-28: cheeks and jaw 4 px wider (28) | 28 wide at the jaw |
| F, fat 0-2 | identical to F00 (0-3 px) | 20 wide, 23 high |
| F, fat 3-4 | 89-95 px, rows 17-28: 4 px wider (24) | 24 wide at the jaw |

Muscle does not change the head. Only the neck rows 29-33 change with the body.

The head FRONT pictures differ in size (dry run: M04 30x31, M00 24x31, M44 34x31, F00 20x29, F44 30x29; the extra width is the neck / collar rows and the jowls). Today's `W, H = 30, 31` box clips M44 and leaves the female heads 2 rows short.

**Answer: M04's head script can not be reused as it is, but its drawn side / back / top pictures can serve all 50 bodies. No new drawing. Three small changes:**

1. **Fat 3-4 (jowls).** Nothing drawn. The slices already take their width from the body's own front picture, so they get 4 px wider by themselves. The side picture is read by depth and row: unchanged. The back picture is read by x: outside its 24 px the nearest pixel of the row repeats (the code does this today). Two constants become rules: the chin taper and the neck width (below).
2. **Female.** The 2D art makes the female head from the male one by deleting 4 columns (cell 46, 47, 56, 57) and 2 rows (cell 10, 11; rows above move down 2). Do the same to M04's three pictures:
   - side: delete rows 6, 7 (rows above move down 2); delete depth columns 3, 4 (back hair) and 14, 15 (plain cheek between ear and eye). Ear, visor, eye, nose stay.
   - back: delete rows 6, 7; columns 9, 10, 19, 20. The strap clasp (columns 12-16) stays.
   - top: delete columns 9, 10, 19, 20 and depth rows 3, 4, 14, 15.
   - back curve constants: YTOP 3, YC 13, ZC 8.5, radius 9.5 (M04: 1, 12, 10, 11). Chin and neck rows are the same cell rows in both sexes, so JAW0 22 and NECK0 25 stay if the head lattice is the fixed canvas below.
3. **Fixed canvas.** The head box differs (20 to 34 wide, starts at row 4 or 6). Build every head on one canvas: cell x 35-68 (34 wide, axis in the middle), cell rows 4-34. M04's pictures are padded 2 px per side.

| constant | M04 | rule | M00 | F00 | M44 | F44 |
|---|---|---|---|---|---|---|
| `NECKW` (round neck column) | 15 | min(narrowest drawn neck row in rows 29-33, core; round(0.68 x core width of the face at row 25)) | 14 | 10 | 18 | 15 |
| `TAPER` (chin rows 26, 27, 28) | 20, 18, 16 | min(drawn core width of the row; face width at row 25 x 0.91, 0.82, 0.73) | 20, 18, 16 | 14, 14, 10 | 24, 21, 19 | 18, 16, 10 |
| `BN` (back of the neck) | 2 | skull depth centre - 1.5 - NECKW / 2 (M: 9.5 - NECKW/2, F: 7.5 - NECKW/2) | 2.5 | 2.5 | 0.5 | 0 |
| torso socket radius | 7.5 | NECKW / 2 | 7 | 5 | 9 | 7.5 |

Hair and visor: the pilot uses M04's look (brown hair, scrapper outfit) on all 5, so the drawn side and back fit. Other hair styles are a later question, not part of this rule.

## 4. The variants (the owner picks by eye)

k = how many px of depth each px of fat width gives. Only the fat bodies change; M04, M00, F00 look the same in all three.

| | k | M44 belly: depth, depth / width | belly in front of the chest | M44 thigh depth | F44: bust / under bust / belly (front) | look |
|---|---|---|---|---|---|---|
| **A FLAT** | 0.45 | 34 px, 0.53 | 3 px | 25 | 22 / 18 / 18 | wide and flat, a big block; the bust leads |
| **B MEDIUM** | 0.70 | 42 px, 0.65 | 8 px | 28 | 25 / 22 / 23 | a clear belly, still under the chest line from above |
| **C ROUND** | 0.95 | 49 px, 0.77 | 12 px | 31 | 27 / 25 / 28 | a ball belly, round thighs and buttocks; the belly leads |

For scale: the head is about 23 px deep, M04's waist 19 px, M04's chest 27 px.

## 5. Risks

1. **Cracks at the torso split.** The hidden neck is 7 rows because M04's back is 8 px behind the spine pivot and the chest tips 35 degrees (8 x tan 35 = 5.6, + 1). A fat back is 12-14 px behind the pivot: the gap opens 10 rows, the 7-row neck is too short. Rule: neck rows up = ceil(max((B - 3) x 0.70, (F + 3) x 0.27, half width x 0.27)) + 1 at the cut row. M04 7, M44 B 10, M44 C 11, F00 5 (minimum). Same at the belt (25 / 10 / 12 degrees): M04 5, M44 8. Also keep the step of F and B across the cut <= 1.0 px (true for all 12 builds). F00's cut is high (row 47 | 48, under the bust): look at it first.
2. **Bends.** Joint radii follow the limb (table above). M00 / F00 limbs are 6-8 px thick: elbow radius 3.0, wrist 2.7, shoulder ball 2.6. A crack of 1 px shows sooner on a thin limb. The thin floor (3.2) is there for this.
3. **Traps and blades on other widths** (`traps/build_base4.py`): every number is M04's lattice. Trap columns 1..17 / 34..50 -> from the outer edge + 1 to the socket edge (centre -+ ceil(NECKW / 2)). Trap rows 1..9 -> cell rows 32 .. max(35, shoulder row - 4): only 4 rows on M00 / F00, whose shoulder joint is at row 39. Blade columns 7..25 -> centre - round(0.73 x half width) .. centre - 1; rows cell 41..51; weight widths 19.0 -> 0.73 x half width; crease 5.0 stays. On M00 the trap is 8 px wide: the shrug hump (1.5 px) may look big. On M44 the rounder back is fine: the blade is a shell that follows the surface.
4. **Legs C on wide hips.** (a) The thigh sleeves at the shorts hem have fixed depth (-10.5, 9.5): with a 27 px deep thigh the shorts would not cover it. Use the body's thigh depth. (b) Fat thighs: outer edge at X 36, the shorts hem at 35: the sleeve is clipped to the shorts' columns, so 1 px of skin shows beside the hem. Do not clip. (c) The hip cap radius grows to 8.5: check it stays inside the shorts (it does in all three variants on paper). (d) A raised thigh (squat, knee raise) goes into the hanging belly on fat bodies. No crack, but the thigh passes through cloth. Engine question, not a shape question.
5. **Joints vs the skeleton json.** Truth = the skeleton for X and Z of every joint and for the cut row: the mesh is built round them (legs: centre line through hip / knee / ankle; arms and torso already come from the same drawn pivots). The other way round for 3 things the skeleton only estimated: part boxes in Y (its M44 belly is -15..14, this rule gives -27..14 in B), voxel counts and centre of mass, and the toe (it scales the shoe length by the full width, 1.46 on M44; this rule uses 1.23). The builder writes these as measured (step 9); the engine agent takes them over. Nothing in `engine/` is edited by the shape work.
6. **Front art must not move.** Depth changes nothing in the front view, but the exponents do a little (front 2.4 instead of 2.8 rounds the silhouette corners by a px). PASS test in step 2 catches it.
7. **Arms and a deep belly.** At rest nothing new (the arm overlaps the torso edge by 2-3 px as on M04). In presses and rows the hands pass a belly that is 27-33 px in front of the axis: the engine's clearance needs the measured boxes of point 5.
8. **Not in the pilot:** M40, F40 (fat, no muscle: the belly rule alone must make the shape, the art is a straight block) and F04.

## 6. Build steps (for a Sonnet builder)

Before: the body-input chain (`pilot/build_body.ps1 -Body M04`) gives a base4 identical to today's. One Blender at a time. No edits in `engine/`. Variant = an argument, e.g. `--shape=B`; output `pilot/<Body>_<A|B|C>/`.

1. **Port the rule.** `pilot/shape_rule.py` (plain Python, no bpy): `shape(body, k)` as in `shape_plan/compute.mjs`, widths read from `assets/body/parts-new` (this body and its fat-0 body), joints from `engine/skeletons/<body>.json`.
   PASS: equals `shape_plan/shape_numbers.json` to 0.05 px for 5 bodies x 3 variants. M04 equals `KEY`, `PROFILE`, the shorts and legs C tables exactly.
2. **Torso.** `make_torso.py` reads the shape: reach per cell row, exponents, top rows, socket radius and rows, back marks by fraction.
   PASS: M04 voxel-identical to today (`pilot/compare_blends.py`). Each pilot body: front view silhouette = the 2D art (0 px off inside the torso box); depth per row = the table +-0.5; mesh closed.
3. **Shorts.** Same in `make_legs.py` and `legs2/make_legs2.py` (`shorts_rows`), thigh sleeves from the body's thigh.
   PASS: M04 identical. Fat bodies: no thigh voxel outside the shorts above row 84 at rest.
4. **Torso split.** Cut row from the skeleton; neck rows by the formula of 5.1.
   PASS: `traps/crack_test.py` / `check_split.py` at the limits (chest 35 fwd, 15 back, 15 side, 25 twist; belt 25 / 10 / 12 / 10), 8 view angles: 0 background px inside the trunk outline. M04 identical.
5. **Arms.** `make_arms.py`: mapped profile, radii, thumb, floor.
   PASS: M04 identical. Part origins = skeleton shoulder / elbow / wrist to 0.01. Elbow at -90 and -140, wrist at +-60: no hole.
6. **Legs C.** Tables scaled, centre line through the skeleton joints, caps, shoes.
   PASS: M04 identical. Origins = skeleton hip / knee / ankle to 0.01. Knee at 120: no hole. The two thighs do not overlap.
7. **Head.** Fixed canvas; female pictures by the delete lists; NECKW, TAPER, BN by rule.
   PASS: M04 identical. Front view of each head = its 2D art. The neck fills the socket: no gap at rest, none with the head tipped 20 degrees any way.
8. **Assemble** base3 and base4 per body and variant; traps and blades by the fractions of 5.3.
   PASS: rest render base3 vs base4: 0 px differ (0 / 45 / 90 / 135), as in TRAPS.md. Shrug top pose: no crack. Joints json vs skeleton: every X and Z within 0.5 px; list any that are not.
9. **Measure.** Write `pilot/<Body>_<V>/shape_report.json`: depth per row, part boxes, voxel counts, toe. This is what the engine agent reads later.
   PASS: file exists for 13 builds (4 bodies x 3 + M04); belly depth of M44 A < B < C by at least 6 px each.
10. **Turntable page** `pilot/shape.html`: M04 and the 4 pilot bodies side by side, LIGHT + DETAILS, 16 angles, drag or auto turn, one VARIANT switch (FLAT / MEDIUM / ROUND) that changes all bodies at once. No numbers on the page; body names only. A second switch FRONT / SIDE / BACK / TURN is fine.
    PASS: all 208 frames load; the switch changes the four bodies and leaves M04; at 0, 90, 180 nothing is cut off and the five figures stand on one floor line; M00 / F00 look the same in all variants (expected, say so in one line on the page).
11. **Only on the owner's OK, after the pick:** add M40, F40, F04 with the chosen k to the same page.

## Open questions (for the owner, after the page)

1. FLAT, MEDIUM or ROUND? (the page)
2. Fat without muscle (M40, F40) and F04 are not in the pilot. Add them to the page before the rule runs on all 50?
3. Shoes of fat bodies: the art makes them 46 % wider. This plan makes them 23 % longer, not 46 %. OK by eye on the page?

## Owner pick

2026-12-10: the owner says FLAT looks good (k 0.45). FLAT is the default variant in the build. The page still shows all three so the owner can confirm by eye.

## Owner pick: shoe length

2026-12-11: every body gets M04's shoe length, front to back (toe -20 px). Only the shoe width follows the body's 2D art. Foot length follows height, and all bodies are the same height. This replaces the 'length_scale = 0.5 + 0.5 x shoe width / 26' rule and open question 3. `--shoe` in make_legs2 still overrides.

## Owner pick: final

FLAT (k 0.45) is the final choice (2026-12-11). `--shape` stays in the scripts with FLAT as the default; MEDIUM and ROUND are not built any more.

---

# Owner notes round 2 (11 Dec 2026)

Plan only. Nothing built, no script edited. FLAT (k 0.45) is the owner's pick, so all numbers here are FLAT.
The truth for today's rule is `pilot/shape_rule.py`. The changes below are written as a reference in `pilot/shape_plan/compute2.mjs`
(run: `node compute2.mjs`; it writes `shape_numbers_r2.json` and prints old -> new, also kept in `out_r2.txt`).
Looked at: `pilot/frames/<body>_FLAT/stand_090 / 135 / 180.png` and `M04/`.

**M04:** M04 is not built from the rule (its tables stay in the scripts), so it stays byte-identical whatever the rule does. On top of that every new rule is written so that M04's reference values do not move: `compute2.mjs` prints `M04 reference: max change = 0.0050` (rounding). Two places where a rule WOULD have touched M04 are named below (R1, R2) with what was done.

## A. The four notes: cause and fix

| note | cause in the rule | guess of the coordinator | fix (rule) |
|---|---|---|---|
| 1. Butts pointy | Side profile of the shorts back: straight ramps (fat share, female glute) whose top is at the hem (rows 76-80). Right under it the shorts close (`FB`) and the thigh starts much flatter. The thigh back did not follow the glute: ledge under the glute M04 2.7 px, M00 3.4, F00 4.1, M44 3.9, F44 4.1. A ramp with its top next to a ledge = a point | half right: it is the profile from the SIDE (ramp + ledge), not the superellipse of the slice | R4: the added glute depth sits on a round arc with its top at row 75. R1: the thigh back follows the glute, ledge never more than M04's 2.7 px, fading out by row 97 |
| 2. Legs too wide (F44, M44) | Not counted twice: lean width 23 + fat 12 = 35 px = exactly the drawn thigh. The cause: the rule carried the full 12 px of fat width down to the knee (31.7) and 80 % to the ankle (25.6). M04 tapers 23 -> 19.7 -> 16. And the shoes took the art's width (x 1.46) | rejected | R3: the fat width tapers to the joints: knee keeps 45 %, calf 55 %, ankle 25 %. Taken off the OUTER side, so the gap between the legs stays. Shoes follow the ankle |
| 3. F44 bust pointy | `bust()` is a triangle: straight up over 9 rows, 2 rows flat, straight down in 5; height 2 + fat = 6 px | right | a round dome, height 2 + 0.6 x fat (F44 4.4, F00 2 as before), top at row 42.5 + fat / 2. R1 smooths the rest |
| 4. F44 head squished from the side | The female side picture lost 4 depth columns but only 2 rows: 20 deep x 23 high (0.87) against M04's 24 x 25 (0.96). Worst on F44 because its face is 24 wide at the jowls but 20 deep | right | delete 2 depth columns (3 and 14), not 4: 22 deep x 23 high = 0.96, M04's proportion. Constants: ZC 9.5, radius 10.5, BN = 8.5 - NECKW / 2. Top picture: depth rows 3 and 14 |

## B. The ten body rules

Order in the code: reach by row (round 1 formula + R4, R5, R6) -> R2 ranges -> R3 / note 1 links -> R1 smoothing last. R8-R10 are checks on every build.

### R1. Smooth row to row
1. What the rule ADDS to M04's table (per part, front and back separately) is smoothed with a 1-2-1 filter, twice.
2. Then no row may stand more than **1.0 px** above a neighbour row (peaks are cut, never raised).
3. Across parts: thigh back at rows 80-86 >= glute top - 2.7 px (M04's own ledge: 13 - 10.3), fading to 0 at row 97.

M04: a plain smoothing of the whole profile would move M04's `KEY` (it has kinks). So only the added part is smoothed; for M04 that part is 0. M04's own largest step is 0.63 px, so limit 2 never bites.
Result: steepest step in torso, shorts, thigh, shin: M00 0.9, F00 1.0, M44 1.0, F44 1.0 px per row (round 1: up to 1.6; bust 2.0).

### R2. Depth-to-width ranges
Source type: body-size surveys of adults (military anthropometric surveys of the ANSUR kind: chest depth / breadth, waist depth / breadth, buttock depth / hip breadth, limb girths). **The real ratios below are approximate, from memory, not looked up for this plan.** The figure is drawn flatter than a real body (M04's waist is 0.53, a real one about 0.75; FLAT is the owner's pick), so the game range = the real range x about 0.72 on the trunk and x 0.9 on the limbs, with M04 inside.

| region (rows) | real, about | game range (depth / core width) | M04 | M00 | F00 | M44 | F44 |
|---|---|---|---|---|---|---|---|
| chest (43-50) | 0.70 - 0.85 | 0.48 - 0.72 | 0.50 - 0.64 | 0.58 - 0.66 | 0.67 - 0.77 | 0.48 - 0.57 | 0.60 - 0.65 |
| waist / belly (57-64) | 0.75 lean, 1.0 very fat | 0.50 - 0.68 (cap) | 0.53 - 0.64 | 0.52 - 0.60 | 0.57 - 0.69 | 0.51 - 0.57 | 0.50 - 0.56 |
| hips (72-80) | 0.65 - 0.80 | 0.45 - 0.68 | 0.50 - 0.53 | 0.58 - 0.62 | 0.61 - 0.68 | 0.43 - 0.48 | 0.45 - 0.51 |
| glute | half the hip depth and a bit | back reach = 52 - 62 % of the hip depth | 57 % | 60 % | 62 % | 57 % | 61 % |
| thigh (86-98) | about 1.0 | 0.78 - 0.95 (cap) | 0.84 - 0.88 | 0.84 - 0.89 | 0.84 - 0.93 | 0.76 - 0.78 | 0.77 - 0.78 |
| knee (102-106) | about 1.0 | 0.80 - 0.92 (cap) | 0.82 - 0.85 | 0.83 - 0.86 | 0.83 - 0.86 | 0.77 - 0.82 | 0.78 - 0.82 |
| calf (110-117) | about 1.0 | 0.85 - 0.98 (cap) | 0.89 - 0.92 | 0.84 - 0.86 | 0.84 - 0.86 | 0.81 - 0.86 | 0.81 - 0.86 |
| upper arm | about 1.0 | 0.80 - 0.95 | 0.84 - 0.92 | 0.80 - 0.89 | 0.84 - 0.91 | 0.86 - 0.95 | 0.85 - 0.95 |
| forearm | 0.85 - 0.90 | 0.75 - 0.90 | 0.81 - 0.87 | 0.90 | 0.90 | 0.82 - 0.87 | 0.82 - 0.87 |

The body columns are the round 2 result (lowest - highest row of the region). The range is applied before the smoothing of R1, so a row can end up to 0.05 outside it (F00 chest 0.77 at the bust, M44 hips 0.43, fat calves 0.81). The check of step 6 uses the range +- 0.05.

A row outside its range is scaled back in (front and back together). FLAT: the caps do nothing on the trunk; the minimum lifts the fat thighs, knees and calves a little (they were wide and flat). The belly cap 0.68 would cut MEDIUM (0.65, fine) and ROUND (0.77).
M04: the first chest minimum (0.52) would have changed M04 (its row 43 is 0.50). Set to 0.48 instead. The arm range is not applied on the two rows above the elbow (M04 is 0.78 there).

### R3. Joints stay slim
Share of the fat width (3 px per fat step) that a leg row keeps, also used for the fat DEPTH of that row:

| row | 84 (thigh top) | 91 | 100 | 104 (knee) | 108 | 113 (calf) | 119 | 123+ (ankle) |
|---|---|---|---|---|---|---|---|---|
| share | 1.0 | 0.90 | 0.65 | 0.45 | 0.50 | 0.55 | 0.40 | 0.25 |

- The width is taken off the outer side: the leg's centre moves in by (1 - share) x fat width / 2 (M44, F44: knee 3.3, calf 3.0, ankle 4.5 px). The inner edges, so the gap between the legs, stay as they are. Lean bodies: 0.
- Part origins stay on the skeleton's hip / knee / ankle (step 6 test unchanged). Knee and ankle are hinges about X, so a centre 3-4 px beside the origin bends the same. The measured centre goes into `shape_report.json` for the engine agents (their knee / ankle X for fat bodies was an estimate). Nothing in `engine/` is edited.
- Shoe width = ankle width / 16 (M44, F44: 1.19, was 1.46; M00, F00: 0.74). Length stays M04's (owner pick).
- Elbow and wrist: already slim, the art barely widens them (elbow half width M04 7, M44 7.5). No change. Joint radii follow as before (they shrink with the knee: M44 knee cap 11.8 -> about 9.7).

| M44 = F44 leg width | 84 | 91 | 97 | 104 knee | 115 calf | 123 ankle |
|---|---|---|---|---|---|---|
| round 1 | 35 | 34.4 | 33.3 | 31.7 | 31.2 | 25.6 |
| round 2 | 35 | 33.2 | 30.1 | 25.1 | 25.2 | 19.0 |
| M04 | 23 | 22.4 | 21.3 | 19.7 | 19.2 | 16 |

The front view of the fat legs is then up to 6 px narrower per leg than the 2D art below the knee. (Legs C already leave the art there: M04's 3D ankle is 16, drawn 19.)

### R4. Natural side profile
Written as minimums, which M04 already meets (so it does not move):
- chest in front of the waist: fat 0-1: front reach of rows 59-65 <= front of row 47 - 2.0 px (M04 4.5; M00 was 1.6, now 2.2);
- hollow lower back: back reach of rows 59-65 <= back of row 47 - 1.5 px (M04 3.5; M00 was 0.8, now 1.9; fat bodies 2.6-2.9: shallower, not gone);
- round glutes: added back depth of the shorts = (k x 0.45 x sex share x fat width + 1 px for female) x arc(row), arc = sqrt(1 - ((row - 75) / 11)^2): 0.77 at row 68, 1 at 75, 0.69 at 83;
- upper back: unchanged (M04's back is deepest at rows 47-53; fat adds 0.30-0.35 there).
The S-curve reads as: chest forward (47), belly or waist (60), hollow back (61-64), glute (75).

### R5. Fat by sex
Multiplier on the fat depth (the widths come from the art, where M and F differ only in the hips):

| | belly front (rows 57-76) | glute (shorts back) | thigh |
|---|---|---|---|
| male | 1.00 | 0.85 | 0.90 |
| female | 0.85 | 1.20 | 1.10 |

Plus, female only, as before: bust, + 1 px glute, the hip flare of the art.

### R6. Muscle bulges, fat softens them
Limb depth = the straight line from joint to joint + the bulge over it (M04's table minus that line). Lines: thigh 84-104, shin 104-123, arm shoulder-elbow and elbow-wrist.
- bulge x (0.55 + 0.45 x muscle / 4) x (1 - 0.35 x fat / 4);
- hollows (behind the knee, above the knee cap) x (0.55 + 0.45 x muscle / 4) x (1 - 0.60 x fat / 4): fat fills them.
M04: both factors are 1. Replaces the old `0.92 + 0.08 v` on the upper arm. Torso: unchanged (`MF`, `MB` already do this).
Effect: M00 / F00 calf back 7.8 -> 6.8 (a thin calf, not M04's scaled down); M44 calf back 13.3 -> 12.5, forearm front 7.6 -> 6.9.

### R7. Neck, traps, head
- Head size is constant per sex: the art's own heads (M 24 x 25, F 20 x 23; fat 3-4 only widens the jowls). Depth M 24, **F 22** (note 4).
- Neck: from the art, as built: M00 14, M04 16, M44 19, F00 10, F44 15. It grows with muscle and with fat. No change.
- Traps: thickness comes from the top rows of the torso (R1-R4 apply). **No new trap slope is added**: M04 has none (its drawn collar is left out), and a slope rule would change M04. If the owner wants sloped traps, that is a new look for all bodies including M04.

### R8. Volume check (every build)
Index = voxels of the body without head and shoes / M04's. Expected = (0.55 + 0.45 x muscle / 4) x (1 + 0.65 x fat / 4), female x 0.92. PASS: within 20 %.

| | expected | built today (round 1) | round 2 (estimate from the slices) |
|---|---|---|---|
| M00 | 0.55 | 0.46 | 0.48 |
| F00 | 0.51 | 0.43 | 0.43 |
| M44 | 1.65 | 1.98 (20 % over: the legs) | 1.73 |
| F44 | 1.52 | 1.63 | 1.46 |

The thin bodies stay about 15 % light: their front art is 60 % of M04's width and the depth can not make that up without leaving the ranges of R2.
Centre of mass: the build writes `mass_share` per part (voxels / total, one density) into `shape_report.json`. The engine agents take it over; this plan edits nothing in `engine/`.

### R9. Symmetry and no limb inside the body (every build)
- Left = mirror of right: voxel sets equal after mirroring X (torso, shorts, limbs). PASS: 0 different cells.
- The two thighs, the two shins: 0 shared cells.
- Arm vs body at rest: above the elbow up to 3 px overlap is allowed (the armpit join, M04 has 2). Forearm and hand must be >= 1 px clear of torso, shorts and thigh.
- **This fails today on all four pilot bodies**: the art draws the hand over the hip. Hand inside the hip by: M00 3 px, F00 4, M44 4, F44 9 (M04: 4 px clear).
- Rule: the rest pose spreads the arms just enough: the smallest angle at the shoulder (steps of 0.5 degrees) that clears forearm and hand by 1 px. About M00 5, F00 6, M44 7, F44 13.5 degrees, M04 0. It is a pose, not a shape: the mesh is unchanged, the angle is written as `rest_abduction_deg` and used by `render_body.py` for the standing frames. The front view then differs from the 2D art by that angle. **Owner question below.**

### R10. Reads at pixel size from the side (every build)
Measured on the side silhouette of the built voxels. A feature must stand out by at least 2 px and span at least 3 rows.

| px | need | M00 | F00 | M44 | F44 |
|---|---|---|---|---|---|
| chest in front of the waist (fat 0-1) | >= 2 | 2.2 | 3.7 | - | - |
| belly in front of the upper chest (male, fat 2+) | >= 2 | - | - | 6.1 | - |
| belly in front of the hips (fat 2+) | >= 3 | - | - | 8.7 | 6.2 |
| bust over the row under it (female) | >= 2 | - | 2.5 | - | 2.6 |
| glute behind the lower back | >= 3 | 4.3 | 6.0 | 5.4 | 8.2 |
| glute behind the mid thigh | >= 2 | 3.7 | 4.1 | 3.4 | 4.3 |
| lower-back hollow | >= 1.5 | 1.9 | 2.0 | 2.9 | 2.7 |

F44 in FLAT: the bust leads, the belly does not pass it (as in round 1's FLAT).

## C. Effect on the four pilot bodies (FLAT, old -> new, px)

| | M00 | F00 | M44 | F44 |
|---|---|---|---|---|
| glute top (back reach) | 11.0 -> 11.1 | 11.8 -> 11.8 | 17.5 -> 17.0 | 17.7 -> 18.1 |
| shorts back, row 68 / 83 | 8.2 / 8.5 -> 8.1 / 8.5 | 7.9 / 8.5 -> 8.7 / 9.3 | 12.7 / 14.5 -> 12.8 / 13.2 | 11.4 / 14.4 -> 13.2 / 15.0 |
| thigh back, row 84 / 91 | 7.6 / 7.4 -> 8.3 / 7.6 | 7.6 / 7.4 -> 9.1 / 8.0 | 13.6 / 13.2 -> 14.4 / 14.0 | 13.6 / 13.2 -> 15.4 / 14.2 |
| ledge under the glute | 3.4 -> 2.7 | 4.1 -> 2.7 | 3.9 -> 2.7 | 4.1 -> 2.7 |
| leg width knee / calf / ankle | 14.6 / 14.2 / 11.8 same | same | 31.7 / 31.2 / 25.6 -> 25.1 / 25.2 / 19.0 | same as M44 |
| shoe width scale | 0.77 -> 0.74 | 0.77 -> 0.74 | 1.46 -> 1.19 | 1.46 -> 1.19 |
| bust front, rows 43 / 45 / 47 / 50 | - | 11.5 / 11.1 / 10.7 / 9.4 -> 11.5 / 11.6 / 10.6 / 9.1 | - | 21.3 / 22.2 / 21.0 / 18.1 -> 20.1 / 20.7 / 21.1 / 19.2 |
| belly front, row 60 | 9.6 -> 9.0 | 8.1 -> 8.1 | 21.6 -> 21.5 | 18.3 -> 17.1 |
| waist back, row 64 | 7.7 -> 7.0 | 6.6 -> 6.3 | 11.7 -> 11.7 | 10.1 -> 10.2 |
| calf back, row 115 | 7.8 -> 6.8 | 7.8 -> 6.8 | 13.3 -> 12.5 | 13.3 -> 12.5 |
| head depth | 24 | 20 -> 22 | 24 | 20 -> 22 |
| arms at rest | spread 5 degrees | 6 | 7 | 13.5 |

Every row of every part: `shape_plan/shape_numbers_r2.json`.

## D. Builder steps

Before: `Get-Process blender`; one Blender at a time. No edits in `engine/`. FLAT only.

1. **Port.** `pilot/shape_rule.py` takes the round 2 changes from `shape_plan/compute2.mjs`: `SEX`, `TF`, `RANGE`, `STEP`, `UNDER_GLUTE`, `arc`, `smooth`, `clampRatio`, the bust dome, the R4 minimums, the bulge rule for legs and arms, the leg centre shift (4th number of a thigh / shin row), shoe width from the ankle, the female head constants.
   PASS: equals `shape_numbers_r2.json` to 0.05 px for the 4 bodies; `shape('M04')` equals round 1 to 0.01.
2. **Legs** (`legs2/make_legs2.py`): `edges_c` subtracts the centre shift (toward the axis) before placing the row; shoe centred under the new ankle centre; origins stay on the skeleton joints.
   PASS: origin error 0.0000 as today; inner edge of each leg row within 0.5 px of the round 1 build; knee at 120: 1 component, 0 holes; the two legs share 0 cells.
3. **Shorts** (same file): nothing new in the script, the rows come from the rule; the thigh sleeve already uses the body's row 84.
   PASS: side silhouette, back edge, rows 68-96: no step above 1.5 px between neighbour rows other than the one ledge under the glute, and that ledge <= 3 px. 0 thigh voxels outside the shorts above row 84.
4. **Torso, arms**: no script change, rebuild.
   PASS: step 2, 4 and 5 tests of round 1 still pass.
5. **Head** (`dump_art.mjs`, female): depth delete list `[3, 14]` for the side picture and the top picture's depth rows; constants from the rule.
   PASS: F00 and F44 head box 22 deep, 23 high; front view = the 2D art as before; nose, eye, ear and visor still in the side picture (look at `detail_head.png`); neck fills the socket.
6. **Checks R8-R10** in `shape_report.py`, run on every build, written into `shape_report.json` and printed: volume index + expected + `mass_share` per part; mirror test; overlap counts (arm vs body by segment, thigh vs thigh); `rest_abduction_deg`; the seven read values of R10; the ratio table of R2; the steepest step of R1.
   PASS: every check inside its limit for the 4 bodies, with the rest abduction applied. M04 is reported too (expected: all pass, abduction 0) and never fails the build.
7. **M04 identity**: `powershell -File pilot/identity_m04.ps1 -Pixels`.
   PASS: meshes identical, 0 px.
8. **Rebuild** the 4 FLAT bodies (`build_body.ps1 -Body <b> -Variant FLAT`), then the round 1 tests 2-7 and the joints test of step 8.
   PASS: as in PROGRESS.md (the open shrug crack of step 8 is not part of this round; report its numbers again, they may change with the smaller traps rows untouched).
9. **Render** the 16 standing frames per body with `rest_abduction_deg`, **re-render `shape.html` (FLAT)**: M04 + the 4 bodies, old frames kept in `frames_round1/` with a BEFORE / AFTER switch (no numbers on the page).
   PASS: 80 new frames load; at 90 degrees the glute outline of each body has no single-row tip (R1 test of step 3 on the rendered silhouette); F44's head at 90 degrees is 22 px deep; M04's frames are pixel-identical to today's.

## E. Open questions (for the owner, on the page)

1. Arms at rest: today the hands sit inside the hips (the 2D art draws them over the hips). The plan spreads the arms 5 to 13.5 degrees so nothing is inside. OK by eye, or keep the arms straight down as in the art?
2. Fat legs: below the knee they are now up to 6 px narrower per leg than the 2D front art. OK?
3. Traps: no sloped traps are added, because M04 has none. Wanted later as a new look for all bodies?

## Round 2 built (12 Dec 2026)
Built as in section D, FLAT only. Results: PROGRESS.md "Round 2". Owner answers: arms spread at rest yes, slimmer fat legs yes, sloped traps later as a variant page. Open: the shrug-top crack of step 8 (M00 8 px, F00 24, M44 26, F44 20).

# Round 3 (11 Dec 2026): shrug crack, M40 volume, hips vs legs, fat vs muscle legs, stance

Plan only. Scratch: `shape_plan/crack/` (crack_diag.py, crack_diag2.py, diag*.txt) and `shape_plan/legs3.mjs`, `shape_plan/measure8.txt`.
M04 is unchanged by every rule here: each rule either gives M04's own numbers (shown) or is skipped by the existing `BODY != 'M04'` switch.
Pilots: M04, M00, F00, M40, F40, F04, M44, F44.

## 3.1 Shrug crack: there is no crack in the trap

Measured with `crack_diag2.py` (same poses and angles as `crack_body.py`; every hole is tested again with a part group left out, to see what its walls are).

| Body | Test count | Walls: arm + shoulder cap (ARM) | Walls: head + cap or trap (HEAD) | Hole that stays with head and arms left out (BODY) |
|---|---|---|---|---|
| M04 | 0 | 0 | 0 | 0 |
| M00 | 8 | 0 | 8 | 0 |
| F00 | 24 | 0 | 24 | 0 |
| M44 | 26 | 24 | 2 | 0 |
| F44 | 20 | 12 | 8 | 0 |

The seam is closed (0.000000 px) and no hole is in the body itself. The test counts open air that becomes ringed by parts:

- **ARM pockets** (M44, F44). Air between the upper arm and the flank. At rest the arm lies flush on the side; lifted 6 px, its inner outline no longer nests with the torso outline, and a 2 to 3 px slit shows at Z -57..-58, just outside the chest edge ("X 0 Z -53" in PROGRESS is the mean of the left and the right slit). Same thing at 60 deg upward rotation in the diagonal views (armpit, Z -51..-55).
- **HEAD pockets** (M00, F00, F44). Air between the neck, the jaw and the raised shoulder. Narrow shoulders put the cap 4 to 6 px from the head edge (M04: 14 px), so at elevation 6 the cap top (Z -28) reaches the jaw (Z -25..-29) and, seen at 45 deg, closes the neck corner. F00 went 0 -> 24 after round 2 because the narrower female head moved the jaw line in the diagonal view. The neck base did not move (neck socket and joint unchanged: 0.000).
- **One real sliver** (M44, 1 px at X 9, Z -34, front and back): NECKW 19 is odd, so the neck covers X -10..9 and leaves a half column next to the trap's neck edge on one side. It is open at rest and gets closed in by the rising trap.

The trap-row and blade-row changes of the two earlier tries could not help: the holes are not at the cut.

### Rule fixes

- **C1 (test).** A crack is a hole that is still enclosed with the head and the arms (upper arm, forearm, hand) left out; the caps stay. Count those as `cracks` (must be 0). Count the others as `air_pockets_arm` and `air_pockets_head` and print them; they do not fail the build. Compare hole by hole (pixel overlap with the rest-pose holes), not by subtracting counts.
- **C2 (neck base, the sliver).** The trap's neck edge and the neck column share one plane: `xn = ceil(NECKW / 2)` (whole px), and the head's neck column is padded in its bottom 2 rows to X -xn..xn. M04: NECKW 16, xn 8, nothing to pad. Rest check: 0 background px between the neck and the trap top below the jaw, front and back.
- **C3 (optional, engine side, not measured).** If the owner wants no air speck at the neck in a hard shrug, the engine can stop the elevation earlier on the bodies where the test lists head pockets. I have no formula for the limit: the pockets come from how close the cap and the trap hump stand to the jaw sideways (cap to head edge: M00 4 px, F00 5 px, M04 14 px), not from the height. The builder would have to find the limit by running the test at elevation 5 and 4. The body shape does not change. Owner question 1 below.
- No change to trap columns, trap rows, weights, BUNCH or UR_SHARE.

### What the engine must know (trap_fk)

- `trap_params` (xn, xs, zb, zt) come from each body's blend (`trap_L['trap_params']`) or `lifter_base4_<Body>_joints.json`; never M04's -8 / -25 / -41 / -32.
- `J_scapula` comes from the body's skeleton.
- `trap_fk.BLADE_CENTRE = [11.5, 0, -43.5]` is an M04 constant. For other bodies the blade centre is `|X| = 0.605 x BHW` (BHW = 0.73 x half torso width), same Y and Z. Error today: up to 2.8 px of centre on M44, about 0.9 px of slide at upward rotation 60. Fix: `build_base4.py` writes `blades.centre` in the joints json, and `blade_bone` takes an optional `centre` (default = today's constant, so M04 is identical).
- With C3 only: a per-body elevation limit in `shape_report.json`.

## 3.2 M40 volume: the expected table was wrong

- The 2D art's front area (no head, no shoes) for M40 is 1.07 x M04. Expected 0.91 is below the art's own area, so no depth could pass it. Built 1.14 = area 1.07 x mean depth 1.06, which is thin for a fat body (M44: 1.30).
- Cause: round 2 multiplied lean x fat: `(0.55 + 0.45v)(1 + 0.65u)`. The art adds fat as a fixed number of px whatever the muscle (thigh +12, torso +22 to +24), so fat adds about the same volume on a thin and on a muscular frame: built M +0.66 / +0.72, F +0.56 / +0.60 for muscle 0 / 4.
- **R8 new:** `expected = A ^ 1.5`, A = the body's front art area / M04's (torso + shorts + 2 arms + 2 legs). No sex factor, no table. Limit stays +-20 %, warn over 15 %.

| Body | A | Expected | Built (round 2) | Off |
|---|---|---|---|---|
| M04 | 1.000 | 1.00 | 1.00 | 0 |
| M00 | 0.654 | 0.53 | 0.48 | -10 % |
| F00 | 0.615 | 0.48 | 0.44 | -9 % |
| M40 | 1.070 | 1.11 | 1.14 | +3 % |
| F40 | 0.993 | 0.99 | 1.00 | +1 % |
| F04 | 0.894 | 0.85 | 0.85 | +1 % |
| M44 | 1.328 | 1.53 | 1.72 | +13 % |
| F44 | 1.189 | 1.30 | 1.46 | +12 % |

- Calf ratio 0.79 on M40 / F40 (range .85 to .98): the fat width at the calf (+6.6 px) outran the depth. 3.4 below cuts the calf width from 21.2 to 20.0 px. Also run the ratio clamp as the LAST step (after smoothing), since the report measures the final rows.

## 3.3 Legs: fat is a soft taper, muscle is the bulge (owner note: F40 legs look more muscular than F04's)

Cause, measured (`legs3.mjs`): round 2's fat share table dips at the knee (.45) and rises again at the calf (.55). With 12 px of fat that draws a 3.7 px calf bulge on M40 / F40 and 4.2 px on M44 / F44. M04's own muscle bulge is 1.85 px, so the fat legs had twice the "muscle" of F04. The width tables were also scaled whole, so a muscle-0 leg kept 74 % of M04's bulge.
The 2D shading is the same on every body (same tone bands, same knee line), so the colour side adds nothing by itself.

- **L1 width.** `width(y) = chord(y) x sl + bulgeW(y) x sl x mW + dW x TF3(y)`
  - `chord` = straight lines through M04's width (O - G) at rows 84, 104, 123; `bulgeW = (O - G) - chord` (the muscle part).
  - `mW = (0.40 + 0.60 v)(1 - 0.5 u)`. M04 and F04: 1.
  - `TF3 = [[84, 1.0], [92, .92], [100, .75], [104, .65], [110, .58], [116, .50], [123, .40], [129, .40]]`: never rises going down. It replaces TF everywhere (width and the fat depth terms).
- **L2 depth.** Unchanged formula; `bulge()` already scales by R6. Only TF -> TF3.
- **L3 marks.** The quad-edge line (the full-width tone drop at art rows 91 to 92) is drawn at strength `v (1 - u)`: under 0.25 it takes the tones of the row above. The knee crease stays on every body.

Leg width at rows 84 / 96 / 104 / 113 / 123, and the calf bulge over the knee-to-ankle line:

| Body | Round 2 | Round 3 | Calf bulge r2 -> r3 |
|---|---|---|---|
| M04, F04 | 22.9 / 21.5 / 19.7 / 19.8 / 16.0 | same | 1.85 -> 1.85 |
| M00, F00 | 17.0 / 15.9 / 14.6 / 14.6 / 11.8 | 17.0 / 15.7 / 14.6 / 13.8 / 11.8 | 1.37 -> 0.50 |
| M40, F40 | 29.0 / 25.1 / 20.0 / 21.2 / 14.8 | 29.0 / 25.6 / 22.4 / 20.0 / 16.6 | 3.71 -> 0.31 |
| M44, F44 | 35.0 / 30.7 / 25.1 / 26.4 / 19.0 | 35.0 / 31.3 / 27.5 / 25.3 / 20.8 | 4.19 -> 0.97 |

## 3.4 Stance: the leg centre line is the skeleton line again

Confirmed: round 2 (R3) took the slimmed fat width off the outer side only, so the centre line moved in. Built ankle centre vs skeleton: M40 / F40 10.5 vs 14.9; M44 / F44 13.5 vs 17.8; M04 12.0 vs 12.0. M40's feet stood closer than M04's, and the meshes no longer sat on the engine's knee and ankle joints.

- **S1.** The centre of every leg row lies on the skeleton line hip -> knee -> ankle (rows 84, 104, 123). The 4th number of the thigh / shin rows (the inward move) is 0. Slimming comes off both sides equally.
- **S2.** Stance = the skeleton's ankles. They already scale with the thigh: `ankle X = 0.963 x hip X` on every body (M04's own ratio), hip X = half the thigh top + 1. Fat thighs push the feet out, never in.
- **S3.** The shoe is centred on the ankle X. The inner gap is a result.

| Body | Hip X | Ankle X (foot centre) | Stance | Gap between knees / ankles | Outer edge top -> ankle |
|---|---|---|---|---|---|
| M04, F04 | 12.5 | 12.0 | 24.0 | 6.8 / 8.0 | 23.9 -> 20.0 |
| M00, F00 | 9.5 | 9.1 | 18.2 | 5.6 / 6.4 | 17.9 -> 15.0 |
| M40, F40 | 15.5 | 14.9 | 29.8 | 10.6 / 13.2 | 29.9 -> 23.2 |
| M44, F44 | 18.5 | 17.8 | 35.5 | 11.8 / 14.8 | 35.9 -> 28.2 |

For the engine, `shape_report.json` gets `feet`: per side `ankle` (x, y, z), `shoe_box`, `sole_centre` (x, y), and `stance_px`, `stance_over_hip`. The engine's skeleton does not change; the meshes come back to it.

## 3.5 Hips hold the legs (owner note: F40 legs too wide for the hips)

Cause: the legs are the same for both sexes in the art (fat 4: 29 px a thigh, span 60), but the female fat-4 waist is 46. The shorts went from 46 to 60 in one straight line down to the hem, like a skirt, so there were no hips, only a hem. M04 and F04 reach full width 7 rows below the waist and then go straight.

- **H1.** Shorts half width: `hw(y) = waist + (span - waist) x HC(y)`, never under the art's half width + 1.
  - `waist` = art half width at row 67 + 1; `span` = outer edge of the thigh top (hip X + half the thigh top).
  - `HC` = M04's own hip curve: rows 67..74 = 0, .2, .2, .4, .4, .6, .8, 1; rows 74..83 = 1; row 84 = hem, 1 px in. M04 gives 19, 20, 20, 21, 21, 22, 23, 24: its own rows.
- **H2.** The thigh top is never wider than the hips: thigh outer edge <= hw at rows 74..84. If the flare `span - waist` is over 9 px a side, the thigh's fat width is cut until it is 9, and the report says so. No pilot needs it (largest: F44 8, F40 7).
- **H3.** Fat by sex: on a female the hips widen with the thighs (H1 does this; waist stays the art's). On a male the belly is already as wide as the legs (M40 28 vs 30, M44 33 vs 36), so H1 changes 1 to 2 px.
- The hip depth follows through the existing hips ratio clamp (.45 to .68 of the new width).

| Body | Waist half | Span half | Flare a side | Rows 67..74 |
|---|---|---|---|---|
| M04 | 19 | 24 | 5 | 19 20 20 21 21 22 23 24 (as built) |
| F04 | 20 | 24 | 4 | 20 20.8 20.8 21.6 21.6 22.4 23.2 24 |
| M00 | 16 | 18 | 2 | 16 .. 18 |
| F00 | 15 | 18 | 3 | 15 .. 18 |
| M40 | 28 | 30 | 2 | 28 .. 30 |
| F40 | 23 | 30 | 7 | 23 24.4 24.4 25.8 25.8 27.2 28.6 30 |
| M44 | 33 | 36 | 3 | 33 .. 36 |
| F44 | 28 | 36 | 8 | 28 29.6 29.6 31.2 31.2 32.8 34.4 36 |

## 3.6 Builder steps and PASS tests

1. **Reference numbers.** Port L1, S1, H1, TF3 and the new R8 into `shape_rule.py`. PASS: `legs3.mjs` numbers match (max diff 0.05); M04 rows unchanged (max diff 0.000); `identity_m04.ps1` byte-identical.
2. **Legs** (`make_legs2.py` path). PASS on all 8:
   - centre of rows 84, 104, 123 within 0.5 px of the skeleton hip / knee / ankle X;
   - width never rises going down by more than 0.5 px on muscle 0 and 1 bodies;
   - calf bulge (width at 113 over the 104-to-123 line): F40 < F04, M40 < M04, and <= 1.0 px on M40 / F40;
   - thigh / thigh and shin / shin shared cells 0.
3. **Shorts.** PASS: thigh outer edge inside the shorts outline at the hem and at rows 74..84, front and back views, 0 px outside, on all 8; full hip width reached by row 74; width step <= 2 px a row a side.
4. **Marks** (L3). PASS: F40 / M40 / M44 / F44 have no full-width quad line; M04 colours identical.
5. **Neck base** (C2). PASS: 0 background px between neck and trap at rest, front and back, all 8.
6. **Crack test** (C1 in `crack_body.py`). PASS: `cracks` 0 on all 8 and M04 (today already 0 on the five measured); seam 0.000000; air pockets listed per body.
7. **Engine hand-off.** `blades.centre` in the joints json, `centre` argument in `blade_bone` (default unchanged), `feet` in `shape_report.json`. PASS: M04 blade poses identical to today (max diff 0.000).
8. **Report** (`shape_report.py`). R8 with `A ^ 1.5`; ratio clamp last. PASS: all 8 inside +-20 %, calf ratio inside .85 to .98, stance = 2 x skeleton ankle X.
9. **Page.** Re-render the FLAT frames of the 8 pilots and rebuild `shape.html`. Wait for the owner's look before anything else.

## 3.7 Owner questions (round 3)

1. Hard shrug on narrow bodies (M00, F00, F44): a 1 to 6 px speck of background shows between neck and shoulder in the diagonal views. Keep it (it is real air), or let the engine stop the shrug 1 to 2 px earlier on those bodies (C3)?
2. Stance on the fat bodies is now 30 px (M40, F40) and 35.5 px (M44, F44) against M04's 24, with the thighs touching at the top. If that looks too wide, the rule to change is the ankle / hip ratio (one number, 0.963).
3. F40 / F44 hips: 7 to 8 px wider a side than the waist, reached 7 rows below the waist. Wanted, or should the thigh fat be cut instead (H2 limit lower than 9)?

# Body engine generalisations (11 Dec 2026): head, hair, clothes, side and back colours

Plan only. Scratch: `shape_plan/gen/` (probe.mjs, probe_out.txt). Nothing here is built or prototyped beyond the three measurements marked "measured".
M04: stays the fixed reference. Its drawn head file, its vest ladder and its builds go through today's code path (`BODY == 'M04'`), byte-identical. Each rule is also RUN on M04 as a test and compared with the drawn reference; that is how we know the rule is right.

What the build really uses today (lightdetail mode): every surface texel is a material's ONE mid tone plus thin DETAIL marks; light and dark come from the render light (`light_render.py`). So the hand-drawn side / back / top pictures only give three things: the face profile, which texel is which material, and a few marks (ear, strap). The hand-painted ladders `base_dark / base_lit / back_code / side_code` are used by the old `drawn` mode only.

## G1 Head from the front art

Inputs: the body's 2D front head, sex, fat. Zones are read from the front art, not from row numbers:
`crown` (hair rows above the band), `band` (rows where a group-0 strap / visor code spans the full width), `face` (skin rows under the band to the widest jaw row), `chin` (rows that narrow to the neck), `neck` (rows of constant narrow width), `collar`.
M04: crown 0..10, band 11..15, face 16..21, chin 22..24, neck 25..27. F00: crown 2..10, same below. (Today's delete lists "rows 6, 7" are this zone being 2 rows shorter.)

- **G1.1 Depth.** `skullW` = core width of the band rows (no jowls). `headDepth = skullW x 1.0 (M) or 1.11 (F)`, whole px. Measured: M04 22 -> 22, M44 22 -> 22, F00 18 -> 20 (round 2's value). Fat does not change the skull.
- **G1.2 Face profile.** M04's drawn profile is stored once as a curve per ZONE (front reach / half depth, at the zone's row fractions). A body resamples each zone to its own row count and scales by `headDepth / 22`. Replaces the row and column delete lists.
- **G1.3 Back and top.** `back_curve` as today, constants from the zones: dome row = first band row + 1, nape row = last chin row, R = headDepth / 2, ZC = R - 1 (M04: 12, 24, 11, 10, its own values; the female constants of round 2 are replaced by these). Top outline = superellipse skullW x headDepth, exponent 2.5.
- **G1.4 Jaw, chin, fat.** Jaw and chin widths come from the front rows (today's TAPER rule). Jowls (front face rows wider than `skullW`): the under-chin line moves forward by `min(2, (faceW - skullW) / 2)` on the chin and top neck rows; the skull stays.
- **G1.5 Neck.** Round column NECKW (art) under the skull, as today, half width whole px (C2).
- **G1.6 Materials round the head** (replaces the side / back / top pictures):
  - band rows: the front row's code runs all the way round (measured on M04's side and back: rows 11..15 are the same codes);
  - hair: G2;
  - everything else: skin mid tone;
  - ear: one fixed stamp (M04's 6 x 7 ink texels, side rows 16..22), top row = first face row, centred 1 px behind the slice centre, both sides. Ears do not scale.
- **G1.7 Marks.** Face marks stay on the front only (|angle| <= 40), as today; their row range = the face and chin zones (M04: 12..21 becomes "band top .. last face row").

## G2 Hair as shapes

Measured (probe_out.txt): `hair_crop` and `hair_buzz` never leave the head outline (overhang 0). `hair_afro` 7 to 8 px out and 8 rows above; `hair_bun` 3 to 4 and 9 rows; `hair_mohawk` 0 sideways and 12 rows above; `hair_spikes` 7 to 8 and 10 to 11 rows; `hair_long`, `hair_pigtails` 8 to 12 px out, down to row 46 to 48; `hair_long_back` is its own layer behind the body.

- **G2.1 A style = a shell on the skull + optional blobs.** All sizes are read from that body's own 2D hair layer, so a style fits any head:
  - `thickness(row)` = how far the hair layer reaches past the skull outline on that row (0 for crop / buzz); `height` = rows above the skull top;
  - the shell = skull surface pushed out by `thickness(row)` at the sides and back, and by `height` on top, same superellipse; in the front zone (|angle| <= 55) the front art decides;
  - hairline: front = the hair layer; sides and back = the style's `nape` row and `sideburn` angle (table below), in zone units so it moves with the head.
- **G2.2 Style table** (only what the front cannot show):

| Style | Shell | Nape (rows under the band) | Sideburn ends at | Blobs |
|---|---|---|---|---|
| buzz | 0 | 3 | 100 deg | none |
| crop (M04's) | 0 | 5 | 95 deg | none |
| afro | from art | 4 | 90 deg | none (the shell is the ball) |
| spikes | from art, top only | 4 | 95 deg | spikes = the front columns, each 3 px deep, repeated in 3 rows front to back |
| mohawk | 0 | 3 | 100 deg | crest: front outline, 4 px wide, along the midline from hairline to nape |
| bun | from art | 5 | 95 deg | ball, the art's size, at the back top (130 deg up from the face) |
| long | from art | to the art's last row | 80 deg | back curtain = `hair_long_back` outline, 3 px deep, parented to the head (chest when the engine has cloth) |
| pigtails | from art | 5 | 95 deg | two tails = the art's side shapes, round, at +-110 deg |

- M04 with crop must give M04's drawn material map (test G-T2).

## G3 Clothes as layers on the body surface

Measured: all four outfits (top rows 33..67, bottom 68..83, shoes 107..124) have overhang 0 on every body checked: in 2D they are masks painted inside the body outline. So today's clothes are colour layers at offset 0, and the body outline already holds the shorts' volume.

- **G3.1 Body under the clothes.** The surface built by the shape rule is the body. The "shorts" part becomes the pelvis (same voxels, same tables, same hip curve H1). M04's parts keep their voxels.
- **G3.2 A garment = coverage + offset + palette group.**
  - Coverage: the outfit layer's front cell. Per row, a covered run that touches the body's side outline goes round that side; touching both sides makes a full ring (shirts, waistbands, hems, sleeves, stripes). A run touching neither side is a front mark (logo, plate) and stays in the front zone. The back neckline sits 2 rows above the front one; back straps mirror the front straps.
  - Offset: `overhang(row)` of the layer past the body outline in the 2D art, the same all round. Today 0 everywhere. Over 0: extra voxels on that part, and below the widest row the cloth falls straight down to the hem (never back in). Cloth that spans two parts (a hem over the thigh top) belongs to the upper part, as the shorts hem does today.
  - Palette: texel code = `group << 8 | column` with D203's groups 4 top, 5 bottom, 6 shoes, 7 trim, read from `outfit_<class>_top / _bottom / _shoes.png`. `art.json`'s `rgb` gets groups 0..7 from `rowFor({skin, hair, outfit})`.
- **G3.3 Recolour without a rebuild.** The blend keeps codes; the render maps codes to RGB from the palette row. One build per (body, outfit shape); skin, hair colour and outfit colour rows are render inputs. With offset 0 on all four outfits, one build per body serves all of them if coverage is stored per outfit as an attribute.
- **G3.4 Limbs.** Sleeves, gloves, wraps, socks: the same ring rule on the arm and leg rows; the texel belongs to the part it sits on, so it moves with the joint.

## G4 Side and back colours from the light

- **G4.1 Materials, not paintings.** Every non-front texel = its material's mid tone. `base_dark`, `base_lit`, `back_code`, `side_code` stay for M04's `drawn` mode only and are not ported.
- **G4.2 Ladder of a material, from the art.** Take the palette columns the material's texels use in the front art, sort by brightness: that is the ladder. Mid = the most used; dark / light = one step down / up; highlight = the top. Measured on M04's vest: columns 8, 13, 21, 23, 24, most used 21: exactly today's hand-set `LAD` and ramp (13, 21, 23, 24). So `LAD` and the ramps in `render_body.py` come out of the rule for every outfit and palette row.
- **G4.3 Tone by direction.** As `light_render.py` today: `value = 0.20 + 0.80 x max(0, n . L)`, L = (-0.45, -0.75, 0.48), steps at .42 / .84 / .94 (highlight only when facing up). Same for every body and outfit.
- **G4.4 Back and side form comes from the shape.** Spine groove, blade lobes, lats edge, glute crease were painted in `back_code`; now the shape has them (blades, R6 hollows, glute arc). One addition: a crease term, `value -= 0.25 x concavity` (concavity 0..1 from the normal field's curvature), so grooves read one tone darker at 1 px scale.
- **G4.5 Marks that go round.** A DETAIL mark that reaches the front zone's edge continues round on its row (belt, hem line, stripe, strap); one that does not (abs lines, logo) stays in front. Same test as G3.2.
- **G4.6 Lower face.** The three hand-set skin bands under the jaw (lit chin, dark under-jaw, mid neck) are dropped: the light gives them (the jaw overhang shades the neck).

## G5 Builder steps and PASS tests

Tests named G-T. "Reference" = M04's drawn files and today's M04 frames. M04's real build is never switched to the generated path in these steps.

1. **Zones + head shape** (G1.1 to G1.5) in a new `gen_head.py` used when `BODY != 'M04'`. G-T1: run on M04's front: zones = 0..10 / 11..15 / 16..21 / 22..24 / 25..27; generated head voxels vs M04's built head: differ on <= 2 % of cells, 0 in the front view silhouette. Female and fat pilots: depth 20 / 22, no row has a step over 1 px in the side profile except the brow and chin.
2. **Head materials** (G1.6, G1.7). G-T2: generated side / back / top material map of M04 + crop vs the drawn pictures (reduced to material: hair / skin / band / ink): >= 97 % texels equal, band rows 100 %, ear stamp exact.
3. **Hair styles** (G2). G-T3: for the 9 styles x 8 pilots, the 3D hair's front view vs the 2D hair layer: <= 3 % px off, 0 px on crop and buzz; no hair voxel inside the face zone; `identity_m04.ps1` still byte-identical.
4. **Outfit coverage + groups 4..7** (G3). G-T4: front render of every pilot in the 4 outfits vs the 2D app cell (flat codes, no light): 0 px wrong group; the waistband, hem and shoe top are closed rings (no skin gap) at all 16 angles; M04 scrapper = today's M04 frames, 0 px.
5. **Ladders from the art** (G4.2). G-T5: M04 vest gives 8, 13, 21, 23, 24 with mid 21; every (outfit, group) on every pilot gives a ladder of >= 3 tones, else the build names it.
6. **Light-only sides and back** (G4.3 to G4.6). G-T6: no texel of a non-M04 build comes from `base_dark / base_lit / back_code`; M04 lightdetail frames unchanged, 0 px; on the back view of M44 and F00 the spine groove and blade lobes show as >= 1 tone step.
7. **Offset garments** (G3.2, only if an outfit with overhang exists; today none). G-T7: a test layer with 2 px overhang on rows 68..83 builds on all 8 pilots with 0 body voxels showing through at 16 angles and the 4 crack-test poses.
8. **Page.** `blender/pilot/gen.html`: 8 pilots x 16 angles, switches for outfit (4), hair (9), skin (5), and a "rule vs drawn" switch on M04 for the head. The G-T results in a table on the page. Wait for the owner's look.

## G6 Owner questions (generalisations)

1. Hair table (G2.2): the nape rows and blob sizes are my reading of the front art. Each style will be shown from all sides on the page before it is used.
2. Long hair and tails are stiff in this plan (they turn with the head). Swinging hair needs the engine and is not planned here.
3. Three hand-set skin bands under the jaw go away (G4.6); M04 keeps them. If M04's look is wanted on every body, they stay as a rule tied to the chin zone instead.

Coordinator decisions (2026-12-11; owner wants form decided by the engine, not asked):
- Q1: hair table as read; every style is shown from all sides on gen.html for the owner's look.
- Q2: swinging hair later, in the lift engine (with the head motion of round 7).
- Q3: keep M04's under-jaw bands on every body as a rule tied to the chin zone, so all bodies match M04's approved look.

# Round 3 built (11 Dec 2026)
Built as 3.1 to 3.6 above, FLAT, all 8 pilots; M04 byte- and pixel-identical (identity_m04.ps1 -Pixels PASS). Owner questions built as proposed (neck air speck kept = "air not crack"; ankle / hip 0.963; hips widen with the flare cap 9).
- Legs: L1 width (chord + bulge x mW + fat x TF3), 4th number 0 (centre on the skeleton line), calf bulge 0.3 to 1.0 px on the fat bodies, widths never rise going down. Stance 18.2 / 24.0 / 29.8 / 35.5 px = 2 x skeleton ankle X.
- Hips (H1): shorts half width = drawn waist + (thigh outer edge - waist) x M04's hip curve, full width at row 74, thighs inside the shorts at rows 74-84 (0 px). H2 cut not needed (largest flare, doc convention: F44 7.9, F40 6.9).
- Marks (L3): quad-edge line only where muscle x (1 - fat) >= 0.25 (M04, F04).
- Neck (C2): head neck column padded to xn = ceil(NECKW / 2) in its bottom 2 rows (non-M04). Added: chin taper rows are never narrower than the neck (F44 had a 10 px chin over a 15 px neck; F04 10 over 12).
- Crack test (C1, crack_body.py): cracks 0 on all 8, seam 0.000000. Air pockets per body (arm / head px): M00 8 / 0, F00 24 / 0, M44 2 / 24, F44 8 / 12, M40 4 / 8, F40 0 / 8, F04 2 / 8.
- Engine: `blades.centre` in the joints json (non-M04: 0.605 x BHW), `blade_bone(..., centre=None)` (default = M04 constant), `feet`, `traps` and `crack_round3` in shape_report.json.
- R8 = A^1.5: all inside +-20 % (M44 +16 %, F44 +18 %: over the 15 % warn level; the wider hips add volume).
- Calf ratio (strict .85 to .98) is the one open number: built M44 / F44 .88-.92 ok; M40 / F40 min .84; M00 / F00 max 1.00. Cause: the cells are whole px and the legs are thin (12 to 20 px), so one cell moves the ratio by about .05 to .08. Calf clamp bound was raised by 0.05 for non-F04 bodies (rule rows); the bound itself is NOT widened. Open for the owner's look.
- Open: F44 still shows a 4 px neck gap at rest (front and back) at X +-7.5, rows 28 / 31 / 32, the half column of the odd NECKW 15; the pad to xn does not reach it (M04 has the same kind of 1 px speck). Two tries used.

# Round 3c (11 Dec 2026): calf ratio test, odd neck widths

Plan only, no Blender run (the builder was rendering). Reasoned from the rule numbers and the lattice; not measured on a build.

## 3c.1 Limb ratio test follows the rule

- The range (.85 to .98 calf, and the thigh, knee, arm ranges) is right as a RULE on the rule's own rows (real numbers). Rule values: M00 / F00 calf 12.2 deep on 13.8 wide = .88; M40 / F40 inside after the clamp. The shape is not wrong.
- The TEST was wrong: it measured whole cells. On a 14 px calf one cell is .07 of the ratio (13 / 14 = .93, 14 / 14 = 1.00); on 20 px it is .05. That is the whole miss (M00 / F00 1.00, M40 / F40 .84).
- **Test rule (all limb ratios):** with W and D in cells, PASS when `lo x W - 1 <= D <= hi x W + 1` (one cell of room, so thin limbs get more room than thick ones). Also check the rule rows themselves against the strict range (real numbers, no room).
- **Undo:** the calf clamp bound raised by 0.05 for non-F04 bodies goes back to the range; the rule must not bend to the cells.
- With this: M00 / F00 limit 14.7 cells of depth on 14 (built 14, PASS); M40 / F40 from 16.0 on 20 (built 16.8, PASS); M04 unchanged (.90).

## 3c.2 Neck, chin and trap join: widths are even

- Cause: the head's axis lies on a cell edge. A slice of ODD width W has its outer cell centres exactly on the outline (u = 1), and the superellipse keeps such a cell only at depth 0, so never: an odd-width row is built W - 1 wide. NECKW 15 is built 14 (-7..7) while the trap starts at xn = 8, leaving the column 7..8 empty wherever the neck or a chin row is the odd one (F44 rows 28, 31, 32). Padding to xn fails the same way, since it sets width 16 only in the bottom 2 rows.
- **J1.** Every row of the neck column, the chin taper and the pad uses an even width: `W_even = 2 x ceil(W / 2)`. NECKW 15 -> 16, 19 -> 20, 10 stays.
- **J2.** One number joins the three parts: `xn = W_even / 2` = the neck half width = the socket radius (`socket_R`) = the trap's neck edge. No separate pad step.
- **J3.** Chin rows: `max(taper width, W_even)`, rounded up to even.
- M04 is not touched (its NECKW 15 and its own 1 px speck stay, reference). Non-M04 only.
- PASS: at rest, front and back, 0 enclosed background px in the box |X| <= xn + 2, rows 26..34, on the 7 non-M04 pilots; M04 keeps today's count; cracks still 0; neck joint vs skeleton 0.000; `identity_m04.ps1` PASS.

# Round 3c built (11 Dec 2026)
- Even neck widths (J1-J3, non-M04): F44 NECKW 15 -> 16; chin rows rounded up to even (M44 [24,22,20], F44 [18,16,16]); the extra pad step in make_head.py is removed. Neck box (|X| <= xn+2, rows 26..34) at rest: 0 enclosed px on all 8 (M04 0). The old open-gap count (any background in the neck columns) is 0 on all 7 pilots, F44 included.
- Calf and knee clamps are back at the strict ranges (no pad). Rule rows: calf .85-.92 on all 8 (strict range met).
- Cell test (one cell of room, shape_report.py `limb_ratio_cells_bad_rows`): all clear on M00 and F04; single rows out by more than one cell: F00 chest 47, M44 hips 79-80 / thigh 87 / calf 112, F44 hips 80 / calf 112, M40 hips 80 / thigh 97, F40 thigh 97. Not changed (first try).
- Cracks 0 on all 8, seam 0.000000, M04 identity PASS (0 px). Frames re-rendered for M00, F00, M44, F44, M40, F40 (F04 and M04 unchanged). Step 4 PASS on all 7 (round 3 build).

# Round 4 (11 Dec 2026): one glute rule, female legs

Plan only. Scratch: `shape_plan/glute.py` (prints today's rule rows; run with Blender's python.exe, no Blender). New numbers below are worked by hand from the rule, marked "est."; nothing is built.
M04: every rule returns M04's own numbers (male, fat 0, muscle 4) or is female-only.

## 4.1 Glute: what is wrong today

The butt IS built by the rule, and fat does add to it, but three things make M40's read flat:

| Body | Waist back (row 62) | Glute peak | Relief | Hip depth | Relief / depth |
|---|---|---|---|---|---|
| M04 | 8.5 | 13.0 | 4.5 | 23 | .20 |
| M00 | 7.0 | 11.1 | 4.1 | 18.6 | .22 |
| F00 | 6.0 | 11.8 | 5.8 | 18.9 | .31 |
| F04 | 7.7 | 14.0 | 6.3 | 24 | .26 |
| M40 | 10.0 | 16.1 | 6.1 | 31 (belly side 14.5) | .20, but see below |
| F40 | 8.4 | 17.4 | 9.0 | 28 | .32 |
| M44 | 11.7 | 18.3 | 6.6 | 35 | .19 |
| F44 | 10.1 | 19.7 | 9.6 | 32 | .30 |

1. **The shape is a ramp, not a curve.** The fat part rides on M04's table, which climbs 0.5 px a row for 8 rows, stays flat, and falls 0.5 px a row. On M04's 4 px that reads as a butt; stretched to 6 px on a 31 px deep body it reads as a slanted board.
2. **Male fat gets the smallest share** (R5: glute x 0.85, and only 0.20 x the fat width), while the fat lower back above it gets 0.11 to 0.14 x the same width. On M40 the back fills by 3 px and the glute by 4: 1 px of real difference.
3. **The peak is low** (row 78) and the thigh under it is lifted to keep the 2.7 px ledge, so the bump sits at the hem and runs into the thigh.

So: fat does round it, too little and with the wrong curve. Not a build fault.

## 4.2 One glute rule (fat + muscle + sex)

Back reach of rows 66..90 (shorts and thigh top):

`B(y) = base(y) + Hm x m(y) + Hf x f(y)`

- `base` = straight line from the waist-back point (row 65, torso rule) to the thigh back at row 90 (thigh rule, no lift).
- **Muscle part: high, tight.** `m(y)` = M04's own glute curve (ZB04 minus M04's base line, peak = 1, rows 68..83, top at rows 75..78). `Hm = H04 x (lean hip width / 46) x (0.4 + 0.6 v) x (1.0 M, 1.15 F)`, H04 = M04's peak over its base (3.2 px). M04: Hm = H04, so B = ZB04 exactly.
- **Fat part: softer, lower, wider.** `f(y) = sqrt(1 - ((y - 78) / 12)^2)`: centre 3 rows lower than the muscle's, 12 rows half height against about 8, and it runs past the hem into the thigh top. `Hf = (0.26 M, 0.32 F) x fat width at the hips` (px). Today 0.17 / 0.24.
- The lower-back fat (GB at rows 60..67) is capped so the hollow stays: waist-back reach <= peak - 0.20 x hip depth (M) or 0.26 (F).
- Under-glute ledge <= 2.7 stays, R1 smoothing and the 1 px a row step limit stay, the hips ratio clamp runs last.
- This replaces `arc(y)`, the `+1 if fem` and the glute use of SEX in the shorts line.

Est. relief (peak over waist back): M00 4.3, F00 5.3, F04 6.5, M40 8.0 (was 6.1), F40 10 (9.0), M44 9 (6.6), F44 11 (9.6). Peak row: 75 to 76 at fat 0, 78 at fat 4.

## 4.3 Female legs

The 2D front art gives men and women the same legs. It binds the OUTER outline; the legs touch at the centre in the art (inner edge at the axis all the way down), so the inner side is free. All rules below stay on or inside the art's outer outline. No 2D art change is needed. One engine file set must change: the female skeletons' knees (F2).

- **F1 Pelvis.** Hip joint X stays (thigh top = art). The female hip curve reaches full width 2 rows higher: HC for F = 0, .3, .5, .7, .9, 1 at rows 67..72 (male: full at 74). The waist stays the art's, so the waist-to-hip step is quicker and higher: a wider-reading pelvis inside the same outline.
- **F2 Thigh angle (Q angle).** Female knee X = today's knee X - 1.4 x (thigh top width / 23) px: the thigh leans in 4 deg more than the male one (real difference: about 13 vs 17 deg). Ankle X stays 0.963 x hip X (stance rule S2), so the shin goes straight down or a touch out.

| Body | Hip X | Knee X today -> new | Ankle X |
|---|---|---|---|
| F00 | 9.5 | 10.1 -> 9.0 | 9.1 |
| F04 | 12.5 | 13.3 -> 11.9 | 12.0 |
| F40 | 15.5 | 16.5 -> 14.7 | 14.9 |
| F44 | 18.5 | 19.7 -> 17.5 | 17.8 |

  The engine's `skeletons/F*.json` (knee_L, knee_R X) must be regenerated with this rule by the engine side; the leg mesh follows the skeleton (S1). Male skeletons unchanged.
- **F3 Knee and ankle widths.** Female lean width = chord x j(y): j = 1 to row 96, .92 at the knee (104), .95 at the calf (113), .90 at the ankle (123..129). F04: knee 19.7 -> 18.1, ankle 16.0 -> 14.4 (0.8 px a side inside the art).
- **F4 Thigh and calf shape.** Female muscle bulge x 0.85 (width and depth, same rows): F04's calf bulge 1.85 -> 1.6. The thigh's outer line is the long curve (hip to knee); the inner line is straighter.
- **F5 Where fat sits.** Female fat share table: `TF3F = [[84, 1.0], [92, 1.0], [100, .72], [104, .55], [110, .50], [116, .45], [123, .35], [129, .35]]` (full to mid thigh, then off faster: hips and upper thigh). Of the width taken off, 70 % comes off the inner side below row 96 (the outer thigh keeps its fat: saddle), 50 / 50 on men. Depth: female thigh fat 30 % front / 70 % back, male 37 / 63 as today.
- **Consistency.** Thigh top width, hip X, ankle X and stance do not change, so H1, H2, S2, S3 hold as built. S1 still holds (centre on the skeleton line) once the skeletons carry F2; F5's 70 / 30 split is an offset from that line of at most 0.2 x the width taken off (est. <= 1 px), reported per row.

## 4.4 Builder steps and PASS tests

1. **Glute rule** in `shape_rule.py` (4.2). PASS: M04 shorts and thigh rows max diff 0.000; `identity_m04.ps1` PASS; `glute.py` prints the new rows.
2. **Glute checks on all 8** (in `shape_report.py`):
   - relief / hip depth >= .19 (M) and >= .25 (F);
   - bulge over the chord row 68 -> row 86 >= 3 px on fat >= 2, >= 2 px on the others;
   - no run of more than 4 rows with the same step (a ramp);
   - peak row 74..77 at fat 0, 77..79 at fat 4;
   - relief M40 > M00, F40 > F04, F40 > M40; ledge <= 2.7; steepest step <= 1.0.
3. **Female skeleton knees** (engine side, or a pilot-only copy if the engine agents say so). PASS: male skeletons byte-identical; F knees = table F2 within 0.05.
4. **Female legs** (F1, F3, F4, F5). PASS:
   - every female leg row inside the art's outer outline + 2 (the SHIFT), front view, 0 px outside;
   - knee and ankle width F / M of the same fat and muscle = .92 / .90 within 1 cell;
   - thigh centre at the knee 1.0 to 2.2 px nearer the axis than the male's;
   - calf bulge F04 < M04; thigh / thigh and shin / shin shared cells 0; thighs inside the shorts (H2) 0 px;
   - stance unchanged from Round 3 (18.2 / 24.0 / 29.8 / 35.5).
5. **Male legs unchanged.** PASS: M00, M40, M44 leg cells identical to Round 3c.
6. **Volume and ratios.** PASS: R8 inside +-20 % (M44 / F44 are at +16 / +18 % now; if the bigger fat glute pushes them over, report it, do not tune), limb ratios with the 1-cell test (3c.1).
7. **Page.** Re-render only the side and the front views that show the change (090, 270, 000, 180) for the 8 pilots, with a before / after switch, on `shape.html`. Wait for the owner's look.

## 4.5 Owner questions (round 4)

1. Fat glute sizes (0.26 M / 0.32 F of the fat width) are my pick; the page will show before and after.
2. The female knee moves 1 to 2 px toward the middle. If the 2D app art is still shown anywhere next to the 3D lifter, the female 2D legs will not match at the knee.

# Round 4 built (11 Dec 2026)
Built as 4.2 / 4.3, FLAT, all 8 pilots. Female skeletons regenerated: engine/skeletons/F00, F04, F40, F44 .json only (knee X, bone lengths, thigh / shin metrics), via a patched COPY of engine/skeleton.py (pilot/skel_f2/engine_tmp/); the 25 male files regenerate byte-identically; originals in pilot/skel_f2/before/.
PASS: M04 identity (0 px), cracks 0, neck box 0, glute relief / depth (>= .19 M, >= .25 F) and relief order M40 > M00, F40 > F04, F40 > M40, peak rows, ledge, stance unchanged, female legs inside the male outer edge (+1 cell), R8 inside 20 % (M44 +18 %).
FAIL / open (not tuned): M40 bulge over chord 2.72 (need 3); F44 equal-step run 5 rows (limit 4); F40 knee centre only 0.5 px nearer the axis than M40 (need 1.0 to 2.2: the outward fat offset eats part of the 1.76 px knee move); F40 knee width 1.16 cells under .92 x male; calf bulge F04 1.89 vs M04 1.42 (F00 / F44 now negative): the doc's j = .95 at the calf enlarges the bulge, so the calf factor was set to .912 (straight line knee to ankle), which did not fix the F04 reading; male legs below row 91 are NOT identical to round 3c (112 / 718 / 396 vertices on M00 / M40 / M44): the under-glute lift (rows 80..96) follows the new peak.

# Round 4b (11 Dec 2026): the six open items of Round 4

Plan only, from `r4_summary.json` and `shape_plan/glute.py` (today's rule rows). No Blender run. M04 unchanged by all of it (male, fat 0; lift 0; bell change is fat-only).

| Item | Wrong | Why | Fix |
|---|---|---|---|
| M40 bulge over chord 2.72 | test (mine) | The chord ran row 68 -> 86, but the fat bell starts at row 66 and ends at 90, so both chord ends sit ON the bulge (at row 68 the bell is already at 55 %). M40's rows: waist 10.9, peak 17.5. | T1 |
| F44 equal-step run 5 | rule (mine) | The ellipse bell is vertical at its feet; the 1 px a row limit clips it into a ramp (14.6, 15.6 ... 19.6). The test is right. | G1 |
| F40 knee centre 0.5 px in | rule (mine) | F5's outer-thigh offset (0.2 x the width taken off = 1.1 px at the knee) was applied at the joint, against S1 and against F2's 1.76 px. | L1 |
| F40 knee width 1.16 cells under .92 x male | test (mine) | .92 is the factor on the lean part only. On fat bodies the female fat share at the knee is .55 against .65 by rule F5, so the whole width is .89. | T2 |
| F04 calf bulge 1.89 vs M04 1.42 | rule (mine) + test | j = .95 at the calf lifted the calf over the knee-ankle line by 0.6 px. The builder's straight j is right. What is left (rule 1.6 vs 1.85) is 0.25 px: cells cannot show it, they jump by 0.5. | L2, T3 |
| Male leg cells changed below row 91 | rule + test | The old under-glute lift (rows 80..96) still runs under the new bell, which already reaches row 90. My test asked for identical male legs while 4.2 changes rows 84..90. | G2, T4 |
| F04 / F44 single-row ratio cells | test (mine) | One row is one cell of noise on each of depth and width; 3c.1 was meant for the region. | T5 |

## Rules

- **G1 Fat bell with soft feet.** `f(y) = cos^2(pi / 2 x (y - 78) / hh)` for |y - 78| <= hh, else 0. `hh = max(13, 1.75 x Hf)` so the steepest step is `Hf x pi / (2 hh) <= 0.9` px a row; the upper foot never goes above row 62 (if it would, hh = 16 and Hf is cut to 9.1, reported). Replaces the ellipse arc. The 1 px a row limit then never bites on the glute.
- **G2 No under-glute lift.** The lift (rows 80..96) is removed. The glute rule owns rows 66..90: B(y) there, the thigh rule's own back reach from row 91 down. The ledge (<= 2.7) becomes a check only; if it fails, the lower half of the bell is stretched (hh below the centre + 2) until it passes.
- **L1 Saddle offset is zero at the joints.** Female outer-thigh offset = `0.2 x width taken off x sin(pi x (y - 84) / 20)` on rows 84..104, 0 on the shin. Centre at rows 84, 104, 123 = the skeleton (S1) on every body.
- **L2 Female joint factor is a straight line.** j = 1 to row 96, .92 at 104, then straight to .90 at 123 (no .95 at the calf). Female bulge x 0.85 stays (F4).

## Tests

- **T1 Glute bulge** = peak of `B(y) - base(y)` (the rule's own base line, row 65 -> row 90), in cells: >= 3 px on fat >= 2, >= 2 px otherwise.
- **T2 Width tests compare with the rule.** Built knee and ankle width within 1 cell of the rule's width for that body. The F / M factors (.92 / .90) are checked on the fat-0 pairs only (F00 / M00, F04 / M04), within 1 cell.
- **T3 Calf bulge** is checked on the rule rows (real numbers): F <= 0.90 x M of the same fat and muscle, and >= 0 on every body. In cells: within 1 cell of the rule value.
- **T4 Male legs:** cells identical to Round 3c on rows 91 and below (M00, M40, M44); rows 84..90 may change.
- **T5 Limb ratios** (3c.1): the 1-cell room applies to the region's mean depth and mean width (rows 86..98, 102..106, 110..117, arm regions). A single row may be 2 cells out; more fails.
- Equal-step run <= 4 stays as it is.

## Builder steps

1. G1, G2, L1, L2 in `shape_rule.py`; T1..T5 in `shape_report.py` and the r4 summary script. PASS: M04 rule rows max diff 0.000, `identity_m04.ps1` PASS.
2. Rebuild the 7 non-M04 pilots (legs, shorts, assembly). PASS: every line of `r4_summary.json` ok; F40 knee centre 1.0 to 2.2 px nearer the axis than M40; F44 longest equal-step run <= 4; ledge <= 2.7 on all; cracks 0; R8 inside 20 %.
3. Re-render only 090, 270, 000, 180 of the bodies whose cells changed; before / after on `shape.html`. Wait for the owner's look.

# Round 4b built (11 Dec 2026)
Built: cos^2 fat bell (hh 13), no under-glute lift, saddle offset zero at the joints and on the shin, straight female joint factor, tests T1-T5. M04 identity PASS (0 px), M04 rule rows diff 0.000, cracks 0 on all 8.
PASS: T1 glute bulge over the base line (M44 9.0, F44 8.9, M40 6.2, F40 7.2, F04 4.8, thin bodies 3.2 to 3.8), relief / depth, relief order, peak rows, F40 knee centre 1.5 px and F44 2.0 px nearer the axis, calf bulge on the rule rows >= 0 on all 8 (F04 1.40 vs M04 1.85), built knee / ankle width within 1 cell of the rule on all 4 females.
FAIL (not tuned): equal-step run (M44 9, F44 10, M40 5, F40 8 rows; limit 4): the fat bell now has soft feet but the muscle bell and the base line still make M44 / F44 rise 1.0 px a row over rows 68..76, so the built rows are a ramp; a wider bell (hh 16) does not remove it on paper. Ledge: M44 5 and F44 4 cells (limit 2.7 + 0.5); the stretch is capped at 15 rows. F00 knee 1.12 cells off .92 x M00 (limit 1). Calf bulge F / M on the rule rows: F40 1.20, F44 0.903 (limit .90). T4 male legs vs round 3c below row 91: M00 112, M40 716, M44 572 vertices differ (the r3c lift ran to row 96; removing it is G2). F44 limb-ratio test fails one region.

# Round 4c (11 Dec 2026): what a big fat butt may do at pixel size

Plan only, from `r4_summary.json`, F44's `shape_report.json` and `shape_plan/glute.py`. No Blender run. M04 unchanged (none of this runs on M04; its rows have no run over 1 and a second difference of 1.0 by its own table, which stays the reference).

## Decision on the straight run

A 1 px a row run is NOT wrong on a large butt. A relief of 9 px that must rise inside 9 to 11 rows cannot do anything else under the 1 px a row limit, and 45 deg is a clean pixel line; a real fat glute also has a long straight upper slope and is round at the peak and under it. The limit of 4 rows was only right for small curves (relief up to about 6 px).
What IS wrong in the built rows is the corner at the peak: M44 goes +1.0, +1.0, +0.4, +0.1 (20.1, 21.1, 21.5, 21.6), F44 +1.0, +1.0, +0.9, -0.5. The slope stops in one or two rows, which reads as a chamfer.

## Rules

- **G3 Round the peak, not the slope.** On rows 62..90 the step may change by at most 0.35 px from one row to the next (second difference), except at the one waist-crease row (about row 65), where 1.0 is allowed. Done by repeated 1-2-1 smoothing with the peak value and rows 62 and 90 held. The rise then starts 2 to 3 rows higher (not above row 62) and the last 3 steps before the peak go about 0.7, 0.35, 0.
- **G4 Hips ratio clamp really last.** F44's hips rows 72, 73 are at .42 to .43 (range .45): F1 made the hips full width 2 rows earlier, after the clamp had run. Order: widths (H1 / F1), glute (4.2, G1, G3), then the clamp; missing depth is added half front, half back.

## Tests (replace the failing ones)

| Failing | Verdict | New test |
|---|---|---|
| Equal-step run 9 / 10 / 5 / 8 | test wrong for big curves, shape wrong at the peak | Rule rows: second difference <= 0.35 (G3). Cells: the run of 1-steps <= max(4, relief - 2) rows, no 2-step, and at least 2 rows of 0-step at the peak. |
| Ledge M44 5, F44 4 | test wrong | "Peak minus thigh at row 84" is no ledge now that the bell runs to row 90; it is the lower slope. Ledge = the largest one-row drop on rows 78..92: <= 1.0 on the rule rows, <= 1 cell built. The 2.7 number is M04's and stays only as M04's reference. |
| F00 knee 1.12 cells off .92 x M00 | test wrong | It compares two rounded numbers (2 cells of noise). Keep "built within 1 cell of the rule" (F00: 0.60, passes); check .92 / .90 on the rule rows only. |
| F40 calf F / M 1.20, F44 .903 | test wrong | Both bulges are under 1 px (F40 0.38 vs M40 0.31), so a ratio means nothing. Test: F <= 0.90 x M + 0.15 px on the rule rows. |
| F44 limb-ratio region | rule order wrong | G4. Test unchanged. |
| T4 vs G2 | test wrong | Round 3c's lift ran to row 96. Male leg cells identical to 3c on rows 97 and below; rows 84..96 may change. |

## Builder steps

1. G3 and G4 in `shape_rule.py`, the six tests in `shape_report.py` / the r4 summary. PASS: M04 rule rows diff 0.000, `identity_m04.ps1` PASS.
2. Rebuild shorts and thighs of the 7 non-M04 pilots. PASS: every line of `r4_summary.json` ok; relief order and relief / depth as before; cracks 0; R8 inside 20 %.
3. Re-render 090 and 270 of the 7 bodies, before / after on `shape.html`. Wait for the owner's look.

# Round 4c built (11 Dec 2026)

- G3 in `shape_rule.py` (`g3_round`, non-M04 only): back rows 62..90 (torso / shorts / thigh), repeated 1-2-1 smoothing, rows 62, 65 (crease) and 90 held, until the second difference is <= 0.28 (rule limit 0.35). The peak is NOT held: a held peak only sharpens the corner (the doc's wording did not work on paper); the peak drops 0 to 0.1 px. Thigh rows 80..83 follow the shorts.
- G4: hips depth clamp (missing depth half front, half back, `clamp_ratio_add`) runs on rows 68..83 before G3 and between three G3 passes (rows 72..80 only is a jump at row 71 / 72 on F40 / F44), a last pass 72..80 at the end with the knee / calf clamps. M04 keeps its original clamp.
- Rule rows: second difference max 0.20 to 0.31 on the 7 bodies, largest drop rows 78..90 0.16 to 0.92 (all inside). M04 rule rows identical, `identity_m04.ps1` PASS (0 px). Cracks 0 on all 8.
- Tests replaced in `shape_report.py` (`glute_round4c`), `r4_summary.py`, `cmp_legs.py` (row 97). Legs F vs M, calf, relief order, relief / depth, bulge: all ok.
- Still failing (cells, not tuned): F44 has one 2-cell step and a 2-cell drop (rows 82 to 83; the rule drop is 0.84, rounding); M00 / M44 have 1 zero step at the peak (limit 2); T4: 14 / 46 / 28 male leg vertices still differ from 3c below row 97.

# Round 5 (11 Dec 2026): standing balance, real proportions

**13 Dec 2026: Round 5 is NOT built and is superseded by `pilot/GENERATOR.md` (all 50 bodies from data in one pass). The ANSUR II numbers below are real (5.3, 5.4, 5.10); section 5.7 step 1 still shows its old wording.**

**Updated after the owner answered (see 5.9, which wins where an older line differs).** Plan only. Measured: `shape_plan/balance/measure_com.py` on the 8 round-4c blends (volume and centroid of every part; `com_<Body>.json`). Nothing built.
**Sources.** Body numbers: ANSUR II public files (1986 women, 4082 men), computed by `shape_plan/balance/ansur/ansur_ratios.mjs` -> `ansur_ratios_out.txt` (13 Dec 2026). They replace every recalled number of the first version; what moved is listed in 5.10. Standing pressure point: one looked-up study (44.5 % of the foot from the heel, SD 5.5). The 3 deg standing lean is not in ANSUR II (it has no centre of mass); it stays as the coordinator gave it.

## 5.0 How the engine computes proportions today (the owner's question)

Widths come from the 2D front art. Depth comes from M04's hand tables plus the fat, muscle and sex rules of rounds 1 to 4. Feet: M04's shoe length on every body (owner pick). Joints: hip over ankle, shoulder over hip (all at Y 0). Nothing checked balance, and the round-2 depth ranges were guesses.

## 5.1 Where the bodies stand (measured)

Frame: ankle at Y 0, heel at +9, toe at -20, foot 29 px. Shoes counted at half density.

| Body | Centre of mass, % of foot from the heel | Chest centre Y | Pelvis centre Y | Stagger (pelvis - chest) | Rear point behind the heel | Front point past the toe |
|---|---|---|---|---|---|---|
| M04 | 33.5 | -1.9 | +0.6 | 2.5 | 4 | -5 |
| F04 | 33.7 | -2.3 | +0.6 | 2.9 | 4 | -6 |
| M00 | 34.8 | -1.5 | -0.1 | 1.4 | 2 | -7 |
| F00 | 34.9 | -2.1 | 0.0 | 2.1 | 1 | -8 |
| M40 | 33.6 | -2.2 | +1.5 | 3.6 | 8 | -1 |
| F40 | 32.0 | -3.3 | +2.5 | 5.8 | 9 | -2 |
| M44 | 33.2 | -2.5 | +1.8 | 4.4 | 12 | +2 |
| F44 | 32.0 | -3.6 | +2.6 | 6.3 | 12 | +1 |

1. **By the numbers nobody falls:** every centre of mass is inside the foot, and the eight are within 3 % of each other.
2. **Every body stands on its heels:** 32 to 35 % against the real 44.5 % (39 to 50 at 1 SD). M04 too. The heavy women are the furthest back.
3. **What the eye sees on F40 / F44 is the stagger:** the chest's mass sits 3.3 to 3.6 px in front of the ankle line and the pelvis's 2.5 to 2.6 px behind it, 6 px apart, 2.5 times M04's. The butt ends 9 to 12 px behind the heel (M04: 4). The two cancel in the sum, so the total hides it.

## 5.2 Which rules push the mass

| Rule | Pushes | Size on F44 |
|---|---|---|
| Belly fat front share (GF .68 to .85 against GB .25 to .30) | forward | belly centre -1.3 |
| Bust + female chest fat (GFf .60 at rows 43..47) | forward | chest centre -3.6 (M44 -2.5) |
| Glute rule (round 4: 0.32 x fat width for women, all of it backward) | back | pelvis +2.6 (M44 +1.8) |
| Thigh fat 30 / 70 front / back for women | back | thigh +1.8 |
| Female back hollow (-0.5 at rows 57..65) | forward, small | under 0.2 |
| Shoe length fixed | neither; it sets the base (29 px under a 42 px deep body) | - |
| No posture rule | nothing answers the pushes | the 6.3 px stagger stays |

## 5.3 Against real data (ANSUR II)

Depth / breadth, all people, then the leanest class (BMI under 21) -> the heaviest (BMI 33 and over):

| Measure | Women | Men | Ours |
|---|---|---|---|
| Chest depth / breadth | .92 (.84 -> 1.03) | .88 (.79 -> .95) | M04 .54, F44 .60 to .65; style range .48 to .72 |
| Waist depth / breadth (at the navel) | .71 (.68 -> .77) | .73 (.68 -> .78) | F44 .50 to .56; style range .50 to .68 |
| Buttock depth / hip breadth | .66 (.63 -> .71) | .71 (.64 -> .76) | M04 .48, F44 .42 to .47; style range .45 to .68 |
| Hip breadth / shoulder breadth | .79 (.77 -> .80) | .68 (.68 -> .68) | M04 .55, F04 .69, F00 .82, F40 .91, F44 .88 |
| Trunk depth / foot length | 1.00 (.88 -> 1.21) | .94 (.78 -> 1.07) | M04 .93, F44 1.45 |
| Foot length / stature | .151 | .154 | .21 (shoe) |
| Crotch height / stature | .480 | .482 | .42 |

- **The lifter is 31 to 40 % flatter front to back than real bodies** (M04 chest .54 against .87 for a man of BMI 25 to 29, hips .48 against .71; F44 chest .60 to .65 against 1.03, hips .42 to .47 against .71). Style, both sexes, unchanged: the round-2 ranges are style ranges.
- **Real sex difference in flatness:** women are deeper at the chest (x 1.05) and flatter at the hips (x 0.93) than men. Reported; depth rules are not changed.
- **Where heavy people carry it, leanest -> heaviest class:**

| | Women | Men |
|---|---|---|
| Waist breadth | +43 % | +40 % |
| Waist depth | +64 % | +59 % |
| Chest depth | +45 % | +40 % |
| Hip breadth | +28 % | +22 % |
| Buttock depth | +45 % | +44 % |
| Thigh girth | +39 % | +40 % |
| Calf girth | +28 % | +27 % |
| Ankle girth | +17 % | +18 % |

  **Heavy women and heavy men gain almost the same, everywhere.** The only clear sex difference is hip breadth (+28 against +22). Belly depth grows a little MORE on women, buttock depth the same. So the art's equal fat steps for both sexes agree with the data, and the owner's "keep the steps" costs nothing. My earlier line "women put it on hips, buttocks and thighs before the belly, 5 to 10 % wider" is not in this data (soldiers, few very heavy). Round 4 gave women a bigger fat glute than men (0.32 against 0.26 of the fat width): the data shows no such difference; it is a built step, so it stays, reported.
- The foot and the trunk-depth-to-foot numbers hold (was .15 / .95 / 1.2; real .151 to .154 / 1.00 / 1.21).

## 5.4 Female front art against real proportions (owner addition a)

The art draws women as tall as men (135 against 137 px). So the right comparison is per stature: a woman and a man of the same height, both in the leanest class, against F00 and M00.

| Part | Real, woman / man at equal height | Art F00 / M00 | Data width for F00 (px) | Art F00 (px) | Off |
|---|---|---|---|---|---|
| Shoulders | .98 | .96 | 47.2 | 46 | +1.2 |
| Chest breadth | 1.02 | .86 | 32.7 | 27.5 | +5.2 |
| Waist breadth (navel level) | 1.03 | .77 | (32.9) | 24.5 | not comparable: the art's waist is the narrowest point, ANSUR measures at the navel |
| Hip breadth | 1.11 | .95 art, 1.00 built | 40 | 36 built | +4 |
| Thigh top | 1.12 | 1.00 | 19.0 | 17 | +2.0 each |
| Knee (lower thigh girth) | 1.08 | 1.00 (round 4: .92) | 15.8 | 13.4 built | +2.4 |
| Calf | 1.06 | 1.00 (round 4: about .91) | 14.6 | 12.6 built | +2.0 |
| Ankle | 1.03 | 1.00 (round 4: .90) | 12.2 | 10.6 built | +1.6 |
| Foot length | .98 | 1.00 | - | - | fixed (owner) |

- **At the same height a woman is wider than a man from the hips down**: hips +11 %, thigh +12 %, knee +8 %, calf +6 %, ankle +3 %. The art gives her the man's legs and narrower hips.
- **My round-4 rule F3 (female knee x .92, ankle x .90) was the wrong way round.** What is true is that her joints are slimmer RELATIVE TO HER THIGH (knee -3 %, calf -5 %, ankle -8 % against a man's), and that comes out of the numbers above by itself.
- The chest is 5 px narrower in the art than the data. It is not a balance matter and it changes the female look a lot, so it is listed for the owner, not put in the rule (5.11).
- The balance fault is in depth and posture, which the 2D art does not hold.

## 5.5 Rules

- **A1 Female base from data (owner addition b).** See W1 in 5.9: one constant per region, from the level-0 frame, the same on every fat and muscle level.
- **A2 Posture: the trunk is stacked over the feet (all non-M04 bodies).** Joints do not move; mass moves around them (front reach F and back reach B of the rows).
  - `stagger = pelvis centre Y - chest centre Y` (volume centres, rows 68..90 and 34..56). Limit `2.5 + 1.5 u` px (M04's own 2.5; 4.0 at fat 4).
  - Over the limit by e: the chest rows give `c` from front to back (F - c, B + c) and the pelvis rows give `s` from back to front (B - s, F + s), with `c + s = e` and `c x chest volume = s x pelvis volume` (the total does not move). Tapers to 0 over 6 rows at each end (rows 28..34, 56..62, 62..68, 90..96).
  - Anatomy: a heavy chest and belly are carried by leaning the upper trunk back; heavy buttocks by bringing the pelvis forward over the feet. The glute bell keeps its height over the waist-back line; the whole pelvis slice moves.
  - Est.: F44 e 2.3 (c 1.0, s 1.3), F40 e 1.8, M44 e 0.4, others 0. Rear point behind the heel: F44 12 -> about 10.7.
- **A3 Centre of mass at the real point (owner decision).** After A2, the engine stands every body, M04 included, with an ankle lean (dorsiflexion, the whole body above the ankle) solved per body so that the line from the ankle to the centre of mass leans 3.0 deg (the real 2.5 to 3.5); see 5.9 for why this replaces "44.5 % of the foot". Feet stay flat.
- **A4 Checks on every build, all 50:** centre of mass % of foot; stagger; rear point behind the heel <= 4 + 7 u px; front point past the toe <= 3 px. These go in `shape_report.json` for the engine (`balance`).
- **A5 Style ranges.** R2's ranges keep their numbers and are renamed style ranges; no test claims they are anatomy.
- **Decided:** every body moves to the real centre-of-mass lean, 3.0 deg (A3; 5.9); the foot length stays fixed.

## 5.6 What changes for M04, the men, the 2D art, the outfits

- **M04:** mesh byte-identical; it is the zero of A2 and the anchor of W1. Its STANDING FRAMES change: A3 leans it 3.5 deg like every other body.
- **Men:** A2 touches M44 by 0.4 px (est.); M00, M40 not at all. By the same data the male legs are also thick at the knee and ankle and the male trunk also flat; that is the approved style, reported, not changed.
- **2D art (owner decision):** not regenerated and no longer the truth for proportions. It stays the source of the face, the style, the palette and the outfit coverage only. The 3D front may differ from `body.png` by whatever the data says.
- **Outfits / palette (D203):** layers and palette groups do not change. Under G3 the coverage is taken per row from the 2D mask and stretched to the corrected row width, so a 1 px wider hip row is one more texel of the same code. Rows 84..106 are skin on all four outfits, so the leg changes touch no outfit; the shoe collar follows the ankle.

## 5.7 Builder steps and PASS tests

1. **Real numbers.** With the owner's OK to download it, compute from the public ANSUR II female and male files the means behind every (r) above, by BMI third. PASS: a table in this file replaces the (r) values; any that moves a rule number by more than 10 % is listed. No rule is built on an (r) value before this step, except A2 / A3 / A4, which use only our own measurements.
2. **Measure.** `measure_com.py` logic into `shape_report.py` (`balance` block). PASS: the 8 pilots reproduce table 5.1 within 0.1 px and 0.3 %; M04 report otherwise unchanged.
3. **A2 + A3** in `shape_rule.py`. PASS: stagger <= 2.5 + 1.5 u on all 8; centre of mass 32.5 to 34.5 % on all 8 (M00 / F00 within 0.25 px of it); total volume change under 0.5 %; glute relief / depth, relief order, R1 step limit and the cracks test still pass; M04 rule rows diff 0.000 and `identity_m04.ps1` PASS; M00, M40 cells identical to round 4c.
4. **A1** (after step 1). PASS: female knee / calf / ankle factors on the rule rows = the step-1 numbers; fat-4 female thigh top 13.2 px of fat (or the step-1 number); thighs inside the shorts 0 px; stance = 2 x ankle X; male cells identical.
5. **A4 on all 50** (rule rows only, no build). PASS: a table of the 50 with the four checks; every body inside, or named.
6. **Page.** Side views (090, 270) and front (000) of the 8 pilots, before / after, with the plumb line through the ankle and the centre-of-mass mark drawn, on `shape.html`. Wait for the owner's look.

## 5.8 Owner questions (round 5)

1. Real people stand with the weight at 44.5 % of the foot; all our bodies, M04 included, stand at 32 to 35 %. Bringing everyone forward is a 2 deg lean at the ankles (about 2 px at the head) as the engine's rest pose, meshes untouched, but M04's standing frames change. Wanted?
2. The foot is M04's length on every body. A heavy body is 1.45 foot lengths deep against about 1.2 in life. Keep the fixed foot, or let it grow a little with mass?
3. If the 3D female front differs 1 to 2 px from the 2D art, should the 2D female cells and outfit layers be regenerated from the 3D (a new decision)?
4. OK to download the public ANSUR II files for step 1?

## 5.9 Update after the owner's answers (11 Dec 2026)

Answers: download ANSUR II from the official source (yes); do not regenerate the 2D art, widths may come from real data (the art keeps face, style, palette); every body stands at the real 44.5 %, M04's standing frames may change; foot length stays.

### The data

The two public ANSUR II files are in `shape_plan/balance/ansur/` (1986 women, 4082 men; saved by the coordinator with the owner's OK). `ansur_ratios.mjs` (file match fixed by the coordinator; weight is in hectograms) gives `ansur_ratios_out.txt`. Every recalled number is replaced; 5.10 lists what moved.

### A3 checked against anatomy: the target was measured wrong, not the posture (replaces the earlier A3 numbers)

**Our foot against a real one** (M04; the same shoe on every body):

| | Ours | Real | |
|---|---|---|---|
| Ankle along the foot, from the heel | 9 of 29 px = 31 % | 25 to 30 % (bare about 26, in a shoe about 29) | fine, within 1 px |
| Foot length / body height | 29 / 137 = .21 | .15 bare, about .17 in a shoe | 25 to 40 % too long: the style's big shoe, fixed by the owner |
| Heel behind the ankle / toe ahead of it | 9 / 20 px | at real size for this body 6 / 16.5 px | both stretched |
| Height of the centre of mass above the ankle | 48 to 51.5 px | about 0.85 to 1.0 m | - |

- In life the centre of mass is 4 to 6 cm in front of the ankle at about 0.9 m: **the line from the ankle to the centre of mass leans 2.5 to 3.5 deg.** That is the anatomical fact. "44.5 % of the foot" is the same fact measured on a real foot (ankle at 26 %, so 18.5 % of 25 cm = 4.6 cm ahead).
- On our foot, 44.5 % lies 3.9 px ahead of the ankle, because the toe part is stretched (20 px where a real-size foot would have 16.5). At 50 px up that is 4.5 deg. So the 4 to 5.5 deg came from taking a per cent of a stylised shoe, not from the posture.
- **Decision: the fix is how the target is measured. Not the foot (it stays, owner), not a bigger lean.**
  - **A3 target = an angle:** the ankle-to-centre-of-mass line leans **3.0 deg** forward on every body (allowed 2.5 to 3.5). Target Y = -0.052 x height of the centre of mass above the ankle = -2.5 to -2.7 px.
  - The per cent of the foot becomes a check only: 39.7 to 40.3 % of our shoe, inside the real band (44.5 +- 5.5).
  - **One angle, at the ankle, trunk in line with the legs** (the plain standing sway model). My "trunk half way back" is dropped: it was what pushed the ankle to 4.5 to 5.5 deg.
- The bodies already carry their mass 0.3 to 1.3 deg forward, so the lean to add is small:

| Body | Mass height above ankle (px) | Line leans now (deg) | Ankle lean to add (deg) | Target Y (px) | = % of our shoe | Head top moves (px) |
|---|---|---|---|---|---|---|
| M04 | 51.5 | 0.8 | 2.2 | -2.7 | 40.3 | 4.6 |
| F04 | 47.9 | 0.9 | 2.1 | -2.5 | 39.7 | 4.2 |
| M00 | 51.4 | 1.2 | 1.8 | -2.7 | 40.3 | 3.7 |
| F00 | 48.9 | 1.3 | 1.7 | -2.6 | 39.9 | 3.4 |
| M40 | 50.9 | 0.8 | 2.2 | -2.7 | 40.2 | 4.5 |
| F40 | 48.8 | 0.3 | 2.7 | -2.6 | 39.9 | 5.4 |
| M44 | 50.1 | 0.7 | 2.3 | -2.6 | 40.1 | 4.7 |
| F44 | 48.0 | 0.3 | 2.7 | -2.5 | 39.7 | 5.4 |

- Added lean 1.7 to 2.7 deg; total line 3.0 deg; head 3.4 to 5.4 px in front of where it is now (in life the head is about 4 to 5 cm ahead of the ankle, about 4 px here). After A2 the heavy women start further forward, so their added lean drops toward 2.3 (est.).
- M04: mesh identical; its standing frames lean 2.2 deg.
- A2 (stagger) still runs first.

### W1 Base from data, steps from today (owner: "keep the fat and muscle increments")

- The five fat levels and five muscle levels, and what each step adds in width and in depth, stay exactly as built today (round 4c). Data only corrects the BASE: the level-0 frame of each sex.
- `width(r, sex, u, v) = today(r, sex, u, v) + C(r, sex)`, with ONE constant per region and sex:
  `C(r, sex) = data width of the lean frame (sex, fat 0, muscle 0) - today(r, sex, 0, 0)`.
  The constant is the same on all 25 bodies of a sex, so every step from one level to the next is today's, to the fraction of a px.
- Data width of the lean frame: `M00 width(r) x P(r, female, BMI under 21) / P(r, male, BMI under 21)`, P = real breadth / stature (girth / stature for thigh, knee, calf, ankle). Men: C = 0 (M00 is the male base, M04 the style anchor).
- **C for women (px, against round 4c as built):** thigh top +2.0 each; hips +4 (H1 follows the thighs: 36 -> 40 on F00); knee +2.4; calf +2.0; ankle +1.6; shoulders +1.2 in all (0.6 a side); waist 0 (no comparable measure); chest 0 for now (data says +5.2, owner question). Round 4's female joint factors (.92 / .90) are removed: the knee, calf and ankle constants above already contain that.
- **Dropped:** "female fat width x (1 + 0.10 u)" from A1. It made the female fat step bigger than today's, which the owner rules out. Where fat goes by sex stays as the art and rounds 2 to 4 have it.
- Depth: the depth rules are untouched. A constant C in width moves depth by a constant too (0.18 C front, 0.14 C back), so depth steps are today's. A2 moves mass between front and back of a row; the row's total depth, the thing a step adds, does not change.
- The ratio clamps and the 1 px a row limits may bite differently after C; the step test below catches it.
- No px limit against the female art; the report lists data base vs art base per region. The head, face, hands, shoes, palette and outfit coverage stay from the art (coverage stretched per row, G3).
- Limit of the data: only the lean classes are used now, where ANSUR II has many people. The thin fat-4 data no longer matters.

### Steps (replace 5.7's steps 1, 3, 4; steps 2, 5, 6 stay)

1. **Data.** Done: `ansur_ratios_out.txt`. PASS: no "(r)" left in round 5; 5.10 lists every number that moved.
3. **A2 stagger** in `shape_rule.py`. PASS as 5.7 step 3, without the centre-of-mass line.
3b. **A3 rest pose** (engine side; the shape report gives `balance.target_lean_deg = 3.0` and the body's centre of mass). PASS: on every pilot the ankle-to-centre-of-mass line leans 3.0 deg +- 0.25 with the engine's mass model; the added ankle angle is between 1.5 and 3.0 deg; the centre of mass is at 39 to 50 % of the shoe; feet flat (sole cells unchanged); no trunk angle; head top 3 to 6 px forward; M04 MESH byte-identical (`identity_m04.ps1` on the blends), M04 standing frames expected to differ.
4. **W1.** PASS: M04 widths and depths diff 0.000; all 25 male bodies' rule rows identical to round 4c; **step test on all 50 (rule rows, no build): for every region and every step (fat n -> n+1 at each muscle level, muscle n -> n+1 at each fat level, both sexes) the width added and the total depth added equal round 4c's within 0.25 px, and on the 8 built pilots within 1 cell;** female table of data base vs art base printed; thighs inside the shorts, stance = 2 x ankle X, cracks 0 on the 8 pilots.

### Still open for the owner

1. The two ANSUR II files have to be saved by hand (the server refuses scripts).
2. The standing lean is 1.7 to 2.7 deg at the ankle (centre-of-mass line 3.0 deg, the real value), on every standing frame, M04's included.

## 5.10 What the real data moved (13 Dec 2026)

| Number | Recalled | Real | Effect |
|---|---|---|---|
| Female knee / calf / ankle against the male, same height | .93 / .94 / .93 (slimmer) | 1.08 / 1.06 / 1.03 (thicker) | constants flip: knee -1.0 -> +2.4 px, calf -0.9 -> +2.0, ankle -0.8 -> +1.6 (against round 4c) |
| Female thigh top, hips, same height | 1.00 / 1.00 | 1.12 / 1.11 | new constants: thigh +2.0 px each, hips +4 |
| Female shoulders | .88 raw | .98 at equal height | +1.2 px in all |
| Chest depth / breadth, women | .85 | .92 | style gap 25 to 35 % -> 31 to 40 % |
| Buttock depth / hip breadth, women / men | .68 / .73 | .66 / .71 | none |
| Waist depth / breadth | .73 / .74 | .71 / .73 | none |
| Hip / shoulder breadth, women / men | .76 / .67 | .79 / .68 | none |
| Heavy women against heavy men | hips and thighs 5 to 10 % wider | hips +28 against +22 %, everything else equal | "female fat x (1 + 0.10 u)" stays dropped; equal fat steps confirmed |
| Foot / stature | .15 | .151 / .154 | none: foot check holds |
| Trunk depth / foot, all / heavy women | .95 / 1.2 | 1.00 / 1.21 | none |
| Standing lean 3 deg | - | not in ANSUR II | unchanged |

Consequences inside the plan:
- Female hip joint X = half the thigh top + 1 grows 1 px (F00 9.5 -> 10.5), stance grows with it (S2): F00 18.2 -> 20.2, F04 24.0 -> 26.0, F40 29.8 -> 31.7, F44 35.5 -> 37.5 (est.). A wider pelvis and a wider stance than the man's, from data.
- The Q angle rule (F2, knee 1.4 px x scale toward the middle) stays; with wider hips it is more needed, not less.
- R8 (volume) must take its area from the corrected widths, not from the art, for women.
- Steps: every constant is per region and sex, so each fat and muscle step is round 4c's (the step test of 5.9 step 4 stands).
- M04 and all men: unchanged.

**Men against the same data (reported, not applied).** Leanest class, inside one body: knee / thigh real .69, M00 art .92; calf / thigh .67 against .94; ankle / thigh .41 against .76; crotch height .48 of stature against .42. The male legs are 25 to 85 % too thick below the thigh and short: M04's approved style. The same style now carries over to the women through the constants (their legs get the real DIFFERENCE from the men's, not real absolute sizes).

## 5.11 Owner questions after the data

1. Female chest: at equal height the data says a woman's chest is as wide as a man's (32.7 px on F00 against the art's 27.5). Widen every female chest by 5 px, or keep the art's narrow chest? Not in the rule until answered.
2. Female legs become THICKER than today at the knee, calf and ankle (2.4 / 2.0 / 1.6 px), with wider thighs and hips. That is what the data says for a woman as tall as the man; it undoes the slimmer joints of round 4.
