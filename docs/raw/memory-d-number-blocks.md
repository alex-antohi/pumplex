---
name: d-number-blocks
description: Each pumplex map owns a block of D-numbers so parallel sessions never clash (set 15 Dec 2026)
metadata:
  node_type: memory
  type: project
  originSessionId: 2b5956de-8eb1-408c-b089-64406e7df5e7
  modified: 2026-12-16T07:48:52.879Z
---

Set 15 Dec 2026 by the orchestrator session after a clash (progression and burger-menu both took D539–D542).

- burger-menu: D539–D543 used; block D580–D599
- tutorial: D544–D550 used; block D600–D619
- progression: renumbered to D551–D554; block D551–D579
- lift-feel / day-rail / swipe-log: up to D538 used; block D620–D639
- lift-feel split (15 Dec): day-rail-fix D622–D624, swipe-log D625–D639
- tutorial extra block (15 Dec, spec + Fable): D640–D649
- day-rail-fix round 2 (smooth rail scroll, 15 Dec): D650–D654
- swipe-log split (16 Dec): 03 D625–D629, 04 D630–D634, 05–07 D635–D639
- day-grid + today square (16 Dec): D655–D659
- Next new block: D660+ in blocks of 10–20.

**Why:** many sessions write decisions.md on separate branches; "next free" alone clashed.
**How to apply:** a session takes numbers only from its map's block; give a new map a fresh block. Supersedes the "next free" notes in [[burger-menu-map]], [[tutorial-map]], [[progression-map]], [[simplify-map]].
