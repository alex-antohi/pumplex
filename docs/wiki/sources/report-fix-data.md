---
title: "Report: fix data safety"
aliases: [fix data safety]
type: source
created: 2026-12-16
updated: 2026-12-16
tags: [bugfix, backup]
raw_file: raw/report-fix-data.md
---

# Report: fix data safety

## Source

- **Raw file**: [raw/report-fix-data.md](../../raw/report-fix-data.md)
- **Type**: fix report
- **Date**: 11 Dec 2026

## Summary

A backup load did not check forged moves before it wrote data. A bad file then made the app fail at every start.

## Key points

- Fix: importBackup parses each forged move before any write (6 lines in lib/store.dart).
- Proof: new test backup_safety_test.dart failed before and passes after.
- Open: fromJson methods throw TypeError, but some UI guards catch only FormatException.
- Open: docs/data-schema.md still says backup version 7; the code writes version 8.

State facts are dated. Check the repo before you rely on them.

## Related

- [[bug-fix-reports]]
