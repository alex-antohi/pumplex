---
title: Flow tests
aliases: [Spec tests]
type: concept
created: 2026-12-13
updated: 2026-12-26
tags: [testing, flutter]
sources: [simplify-lessons, home-list-lessons, rows-setup-sheets-lessons, launch-cut-lessons, no-plan-clutter-lessons]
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
- On the owner's PC, run the files one at a time: the whole folder in one run went out of memory there. A cloud container (4 CPUs, 15 GB) ran 72 test files in one command in 5 minutes (23 Dec 2026).
- Use real phone insets in layout tests: a top inset of about 36 dp and a bottom inset. A scroll bar
  test passed with no insets, but the bar painted nothing on the phone.
- Check 360 x 780 dp and 360 x 791 dp, and Romanian at text scale 1.6.
- Each phone bug gets a failing test first, in test/flows/phone_rN_test.dart (one file per phone round).
- Run each flow file alone again before a merge into main, even if a session ran them in one command.
- When a control moves, grep its visible text in test/, not only its key. In [[rows-setup-sheets]],
  6 old tests looked for BUILD A PLAN on the day list; the full suite found them.
- A test moves with its behaviour: the owner's change moves the test in the same commit.

## Related

- [[no-plan-clutter-lessons]] — a one-off card is empty after FINISH
- [[phone-check]]
- [[simplify-lessons]]
- [[home-list-lessons]]
- [[parallel-build-sessions]]
- [[bug-fix-reports]]
- [[exercise-variations]]
- [[rows-setup-sheets-lessons]]
- [[launch-cut]] — its tests find cards off screen, so the picker list is not lazy
- [[launch-cut-lessons]]
- [[plan-builder-removed-lessons]] — 26 Dec 2026: the auto-built plan removed
