# Style test, joint-aligned (numbers only)

Heights placed between landmarks (ankle, knee, hip joint, belt, chest, shoulder joint, chin, head top), same relative positions for all bodies. Leg regions normalized by hip-to-ankle length, trunk regions by hip-to-shoulder length. Factor = method1 / optionM. Bodies: M04=M40, M00, F00, F04=F40. Crotch = hip - 0.10 x leg length (no crotch joint exists). Per-row data as in RESULT.md.

Verdict, one table for all 4 bodies: FAIL. Only 4 of 36 region-measures have spread <= 15% (thigh_low depth, thigh_mid width, neck width, head depth). Aligning joints did not help (before: 3 of 36). Spreads are 30-60% in trunk and hips.

Split: the factors split into 2 groups by MUSCLE, not by sex. Group A = M04 + F04 (muscle 4), group B = M00 + F00 (muscle 0). The sex gap inside a group is small. Between-group gap is 20-50% in hips, belly, waist, chest, buttock, crotch, thigh_high (group A factor about 1.3-1.6 on width, B about 0.85-1.0).
With one table per muscle group, 18 of 36 region-measures have a within-group spread <= 15% in BOTH groups. Widths mostly pass (group A: 0-14% nearly everywhere; group B: ankle through chest 2-13%). Depths fail in group B (buttock, hips, belly, waist, low_chest, chest: 26-46%). Group A passes almost all depths. Weak points in both groups: armpit width, ankle depth, head width.
Caution: each group has only 2 bodies, so this is thin evidence. A single factor by muscle level (a slope, not two tables) is the likely rule.

Head height / trunk length (method1 vs M): M04 0.70 vs 0.54, M00 0.65 vs 0.54, F00 0.60 vs 0.53, F04 0.62 vs 0.54. Factor 1.30 / 1.20 / 1.13 / 1.16: spread 14%, the voxel head is about 1.13-1.30 times bigger and rises with muscle level for men.

Full per-body factors: factors_joints.csv. Per-region table with spreads: _tab_joints.txt. Group table: _grp.txt. Script: run_test_joints.py.
Data limits: method 1 trunk width still from torso_art/legs_art silhouettes (arms not separated); skeleton files used are the plain body ones (M04, M00, F00, F04), while the shape reports are the FLAT variants; neck/head rows use the head box. Elapsed: about 9 minutes.
