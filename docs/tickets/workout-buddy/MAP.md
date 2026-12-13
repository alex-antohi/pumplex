---
title: Workout buddy for every sport
labels: [wayfinder:map]
status: open
---

# Workout buddy for every sport

Local tracker: every ticket is a file in this folder whose `parent` is `MAP.md`. A ticket is
**open** or **closed** (`status`), **claimed** when `assignee` is set, and **blocked** while any
file in its `blocked_by` is still open. The **frontier** is the open, unblocked, unclaimed tickets.

## Destination

A spec, `docs/tickets/workout-buddy/SPEC.md`, ready for `/to-tickets`. It covers v1, singleplayer
multi-sport (lifting, running, walking, cycling, home cardio, climbing), and phase 2, the
**shared workout** (remote multiplayer), as its own section.

## Notes

- Builds on the `lifting-buddy` branch (D228–D241): its buddy, dialogue bar and coach bubble are
  the lifting mode. This map lives on `wayfinder/workout-buddy`, cut from `origin/lifting-buddy`.
- Charting decisions are owner decisions D242–D250 in `docs/decisions.md`. Read them before any
  ticket. Words: `GLOSSARY.md` (Player, Sport, Main sport, Guest sport, Full / Basic sport,
  Shared workout, Partner).
- Grilling tickets: use the grilling and domain-modeling skills. Record decisions in
  `docs/decisions.md` (next free D number), not in ADRs.
- Prototype tickets: a mockup page in `docs/moodboard/workout-buddy/` first.
- Reuse the app's existing screens and controls; never build look-alikes (`CLAUDE.md`).
- No joke, tagline or flavour lines in new UI (owner, 29 Nov 2026).
- The owner writes in short answers; recommend an answer for each question.

## Decisions so far

<!-- one line per closed ticket: [title](file): gist -->

- [Health Connect import for time sports](01-health-connect-import.md): possible with the `health` package, but costly (Play health declaration, toolchain pin); recommend later, with a `source` field in v1.
- [Backend options for a shared workout](03-multiplayer-backend-options.md): Firebase Realtime Database + anonymous auth + our own App Links recommended, Supabase second; Dynamic Links closes Jan 2027.
- [Climbing grades and how sends are logged](04-climbing-grades-and-sends.md): one row per climb (kind, scale, grade, rank, send/attempt, style, attempts); scale by region; gym colours mapped to a V band per gym.
- [Art tools for sport scenes and buddy loops](02-art-tools-sport-loops.md): tools move arms only; every sport needs a shared leg rig first; front view only (side/back missing); home cardio small, walk and run medium, climb and cycle large.
- [XP for each sport](08-xp-per-sport.md): about 5 XP a minute for every sport; time sports per timer minute with a sport factor; climbing per climb, no grade bonus; +50 per workout (D251–D253).
- [Active workout for time sports](06-time-sport-active-workout.md): a clock on the lifting screen; big hold PAUSE, or ROUND DONE for home cardio; distance on the weight dials after FINISH; no notification (D264–D270).
- [Active workout for climbing](07-climbing-active-workout.md): +1 TRY and SEND per climb, grade on the reps slider, three swiped cards (routes, boulders, gym), WORKOUT COMPLETE card as summary (D274–D282).
- [Shared workout flow](10-shared-workout-flow.md): the partner's buddy and scene replace yours; email accounts, friends by username, push invite; five reactions; +25 XP (D284–D291).
- [Sport scenes and buddy loops](12-sport-scenes-and-loops.md): front view; all five sports loop; area background plus one code-drawn sport layer; whole-row leg moves, no leg rig (D294–D299).
- [Sport choice in setup, hub and profile](05-sport-choice-setup-and-hub.md): sport carousel as setup step 1; guest sport from a last OTHER SPORT card on HOME; SPORT tab in the profile (D254–D263).
- [Climbing pencil: grade scale and gym colour map](07a-climbing-pencil-scales-and-colours.md): one sheet with scale chips (French or YDS, V or Font); no gym colours (D324–D326).

## Not yet specified

- **Coach lines and tips for climbing**: what the buddy says in a climbing session, after the
  climbing prototype settles the moments (the time sports are ticket 06a).
- **Difficulty inside basic sports**: what Sofa to Nightmare means for a run or a climb beyond
  the XP (the XP part is D251–D253), for example a longer planned run.
- **Health Connect follow-ups**: depends on the import research (permissions screen, what to do
  with imported workouts that PUMPLEX did not start).
- **Store and identity**: the Play listing, the app's tagline and the reels speak only of the gym;
  what changes for a multi-sport app.
- **Shared workout safety and cost**: invite-code abuse, data retention, server cost limits;
  graduates after the backend choice.

- **ROUND DONE and the move loop**: in home cardio the move loop already plays while the clock
  runs (D298); what ROUND DONE adds on the buddy is open.

## Out of scope

- Players who use the app now: there are none, so no migration (owner, 13 Dec 2026).
- More than one active sport, or promoting a guest sport (D244): later.
- Climbing classes per kind of climber (D245): later, when climbing becomes a full sport.
- Audio coach lines (D249): later.
- Shared workouts with 4 players, and iOS (D250): later; the design only must not block them.
- Team sports and swimming (D242): later.
- GPS tracking of our own (D246).
