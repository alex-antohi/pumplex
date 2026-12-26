---
title: Unused code lessons
aliases: [unused icons removed, dead code removed]
type: source
created: 2026-12-26
updated: 2026-12-26
tags: [icons, i18n, cleanup, lessons]
raw_file: raw/unused-code-lessons.md
---

# Unused code lessons

## Source

- **Raw file**: [raw/unused-code-lessons.md](../../raw/unused-code-lessons.md)
- **Type**: lessons by the main Claude session
- **Date**: 26 Dec 2026

## Summary

The owner asked to remove code, texts and icons that nothing uses.

## Key points

- 69 icons are gone. The app keeps 16 icons and the 13 tool icons. Copy an icon from docs/moodboard/icons only when a screen uses it.
- `PxIcon` builds the file name from an id. Check the values that each caller passes, not the file name.
- 24 texts are gone in EN and RO. Some keys are built at run time (`chalk.$key`): check these patterns first.
- ChalkPick, the FORGE pick callback, IconText, IconTapButton, ChipSection and the top bar's info line are gone.
- A removal makes new unused code. Run the search again after each removal.
- Kept: helpers that only tests use, and FORGE, which is hidden on purpose.
- The 111 `axis.*` and `mod.*` texts of the old variation chips are gone too (owner: "Remove them"), with the test lines that asked for them. Exercise names come from the `name.*` and `move.*` texts: keep those.

## Related

- [[clutter-five-lessons]]
