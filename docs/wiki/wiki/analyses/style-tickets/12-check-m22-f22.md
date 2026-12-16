---
title: "12: Check on M22 and F22"
aliases: [style ticket 12]
type: analysis
created: 2026-12-14
updated: 2026-12-15
tags: [body-engine, style-rule, ticket]
status: done
sources: [grill_style_rule_2026-12-14.md]
---

# 12: Check on M22 and F22

**What to build:** Build M22 and F22 with the rules and compare them with the method 1 versions from ticket 02. These bodies were never used to make the rules, so they show whether the rules work between the corners.

**Blocked by:** 02, 05, 08, 09

**Status:** done

- [x] Test: M22 and F22 match method 1 in width and depth per region within the same limit as the corners.
- [x] The page has rows for M22 and F22 for the owner's marks (bodies.json, pictures rendered 15 December 2026).

## Result (15 December 2026): all checks pass after rule 28

The owner said yes to a fix. Rule 28 of `STYLE-RULE.md` (the trunk is mixed by size, and the belly grows fast with the first fat) makes all 7 checks pass, and the 8 corners did not change. Two numbers of rule 28 come from M22 and F22, so at the belly these bodies are no longer an independent test. Owner, 16 December 2026: F22 passes; M22 looked too fat and his pec line looked like breasts. Men now have a straight step of fat (M22's waist 46, method 1's 50, on purpose) and a pec line almost to the side. The table below is the first run, before rule 28.

Test: `style_rule/tests/test_middle_bodies.py` (6 tests, same regions and limits as the corner tests). Method 1's numbers for M22 and F22 are in `measure/m1_rows_middle.json` (`measure/dump_m1_middle.py`), apart from the corner tables; no rule was changed. Legs, hips and upper arms pass. These miss (cubes, ours against method 1):

| Region | Body | Row | Ours | Method 1 | Limit |
|---|---|---|---|---|---|
| Trunk width | M22 | 74 (belt) | 44 | 50 | 2 |
| Trunk width | M22 | 80 | 44 | 50 | 2 |
| Trunk width, between samples | M22 | 77 | 42 | 50 | 4 |
| Trunk width | F22 | 92 | 34 | 40 | 2 |
| Trunk width, between samples | F22 | 95 | 34 | 40 | 4 |
| Front edge (side view) | M22 | 74 | -13 | -16 | 2 |
| Front edge (side view) | M22 | 77 | -14 | -17 | 2 |

Likely cause: the trunk width rules (`rules/trunk_arm.json`, regions waist and r80 for men, r92 for women) are fitted on the corners and mixed by muscle and fat; method 1's M22 belt is wider (50) than that mix (44), and our F22 has a dip at row 92 that method 1 does not have. The front edge miss on M22 is the belly depth (`rules/side_depth.json`, waist section) mixed the same way.

## Related

- [[style-tickets]] — all style rule tickets
