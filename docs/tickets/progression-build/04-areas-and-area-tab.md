# 04: Areas open by level, and the AREA tab

**What to build:** Every lifter starts in Riptide Shore. The other areas open by the Highest level. The AREA tab shows locked areas, and a swipe never picks one. (D551, D568, D570, D575, D400 changed)

**Blocked by:** 02

**Status:** done (branch claude/prog-04)

**Spec:** [SPEC.md](../progression/SPEC.md)

- [ ] Setup sets Riptide Shore. The class picks no area: the class-to-area link, its setup code and the home marker (`area.home`) go.
- [ ] Prefactor first: the AREA carousel keeps a shown card apart from the picked area. The shell draws the scene from the shown card. No behaviour change in that step.
- [ ] A locked card: grey scene, big `PxIcon('lock')`, LEVEL n, "LOCKED · LEVEL n" under the name, no colour row. A swipe onto it does not pick it; BACK keeps the last open area.
- [ ] The dot of a locked area shows a small lock. The screen reader reads the name and "locked, level n".
- [ ] An open area (by the ladder or the kept area) is picked by a swipe, as today. A new area never moves the scene.
- [ ] Tests: a new character sees Riptide open and 4 locked; a swipe onto a locked card keeps Riptide; the scene stays grey only while the card shows.

**Common to every ticket**
- [ ] Do not start before day-rail, swipe-log, the tutorial map and the burger-menu map are merged into main (D573).
- [ ] Tests first (tdd). Flow tests in `test/flows/` by widget key and visible text, at 360 x 780 and 360 x 791 with real insets, EN 1.0 and RO 1.6.
- [ ] Old tests are moved to the new behaviour, never weakened. Run touched test files one at a time; `flutter analyze lib test` is clean.
- [ ] New texts in en and ro. No joke, tagline or flavour lines (owner, 29 Nov 2026).
- [ ] Reuse, no look-alikes: `showBrutalSheet`, `Brutal`, `Pressable`, `PxIcon`, `LevelBurst`, `CoachBubble`, `AreaView`, `CarouselDots`. No new package (D26).
- [ ] `docs/product-rules.md` stays true. A new decision goes into `docs/decisions.md` and `product-rules.md` in the same commit (ask the main session for the D-number).
- [ ] Tick the boxes, write a short "Built" section, merge into the integration branch `progression` (fetch first), rerun touched tests, push it. Never `main`.
