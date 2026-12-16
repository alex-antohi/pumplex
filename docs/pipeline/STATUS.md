# Pipeline status

Only the orchestrator edits this page. Rules: [README.md](README.md).

| Train | Tickets | Stage | Branch / range | RC build | Phone | Owner verdict |
|---|---|---|---|---|---|---|
| A | day grid (drag grid 3 wide) + today square (D655–D659) | Implement + own phone check (set up before the pipeline) | `claude/day-grid-*` → main | – | day-grid session | – |
| B | swipe-log 03 + 04 (tests log by swipe) | Review | `swipe-log` 38d92509..28bd7d73 | – | – | – |
| C | swipe-log 05 (DONE and delete swipes) + 06 (the nudge) | Implement | from `swipe-log` 28bd7d73 | – | – | – |
| D | swipe-log 07 (bar goes) + edge-swipe and TalkBack checks | Queue | | | | |
| E+ | progression build 01–07, then tutorial build 01–09 | Queue | | | | |

Phone: OPPO `LRV4L7TSW8T4BECU`. Lock: none (train A's session runs its own check this once).
