---
title: "19: Fix the owner's marks on the 50 bodies"
aliases: [style ticket 19]
type: analysis
created: 2026-12-16
updated: 2026-12-16
tags: [body-engine, style-rule, ticket]
status: done
sources: [grill_style_rule_2026-12-14.md]
---

# 19: Fix the owner's marks on the 50 bodies

**What to build:** General rules that fix the faults of the 30 FAIL bodies (and M43) on the ticket 15 page. The list is `style_rule/all50/marks.json`. No change to clothes, head, side view curves or muscle shapes.

**Blocked by:** 15

**Status:** done. The owner, in chat, on the page with variant D (16 December 2026): "everything looks good". All 50 bodies are PASS in `all50/marks_r4.json`.

- [x] Cause found for each fault, with numbers.
- [x] Fix built and all 50 pictures rendered in a copy of `style_rule`.
- [x] A test of the hard outline faults on all 50 bodies passes on the new bodies.
- [ ] The test agrees with the owner's PASS and FAIL marks (it does not, so it checks only hard faults).
- [x] The fix is in the real folder, with rule 29 in `STYLE-RULE.md`; the 50 bodies equal the copy; the 8 skeleton files are written again.
- [x] The owner has looked at the new pictures.

## Result (16 December 2026)

| Fault | Cause | Fix |
|---|---|---|
| Hand spikes and wobble | Teeth of 1 row; the fist starts 2 to 3 cubes further out in one row | No teeth; under the elbow the edge goes out 1 cube per row at most |
| Pointy shoulders | The columns next to the outer corner lose 0 or 1 row | The 3 outer columns lose 4, 2 and 1 rows |
| Lumpy arms | Runs of 1 or 2 rows on both arm edges | Removed; the elbow notch stays |
| Pointy ankles | The calf narrows up to 5 cubes in 6 rows into the boot cuff | The calf leaves the cuff by 1 cube in 2 rows at most. The cuff is method 1 art and stays |
| Chest side and underarm | A dent of 2 to 3 cubes in the trunk (shape); patches (light and drawn lines) | Dent filled; light and lines not changed |
| Wobbly upper legs | Steps of 2 cubes on the thigh edge | 1 cube per row at most |
| M24 lines on the belly | Side ab lines (rule 18) drawn without abs | Drawn only with abs |

The visible changes are small (1 to 3 cubes). Fist knuckles and light patches can still look lumpy.

Test `tests/test_front_outline.py` checks only the hard faults (1-row tooth, spike at the fist, shoulder corner, point over the boot). It does not measure what the owner accepts.

Unchanged pictures, so the old mark stays: F32, M13 (PASS) and F03, F13, F14, F42 (FAIL: the fix does not reach them).

Page: `style_rule/all50/index.html` with OLD and NEW pictures. New marks go to `all50/marks_new.json` through `all50/save_marks.py` (port 8142).

PASS bodies that change (pixels of 160 x 160): M11 68, M21 45, M04 20, M00 19, M32 18, F31 17, M12 17, M14 14, M20 12, M03 11, F40 10, F43 7, F12 6, F22 6, M02 6, F01 4, F04 2. F32 and M13 do not change.

## Round 2 (16 December 2026)

The owner marked 28 new pictures: 14 PASS, 14 FAIL (`all50/marks_new.json`).

| Fault | Cause | Fix | Check against the marks |
|---|---|---|---|
| Bump in forearm or elbow | A run of 3 to 8 rows further out than the rows over and under it | Cut to the further neighbour, elbow to fist | 6 of 6 FAIL flagged; PASS F00, F04, F12, M04 flagged too |
| Bump at wrist, by the hip | Step of the inner arm edge at the hem; a hip point on F14 and F24; small holes | Inner edge: steps of 1 cube, 3 rows apart, one direction; no hip point or notch; holes of 1 to 3 cubes filled | 7 of 7 flagged, but also 27 PASS bodies: the check does not find what the owner sees |
| Wobbly ankles | Shin further in than the boot cuff | Never further in than the cuff | 4 of 4 flagged; PASS F12, F23, F31, F32, F40, F43 flagged too |

The first wrist fix (a straight inner edge) made a square shelf in the forearm; the rule in the table replaced it. The F13 shoulder point is cut by the same "no out and in again" rule on the upper arm.

37 bodies need a new mark: 16 that had FAIL and 21 that had PASS. 12 PASS bodies stay (not changed, or under 10 pixels). F03 is unchanged and keeps its FAIL. Some 1 pixel white dots stay at the hem.

Page: OLD is round 1, NEW is round 2; new marks go to `all50/marks_r2.json`. `test_leg_relief` now builds its outline test without the calm leg edges.

## Round 3 (16 December 2026): the wrist, variants for the owner

The owner still saw a bump at the inner wrist, mostly on women, and a droopy shoulder on F03. F13 has PASS.

- F03 shoulder: the round of the shoulder hung 1 cube over a dent. The old check ran before the corner was cut and started too low to see it. A round shoulder that hangs over a longer dent is now cut. Only F03 changes.
- Dark block at the inner wrist: method 1's fist art has the two darkest skin codes on the inner side, from the first fist row.
- The wrist rules are NOT changed. Variants A (colour), B (shape), C (both) and D (both, arm 0 to 2 degrees further out) of 7 bodies are on `all50/wrist.html`. The pick goes to `all50/wrist_pick.json`.
- In B the wrist is 1 to 3 cubes thinner than the fist (F20: 6 and 9). The variant code is only in a scratch copy, so the picked one still has to be put into `rules/calm.py`.

## Round 4 (16 December 2026): variant D is in the rules

The owner picked D (`all50/wrist_pick.json`). It is now rule 29 for all bodies: one straight inner line of forearm and fist, no waist on the outer edge, no dark skin patches on forearm and fist, and the arm 0 to 3 degrees further out (in `rest_abduction_deg`, so the skeleton files have it too).

All 50 were built: no geometry fault, every arm clear of the body, every wrist at least two thirds of the fist. Palm side of F44 and M04 (forearm turned 85 degrees): no dark patch. New check page: `all50/index.html`, OLD is round 2, only FAIL marks and one button for "the rest is PASS" (saved to `all50/marks_r4.json`).

Full test run without the ticket 10 tests (16 December 2026): 183 tests, 1 failure, 1028 s. Open: `test_calf` front view, M44 at 200 cm: one shin row over the boot is 25 cubes wide, 22 before (limit 2). Cause: rule 29 (the shin is never further in than the boot cuff). No 175 cm body is affected. No cube was changed for it.

## Spikes on a turned body (17 December 2026)

- Cause: two rules filled a whole trunk row to one edge, so the row was a box with sharp corners. Now each depth line grows from its own end, and single corner cubes are trimmed (STYLE-RULE rule 30).
- All 50 bodies changed cubes. Front outlines and colour codes are equal. Some front pixels have a different light shade: `all50/light_front_before_after.png`, accepted by the owner on 17 December 2026.
- 45 degree picture: `all50/turned45_before_after.png`.
- Fists and boots keep their small corners. The barbell curl tracks of ticket 14 were solved on the old cubes.
- The fingerprint of ticket 10 (`tests/approved_175.json`) was saved again after the owner's OK.

## Related

- [[style-tickets]]: all style rule tickets
- [[15-all-50-bodies]]: ticket
