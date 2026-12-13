---
title: Health Connect import for time sports
labels: [wayfinder:research]
status: closed
assignee: claude-research
parent: MAP.md
blocked_by: []
---

# Health Connect import for time sports

## Question

Can PUMPLEX (Flutter, Android, offline) read finished runs, walks and rides (start, duration, distance, maybe route) from Health Connect after the player ends a workout? Which Flutter package, which permissions, which Google Play policy rules (health data declaration), and what does it cost in setup and app size? Can it also write a PUMPLEX workout back? D246: v1 types the distance by hand; this decides if import joins v1 or comes later.

## Resolution (13 Dec 2026)

Findings: `docs/research/health-connect-import.md` on branch `research/health-connect-import` (not merged).

- Health Connect can give finished runs, walks and rides (type, start, end, distance, speed); the route needs extra consent each time. Write-back is possible (`WRITE_EXERCISE`). Data exists only if a watch or tracker app wrote it.
- Package: `health`. Version 14 needs a newer Flutter, Dart and AGP than this repo; a 13.x pin is likely needed (not tested).
- Cost: health permissions, a rationale activity, the Play Health apps declaration (it gates every release), Data safety and privacy-policy changes. Android 9+.
- Recommendation: import later, not in v1 (D246 holds). In v1, store sport, start, duration, distance in metres and a `source` field (`manual` / `health_connect`) so import can come later. The owner confirms "later".
