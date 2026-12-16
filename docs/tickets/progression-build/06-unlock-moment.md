# 06: Unlock moment

**What to build:** When a set opens an area, the LEVEL burst says NEW AREA, one coach line says how to go there, and a lime dot waits on the level button. (D559, D566, D567, D576, D577)

**Blocked by:** 03, 05

**Status:** done (branch claude/prog-06)

**Spec:** [SPEC.md](../progression/SPEC.md) · Mockup `docs/moodboard/progression/unlock-moment.html`

- [x] The LEVEL burst adds NEW AREA: {area} (`level.newArea`) next to NEW TITLE and NEW MARK COLOUR. No tap. Several levels: one burst, all lines. Only after a set that takes the Highest level past the area's rung; first start and LOAD stay quiet. A level reached again shows nothing.
- [x] After the burst and the Buddy's lift, one coach line: "{area} is open. Tap your level to go there." (`coach.newArea`, EN and RO; the owner reviews the text). It stays until the next log or tap.
- [x] If a scene change or the profile drops the burst, the coach line shows at the next return to Home.
- [x] Two areas in one moment: the line names the higher one; one dot.
- [x] The lime dot on the level button: a phone key, kept after the app closes, cleared when the Level menu opens, by LOAD BACKUP (with the restored keys) and by DELETE CHARACTER.
- [x] While the dot shows, the button's screen-reader label adds "new area open" (new key, EN and RO). The burst and the bubble do not read NEW AREA twice in a row.
- [x] Tests: a set to level 8 shows NEW AREA, the line and the dot; REMOVE and a second rise show nothing; a dropped burst; LOAD clears the dot.

**Common to every ticket**
- [x] Do not start before day-rail, swipe-log, the tutorial map and the burger-menu map are merged into main (D573).
- [x] Tests first (tdd). Flow tests in `test/flows/` by widget key and visible text, at 360 x 780 and 360 x 791 with real insets, EN 1.0 and RO 1.6.
- [x] Old tests are moved to the new behaviour, never weakened. Run touched test files one at a time; `flutter analyze lib test` is clean.
- [x] New texts in en and ro. No joke, tagline or flavour lines (owner, 29 Nov 2026).
- [x] Reuse, no look-alikes: `showBrutalSheet`, `Brutal`, `Pressable`, `PxIcon`, `LevelBurst`, `CoachBubble`, `AreaView`, `CarouselDots`. No new package (D26).
- [x] `docs/product-rules.md` stays true. A new decision goes into `docs/decisions.md` and `product-rules.md` in the same commit (ask the main session for the D-number).
- [x] Tick the boxes, write a short "Built" section, merge into the integration branch `progression` (fetch first), rerun touched tests, push it. Never `main`.
