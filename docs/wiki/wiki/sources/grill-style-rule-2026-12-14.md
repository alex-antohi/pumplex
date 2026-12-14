---
title: Owner grilling answers on the style rule, 14 Dec 2026
aliases: [style rule grill, style rule answers]
type: source
created: 2026-12-14
updated: 2026-12-14
tags: [owner, decisions, body-engine, style-rule]
raw_file: raw/grill_style_rule_2026-12-14.md
sources: [grill_style_rule_2026-12-14.md]
---

# Owner grilling answers on the style rule, 14 Dec 2026

## Source

- **Raw file**: [raw/grill_style_rule_2026-12-14.md](../../raw/grill_style_rule_2026-12-14.md)
- **Type**: owner's answers to 17 questions in 4 rounds
- **Date**: 2026-12-14
- **Author**: the owner (answers); questions by Claude

## Core content

The owner compared all body methods on one page (`docs/moodboard/lifter-3d/methods.html`). The owner wants the drawn look of the first method (the front-art bodies), but a body for any height. Two style-factor tests failed for one table, then an eye test (`style_test/eye/eye.html`, rounds R1 and R2) showed that a MakeHuman body can get that look by rule.

The decision: every body is a MakeHuman body changed by the [[style-rule]] into the method 1 look. It copies the look, not the faults. Recorded as D216 and ADR 0002.

## Key points

- Look from method 1; balance from the engine; head: one big head per sex, fat widens the face and neck, muscle only the neck.
- Style factors depend on sex, muscle and fat. Made on method 1's 8 corner bodies; checked on M22 and F22 built by method 1.
- One base set of look parts (forearms, fists, boots) per sex, scaled by rule. Same head size at every height.
- Same cube size for every lifter: a taller lifter has more cubes.
- Clothes lengths tied to joints; one outfit first. Detail lines by muscle. Hair styles later. Colour codes only.
- Skeleton: our 17 joints, positions from MakeHuman, moved with the style rule.
- One rule document (`STYLE-RULE.md`), one module, one test per rule.

## Related

- [[style-rule]] — the concept this grill defines
- [[body-engine-inputs]] — the inputs the MakeHuman body takes
- [[grill-2026-12-13]] — earlier answers; real proportions then, the drawn look now
- [[style-spec]] — the spec built from these answers
