# 01 Bigger hit zone around the world object

Status: done (built on branch `claude/set-logging-b264c3`). Needs owner: no. Spec rule 1.

## What

- Add `hitZone(AreaArt art)` (art px): the hit box + 12 px each side, clipped to the scene and to the right of the lifter (`lifterPos.dx + 52`).
- `AreaScene._hitArea` uses the zone (still at least 48 dp).
- `sceneCountPos` keeps avoiding the hit box only (the badge may sit in the outer zone: it lets taps through).

## Done when

- Unit test: for every area the zone contains the hit box, is inside the scene, starts right of the lifter.
- Widget test: a tap 8 art px left of the hit box adds a set.
