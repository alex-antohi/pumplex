---
title: How apps and games teach gestures and first use
labels: [wayfinder:research]
status: closed
assignee: claude-research
parent: MAP.md
blocked_by: []
---

# How apps and games teach gestures and first use

## Question

How do good apps and games teach a new user hidden gestures (swipe to complete, swipe to delete) and
the first use of the app, without slowing the start? Look at workout loggers (Hevy, Strong, Fitbod),
habit and learning apps (Duolingo), list apps with swipe actions (Gmail, Todoist, iOS Mail), and mobile
games with a guide character. For each: tutorial or not, coach marks or spotlight or a guide character,
learn-by-doing on real data or a demo, skip and replay, how "stuck" is detected for reminders, and what
users complain about. Also the platform rules: Android and iOS guidance on coach marks and gesture
discoverability, screen-reader and reduced-motion needs for tutorials, and an "alternative to the swipe"
(tap) as an access setting. End with what fits PUMPLEX (see `MAP.md` Notes).

## Resolution (15 Dec 2026)

Findings: `docs/research/tutorial-teaching.md` on branch `research/tutorial-teaching` (3dc4a024, never merged;
`git show research/tutorial-teaching:docs/research/tutorial-teaching.md`). Each claim has a grade (A official / NN/g,
B first-party help, C weaker, "Own" = inference).

- Apple and NN/g: keep first use fast and optional; tips in context beat a tutorial deck; teach by doing; a tip sits
  near its control, one or two sentences (A).
- A skipped tutorial never comes back at launch; replay sits in settings (A).
- Coach marks: one at a time, first encounter only, clearly unlike the real UI (people tap an overlay they think is
  live) (A).
- A swipe has no visible cue and is forgotten; a custom gesture is never the only way (Apple, Android, WCAG 2.5.1 and
  2.5.7) (A). No studied app logs with a swipe right, so PUMPLEX must teach it more.
- Reduced motion: Flutter `disableAnimations` covers Android only; read iOS `reduceMotion` too (A).
- No source gives rules for "stuck"; TipKit's events and frequency caps are the nearest model. Own proposal: idle time
  on the control, a cap on repeats, end once the action is done.
- Fits PUMPLEX: Buddy tips one at a time; the first-workout walk-through stays short and skippable; real first set;
  spotlight on one control only, the lit control live, a static ring with reduced motion; tap-to-log is an access
  need, and the tutorial says "tap" when it is on; screen readers get the custom actions and no dim layer; existing
  players get one tip once; reminders in-app and capped; seen flags in the Save.
- Gaps: Material 3 gesture page unread; Hevy, Fitbod, Gmail, Todoist and iOS Mail from search summaries; no primary
  game-tutorial source.
