---
title: Bug fix reports
aliases: [Fix reports]
type: concept
created: 2026-12-16
updated: 2026-12-23
tags: [bugfix, method]
sources: [report-fix-data, report-fix-flow, report-fix-game, report-fix-text]
---

# Bug fix reports

Four fix reports from 11 Dec 2026 show one method. Follow it for a small fix.

## Method

1. Find the rule that the code breaks: a test, or the owner's words. (The reports used D-numbers and app-flow sections; both are history now, see [[decision-log]].)
2. Write a failing test first.
3. Make the smallest fix.
4. Run flutter analyze and the touched tests, then report.
5. List other issues that you saw and did not fix.

## What the four fixes found

- Data: LOAD BACKUP must parse everything before it writes ([[report-fix-data]]). Error types differ: TypeError and FormatException.
- Flow: a back press must close the head panel, not the app (D105) ([[report-fix-flow]]).
- Game: 'from Sweat on' includes Sweat in the plan keep rule (D168) ([[report-fix-game]]).
- Text: a tap target needs a screen reader label, even when it has no visible text (D45) ([[report-fix-text]]).

## Open items from the reports (dated 11 Dec 2026)

- Arcade keyboard keys are smaller than 48 dp (40 dp plus a 2 dp gap, still so on 23 Dec 2026); the owner must choose.
- Closed: docs/data-schema.md and docs/rules.md were corrected on 23 Dec 2026, and the _editing flag is gone from lib/main.dart.

## Related

- [[decision-log]]
- [[flow-tests]]
- [[report-fix-data]]
- [[report-fix-flow]]
- [[report-fix-game]]
- [[report-fix-text]]
- [[set-feedback]]
