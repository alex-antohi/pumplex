---
title: Set feedback
aliases: [Set logging feel]
type: concept
created: 2026-12-16
updated: 2026-12-16
tags: [set-logging, sound, haptics]
sources: [report-set-logging, report-sound]
---

# Set feedback

How a logged set feels: tap, haptics and sound. Built on 11 Dec 2026. Swipe-log later changed how a set is logged (D506-D517; see [[build-pipeline]]).

## Set tap (D186)

- A bigger tap zone around the object, a press-down sink, and haptics by set type: normal medium, first set and critical heavy, capped a selection click, undo light.
- An undo shows a grey -1 SET for 0.8 s.
- Not built: a + SET plate (it changes D164) and a lifter animation per move (needs art, D18).

## Sound (D187, D188)

- Sound for the set family only: set, 5th-set stamp, critical, first set, capped set, undo, level-up.
- On by default. A SOUND button turns it off; it is not in the backup.
- The player takes no audio focus, so the user's music keeps playing.
- Not built: UI clicks and area music. Each needs the owner OK.

## Open (11 Dec 2026)

Haptic strength, sound loudness and silent mode were not checked on a phone. Check them in a [[phone-check]].

## Related

- [[bug-fix-reports]]
- [[decision-log]]
- [[phone-check]]
- [[report-set-logging]]
- [[report-sound]]
