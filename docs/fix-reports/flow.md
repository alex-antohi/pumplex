# Fix report: app flow

Date: 11 Dec 2026. Branch: `claude/fix-flow-ca391f`.

## The issue

In the first setup (CHARACTER step), tap the head: the camera zooms in and the YOUR HEAD panel opens.
Then press the phone's back button. The app closes. The setup draft is lost, because the profile is
saved only on GO. On the next open the setup starts again from the defaults.

`docs/app-flow.md` §3 step 1 says: "The DONE button (or a tap on the head, or Android back) zooms out."
D105 also treats the head panel as one level under its screen. In the lifter profile this already worked.
In the first setup it did not.

Cause: in `lib/main.dart` the `PopScope` blocked the pop only when the lifter profile was open
(`canPop: !_lifter`). The head panel state (`_head`) was not checked, so the root route popped and
Android closed the app. `_back()` knew about the head panel, but only the on-screen BACK buttons call it.

## How I proved it

New widget test in `test/app_test.dart`:
"first setup: the phone back button closes the head panel, not the app (app-flow §3.1)".
It opens the app with no profile, taps the head, sends a back press (`handlePopRoute`) and checks that
`SystemNavigator.pop` is not called and the panel is closed. A second back press must still leave the
app (D105: back leaves the app on a setup step).

Before the fix the test failed: `SystemNavigator.pop` was called on the first back press.

## The fix

`lib/main.dart`, `build`: `canPop: !_lifter && !_head`. When the pop is blocked, the lifter profile
goes one level up as before (`_profileBack`); else the head panel closes. 4 lines changed.

## Test results

- `flutter analyze`: no issues.
- `flutter test`: 478 passed, 14 skipped, 0 failed (with the new test).

## Other things I saw but did not fix

- Known bug B7 (`screenmap/known-bugs.md`: READY shows the deleted character's class) looks fixed in
  the code: `_deleteCharacter` calls `_resetDraft()` after the wipe, so the draft takes the defaults.
  I did not check it on a phone. The B7 row can go once it is checked.
- `_editing` in `lib/main.dart` is never set to true any more, so all its branches (SAVE on the summary,
  back from CREATE to the workout) are dead code.
- The comment on `_backTo` in `lib/main.dart` says "never out of the app mid-flow". The phone back
  button does leave the app on every setup step (flowchart T1, D105); only the on-screen BACK uses
  `_backTo`. The comment is wrong, the behaviour is as decided.
- `docs/app-flow.md` is still v11 with a long list of known wrong places at the top (D143 and later,
  D185 setup without a plan step). It needs a rewrite to match `screenmap/flowchart.md`.

## Improvements that need an owner decision (not built)

- **Phone back goes one setup step back.** Now the phone back button on CLASS, AREA or READY closes the
  app and the whole setup draft is lost (flowchart T1, D105). The on-screen BACK already goes one step
  back (`_backTo` in `lib/main.dart`). Making the phone back do the same is a few lines, but it changes D105.
- **Keep the setup draft when the app is closed.** A setup closed half-way starts again from the defaults.
  The draft could be saved on the phone (a new UI-state key, not in the backup) and read on the next open.
  It adds a key to `docs/data-schema.md`, so the owner should say yes first.
