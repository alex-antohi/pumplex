---
title: Write the workout-buddy spec
labels: [wayfinder:task]
status: open
assignee:
parent: MAP.md
blocked_by:
  - 05-sport-choice-setup-and-hub.md
  - 06-time-sport-active-workout.md
  - 06a-time-sport-coach-lines.md
  - 07-climbing-active-workout.md
  - 07a-climbing-pencil-scales-and-colours.md
  - 08-xp-per-sport.md
  - 09-workout-record-many-sports.md
  - 12-sport-scenes-and-loops.md
  - 14-buddy-texts-many-sports.md
  - 15-climbing-ladder-mockup.md
---

# Write the workout-buddy spec

## Question

Write `docs/tickets/workout-buddy/SPEC.md` from D242 onward and the closed tickets, ready for `/to-tickets`: singleplayer multi-sport only. The shared workout has its own spec on `wayfinder/multiplayer`.

## Notes for the spec writer (from the ticket sessions)

- The SHARED WORKOUT button of D263 belongs to the multiplayer spec; leave a place for it, build nothing.
- Art (ticket 12): the mockup draws 2 bodies of 50. The build must check all 50 bodies and the height stops, and make the two new arm sets for all 50.
- The spec builds on an integrated buddy-hub (D370; `wayfinder/buddy-hub`, D271-D283). Read its spec first. Where D363-D369 name an older D-row, the newer row wins.
- Buddy-hub needs the three hooks of D370 before it is finished. Its bar (build 01) and set ladder (build 03) are already built, so the hold button and the free ladder rows change those; result lines as data fits build 09. Its results ticket must also remove the lifting WORKOUT COMPLETE card (D365).
- In-app words that fit only lifting ("lifter", "lifting" where any sport is meant) are swept by this spec.
- Release blocker, outside this spec (D372): Play listing, tagline and reels.
- The spec writer proposes these; the owner was not asked: HISTORY on HOME and LAST TIME are per sport (LAST TIME stays lifting only); SEE SESSION opens the detail of D311; a picked guest sport on HOME shows its sport layer, grey (D132); a tap on the own buddy gives a tip, a tap on the partner's buddy opens the reactions (D286).
- For the multiplayer spec: while the partner's buddy shows, the bubble is the partner's (D285), so round numbers, HISTORY and "Try 3." lines do not show. The count and the haptic must be enough.
