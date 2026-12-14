---
title: Live 3D lifter with the engine, on the test phone
type: wayfinder:task
status: open
claimed:
blocked_by: []
---

## Question

D206 (ticket 05) makes live 3D with the engine on the phone the goal route, but the owner decides only after seeing it run on the Galaxy A54. Build the test and show it:

- Where: a separate PUMPLEX branch in its own worktree (not the current worktree, which holds many uncommitted changes), upgraded to Flutter 3.47+ there only, with a hidden test screen. Installed as the test app `com.alex.pumplex` with `adb install -r`. Never `com.alex.gym_app.anca`. Nothing merges without the owner.
- What: M22 (option M body, 17 joints) drawn live with flutter_scene (MIT), frames captured to `ui.Image` and coloured by a copy of `palette.frag`; drag to turn in angle steps; one move (curl_bar). Next to it, the full pixelizer pictures of the same move, so the owner sees the look difference (this replaces the separate look test).
- The engine on the phone: one lift (curl_bar) solved in Dart from its lift file and the engine rules for M22; compare the track with the Python engine's.
- Measure in a release build: time per frame, heat after 5 min of play, time to solve the move. Guide limits (not pass/fail; the owner decides by seeing): 8 ms a frame, 5 s to solve, not hot after 5 min.
- Also record what the Flutter 3.35 to 3.47 upgrade broke in the app (packages, build, tests).

Needs the owner's OK for the downloads (Flutter 3.47+ SDK, flutter_scene) when it starts. HITL: the owner looks at it on the phone.
