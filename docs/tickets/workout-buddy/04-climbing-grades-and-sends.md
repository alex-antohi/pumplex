---
title: Climbing grades and how sends are logged
labels: [wayfinder:research]
status: closed
assignee: claude-research
parent: MAP.md
blocked_by: []
---

# Climbing grades and how sends are logged

## Question

For the one Climbing sport (outdoor routes, outdoor bouldering, gym bouldering; D242): which grade scales do players use (V-scale, Font, YDS, French, gym colour circuits), and how do climbing apps log a session (send, flash, onsight, attempts, project)? Which minimum set of facts lets us log "sends per grade" (D246) for all three kinds in one flow?

## Resolution (13 Dec 2026)

Findings: `docs/research/climbing-grades-and-sends.md` on branch `research/climbing-grades-and-sends` (not merged).

- Routes: French or YDS (UIAA, Ewbank by region). Boulders: V (North America) or Font (Europe). Gyms: colour circuits with no standard. Conversion tables are in the file (approximate; some Mountain Project rows need a check).
- Log apps share one model: one row per climb with grade, send or attempt, style and attempts. Routes: onsight, flash, redpoint. Boulders: flash or send. Logging attempts matters, or the stats skew.
- Recommended minimum row, same for all three kinds: `kind` (route / outdoor_boulder / gym_boulder), `scale`, `grade`, `grade_rank` (one ladder per kind), `result` (send / attempt), `style`, `attempts` (≥ 1). A project is a series of attempt rows; no project field.
- Sends per grade = rows with `result = send` grouped by `grade_rank`.
- Default scale by device region, changeable: routes French (YDS in US/CA); outdoor boulders Font (V in North America); gym boulders a colour circuit that the player maps to a V band once per gym. No region: French and V.
- No fixed colour-to-grade table: a colour send counts at its band's lower grade unless the player types an exact grade.
- Gaps: no public docs for Crimpd or Vertical-Life; theCrag and BMC pages were blocked.
