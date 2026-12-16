---
name: train-pipeline
description: "Owner-approved staggered \"train\" pipeline for pumplex builds (16 Dec 2026): test N, review N+1, implement N+2; orchestrator is the only phone gate"
metadata:
  node_type: memory
  type: project
  originSessionId: 2b5956de-8eb1-408c-b089-64406e7df5e7
  modified: 2026-12-16T09:08:51.396Z
---

Owner OK on 16 Dec 2026 (after a Fable advisor review). Rules in main `docs/pipeline/README.md`, status in `docs/pipeline/STATUS.md` (only the orchestrator edits it), report template `docs/pipeline/report-template.md`, phone script `tools/phone/rc.ps1 -Train X` (lock `C:\Users\Alex\sources\repos\pumplex-phone.lock`, counter `pumplex-build-number.txt` next to the repo; `-Release` frees the lock).

- Train = 1–3 tickets. Stages: Implement (≤2 sessions, write `docs/pipeline/reports/<ticket>.md`, never edit decisions.md/product-rules.md, never adb, push branch, do not merge) → Review (Sonnet session, /code-review medium, full suite once; fixes by the implement session) → orchestrator merges + adds decision rows → Test (orchestrator runs rc.ps1 + report phone steps, then asks owner to try) → Promote on owner verdict OK / blocker (small: RC X.1; large: revert ticket) / follow-up (later train).
- Stop new implement work when 2 trains wait for the owner's phone check. No train for migrations or open-feel UI.
- 16 Dec later: A PROMOTED (main f7b6f73d, D655–D658, OPPO 4023; leftover locked folder .claude/worktrees/day-grid-b82578 to delete). B: review no blocker, fixes in swipe-log-03 session (+ it investigates 9 old failing main tests: forge_test:276, quest_personas_test:224, 7 phone_r1 HISTORY). C: review by a Sonnet agent; D635 (D414 vs D509 DELETE word) needs owner OK.
- 16 Dec, later: main 9ab6b25a (9 stale tests fixed vs D500/D501/D505/D531; version 1.0.4+6). B PROMOTED: swipe-log 5fd29585 (review fixes + main merged). C: D635 = REMOVE word (owner; D414 kept). 05 fixing REMOVE + day_swipe test; then tell 06 "05 final" → 06 merges 05, fixes nudge_test helper names + SetLadder conflict, pushes; then orchestrator merges into swipe-log, adds D635 rows, rc.ps1 -Train C.
- Start state 16 Dec: A = day grid + today square (own phone check, to main); B = swipe-log 03+04 in review (38d92509..28bd7d73); C = swipe-log 05 (D635–D637) + 06 (D638–D639) implementing; D = swipe-log 07 + edge/TalkBack checks; then progression, tutorial.

**Why:** owner wants testing, review and implementation in parallel; one OPPO is the only usable device.
**How to apply:** see [[cross-map-order]], [[d-number-blocks]], [[keep-sessions-clean]].

- 16 Dec 2026, end: SWIPE-LOG 01–07 IN MAIN (2391f023, owner "merge all into main"): trains C+D+C.1 fix (SwipeRow used 18 dp slop, day pager stole 0-set swipes). D635, D636 added; D637–D639 free. OPPO = build 2026 (main). Phone lock free. Remote branches claude/swipe-log-05/06/07/c1, swipe-log, swipe-log-03-review still on origin (ask before deleting). Phone notes not fixed: a held card near the bottom is cut by the screen edge; long press on DAY name started no drag in one try. Next per [[cross-map-order]]: progression build (D573 met) — ask the owner first about the light flow ([[lighter-pipeline]]).
- 16 Dec 2026, later (owner: "staggered pipelines as well"): integration branch `progression` = main 2391f023 + wayfinder/progression (f4814af3, pushed; local worktree ../pumplex-wt-prog). Sessions: prog-01 (local_7a7a0e62, Sonnet), day-drag-explore (local_6f448f86, mockups; proposals D660–D669), ui-polish (local_691563af, audit then fixes; D670–D679; keep off top bar/profile), wiki-fill (local_f979d566, owner's wiki task). Progression extra block D680–D689 (+D579). Remote swipe-log branches deleted (all in main). day-grid-b82578 folder is empty but held open by a process: delete after a restart. STATUS.md on main not yet updated for these (update at the next main merge).
