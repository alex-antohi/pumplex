---
title: Tool on the card ticket 03 lessons
aliases: [tool memory lessons]
type: source
created: 2026-12-26
updated: 2026-12-26
tags: [add-exercise, tools, lessons]
raw_file: raw/tool-on-card-03-lessons.md
---

# Tool on the card ticket 03 lessons

## Source

- **Raw file**: [raw/tool-on-card-03-lessons.md](../../raw/tool-on-card-03-lessons.md)
- **Type**: lessons by the Claude session of the ticket
- **Date**: 26 Dec 2026

## Summary

The third ticket of the new ADD EXERCISE: a card shows the tool that the lifter used last. The app asks no question about gear.

## Key points

- `ToolMemory` in `lib/game/picker.dart` holds the tool rule and the tools that the lifter left.
- The sheet reads the log, the plan and the open page when it opens and after an add.
- "Logged most" counts workouts, over all cards.
- The other plan days are not padded for missing ids.
- The open page counts with no logged set.
- Not checked: the phone and TalkBack.

## Related

- [[tool-on-card-02-lessons]]
- [[tool-on-card-04-lessons]]
- [[launch-cut]]
- [[exercise-variations]]
