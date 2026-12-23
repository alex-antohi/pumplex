---
title: D-number blocks
aliases: [D number blocks]
type: concept
created: 2026-12-16
updated: 2026-12-23
tags: [decisions, process]
sources: [memory-d-number-blocks, memory-decision-id-ledger]
---

# D-number blocks

> Retired 16 Dec 2026: decisions.md and product-rules.md were deleted; old D-numbers are labels only; see git history `git show 35f1695a:docs/decisions.md`.

This page is history. Many sessions wrote decisions.md on separate branches. A single 'next free' count clashed twice (progression and burger-menu both took D539-D542 on 15 Dec 2026). The orchestrator then gave each map its own block.

## Rule

- Now: give no new D-numbers. Read an old one only in its own topic (see [[decision-log]]).
- Never copy decision text here. Use git history.
- Before 16 Dec 2026: a map took numbers only from its own block of 10-20.

## Blocks (state 16 Dec 2026)

| Owner | Block |
|---|---|
| progression | D551-D579; extra D680-D689 |
| burger-menu | D580-D599 |
| tutorial | D600-D619; extra D640-D649 |
| lift-feel, day-rail, swipe-log | D620-D639 |
| day-rail round 2 | D650-D654 |
| day-grid and today square | D655-D659 |
| day-drag proposals, ui-polish | D660-D669, D670-D679 |

No new blocks.

## History ledger

The ledger lists which range went to which effort: home list D463-D472, home-cards D473-D495, home-polish D498-D505, swipe-log D506-D517 and D625-D639. D635 is the REMOVE word (owner, 16 Dec 2026). Use it to find the effort that owns a number.

## Related

- [[buddy-hub]]
- [[build-pipeline]]
- [[burger-menu]]
- [[cross-map-order]]
- [[decision-log]]
- [[memory-d-number-blocks]]
- [[memory-decision-id-ledger]]
- [[progression]]
- [[simplify-effort]]
- [[tutorial]]
- [[workout-buddy]]
