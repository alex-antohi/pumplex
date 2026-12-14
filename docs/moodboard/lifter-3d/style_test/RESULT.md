# Style table test (numbers only)

Verdict: FAIL. 3 of 36 region-measures have a spread <= 15% (knee depth, chest width, head depth). One table does not turn option M into method 1 at the same height fractions.

Factor = method1 / optionM, both divided by own stature. Spread = (max-min)/mean over 4 bodies (M04=M40, M00, F00, F04=F40).

| region | measure | M04 | M00 | F00 | F04 | mean | spread | pass |
|---|---|---|---|---|---|---|---|---|
| ankle | width | 1.22 | 1.66 | 1.68 | 1.44 | 1.50 | 30% | FAIL |
| ankle | depth | 0.43 | 0.66 | 0.83 | 0.53 | 0.61 | 65% | FAIL |
| calf | width | 1.83 | 1.73 | 2.07 | 1.97 | 1.90 | 18% | FAIL |
| calf | depth | 1.58 | 1.42 | 1.59 | 1.89 | 1.62 | 29% | FAIL |
| knee | width | 2.17 | 1.69 | 1.79 | 2.30 | 1.99 | 31% | FAIL |
| knee | depth | 1.57 | 1.44 | 1.49 | 1.64 | 1.54 | 13% | PASS |
| thigh_low | width | 1.97 | 1.81 | 2.10 | 2.37 | 2.06 | 27% | FAIL |
| thigh_low | depth | 1.73 | 1.38 | 1.57 | 1.70 | 1.59 | 22% | FAIL |
| thigh_mid | width | 1.58 | 1.64 | 1.93 | 1.86 | 1.75 | 20% | FAIL |
| thigh_mid | depth | 1.38 | 1.21 | 1.50 | 1.38 | 1.36 | 22% | FAIL |
| thigh_high | width | 1.31 | 1.25 | 1.38 | 1.52 | 1.37 | 19% | FAIL |
| thigh_high | depth | 1.20 | 0.97 | 1.25 | 1.21 | 1.16 | 24% | FAIL |
| crotch | width | 1.49 | 1.08 | 1.10 | 1.60 | 1.32 | 39% | FAIL |
| crotch | depth | 1.52 | 1.20 | 1.47 | 1.58 | 1.44 | 26% | FAIL |
| buttock | width | 1.49 | 1.13 | 1.12 | 1.76 | 1.37 | 47% | FAIL |
| buttock | depth | 1.36 | 0.88 | 1.26 | 1.48 | 1.24 | 48% | FAIL |
| hips | width | 1.42 | 1.17 | 1.15 | 1.65 | 1.35 | 38% | FAIL |
| hips | depth | 1.14 | 0.81 | 1.15 | 1.38 | 1.12 | 51% | FAIL |
| belly | width | 1.58 | 1.30 | 1.21 | 1.58 | 1.42 | 26% | FAIL |
| belly | depth | 1.13 | 0.73 | 0.94 | 1.15 | 0.99 | 42% | FAIL |
| waist | width | 1.70 | 1.37 | 1.19 | 1.69 | 1.49 | 34% | FAIL |
| waist | depth | 1.56 | 1.01 | 0.99 | 1.36 | 1.23 | 47% | FAIL |
| low_chest | width | 1.71 | 1.42 | 1.25 | 1.67 | 1.51 | 30% | FAIL |
| low_chest | depth | 1.51 | 1.05 | 1.36 | 1.50 | 1.36 | 34% | FAIL |
| chest | width | 1.36 | 1.32 | 1.41 | 1.51 | 1.40 | 14% | PASS |
| chest | depth | 1.22 | 0.91 | 1.31 | 1.30 | 1.19 | 34% | FAIL |
| armpit | width | 1.14 | 1.22 | 1.41 | 1.67 | 1.36 | 39% | FAIL |
| armpit | depth | 1.03 | 0.90 | 1.10 | 1.16 | 1.05 | 25% | FAIL |
| shoulder | width | 0.42 | 0.62 | 0.49 | 0.05 | 0.40 | 142% | FAIL |
| shoulder | depth | 1.42 | 1.76 | 0.81 | 0.85 | 1.21 | 79% | FAIL |
| neck_base | width | 0.47 | 0.86 | 0.72 | 0.58 | 0.66 | 59% | FAIL |
| neck_base | depth | 1.81 | 2.11 | 2.33 | 1.84 | 2.02 | 26% | FAIL |
| neck | width | 1.67 | 2.56 | 2.85 | 1.81 | 2.22 | 53% | FAIL |
| neck | depth | 1.76 | 1.89 | 2.85 | 2.48 | 2.24 | 49% | FAIL |
| head | width | 1.64 | 1.64 | 1.36 | 1.36 | 1.50 | 19% | FAIL |
| head | depth | 1.53 | 1.53 | 1.50 | 1.49 | 1.51 | 3% | PASS |
3 of 36 region-measures pass

Worst: shoulder width 142%, shoulder depth 79%, ankle depth 65%, neck_base width 59%, neck width/depth 53/49%, hips depth 51%, buttock depth 48%, waist depth 47%, buttock width 47%.
Factors are mostly 1.1 to 2.0: voxel bodies are fatter per stature, and their head is ~21% of stature (hip joint at 41%), so equal height fractions hit different anatomy (shoulder/neck rows fall inside the voxel head).

Data notes: method 1 uses pilot/<body>_FLAT (M04 plain) shape_report.json (depth_rows, leg_extent_L, depth_rows_thigh_L/shin_L) plus torso_art/legs_art front silhouettes for trunk width (includes shoulder/chest only as drawn, arms not separated). Stature = shoe-box floor to head-box top. No per-row width for neck/head: head box used above row 32. Ankle row clamped to the lowest shin row (128). Only the FLAT fat variant was tested. Not tested: landmark-aligned heights (would need voxel landmarks per body), which likely lowers spreads in the trunk.
Script: run_test.py. Elapsed: about 14 minutes.
