# Report: swipe-log-07 (the bottom bar goes)

- **Train:** D
- **Branch:** `claude/swipe-log-07-4c7495` (pushed)
- **Checks:** new `test/flows/bar_goes_test.dart` (17) and about 45 touched or related files pass one at a time; `flutter analyze lib test` clean. Whole suite not run.

## Built

- `dialogue_bar.dart`, `BarSet`, the stage front and `stageFrontHeight` removed; layout functions take no `front` (scene height unchanged).
- The list panel runs to the bottom edge; its scroll area ends `inset + 8 dp` above it.
- i18n keys `dialogue.done` and `dialogue.editDone` removed; glossary updated.
- Old tests moved to the swipe or to the bottom edge; `dialogue_bar_test.dart` removed.

## Decision rows

| D | Decision | Date | Source |
|---|---|---|---|
| D636 | **The list ends 8 dp above the bottom inset.** Its background runs to the bottom edge (D515); the last row, FINISH, + ADD EXERCISE and the open set stay clear of the system bar. Refines D508, D515. | 16 Dec 2026 | swipe-log-07 |

product-rules.md: "Home has no bottom bar. The list runs to the bottom edge; its rows end 8 dp above the bottom inset (D508, D515, D636)."

## Phone steps (new character and existing character -> BODY; 360x780 and 360x791)

1. Home: no dark bar, no LOG SET; the list background reaches the screen bottom.
2. Swipe the open set right until the list scrolls: the open set stays above the gesture bar with a gap.
3. Scroll to the end: + ADD EXERCISE and FINISH show whole above the gesture bar.
4. Level up with a swipe: the LEVEL burst does not cover the open set.
5. Long-press a card and a day: the held item can go to the bottom edge (new); check it looks right.

## Feel risks

- The 8 dp gap above the gesture bar may feel too small or too big.
- Rows are clipped above the inset, not drawn under it.
