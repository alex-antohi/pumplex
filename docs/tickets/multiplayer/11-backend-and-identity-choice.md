---
title: Backend and identity for shared workouts
labels: [wayfinder:grilling]
status: open
assignee: wb-11
parent: MAP.md
blocked_by:
  - 03-multiplayer-backend-options.md
  - 10-shared-workout-flow.md
---

# Backend and identity for shared workouts

## Question

Which backend and which identity model do we use for shared workouts, given the research and the flow? This includes what data leaves the phone, how long it is kept, and what the privacy policy (`docs/privacy.html`) must now say.

Scope grew with ticket 10 (D284–D291 replace parts of D250): no anonymous id; an email account only for shared workouts; friends by exact username with requests, remove and block; invites as push notifications (JOIN / NOT NOW, 15 minutes), no code or link. So the choice must also cover email sign-in, the friend list, account deletion (Play requires it), and push notifications. The backend research (ticket 03) assumed anonymous auth and invite links: check its pick still holds.
