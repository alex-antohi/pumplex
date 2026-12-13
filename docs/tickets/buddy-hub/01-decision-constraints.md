---
title: Decision constraints
labels: [wayfinder:task]
parent: MAP.md
status: closed
assignee: claude (session of Mno)
blocked_by: []
---

# Decision constraints

## Question

Which rules in `docs/decisions.md` (and the lifting-buddy SPEC) limit the Buddy hub and the active workout redraw? Cover HOME and the quest cards (for example D49), world taps (D229), the summary after FINISH, the dialogue bar and card layout (D235-D241), and the flowchart rules (D143-D162). AFK: an agent reads them and writes a short list (D-number, rule, what it limits) into the map's Notes. Do not use the research skill. Flag any rule the new design must change, for the owner to decide.

## Resolution (13 Dec 2026)

Done by an agent that read decisions.md D1-D241, the lifting-buddy SPEC and the flowchart. The full list is the asset [constraints.md](constraints.md). About 35 decisions apply. 10 are CHANGE items that the owner must decide; each one is now under "Owner calls" in its ticket:

- Buddy hub on HOME: per-card START (D49, D148, D152, D181), the START label (D130), EDIT PLAN with no card (D149, D167, D133), Buddy lines on HOME (D134).
- Exercise card layout: dots to "2 / 6" (D100, D164), hold-to-edit (D235).
- World touches: the lifter tap opens the profile (D12, D49, D59, D220).
- Active workout bar: DONE name (D228, D229), buttons leaving the bar (D230, D239).
- After FINISH: a results state (D156, D140), PRs (D2).

Key fact: D49 says "no hub screen". The Buddy hub fits only as a state of the workout scene, not as a new screen.
