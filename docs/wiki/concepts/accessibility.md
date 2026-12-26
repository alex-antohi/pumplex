---
title: Accessibility
aliases: [Screen reader, TalkBack]
type: concept
created: 2026-12-24
updated: 2026-12-24
tags: [accessibility, testing]
sources: [accessibility-audit-lessons]
---

# Accessibility

What a new control needs, from the audit of 24 Dec 2026 ([[accessibility-audit-lessons]]).

## Rules

- `Semantics(excludeSemantics: true)` hides the tap of its child. Give it its own `onTap`.
- A button says what it acts on: "Log set 1", "ADD TO TODAY, Squat".
- Never let a screen reader say "—". Use words: "no weight", "empty".
- A swipe needs a second way: a custom action on a control that the screen reader can reach.
- A loop stops when `MediaQuery.disableAnimationsOf` is true.
- A row or key with a fixed height clamps its text to 1.3 times or uses a `FittedBox`.
- Contrast: 4.5:1 for text, 3:1 for the mark of a control.
- The tests are in test/a11y_fixes_test.dart, test/a11y_text_test.dart and test/semantics_labels_test.dart.

## Open

- The owner decides on tap areas smaller than 48 dp: class dots 24 x 22, FORGE chips 27 high, day squares
  28 x 44, letter keys 40 high.
- TalkBack was not tested on a phone. See [[phone-check]].

## Related

- [[tool-on-card-01-lessons]]
