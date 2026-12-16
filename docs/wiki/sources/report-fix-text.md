---
title: "Report: fix text and accessibility"
aliases: [fix text and accessibility]
type: source
created: 2026-12-16
updated: 2026-12-16
tags: [bugfix, accessibility]
raw_file: raw/report-fix-text.md
---

# Report: fix text and accessibility

## Source

- **Raw file**: [raw/report-fix-text.md](../../raw/report-fix-text.md)
- **Type**: fix report
- **Date**: 11 Dec 2026

## Summary

The head tap target in the character creator had no screen reader label.

## Key points

- Fix: wrap it in Semantics with a label that follows the panel state; keys a11y.headOpen and a11y.headClose in en and ro.
- A hidden label does not change D45 (no visible hint text).
- Open: arcade keyboard keys are below the 48 dp tap guide; needs an owner choice.
- Open: life-event tap targets have no label.

State facts are dated. Check the repo before you rely on them.

## Related

- [[bug-fix-reports]]
