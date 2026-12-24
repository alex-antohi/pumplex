---
title: Launch cut lessons
aliases: [Launch cut lessons]
type: source
created: 2026-12-24
updated: 2026-12-24
tags: [launch-cut, lessons]
raw_file: raw/launch-cut-lessons.md
---

# Launch cut lessons

## Source

- **Raw file**: [raw/launch-cut-lessons.md](../../raw/launch-cut-lessons.md)
- **Type**: lessons note of a cloud session
- **Date**: 24 Dec 2026
- **Author**: the Claude session that did the work

## Content

The owner wants to launch a version and said that the app became too complicated. A mockup
(docs/moodboard/launch-cut/launch-cut.html) showed four cuts. The owner kept the body values in the
setup, kept the drag on the Home, and chose the picker with two chip rows.

Built on the branch claude/magical-mccarthy-nnyf5b: arrows in the setup, the new ADD EXERCISE picker,
a grip for the drag, and a plan builder that reads no focus. See [[launch-cut]].

## Key points

- An answer to a design question is not a go-ahead to build. Ask before the build.
- A filter can also be a setting. Before a control goes, find every reader of what it writes, and tell
  the owner the side effects first.
- The picker list is not lazy: tests find cards that are off screen.
- A handle inside a handle needs two gesture recognizers in the lift engine.
- A new pixel icon comes from tools/moodboard/icons.mjs; the app has three copies of the 48 px PNG.

## Data

- The picker code went from 1,381 to 841 lines.
- 36 tests failed after the picker change: 24 from a lazy list, 12 that tested removed parts.
- Open: the phone check and the whole test suite.

## Related

- [[launch-cut]]
- [[exercise-variations]]
- [[flow-tests]]
- [[cloud-session]]
