# Pipeline status

Only the orchestrator edits this page. Rules: [README.md](README.md).

| Train | Tickets | Stage | Branch / range | RC build | Phone | Owner verdict |
|---|---|---|---|---|---|---|
| A | day drag grid 3 wide + today square (D655–D658) | PROMOTED 16 Dec | main f7b6f73d | 2023 | – | OK (owner) |
| B | swipe-log 03 + 04 (tests log by swipe) | PROMOTED 16 Dec (in main with C, D) | main 6c025e87 | – | – | OK |
| C | swipe-log 05 (DONE and REMOVE swipes, D635) + 06 (the nudge) + C.1 fix (the day pager stole the swipe on a 0-set day) | PROMOTED 16 Dec | main 6c025e87 | 2025 | phone pass | owner: merge to main |
| D | swipe-log 07 (the bar goes, D636) | PROMOTED 16 Dec | main 6c025e87 | 2025 | phone pass | owner: merge to main |

| E | progression 01–06 + 05b (D579, D680) | PROMOTED 16 Dec | main | 2029 | phone pass | owner OK |
| F | day reorder 01–04 (ORDER list, D660–D665) | PROMOTED 16 Dec | main | 2029 | phone pass | owner OK |
| G | UI polish (48 dp taps, D670, D671) | PROMOTED 16 Dec | main | 2029 | phone pass | owner OK |

| H | status bar back, train A Home fixes, train B screens, Home day drag + REORDER DAYS, one popup component | PROMOTED 16 Dec | main | 2032 | owner finger check | OK |
| I | tutorial build 01–09 + progression 07 | Queue (check tickets against main first) | | | | |

Phone: OPPO `LRV4L7TSW8T4BECU`. Lock: none. The OPPO has build 2032 (main). Owner flow (16 Dec): touched tests per change, one full suite + ONE build per batch, the owner checks by finger. No decision or rules files.

Owner, 16 Dec: the train ceremony was overkill for the end of an effort. Batch the last tickets: one full suite, one RC, one phone pass, then one OK for main.
