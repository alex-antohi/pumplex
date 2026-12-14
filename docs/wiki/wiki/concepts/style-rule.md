---
title: Style rule
aliases: [style rule, method 1 look rule]
type: concept
created: 2026-12-14
updated: 2026-12-14
tags: [body-engine, style-rule]
sources: [grill_style_rule_2026-12-14.md]
---

# Style rule

The style rule changes a MakeHuman body into a body with the method 1 look: cubes, a big head with hair and visor, square shoulders, boxy limbs, fists, boots, flat 3-tone light and a dark outline. The same rule applies to every body. Decision: D216 in `docs/decisions.md`, ADR `docs/adr/0002-makehuman-bodies-with-the-method-1-look.md`.

## Details

Chain for one body:

1. MakeHuman body from sex, height, muscle and fat (see [[body-engine-inputs]]).
2. Style factors scale the width and depth of each region; they depend on sex, muscle and fat.
3. Shape rules from method 1: square cross-sections, square shoulders, arm spread, straight legs, side depth.
4. Cubes: one cube size for every lifter.
5. Look parts: one base set per sex (head, forearms, fists, boots), scaled by rule.
6. Colour codes; the app palette gives the colours.

What it does not copy from method 1: unbalanced heavy bodies (the engine sets the balance) and a head that grows with muscle.

Status (2026-12-14): rounds R1 and R2 of the eye test built 4 bodies (`docs/moodboard/lifter-3d/style_test/eye/`). Missing: fat factor, female shape, clothes lengths, detail lines. Next: the spec `STYLE-RULE.md`.

Evidence: the style-factor tests (`style_test/RESULT.md`, `RESULT_joints.md`) failed for one table for all bodies; the factors split by muscle level.

## Related

- [[grill-style-rule-2026-12-14]] — source of these decisions
- [[body-engine-inputs]] — inputs of the MakeHuman body
- [[ansur-ii]] — kept only as a limit against impossible sizes
- [[style-spec]] — the spec for these rules
- [[style-tickets]] — the tickets that build the rule
