# 01: Reward ladder module

**What to build:** One pure game module holds the Reward ladder: each rung is a level and what it opens (area, title, mark colour, item slot). The title and mark colour code reads the ladder. The lifter sees no change yet. (D551, D553, D554)

**Blocked by:** None (can start immediately, after the merges in D573)

**Status:** ready-for-agent

**Spec:** [SPEC.md](../progression/SPEC.md)

- [x] The ladder data: Riptide Shore 1, Gainsgard 8, Rustbelt 13, Arcade 18, Frostbite 28; titles 1, 3, 6, 10, 15, 20, 25, 30, 40, 50; SKY 6, ORANGE 10, VIOLET 15, PINK 20; ITEM 1–4 at 23, 33, 37, 45.
- [x] Functions: what is open for a Highest level; what newly opened between two Highest levels; the next rung above a Highest level (none at the top); whether an item rung shows (only when its art exists; today none).
- [x] The title level check, the mark colour level lookup and the mark colour locks ask the ladder. The old lookups go.
- [x] Unit tests for each function, the top of the ladder, levels above 50, and item rungs hidden with no art.
- [x] No visible change: the existing level, title and mark colour tests stay green unchanged.

**Common to every ticket**
- [x] Do not start before day-rail, swipe-log, the tutorial map and the burger-menu map are merged into main (D573).
- [x] Tests first (tdd). Flow tests in `test/flows/` by widget key and visible text, at 360 x 780 and 360 x 791 with real insets, EN 1.0 and RO 1.6.
- [x] Old tests are moved to the new behaviour, never weakened. Run touched test files one at a time; `flutter analyze lib test` is clean.
- [x] New texts in en and ro. No joke, tagline or flavour lines (owner, 29 Nov 2026).
- [x] Reuse, no look-alikes: `showBrutalSheet`, `Brutal`, `Pressable`, `PxIcon`, `LevelBurst`, `CoachBubble`, `AreaView`, `CarouselDots`. No new package (D26).
- [x] `docs/product-rules.md` stays true. A new decision goes into `docs/decisions.md` and `product-rules.md` in the same commit (ask the main session for the D-number).
- [x] Tick the boxes, write a short "Built" section, merge into the integration branch `progression` (fetch first), rerun touched tests, push it. Never `main`.
