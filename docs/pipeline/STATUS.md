# Pipeline status

Only the orchestrator edits this page. Rules: [README.md](README.md).

| Train | Tickets | Stage | Branch / range | RC build | Phone | Owner verdict |
|---|---|---|---|---|---|---|
| A | day drag grid 3 wide + today square (D655–D658) | PROMOTED 16 Dec | main f7b6f73d | 2023 | – | OK (owner) |
| B | swipe-log 03 + 04 (tests log by swipe) | PROMOTED 16 Dec (in main with C, D) | main 6c025e87 | – | – | OK |
| C | swipe-log 05 (DONE and REMOVE swipes, D635) + 06 (the nudge) + C.1 fix (the day pager stole the swipe on a 0-set day) | PROMOTED 16 Dec | main 6c025e87 | 2025 | phone pass | owner: merge to main |
| D | swipe-log 07 (the bar goes, D636) | PROMOTED 16 Dec | main 6c025e87 | 2025 | phone pass | owner: merge to main |
| E | progression 01 (reward ladder module) | Merged into `progression` | `progression` effae6f8 | – | none (no visible change) | – |
| F | progression 02 (highest level in the store; data change: stronger review) | Implement | `claude/prog-02` | | | |
| G+ | progression 03–07, then tutorial build 01–09 | Queue | | | | |
| side | day reorder options (mockups), UI polish audit | Owner choice | `claude/day-drag-explore-a806be`, ui-polish branch | | | |

Phone: OPPO `LRV4L7TSW8T4BECU`. Lock: none. The OPPO has the main build after 6c025e87.

Owner, 16 Dec: the train ceremony was overkill for the end of an effort. Batch the last tickets: one full suite, one RC, one phone pass, then one OK for main.
