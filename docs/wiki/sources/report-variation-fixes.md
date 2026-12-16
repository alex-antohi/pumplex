---
title: "Report: variation fixes"
aliases: [variation fixes]
type: source
created: 2026-12-16
updated: 2026-12-16
tags: [exercises, variants]
raw_file: raw/report-variation-fixes.md
---

# Report: variation fixes

## Source

- **Raw file**: [raw/report-variation-fixes.md](../../raw/report-variation-fixes.md)
- **Type**: build report
- **Date**: 3 Dec 2026

## Summary

A data and app rework of exercise cards, tools, chips and names. The count went from 147 to 144 cards.

## Key points

- Rows went from 564 to 533; aliases from 28 to 67. Database row ids did not change.
- A rack default picks the normal variant of the first lit tool for a class (rackDefault).
- Chips follow the selected tool. A name never contains a default value.
- 26 open calls are listed in the file for the owner. Today plans use the rack default (owner, 3 Dec 2026).

State facts are dated. Check the repo before you rely on them.

## Related

- [[exercise-variations]]
