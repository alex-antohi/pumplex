---
title: Burger place and how the menu opens
labels: [wayfinder:prototype]
parent: MAP.md
status: closed
assignee: claude (session local_cfc9b5dd child, ticket 05), 2026-12-15
blocked_by: [03-where-the-menu-shows.md, 04-menu-list.md]
---

# Burger place and how the menu opens

## Question

Where does the burger icon (`PxIcon('menu')`) sit, and how does the menu open? Place: (a) top right of the PUMPLEX bar on the logo row (the level title moves or gets shorter), (b) top left before the logo, (c) no icon, a tap on the PUMPLEX logo. Open: a bottom sheet in the style of CHALK / the DAY sheet, a side drawer, or a full-height page like the profile. Show the options side by side on Home in `docs/moodboard/burger-menu/`, with the real list from [The menu list](04-menu-list.md). First pick: (a) with a bottom sheet. No joke or tagline lines.

## Resolution

Owner OK, 15 Dec 2026 (4 grilling questions; every recommended answer taken). Mockup: `docs/moodboard/burger-menu/burger-place.html` (dark theme, centre-hole top bar, day title row, swipe-log open row, no LOG SET bar).

- **Place:** top left of the PUMPLEX top bar, before the logo (option A of 4: top left, top right after the level, corner of the scene, tap on the logo). With a centre camera hole, the burger and the logo sit left of the hole. (D585, changes D115)
- **Level title:** no room left of the hole, so it leaves the top bar on every phone. Progression ticket 05 decides its new place (level button or Level menu). (D586, changes D96)
- **Look:** a bare `PxIcon('menu')` in ink, about 24 dp, no box; 44 dp tap area, `Pressable` press; a11y `menu.open`. (D587)
- **Opening:** a bottom sheet with `showBrutalSheet`, as the DAY sheet; no title row, it starts with LANGUAGE. Tap outside, back or a swipe down closes it. (D588)
- **Free header space for progression ticket 05:** with a centre camera hole, the whole part right of the hole (about 156 x 44 dp on a 360 dp phone). On other phones, the level row under the logo row (full width) and the logo row right of the logo. The burger never uses it. (D589)
