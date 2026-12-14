# bodygen checks

| body | C1 | C2 | C3 | C4 | C5 | C10 | C6 | C7 | C8 | C9 | C11 | Web | C6 band (info) |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| M00 | PASS | PASS | PASS | PASS | PASS | extrapolated | PASS | PASS | PASS | WARN | FAIL | PASS | +13.4 mm |
| M40 | PASS | PASS | PASS | PASS | PASS | inside | PASS | PASS | PASS | PASS | PASS | PASS | +13.4 mm |
| M04 | PASS | PASS | PASS | PASS | PASS | extrapolated | PASS | PASS | PASS | PASS | PASS | PASS | +13.4 mm |
| M44 | PASS | PASS | PASS | PASS | PASS | extrapolated | PASS | PASS | PASS | PASS | PASS | PASS | +13.4 mm |
| F00 | PASS | PASS | PASS | PASS | PASS | extrapolated | PASS | PASS | PASS | WARN | FAIL | PASS | +16.6 mm |
| F40 | PASS | PASS | PASS | PASS | PASS | extrapolated | PASS | PASS | PASS | PASS | PASS | PASS | +16.6 mm |
| F04 | PASS | PASS | PASS | PASS | PASS | inside | PASS | PASS | PASS | PASS | PASS | PASS | +16.6 mm |
| F44 | PASS | PASS | PASS | PASS | PASS | extrapolated | PASS | PASS | PASS | PASS | PASS | PASS | +16.6 mm |
| M40 max | PASS | PASS | PASS | PASS | PASS | extrapolated | PASS | PASS | PASS | n/a | FAIL | PASS | +13.4 mm |
| M44 max | PASS | PASS | PASS | PASS | PASS | extrapolated | PASS | PASS | PASS | n/a | FAIL | PASS | +13.4 mm |
| F40 max | PASS | PASS | PASS | PASS | PASS | extrapolated | PASS | PASS | PASS | n/a | PASS | PASS | +16.6 mm |
| F44 max | PASS | PASS | PASS | PASS | PASS | extrapolated | PASS | PASS | PASS | n/a | PASS | PASS | +16.6 mm |

## Worst numbers

**C1**

- M00, M40, M04, M44, M40 max, M44 max: headbreadth +0.15 % (52 measures; chestbreadth +0.08 %)
- F00, F40, F04, F44, F40 max, F44 max: headbreadth +0.15 % (52 measures; chestbreadth +0.07 %)

**C2**

- M00, M40, M04, M44, F00, F40, F04, F44, M40 max, F40 max, F44 max: calf +0.37 %
- M44 max: calf +0.37 %; flagged neck -1.2 %

**C3**

- M00, M40, M04, M44, M40 max, M44 max: knee -0.000 %; top 1699.9 of 1700 mm
- F00, F40, F04, F44, F40 max, F44 max: chest -0.000 %; top 1699.9 of 1700 mm

- note: measured above the ankle, which is a fixed height (spec 4.3). Counted from the floor instead, height / H_eff is off by up to -0.72 % (F00 knee), from that fixed ankle, not from the data.

**C4**

- M00, M40, M04, M44, M40 max, M44 max: smallest step fat thigh +16.2 mm; waist moves 0.0e+00 mm over exag
- F00, F40, F04, F44, F40 max, F44 max: smallest step muscle shoulders +13.4 mm; waist moves 0.0e+00 mm over exag

**C5**

- M00, M40, M04, M44, M40 max, M44 max: 356 values, widest spread 2.2e-16 (chest.girth)
- F00, F40, F04, F44, F40 max, F44 max: 356 values, widest spread 2.2e-16 (deltoid.z)

- note: the calf ring sits at 0.72 x tibial height from the floor, and the neck ring and crotch cap at fixed mm from a landmark (spec 4.4, params.json): those offsets are compared, not their share of H_eff. For the same reason the calf x is compared as its offset from the stance axis line (calf.cx - axis), not as a share.

**C10**

- M00: FFMI 17.0, FMI 1.9
- M40: FFMI 25.0, FMI 2.8
- M04: FFMI 17.0, FMI 9.2
- M44: FFMI 25.0, FMI 13.5
- F00: FFMI 14.0, FMI 3.1
- F40: FFMI 20.0, FMI 4.4
- F04: FFMI 14.0, FMI 11.5
- F44: FFMI 20.0, FMI 16.4
- M40 max: FFMI 37.0, FMI 2.8
- M44 max: FFMI 37.0, FMI 13.5
- F40 max: FFMI 29.0, FMI 4.4
- F44 max: FFMI 29.0, FMI 16.4

**C6**

- M00: 0 of 33 measured over; worst neck depth +1.6 mm (108 vs 106, limit 4.0); not measured, another tube there: hips breadth, ankle front, thigh_high breadth, thigh_high back, thigh_top breadth, thigh_top front, thigh_top back, crotch breadth, crotch front, crotch back, chest breadth, axilla breadth, shoulder breadth
- M40: 0 of 33 measured over; worst ankle depth +2.0 mm (74 vs 72, limit 4.0); not measured, another tube there: hips breadth, thigh_high breadth, thigh_high back, thigh_top breadth, thigh_top front, thigh_top back, crotch breadth, crotch front, crotch back, chest breadth, axilla breadth, shoulder breadth
- M04: 0 of 33 measured over; worst ankle depth +2.4 mm (66 vs 63, limit 4.0); not measured, another tube there: hips breadth, thigh_high breadth, thigh_high back, thigh_top breadth, thigh_top front, thigh_top back, crotch breadth, crotch front, crotch back, chest breadth, axilla breadth, shoulder breadth
- M44: 0 of 34 measured over; worst ankle depth +1.5 mm (81 vs 80, limit 4.0); not measured, another tube there: hips breadth, thigh_high breadth, thigh_high back, thigh_top breadth, thigh_top front, crotch breadth, crotch front, crotch back, chest breadth, axilla breadth, shoulder breadth
- F00: 0 of 34 measured over; worst hips breadth +9.4 mm (337 vs 327, limit 9.8); not measured, another tube there: thigh_high breadth, thigh_top breadth, thigh_top front, thigh_top back, crotch breadth, crotch front, crotch back, chest breadth, axilla breadth, shoulder breadth
- F40: 0 of 34 measured over; worst hips breadth +9.2 mm (346 vs 337, limit 10.1); not measured, another tube there: thigh_high breadth, thigh_top breadth, thigh_top front, thigh_top back, crotch breadth, crotch front, crotch back, chest breadth, axilla breadth, shoulder breadth
- F04: 0 of 34 measured over; worst hips breadth +11.1 mm (399 vs 387, limit 11.6); not measured, another tube there: thigh_high breadth, thigh_top breadth, thigh_top front, thigh_top back, crotch breadth, crotch front, crotch back, chest breadth, axilla breadth, shoulder breadth
- F44: 0 of 33 measured over; worst hips breadth +11.8 mm (434 vs 423, limit 12.7); not measured, another tube there: thigh_high breadth, thigh_top breadth, thigh_top front, thigh_top back, crotch breadth, crotch front, crotch back, rib10 breadth, chest breadth, axilla breadth, shoulder breadth
- M40 max: 0 of 34 measured over; worst hips depth -9.8 mm (339 vs 348, limit 10.5); not measured, another tube there: hips breadth, thigh_high breadth, thigh_high back, thigh_top breadth, thigh_top front, crotch breadth, crotch front, crotch back, chest breadth, axilla breadth, shoulder breadth
- M44 max: 0 of 34 measured over; worst hips depth -10.5 mm (389 vs 399, limit 12.0); not measured, another tube there: hips breadth, thigh_high breadth, thigh_high back, thigh_top breadth, thigh_top front, crotch breadth, crotch front, crotch back, chest breadth, axilla breadth, shoulder breadth
- F40 max: 0 of 33 measured over; worst ankle depth +1.1 mm (93 vs 91, limit 4.0); not measured, another tube there: hips breadth, hips front, thigh_high breadth, thigh_top breadth, thigh_top front, thigh_top back, crotch breadth, crotch front, crotch back, chest breadth, axilla breadth, shoulder breadth
- F44 max: 0 of 33 measured over; worst neck_base breadth +3.1 mm (164 vs 161, limit 4.8); not measured, another tube there: hips breadth, thigh_high breadth, thigh_top breadth, thigh_top front, thigh_top back, crotch breadth, crotch front, crotch back, chest breadth, axilla breadth, shoulder breadth

- note: a side of a section touched by another tube that reaches farther (arm on the chest, other thigh, pelvis over the thigh, foot under the ankle) is not measured there.

**C7**

- M00: 1 piece(s), 0 of 409050 edges not in 2 faces, volume 55.4 l
- M40: 1 piece(s), 0 of 473334 edges not in 2 faces, volume 74.6 l
- M04: 1 piece(s), 0 of 458838 edges not in 2 faces, volume 74.4 l
- M44: 1 piece(s), 0 of 554184 edges not in 2 faces, volume 108.0 l
- F00: 1 piece(s), 0 of 412896 edges not in 2 faces, volume 56.3 l
- F40: 1 piece(s), 0 of 471444 edges not in 2 faces, volume 72.9 l
- F04: 1 piece(s), 0 of 478878 edges not in 2 faces, volume 80.8 l
- F44: 1 piece(s), 0 of 572322 edges not in 2 faces, volume 113.4 l
- M40 max: 1 piece(s), 0 of 573924 edges not in 2 faces, volume 104.8 l
- M44 max: 1 piece(s), 0 of 655440 edges not in 2 faces, volume 141.9 l
- F40 max: 1 piece(s), 0 of 540510 edges not in 2 faces, volume 94.2 l
- F44 max: 1 piece(s), 0 of 649872 edges not in 2 faces, volume 138.9 l

- note: FUSE and web gates (blend_body.py, out/<code>/fuse.txt): thighs apart on all 12; web under the axilla must be <= 40 mm: M00 arm 19 deg, legs 0.0 deg, web 28 mm, thighs apart; M40 arm 27 deg, legs 0.5 deg, web 33 mm, thighs apart; M04 arm 22 deg, legs 0.0 deg, web 33 mm, thighs apart; M44 arm 35 deg, legs 5.0 deg, web 43 mm FAIL, thighs apart; F00 arm 20 deg, legs 0.0 deg, web 22 mm, thighs apart; F40 arm 28 deg, legs 1.5 deg, web 22 mm, thighs apart; F04 arm 31 deg, legs 1.5 deg, web 27 mm, thighs apart; F44 arm 35 deg, legs 6 deg, web 47 mm FAIL, thighs apart; M40 max arm 35 deg, legs 0.5 deg, web 63 mm FAIL, thighs apart; M44 max arm 35 deg, legs 5.5 deg, web 73 mm FAIL, thighs apart; F40 max arm 35 deg, legs 1.5 deg, web 52 mm FAIL, thighs apart; F44 max arm 35 deg, legs 6 deg, web 72 mm FAIL, thighs apart

**C8**

- M00, M40, M04, M44, F00, F40, F04, F44, M40 max, M44 max, F40 max, F44 max: worst mirror distance 0.0000 mm

**C9**

- M00: mass 59.7 kg, target 53.8 kg, ratio 1.108
- M40: mass 80.2 kg, target 79.1 kg, ratio 1.014
- M04: mass 76.0 kg, target 74.5 kg, ratio 1.020
- M44: mass 110.3 kg, target 109.6 kg, ratio 1.006
- F00: mass 59.6 kg, target 50.3 kg, ratio 1.185
- F40: mass 77.1 kg, target 71.8 kg, ratio 1.074
- F04: mass 80.8 kg, target 75.0 kg, ratio 1.078
- F44: mass 113.4 kg, target 107.1 kg, ratio 1.059
- M40 max: mass 113.5 kg, target 113.3 kg, ratio 1.002 (exaggerated: not judged)
- M44 max: mass 147.4 kg, target 143.8 kg, ratio 1.025 (exaggerated: not judged)
- F40 max: mass 100.7 kg, target 98.3 kg, ratio 1.024 (exaggerated: not judged)
- F44 max: mass 141.5 kg, target 133.6 kg, ratio 1.059 (exaggerated: not judged)

- note: F00 ratio 1.158 (WARN, over 1.10): no geometry tuning, see the question about 18 % body fat.

**C11**

- M00: 2 points over: front z 1421 x -173 +36 deg; front z 1422 x 169 +35 deg
- M40: worst +33 deg at z 858 (94 % of its limit)
- M04: worst +34 deg at z 1423 (96 % of its limit)
- M44: worst +31 deg at z 870 (89 % of its limit)
- F00: 2 points over: front z 1428 x -177 +38 deg; front z 1428 x 178 +41 deg
- F40: worst +34 deg at z 1432 (97 % of its limit)
- F04: worst +33 deg at z 1435 (94 % of its limit)
- F44: worst +33 deg at z 1400 (95 % of its limit)
- M40 max: 1 points over: side z 872 y 204 +35 deg
- M44 max: 1 points over: side z 872 y 226 +39 deg
- F40 max: worst -51 deg at z 1463 (85 % of its limit)
- F44 max: worst +33 deg at z 869 (93 % of its limit)

**Web**

- M00: web lowest z 1157, touch z 1166 (may reach 1141): ok; arm gap 53.3 mm at z 1027 (min 10): ok
- M40: web lowest z 1127, touch z 1137 (may reach 1112): ok; arm gap 55.0 mm at z 1027 (min 10): ok
- M04: web lowest z 1127, touch z 1138 (may reach 1113): ok; arm gap 21.8 mm at z 1027 (min 10): ok
- M44: web lowest z 1117, touch z 1122 (may reach 1097): ok; arm gap 20.3 mm at z 1027 (min 10): ok
- F00: web lowest z 1190, touch z 1194 (may reach 1169): ok; arm gap 53.6 mm at z 920 (min 10): ok
- F40: web lowest z 1165, touch z 1175 (may reach 1150): ok; arm gap 53.9 mm at z 930 (min 10): ok
- F04: web lowest z 1130, touch z 1136 (may reach 1111): ok; arm gap 20.8 mm at z 1025 (min 10): ok
- F44: web lowest z 1120, touch z 1130 (may reach 1105): ok; arm gap 17.5 mm at z 1025 (min 10): ok
- M40 max: web lowest z 1102, touch z 1107 (may reach 1082): ok; arm gap 41.6 mm at z 1002 (min 10): ok
- M44 max: web lowest z 1117, touch z 1126 (may reach 1101): ok; arm gap 24.5 mm at z 1017 (min 10): ok
- F40 max: web lowest z 1140, touch z 1145 (may reach 1120): ok; arm gap 44.1 mm at z 935 (min 10): ok
- F44 max: web lowest z 1130, touch z 1143 (may reach 1118): ok; arm gap 24.2 mm at z 1020 (min 10): ok

**C6 band (info)**

- M00, M40, M04, M44, F00, F40, F04, F44, M40 max, M44 max, F40 max, F44 max: crown depth
