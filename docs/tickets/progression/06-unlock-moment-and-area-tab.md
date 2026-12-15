---
title: Unlock moment and AREA tab
labels: [wayfinder:grilling]
parent: MAP.md
status: open
assignee:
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
