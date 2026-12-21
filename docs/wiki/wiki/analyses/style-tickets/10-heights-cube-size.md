---
title: "10: Heights 150 to 200 cm and cube size"
aliases: [style ticket 10]
type: analysis
created: 2026-12-14
updated: 2026-12-21
tags: [body-engine, style-rule, ticket]
status: ready-for-agent
sources: [grill_style_rule_2026-12-14.md]
---

# 10: Heights 150 to 200 cm and cube size

**What to build:** Bodies at the 5 height steps of the app (150, 162.5, 175, 187.5 and 200 cm; `heightSteps`, D64, D205), with the same cube size, so a taller lifter has more cubes. From 175 cm up the head keeps its size; under 175 cm the body is the finished 175 cm body made smaller, head too (rule 35). The rules work for any height, with no case for one height. Rows = height / 12.8 mm, rounded to the nearest whole row (117, 127, 137, 146, 156).

**Blocked by:** 05, 09

**Status:** ready-for-agent

- [ ] Test: a taller body has more cubes; the cube size is the same.
- [ ] Test: from one app height to the next, no part gets smaller and the joints go up in order.
- [ ] Test: for one sex, the head is the same from 175 cm up; under 175 cm every part is the 175 cm part made smaller.
- [ ] Test: the 50 bodies at 175 cm do not change by one cube.
- [ ] The page shows the 8 corners, M22 and F22 at the 5 app heights.

## Result (21 December 2026)

A body under 175 cm is the finished 175 cm body of the same sex, muscle and fat, made smaller by height / 175 (`rules/smaller.py`, rule 35 in `style_rule/STYLE-RULE.md`, decision D217). Owner: "the proportions are good on heights". Page: `style_rule/heights/head_size4.html` (7 bodies at 150, 162.5 and 175 cm). Checklist: `style_rule/heights/CHECKLIST.md`.

The older variant U (the mesh made smaller before the rules) is out of the code: its arms, head and boots did not match the 175 cm body.

F03 at 175 cm has a short lower ab bar. The owner approved it (2026-12-17); `approved_175.json` holds it and `test_fingerprint` passes.

Open:

- 6 overlay rows are accepted and listed in `tests/test_overlay.py`: M23 fist depth and F32 forearm width at 150 cm, F21 upper arm depth at 162.5 cm.
- Rule 34 (no spikes) runs under 175 cm only. The 175 cm bodies still have 119 known spikes (`tests/spikes_known_175.json`); cleaning them needs the owner's OK.
- Hair and beard at the small heights: check after the hair branch is merged.

## Related

- [[style-tickets]] — all style rule tickets
