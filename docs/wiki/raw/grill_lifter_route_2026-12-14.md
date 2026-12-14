# Grill: where the lifter pictures come from (wayfinder ticket 05), 2026-12-14

Map: wiki/analyses/lifter-3d-app-map.md. Ticket: wiki/analyses/lifter-3d-app/05-where-pictures-come-from.md.
Before the grill, one read-only Fable agent compared (a) all in app, (b) download per body, (c) live 3D, (d) make on phone, and hybrids. It recommended pre-rendering (a core set in the app, Play packs per body later), runner-up per-body packs, live 3D third (loses five pixelizer rules, Flutter 3.47+ needed, release flag and capture unproven). It suggested a cheap look test before the flutter_scene spike.

## Round 1

1. Exact pixelizer look (recommended: yes). Owner: not answered (asked again as Q9, then replaced).
2. Offline with no download at launch (recommended: yes). Owner: not answered.
3. Largest app size 80 MB (recommended). Owner: not answered.
4. Moves shared by family (recommended: yes). Owner: "there is an animation engine, check there for infos". Checked: families were retired in engine round A9; each move is a one-line lift file (gear, mover, from, to) and the engine solves it per body. So no family sharing is needed.
5. Exercise with no move yet (recommended: standing lifter). Owner: "the lifter with the breathing animation for now".
6. One height at launch (recommended). Owner: not answered.
7. Google Play (recommended: yes, Play asset packs for later downloads). Owner: "app goes into google play".
- Owner asked: "why cant we shipp all animations and all bodies?" Answer: 144 moves x 50 bodies x 12 frames x 8 angles = 405 MB (810 MB at 16 angles, 1.2 GB at 3 heights), 22 x today's 18.5 MB app, and 49 of 50 bodies are never used; about 16 days of render on one PC (estimate). One body's 144 moves are about 8 MB.

## Round 2

8. Route: pictures, core set in app, all moves for the user's body as a Play pack (recommended). Replaced before an answer.
9 to 12. Exact look, 80 MB, 1 height, each exercise its own move. Not answered (replaced).
- Owner asked: "if we render the lifter live 3d do we still need to hold all the bodies and all the lifts?" Answer: no pictures; base mesh 0.3 MB, 50 bodies 4 to 7 MB, solved tracks for 144 moves x 50 bodies 7 MB, hair under 1 MB: about 11 to 15 MB. Costs: five pixelizer rules and cast shadows lost, Flutter 3.47+, unproven package.
13. Look test first (full pixelizer next to live-rules-only). Owner: "yes, Q13 do the look test first".
14. Main app holds no all-bodies picture set (recommended). Not answered directly (covered by Q19).
15. Close the ticket with routes P and L open (recommended). Owner: "what is decided is wrong because there isnt yet a decision about how we deliver the bodies and animations, i want the real live 3d in the app that doesnt need to hold anything saves and renders them on spot based on the animations rules".
- Route L+: the phone builds the body from targets, solves each move from its lift file and the engine rules, keeps the 1 KB result, draws live. About 6 to 8 MB, offline, every angle.

## Round 3

16. Phone test before the decision (recommended: in a throwaway app). Owner: "but i need to see it first how it perform on the phone", then "why it cannot be made in the pumplex app directly? is it harder to do in the app?" Answer: not harder, riskier (Flutter 3.35 to 3.47 upgrade, many uncommitted changes). Safe way: a separate PUMPLEX branch with Flutter 3.47 and a hidden test screen on the test app.
17. Pass limits (8 ms a frame in release, 5 s to solve one move, not hot after 5 min, look by eye). Owner: "i dont know". Recorded as a guide only; the owner decides by seeing.
18. Fallback if it fails (recommended: pictures + Play pack per body). Owner: "i need to see it performing and if it fails we decide then".
19. D206 text (goal live 3D with engine on phone, gated by the phone test; no all-bodies picture set in the app; Google Play; breathing lifter as fallback pose). Owner: "yes".
20. Run ticket 08 in a separate PUMPLEX branch with Flutter 3.47 and a hidden test screen on the test app, then close ticket 05. Owner: "yes".
