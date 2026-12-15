---
title: Progression: XP, reward ladder and area unlocks
labels: [wayfinder:map]
status: open
created: 2026-12-15
---

# Progression: XP, reward ladder and area unlocks

## Destination

A `SPEC.md` in `docs/tickets/progression/` and an HTML mockup in `docs/moodboard/progression/`. They cover the XP pace, the **Reward ladder** (what each level opens), the area unlocks, the kept unlocks, the level button and the **Level menu**. The owner gives an OK, then the spec goes to `/to-tickets`.

## Notes

- Branch: `wayfinder/progression`, cut from `main` (afe09ce8). Worktree `.claude/worktrees/progression`.
- Terms: `GLOSSARY.md` (Area, Reward ladder, Highest level, Level menu, Title, Mark colour, Profile). Grilling tickets also use the grilling and domain-modeling skills.
- Rules in force: `docs/product-rules.md`. XP and level curve numbers: `docs/rules.md`. Area data: `lib/game/content.dart` (`areas`, `defaultAreaFor`).
- D-numbers: this map owns the block D551–D579 (orchestrator, 15 Dec 2026). Take new numbers only from it. Old note: next free D-number on 15 Dec 2026 was D528. Check `docs/decisions.md` first: other maps take numbers too. Update `docs/product-rules.md` in the same commit.
- Build order (orchestrator, 15 Dec 2026): no progression code is built until day-rail and swipe-log are merged. Ticket 05 waits for burger-menu ticket 05 (burger place).
- Fixed by the owner at charting (15 Dec 2026):
  - The class and the area have no link. Every new character starts in Riptide Shore. Setup never picks an area.
  - The other areas open by level.
  - Unlocks stay open. The app stores one number, the **Highest level**, and puts it in the backup. XP itself stays not stored.
  - The ladder holds areas, titles, mark colours and 4 item slots (ITEM 1–4, shown only when the 3D art exists; D553).
  - XP sources stay: 10 per set, +50 for the first set, critical ×3. Only the pace is checked.
  - The level and XP at the top right become a clear button. A tap opens the **Level menu**. The profile needs a new door.
- Reuse the app's screens and controls. No look-alikes. Name the widget to reuse in every brief.
- No joke, tagline or flavour lines in new UI text (owner, 29 Nov 2026). Say so in every brief that adds text.
- Mockups: HTML pages with shared components, real fonts and pixel art. Prototype tickets show 2 or 3 options side by side; the owner picks.

## Decisions so far

<!-- one line per closed ticket -->
- [Decision constraints](01-decision-constraints.md): 16 decisions change (D38, D49, D96, D110, D115, D279, D394 door, D398, D400, D410, D411, D416, D419, D424, D421, D157), the rest stay; class picks area in 9 places in `lib/`; see constraints.md.
- [Pace table](02-pace-table.md): level 10 at week 2–5, level 20 at week 4–16, level 50 at week 22–94 (3 sets per move; mode and 2–4 workouts a week).
- [Reward ladder](03-reward-ladder.md): one fixed ladder (D554); areas Gainsgard 8, Rustbelt 13, Arcade 18, Frostbite 28 (D551); titles and colours stay; ITEM 1–4 slots at 23, 33, 37, 45, shown only with art (D553); D38 replaced by D552 (gear later).
- [Keeping unlocks](04-keeping-unlocks.md): Highest level is a profile field `highestLevel`, only goes up, opens the whole ladder (D555, D556); backup stays version 9, a file without it counts its sets (D557); old characters open quietly (D558); no unlock card for a level reached again (D559).
- [Level button and menu](05-level-button-and-menu.md): a pressable box right of the camera hole, LVL n + title on line 1, XP bar on line 2, arrow kept (D560, D564); level row on phones with no hole (D563); Level menu = `showBrutalSheet` with level, XP, NEXT and the whole ladder (D561, D565); PROFILE in the Level menu is the only profile door (D562). Mockup `docs/moodboard/progression/level-button.html`.
- [Unlock moment and AREA tab](06-unlock-moment-and-area-tab.md): NEW AREA line in the LEVEL burst, then one Coach bubble line (not a Tip) and a lime dot on the level button (D566, D567); the scene stays (D568); open area rows in the Level menu open the AREA tab (D569); the AREA tab shows locked areas grey with a lock and LEVEL n, no home marker (D570). Mockup `docs/moodboard/progression/unlock-moment.html`. All map tickets closed: next is `SPEC.md`.

## Not yet specified

- Nothing left. Destination reached: [SPEC.md](SPEC.md) (D551–D570) and the mockups in `docs/moodboard/progression/`. Fable review, then the owner's OK, then `/to-tickets`. The phone check plan is in the spec.

## Out of scope

- New XP sources (for example XP for a new best weight): the pace table found no gap the current sources cannot fill.
- A visible pacing rule ("the next unlock is never more than N workouts away"): a later option, not decided (D554).
- The 3D Buddy art itself: a later effort, with the 3D remodel. The 4 item slots are on the ladder (D553).
- Level 50 "new game+" from the `docs/rules.md` draft.
- Gameplay differences between areas (sounds, stamps and looks stay as they are).
