---
title: World touches
labels: [wayfinder:grilling]
parent: MAP.md
status: closed
assignee: claude (session of Mno)
blocked_by: [01-decision-constraints.md]
---

# World touches

## Question

What does a tap on the Buddy or the world do, on the hub and in the active workout? Proposal: tap the Buddy for a TIP or a HISTORY line, so those buttons can leave the bar. Settle tap vs hold, what happens during the Buddy's turn, and the hub (no workout) case. Sets are never logged from the world (D229).

## Owner calls

From [constraints.md](constraints.md):

- D12, D49, D59, D220: a tap on the lifter opens the profile today. Where does the profile entry go, or how are the tap zones split?

## Resolution (13 Dec 2026)

- A tap on the Buddy puts a TIP line in the bubble; each new tap gives the next cue for the card's pattern (D234).
- The profile opens only from the level bar at the top (D49). The lifter tap no longer opens it (changes D12, D49, D59, D220 for the lifter tap).
- Sets are never logged from the world (D229 stays).
- Not settled here, left to the prototypes: what a Buddy tap does on the hub (no card, so no pattern) and during his turn animation (D232: a tap never waits).
