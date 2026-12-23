---
title: Set feedback
aliases: [Set logging feel]
type: concept
created: 2026-12-16
updated: 2026-12-23
tags: [set-logging, sound, haptics]
sources: [report-set-logging, report-sound, rows-setup-sheets-lessons]
---

# Set feedback

How a logged set feels: the check, haptics and sound. Built on 11 Dec 2026, checked against the code on 23 Dec 2026.

## Haptics (D186)

- By set type: a normal set medium, the first set and a critical set heavy, an un-log light. No set is capped any more (D491), so the capped haptic is gone.
- An un-log shows a grey -1 SET for 0.8 s.
- History: at first a tap on the world object logged the set, later a swipe on the row (D506-D517, see [[build-pipeline]]). The object takes no tap now.
- Not built: a + SET plate (it changes D164) and a lifter animation per move (needs art, D18).

## Sound (D187, D188)

- Sound for the set family only: set (one for each area), 5th-set stamp, critical, first set, un-log, level-up.
- On by default. SOUND in the Menu turns it off; it is not in the backup.
- The player takes no audio focus, so the user's music keeps playing.
- Not built: UI clicks and area music. Each needs the owner OK.

## Set rows with a check (20 Dec 2026)

> ⚠️ Change: the owner replaced the earlier set logging on 20 Dec 2026 ([[rows-setup-sheets]]).
> The haptics and sounds above did not change.

- A set row is always open: number, WEIGHT box, REPS box and a check, as in the owner's photo.
- A tap on the check logs the set (no hold). A tap on a lit check un-logs it; its values stay.
- No trash, no DONE and no swipes on a set row.
- Logged: lime check, white numbers. Planned: grey numbers. Each row keeps its own value.
- A bodyweight move has a live WEIGHT box ("—" until typed).

## Open (11 Dec 2026)

Haptic strength, sound loudness and silent mode were not checked on a phone. Check them in a [[phone-check]].

## Related

- [[bug-fix-reports]]
- [[decision-log]]
- [[phone-check]]
- [[report-set-logging]]
- [[report-sound]]
- [[rows-setup-sheets]]
- [[rows-setup-sheets-lessons]]
