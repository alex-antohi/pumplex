---
title: How simple loggers keep the first set short
labels: [wayfinder:research]
status: closed
assignee: claude-research
parent: MAP.md
blocked_by: []
---

# How simple loggers keep the first set short

## Question

How do simple workout loggers (Hevy, Strong, GymStreak) and game-like fitness apps keep the path from app
open to a logged set short? For each: taps to the first set (new and returning user), how a workout starts
and ends, how exercises are added, made and edited (one place or many), and how onboarding is cut down.
Note what keeps game-like apps fun with few screens. Read `docs/gymstreak-gaps-draft.md` first.

## Resolution (13 Dec 2026)

Findings: `docs/research/simplify-loggers.md` on branch `research/simplify-loggers` (not merged).

- Common pattern in Hevy, Strong and GymStreak: prefill from history, a check mark is the only required input,
  two start doors (empty or a saved routine), FINISH at any time, one menu per exercise in the workout,
  "create" next to "add", and almost no onboarding (Strong's forced sign-up is the longest).
- Hevy: discard is inside the workout, not a separate always-visible CANCEL. Exercise edits sit in one
  three-dot menu per exercise.
- GymStreak: streak, XP, ranks, quests and badges sit on the same log screen, with no extra screens.
- Recommendation: one-tap start with prefill and FINISH any time; discard inside FINISH; fold EDIT PLAN into a
  per-exercise menu; merge CHALK, FORGE and the EDIT sheet into one exercise sheet (pick by default, make and
  edit in it); setup to at most 3 answers or defaults; keep the fun on the existing screens.
- Not verified: real tap counts (from help pages, apps not run); several Hevy help pages (403); Strong cancel
  and edit steps; GymStreak start/end and swap steps.
