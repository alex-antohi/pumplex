# 03: The old open-row code goes

**What to build:** Remove the code that 01 left with no user: the open row and its state, LOG SET (hold with fire), DONE and the set trash. No behaviour change.

**Blocked by:** 01, 02

**Status:** not started

**Spec:** [SPEC.md](SPEC.md), part A

- [ ] Remove `LogStrip`, `ActionButton` (if no other user), `HoldLogButton` and `log_hold.dart` (if no other user), `openRowHeight`, and the open-row state in `lib/views/workout.dart` (`_editId`, `_editingOf` and what reads them). Check users with `graphify.exe callers NAME` first.
- [ ] Remove texts with no user (`swipe.done`, `a11y.removeSet`, LOG SET texts) from en and ro.
- [ ] Remove tests of the removed code only; no test of a kept behaviour goes.
- [ ] `flutter analyze lib test` clean; the touched test files pass.

**Common to every ticket**
- Tests first (tdd). Flow tests by widget key and visible text at 360 x 780 and 360 x 791 with real insets, EN 1.0 and RO 1.6.
- Old tests move to the new behaviour or go with their code; never weakened. Run only the touched test files; `flutter analyze lib test` is clean.
- New texts in en and ro. No joke, tagline or flavour lines (owner, 29 Nov 2026).
- Reuse the widgets named in the ticket. No look-alike controls. No new package.
- Phone check on both phones (`com.alex.pumplex` only; reach the screen with the app's own features). Both flows when the screen is in both (first setup and profile).
- After the code change: `graphify.exe update .`. At the end: lessons to `docs/raw/`, then `/wiki ingest`.
- Tick the boxes and write a short "Built" section.
