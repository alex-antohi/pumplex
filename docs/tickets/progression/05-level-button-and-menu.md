---
title: Level button and level menu
labels: [wayfinder:prototype]
parent: MAP.md
status: closed
assignee: claude (session of Mno)
blocked_by: [03-reward-ladder.md]
---

# Level button and level menu

> Unblocked 15 Dec 2026: burger-menu ticket 05 closed (commit 3b757ddb on `wayfinder/burger-menu`). Its decisions this ticket must keep:
> - D585: the burger sits top left, before the PUMPLEX logo. With a centre camera hole, burger + logo use the part left of the hole (changes D115).
> - D586: the level title (GYM ROOKIE etc.) leaves the top bar. THIS ticket decides its new place: the level button or the Level menu (changes D96).
> - D587: the burger is a bare `PxIcon('menu')`, no box: the level button stays the one bold button in the bar.
> - D588: the Menu opens as a `showBrutalSheet` bottom sheet with no title.
> - D589: free space for the level button: the whole part right of the camera hole (about 156 x 44 dp on a 360 dp phone). With no centre hole: the level row under the logo row, and the logo row right of the logo.
> - Mockup of the real Home with the free box: `docs/moodboard/burger-menu/burger-place.html` on `wayfinder/burger-menu` (read it with `git show`).

## Question

How do the level and XP at the top right look, so that the lifter sees a button and wants to tap it? What does the **Level menu** show (level, title, XP to the next level, what opens next, what is open), and is it a sheet, a page or a profile tab? Today the level bar opens the profile (D279, D394): where is the new door to the profile? Show 2 or 3 options side by side in `docs/moodboard/progression/`. No joke lines.

## Owner calls

- D279 and D394 (door only): the profile needs a new door; the level bar no longer opens it.
- D49: the level and XP bar tap opens the Level menu.
- D96: the small arrow on the bar.
- D115: the level button next to the camera hole.
- D100 and D2: 44 dp tap area, no stat table.

## Resolution

Done on 15 Dec 2026 with the owner. Decisions D560–D565. Mockup: [level-button.html](../../moodboard/progression/level-button.html) (option A, sheet 1, door A, no-hole i).

- **Level button (D560, D564):** a pressable `Brutal` box right of the camera hole. Line 1: LVL n and the title (the title's new place, D586). Line 2: the XP bar, full width. The `PxIcon('next')` arrow stays. The XP numbers move to the Level menu. A long title gets smaller; never cut.
- **Phones with no centre hole (D563):** the same box on the level row under the logo row, full width.
- **Level menu (D561, D565):** a `showBrutalSheet` bottom sheet with no title row: LVL n and title, XP bar with into / need XP, the NEXT box, then the whole Reward ladder (check = open, lime = next, lock = locked; ITEM rows only with art). The head shows the level now; the rows follow the Highest level. After the last ladder level, no NEXT box.
- **Profile door (D562):** a PROFILE button (sky, `PxIcon('user')`) at the top right of the Level menu. It closes the sheet and opens the profile on BODY. It is the only door.
- Changed: D49, D96 (title place), D115 (level side), D279 and D394 (door only). Kept: D96 arrow, D100 (44 dp), D2 (no stat table: the ladder is a list of names).
