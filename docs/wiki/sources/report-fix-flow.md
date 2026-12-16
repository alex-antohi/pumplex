---
title: "Report: fix app flow"
aliases: [fix app flow]
type: source
created: 2026-12-16
updated: 2026-12-16
tags: [bugfix, navigation]
raw_file: raw/report-fix-flow.md
---

# Report: fix app flow

## Source

- **Raw file**: [raw/report-fix-flow.md](../../raw/report-fix-flow.md)
- **Type**: fix report
- **Date**: 11 Dec 2026

## Summary

In first setup, the phone back button closed the app when the head panel was open. The setup draft was lost.

## Key points

- Fix: PopScope canPop checks the head panel state too (4 lines in lib/main.dart).
- Proof: new widget test in app_test.dart; a second back press must still leave the app (D105).
- Open: _editing is never true, so its branches are dead code.
- Open: known bug B7 looks fixed in code but was not checked on a phone.

State facts are dated. Check the repo before you rely on them.

## Related

- [[bug-fix-reports]]
