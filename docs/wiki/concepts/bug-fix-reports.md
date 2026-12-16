---
title: Bug fix reports
aliases: [Fix reports]
type: concept
created: 2026-12-16
updated: 2026-12-16
tags: [bugfix, method]
sources: [report-fix-data, report-fix-flow, report-fix-game, report-fix-text]
---

# Bug fix reports

Four fix reports from 11 Dec 2026 show one method. Follow it for a small fix.

## Method

1. Find the rule that the code breaks (a D-number or an app-flow section).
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

- Docs out of date: docs/data-schema.md (backup version) and docs/rules.md (D160, D151).
- Arcade keyboard keys are smaller than 48 dp; the owner must choose.
- Dead code: the _editing flag in lib/main.dart.
Check the code before you act: some of these may be fixed now.

## Related

- [[decision-log]]
- [[flow-tests]]
- [[report-fix-data]]
- [[report-fix-flow]]
- [[report-fix-game]]
- [[report-fix-text]]
- [[set-feedback]]
