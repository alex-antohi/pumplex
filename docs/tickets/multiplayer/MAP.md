---
title: Workout buddy: multiplayer (shared workout)
labels: [wayfinder:map]
status: open
---

# Workout buddy: multiplayer (shared workout)

Local tracker: every ticket is a file in this folder whose `parent` is `MAP.md`. A ticket is
**open** or **closed** (`status`), **claimed** when `assignee` is set, and **blocked** while any
file in its `blocked_by` is still open. The **frontier** is the open, unblocked, unclaimed tickets.

## Destination

A spec, `docs/tickets/multiplayer/SPEC.md`, ready for `/to-tickets`: the **shared workout**, two
players in different places who work out at the same time and see each other's buddy.

## Notes

- Split from the workout-buddy map on 13 Dec 2026 (owner). This map lives on `wayfinder/multiplayer`.
  Edit only this folder on this branch. The sports map is `docs/tickets/workout-buddy/MAP.md` on
  `wayfinder/more-sports`.
- The build comes after the more-sports build: the partner's buddy plays in their sport's scene.
- Read D242–D250 (charting) and D284–D291 (shared workout flow; they replace parts of D250).
  D263 places the SHARED WORKOUT button on HOME's OTHER SPORT card. Words: `GLOSSARY.md`.
- Grilling tickets: use the grilling and domain-modeling skills. Decisions go in `docs/decisions.md`.
- Prototype tickets: a mockup page in `docs/moodboard/workout-buddy/` (the flow mockup is
  `docs/moodboard/workout-buddy/10-shared-flow/`).
- Reuse the app's existing screens and controls; never build look-alikes (`CLAUDE.md`).
- No joke, tagline or flavour lines in new UI (owner, 29 Nov 2026).

## Decisions so far

<!-- one line per closed ticket: [title](file): gist -->

- [Backend options for a shared workout](03-multiplayer-backend-options.md): Firebase Realtime Database + anonymous auth + our own App Links recommended, Supabase second; Dynamic Links closes Jan 2027.
- [Shared workout flow](10-shared-workout-flow.md): the partner's buddy and scene replace yours; email accounts, friends by username, push invite; five reactions; +25 XP (D284–D291).
- [Backend and identity](11-backend-and-identity-choice.md): Firebase free plan plus our own Cloudflare Worker; Google sign-in only; accounts 16+; solo play sends nothing; push test first in the build (D334–D343).
- [Accounts, friends and invites](10a-accounts-friends-and-invites.md): birth year, rules, Google sign-in, username; FRIENDS sheet holds requests and ACCOUNT; tag in the world with no partner; silent partner 60 minutes; ban lasts 12 months (D353–D362).

## Not yet specified

- **Shared workout safety and cost**: abuse, data retention, server cost limits; graduates after
  the backend choice.

## Out of scope

- Shared workouts with 4 players, and iOS (D250): later; the design only must not block them.
