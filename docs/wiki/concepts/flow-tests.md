---
title: Flow tests
aliases: [Spec tests]
type: concept
created: 2026-12-13
updated: 2026-12-13
tags: [testing, flutter]
sources: [simplify-lessons]
---

# Flow tests

Widget tests in test/flows/ that drive the whole app by widget key and visible text. A test session
writes them from the spec's user stories, not from the code. So they catch places where the code
does not match the decisions.

## Rules

- One file per area: backup, finish, forge, home, plan, profile, setup, xp; helpers in support.dart.
- A test for an unbuilt ticket uses skippedTest(..., skip: 'until ticket NN'). testWidgets takes no
  skip reason. Turn it on when the ticket merges.
- A real failure stays as a test with skip: 'BUG: ...' and a row in BUGS-tests.md.
- Run the files one at a time. The whole folder in one run went out of memory on this PC.
- Use real phone insets in layout tests: a top inset of about 36 dp and a bottom inset. A scroll bar
  test passed with no insets, but the bar painted nothing on the phone.
- Check 360 x 780 dp and 360 x 791 dp, and Romanian at text scale 1.6.

## Related

- [[phone-check]]
- [[simplify-lessons]]
