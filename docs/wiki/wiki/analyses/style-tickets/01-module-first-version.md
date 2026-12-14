---
title: "01: Style rule module, first version"
aliases: [style ticket 01]
type: analysis
created: 2026-12-14
updated: 2026-12-14
tags: [body-engine, style-rule, ticket]
status: done
sources: [grill_style_rule_2026-12-14.md]
---

# 01: Style rule module, first version

**What to build:** One module with one entry: build a finished body from sex, height, muscle and fat. It builds the MakeHuman body without Blender at any height in cm, applies the R2 rules from the eye test (style factors with the muscle slope, square cross-sections, square shoulders, arm factors and spread, straight legs, side depth) and makes cubes at the real cube size (method 1's size at 175 cm). The output is the finished body: rigid parts of cubes with colour codes, and our 17 joints with positions from MakeHuman moved with the style rule. The first STYLE-RULE.md has one section per rule. Set the shared layout so later tickets do not conflict: one test file per rule, one document section per rule, one body list file for the page.

**Blocked by:** None (can start immediately)

**Status:** done

- [x] The entry builds M40, M00, F00 and F44 with no Blender and no method 1 inputs (no method 1 joints, rows or boxes).
- [x] A body at 160 cm and one at 190 cm build without error.
- [x] The cube size is a fixed real size, written in STYLE-RULE.md.
- [x] Tests on the finished body pass: every part is one connected piece; every joint lies inside its body part; every cube has a valid colour code.
- [x] STYLE-RULE.md describes each R2 rule: what it does, why, its numbers, its test.

## Related

- [[style-tickets]] — all style rule tickets
