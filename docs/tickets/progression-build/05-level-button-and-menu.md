# 05: Level button, Level menu and the profile doors

**What to build:** The level and XP at the top right become one pressable button. A tap opens the Level menu with NEXT and the whole ladder. The profile opens from PROFILE and AREA in that menu. (D560–D565, D569, D574, D575, D578; burger inputs D585–D589)

**Blocked by:** 02, 04

**Status:** done (branch claude/prog-05)

**Spec:** [SPEC.md](../progression/SPEC.md) · Mockup `docs/moodboard/progression/level-button.html`

- [ ] First: the flow helper that opens the profile (it taps the level bar) moves to the new door, so the profile flows stay green.
- [ ] The level button: `Brutal` box with `Pressable`; line 1 LVL n + the title of the Highest level (scales down, never cut); line 2 the XP bar; the `PxIcon('next')` arrow. At least 44 dp high.
- [ ] Place: right of a centre camera hole (D589); on other phones, the level row at full width (D563). The burger never uses this space.
- [ ] Screen reader: level, title, XP, "opens the level menu".
- [ ] The Level menu: `showBrutalSheet`, no title row. Head: LVL + title, XP bar with into / need, PROFILE (sky, `PxIcon('user')`). NEXT box (first rung above Highest; none at the top). The ladder list: check, lime next, lock. ITEM rows only with art. Tap outside, back or swipe down closes it; the list scrolls.
- [ ] PROFILE opens the profile on BODY. An open area row has a sky AREA button (44 dp): it picks that area and opens the AREA tab on it. Locked rows take no tap. The Buddy tap stays where D279 keeps it. The level button opens only the Level menu.
- [ ] Tests for each door, NEXT at the top of the ladder, and the head while the level is below the Highest level.

**Common to every ticket**
- [ ] Do not start before day-rail, swipe-log, the tutorial map and the burger-menu map are merged into main (D573).
- [ ] Tests first (tdd). Flow tests in `test/flows/` by widget key and visible text, at 360 x 780 and 360 x 791 with real insets, EN 1.0 and RO 1.6.
- [ ] Old tests are moved to the new behaviour, never weakened. Run touched test files one at a time; `flutter analyze lib test` is clean.
- [ ] New texts in en and ro. No joke, tagline or flavour lines (owner, 29 Nov 2026).
- [ ] Reuse, no look-alikes: `showBrutalSheet`, `Brutal`, `Pressable`, `PxIcon`, `LevelBurst`, `CoachBubble`, `AreaView`, `CarouselDots`. No new package (D26).
- [ ] `docs/product-rules.md` stays true. A new decision goes into `docs/decisions.md` and `product-rules.md` in the same commit (ask the main session for the D-number).
- [ ] Tick the boxes, write a short "Built" section, merge into the integration branch `progression` (fetch first), rerun touched tests, push it. Never `main`.
