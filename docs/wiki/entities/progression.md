---
title: Progression
aliases: [Progression map]
type: entity
created: 2026-12-16
updated: 2026-12-23
tags: [progression, map]
sources: [memory-progression-map]
---

# Progression

The map for XP pace, the reward ladder, area unlocks and the Level menu. Branch wayfinder/progression, files in docs/tickets/progression/.

- Owner calls: class and area are unlinked; everyone starts in Riptide Shore; areas open by level; unlocks stay; the level/XP display becomes a button.
- Decisions D551-D554 (reward ladder); block D551-D579, extra D680-D689.
- State: build tickets 01-06 and 05b reached main on 16 Dec 2026 (train E in docs/pipeline/STATUS.md). Ticket 07 (tips, tutorial, phone) is open; it waits with the [[tutorial]] build in train I. The tickets are in docs/tickets/progression-build/.
- In the code: the ladder is lib/game/reward_ladder.dart, the level button and menu are lib/views/level_menu.dart. The areas open at levels 1, 8, 13, 18 and 28.
- D641 (tutorial) changes D573: the new-area line ships plain.
- The order of work is in [[cross-map-order]] and [[build-pipeline]].

## Related

- [[build-pipeline]]
- [[burger-menu]]
- [[cross-map-order]]
- [[d-number-blocks]]
- [[memory-progression-map]]
- [[tutorial]]
