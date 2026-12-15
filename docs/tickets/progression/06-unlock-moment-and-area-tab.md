---
title: Unlock moment and AREA tab
labels: [wayfinder:grilling]
parent: MAP.md
status: closed
assignee: claude (session of Mno)
blocked_by: [03-reward-ladder.md]
---

# Unlock moment and AREA tab

## Question

What happens when a level opens an area? Does the LEVEL burst show NEW AREA (next to NEW TITLE and NEW MARK COLOUR, D411)? Does the scene switch to the new area, or does it stay until the lifter picks it on the AREA tab? How does the AREA tab show a locked area: a lock and the level, like a locked mark colour (D398)? No joke lines.

## Owner calls

- D400: class no longer picks the area; every new character starts in Riptide. Remove the home marker in the AREA card (9 places in `lib/`, see constraints.md).
- D398: the AREA tab shows locked areas; the colour row.
- D411: the LEVEL burst may show NEW AREA.
- D412: any new line needs the owner's yes; no jokes.
- D13: the AREA tab lets only open areas through.

## Resolution

Done on 15 Dec 2026 with the owner. Decisions D566–D570. Mockup: [unlock-moment.html](../../moodboard/progression/unlock-moment.html) (1A, 2A, 3A, 4A).

- **The moment (D566):** the LEVEL burst gets the line NEW AREA: {area}, next to NEW TITLE and NEW MARK COLOUR. No tap (D411). Only after a set that takes the Highest level past the area's level (D559); first start and LOAD open quietly.
- **The bubble and the dot (D567):** after the burst and the Buddy's lift, one Coach bubble line, draft "{area} is open. Tap your level to go there." It is not a Tip (no D601 cap, TIPS OFF does not stop it). A Tip at the same time waits for its next trigger; a Tutorial step goes first. A lime dot sits on the level button until the Level menu opens.
- **The scene (D568):** stays in the picked area. The lifter picks the new area on the AREA tab.
- **The door (D569):** an open area row in the Level menu has a sky AREA button; it opens the profile on AREA, on that area. Changes D561.
- **The AREA tab (D570):** all 5 areas; a locked card is grey with a lock and LEVEL n, a swipe does not pick it, its dot has a lock, no colour row. The home marker goes. Changes D400 and D13.
- Text for the owner's review (D412): `level.newArea`, `coach.newArea`, LOCKED · LEVEL n. No joke or flavour lines.
