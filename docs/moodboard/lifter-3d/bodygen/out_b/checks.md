# bodygen checks

| body | C1 | C2 | C3 | C4 | C5 | C10 | C6 | C7 | C8 | C9 | C11 | Web | C6 band (info) | C12 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| M40 | PASS | PASS | PASS | PASS | PASS | inside | FAIL | PASS | PASS | PASS | FAIL | FAIL | +13.4 mm | info |
| M44 max | PASS | PASS | PASS | PASS | PASS | extrapolated | FAIL | PASS | PASS | n/a | PASS | PASS | +13.4 mm | info |

C6 misses (worst over the bodies): rib10 breadth +15.4 mm, neck_base breadth +15.5 mm, jaw breadth +9.0 mm. Causes: crown and thigh_top are the closed end of a tube, rounded off by the 4 mm voxel remesh plus smoothing; neck depth is already about 4 mm off in the tubes (10 mm ring spacing across the narrowest point); jaw is both. To be tuned in T12.

## Worst numbers

**C1**

- M40, M44 max: headbreadth +0.15 % (52 measures; chestbreadth +0.08 %)

**C2**

- M40: calf +0.37 %
- M44 max: calf +0.37 %; flagged neck -1.2 %

**C3**

- M40, M44 max: knee -0.000 %; top 1699.9 of 1700 mm

- note: measured above the ankle, which is a fixed height (spec 4.3). Counted from the floor instead, height / H_eff is off by up to -0.72 % (F00 knee), from that fixed ankle, not from the data.

**C4**

- M40, M44 max: smallest step fat thigh +16.2 mm; waist moves 0.0e+00 mm over exag

**C5**

- M40, M44 max: 356 values, widest spread 2.2e-16 (chest.girth)

- note: the calf ring sits at 0.72 x tibial height from the floor, and the neck ring and crotch cap at fixed mm from a landmark (spec 4.4, params.json): those offsets are compared, not their share of H_eff. For the same reason the calf x is compared as its offset from the stance axis line (calf.cx - axis), not as a share.

**C10**

- M40: FFMI 25.0, FMI 2.8
- M44 max: FFMI 37.0, FMI 13.5

**C6**

- M40: 1 of 33 measured over; rib10 breadth +15.4 mm (321 vs 306, limit 9.2); not measured, another tube there: hips breadth, thigh_high breadth, thigh_high back, thigh_top breadth, thigh_top front, thigh_top back, crotch breadth, crotch front, crotch back, chest breadth, axilla breadth, shoulder breadth
- M44 max: 2 of 34 measured over; neck_base breadth +15.5 mm (192 vs 177, limit 5.3); jaw breadth +9.0 mm (156 vs 147, limit 4.4); not measured, another tube there: hips breadth, thigh_high breadth, thigh_high back, thigh_top breadth, thigh_top front, crotch breadth, crotch front, crotch back, chest breadth, axilla breadth, shoulder breadth

- note: a side of a section touched by another tube that reaches farther (arm on the chest, other thigh, pelvis over the thigh, foot under the ankle) is not measured there.

**C7**

- M40: 1 piece(s), 0 of 484710 edges not in 2 faces, volume 75.7 l
- M44 max: 1 piece(s), 0 of 677532 edges not in 2 faces, volume 145.6 l

- note: FUSE and web gates (blend_body.py, out/<code>/fuse.txt): thighs apart on all 12; web under the axilla must be <= 40 mm: M00 arm 19 deg, legs 0.0 deg, web 28 mm, thighs apart; M40 arm 27 deg, legs 0.5 deg, web 33 mm, thighs apart; M04 arm 22 deg, legs 0.0 deg, web 33 mm, thighs apart; M44 arm 35 deg, legs 5.0 deg, web 43 mm FAIL, thighs apart; F00 arm 20 deg, legs 0.0 deg, web 22 mm, thighs apart; F40 arm 28 deg, legs 1.5 deg, web 22 mm, thighs apart; F04 arm 31 deg, legs 1.5 deg, web 27 mm, thighs apart; F44 arm 35 deg, legs 6 deg, web 47 mm FAIL, thighs apart; M40 max arm 35 deg, legs 0.5 deg, web 63 mm FAIL, thighs apart; M44 max arm 35 deg, legs 5.5 deg, web 73 mm FAIL, thighs apart; F40 max arm 35 deg, legs 1.5 deg, web 52 mm FAIL, thighs apart; F44 max arm 35 deg, legs 6 deg, web 72 mm FAIL, thighs apart

**C8**

- M40, M44 max: worst mirror distance 0.0000 mm

**C9**

- M40: mass 81.4 kg, target 79.1 kg, ratio 1.029
- M44 max: mass 151.2 kg, target 143.8 kg, ratio 1.051 (exaggerated: not judged)

- note: F00 ratio 1.158 (WARN, over 1.10): no geometry tuning, see the question about 18 % body fat.

**C11**

- M40: 5 points over: front z 1084 x 171 -89 deg; front z 1085 x -175 -102 deg; front z 1077 x 184 -68 deg; front z 1475 x 60 -62 deg; side z 976 y 87 -68 deg
- M44 max: worst -59 deg at z 1466 (99 % of its limit)

**Web**

- M40: web lowest z 1097, touch z 1137 (may reach 1112): TOO LOW (15 mm); arm gap 56.1 mm at z 1022 (min 10): ok
- M44 max: web lowest z 1102, touch z 1126 (may reach 1101): ok; arm gap 24.5 mm at z 1017 (min 10): ok

**C6 band (info)**

- M40, M44 max: crown depth

**C12**

- M40: 3 of 11 over 3 %: hips +6.3 %, thigh_high +16.6 %, chest +9.7 %; all: hips +6.3, ankle +1.3, calf +2.8, knee -0.5, thigh_low +0.8, thigh_mid +0.6, thigh_high +16.6, waist +0.1, chest +9.7, neck_base +2.4, neck -0.2
- M44 max: 5 of 11 over 3 %: hips +6.8 %, calf +3.2 %, thigh_high +11.6 %, chest +6.6 %, neck_base +11.2 %; all: hips +6.8, ankle +1.3, calf +3.2, knee -1.1, thigh_low -2.1, thigh_mid +0.1, thigh_high +11.6, waist -0.0, chest +6.6, neck_base +11.2, neck +0.5
