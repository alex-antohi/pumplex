# Fix report: text and accessibility

## The issue

The character creator (setup step 1, and the lifter editor that uses the same view) has one tap target on the lifter's head (`creator-head` in `lib/views/setup.dart`). A tap opens the head looks panel (skin, hair, facial hair). When the panel is open, the same target covers the stage and a tap closes the panel.

The target is a bare `GestureDetector` with no child and no text. TalkBack found it as an action with no name. A blind user heard only "double tap to activate" and could not know that it opens the head looks. D45 says the box shows no hint text. A screen reader label is not visible, so the fix does not change D45.

## How I proved it

New widget test in `test/semantics_labels_test.dart`: "setup: the head tap target has a label, open and closed". It starts the first setup and looks for the semantics label `a11y.headOpen`. Then it taps the head and looks for `a11y.headClose`. The keys test in the same file now also checks that every language has both keys. Before the fix, both tests failed (0 widgets found, keys missing).

## The fix

- `lib/views/setup.dart`: wrap the head `GestureDetector` in `Semantics(button: true, label: ...)`. The label changes with the panel state. No visual or behaviour change.
- `assets/i18n/en.json` and `ro.json`: two new keys.
  - `a11y.headOpen`: "Head looks: skin, hair and facial hair. Opens the panel." / "Aspectul capului: piele, păr și păr facial. Deschide panoul."
  - `a11y.headClose`: "Close the head looks." / "Închide aspectul capului."

## Test results

- `flutter analyze`: no issues.
- `flutter test`: 478 passed, 14 skipped, 0 failed.

## Other things I saw but did not fix

- The arcade keyboard keys in `lib/views/forge.dart` (`ArcadeKeyboard`) are 40 px high and about 32 px wide on a 360 px phone. That is below the 48 dp tap target guide. The text in a key has a fixed 40 px box, so at a large font scale the letter can be cut off. A phone keyboard is often this small, so this needs an owner choice.
- The life-event tap targets in `lib/views/area_life.dart` (`life-<area>-<event>`) have no semantics label. They look like small extras in the world, so I left them.
- The JSON check found no missing Romanian keys and no placeholder mismatch. About 30 texts are the same in both languages (for example "Kettlebell", "CARDIO", "COMBO!"). They look like proper gym words, not misses.
