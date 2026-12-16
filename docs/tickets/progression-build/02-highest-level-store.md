# 02: Highest level in the store

**What to build:** The app keeps the Highest level, so what a lifter opened never locks again. Titles and mark colours follow it. An old character gets its level quietly on the first start and keeps its later area. (D555, D556, D558, D571, D572, D574)

**Blocked by:** 01

**Status:** done (branch claude/prog-02)

**Spec:** [SPEC.md](../progression/SPEC.md)

- [x] The profile has an optional `highestLevel` and an optional kept area field. Setup writes 1 for a new character.
- [x] One store getter: Highest = max(stored, level now). The store writes it on every change of the sets and on load. Every profile save keeps both fields (like `createdAt` and `ink`).
- [x] UNDO, REMOVE, DISCARD, MELT and a rule change never lower it.
- [x] A saved profile with no field gets the level counted now, with no burst. If its area is above that level, the kept area field holds it, and it stays open for good.
- [x] The title in the top bar and the LEVEL burst follow the Highest level; NEW TITLE shows only when the Highest level passes a title level. LVL n and the XP bar use the level now.
- [x] Mark colours open by the Highest level; a picked colour stays picked when the level falls.
- [x] The main screen asks the store only "what opened between before and after" around a set.
- [x] Tests: Highest 13, sets removed to level 7, an AREA swipe, a restart: Rustbelt stays open and the title stays. A seed helper reaches an exact level (a past workout with a fixed session id, for the critical roll). An old profile with no field opens quietly.

**Common to every ticket**
- [x] Do not start before day-rail, swipe-log, the tutorial map and the burger-menu map are merged into main (D573).
- [x] Tests first (tdd). Flow tests in `test/flows/` by widget key and visible text, at 360 x 780 and 360 x 791 with real insets, EN 1.0 and RO 1.6.
- [x] Old tests are moved to the new behaviour, never weakened. Run touched test files one at a time; `flutter analyze lib test` is clean.
- [x] New texts in en and ro. No joke, tagline or flavour lines (owner, 29 Nov 2026).
- [x] Reuse, no look-alikes: `showBrutalSheet`, `Brutal`, `Pressable`, `PxIcon`, `LevelBurst`, `CoachBubble`, `AreaView`, `CarouselDots`. No new package (D26).
- [x] `docs/product-rules.md` stays true. A new decision goes into `docs/decisions.md` and `product-rules.md` in the same commit (ask the main session for the D-number).
- [x] Tick the boxes, write a short "Built" section, merge into the integration branch `progression` (fetch first), rerun touched tests, push it. Never `main`.
