---
title: Home list lessons
aliases: [Home as one list]
type: source
created: 2026-12-14
updated: 2026-12-20
tags: [home-list, process, testing]
raw_file: raw/home-list-lessons.md
---

# Home list lessons

## Source

- **Raw file**: [raw/home-list-lessons.md](../../raw/home-list-lessons.md)
- **Type**: effort report by the main Claude session
- **Date**: 14 Dec 2026; merged into main as dbd1a01

## Summary

The owner gave 10 changes to the workout screen. The Home became one list: a fixed scene, one
scrolling list, one open set row, logged sets that edit in place, day pages by swipe, Buddy HISTORY
and button inputs. The design came from owner grilling (D440–D452), a Fable advisor review
(D453–D462) and the owner's own input prototype (D463). The spec and tickets H1–H5 are in
docs/tickets/home-list/.

Five tickets ran as [[parallel-build-sessions]] on the branch home-list. One OPPO tester ran a
[[phone-check]] after each merge, five rounds in all. Each phone bug got a failing test first in
test/flows/phone_rN_test.dart (see [[flow-tests]]). The owner added D464–D472 during the build.

## Key points

- Every phone round found 2–6 real bugs that widget tests missed: text wrap, language change, cut
  shadows, a row out of view, Romanian accents, wrong singular words.
- The tester's open questions became owner decisions (D467, D468, D472).
- The session that knew an area also fixed its later bugs.
- Two sessions fixed the same bug once, because a "skip it" message queued behind a busy turn.
- Sessions picked D-numbers and widened a decision on their own. See [[decision-log]].
- decisions.md became too big for agents, so docs/product-rules.md now lists only the rules in force.

## Data

- Final checks: analyze clean, 16 flow files pass one at a time, full suite 965 pass / 17 skipped.
- Flow test files grew from 8 to 16.
- decisions.md: 345+ rows, 181 KB, at least 133 replaced.

## Related

- [[parallel-build-sessions]] — how the tickets ran
- [[phone-check]] — the OPPO rounds
- [[flow-tests]] — phone bugs as tests
- [[decision-log]] — D-numbers and product-rules.md
- [[simplify-lessons]] — the effort before this one
- [[simplify-effort]]
- [[rows-setup-sheets-lessons]] — a later effort of the same kind
