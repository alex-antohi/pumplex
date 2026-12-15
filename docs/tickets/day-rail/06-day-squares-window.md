# 06: The day squares window

**What to build:** With more than 7 squares, the day title row shows 7 at a time and keeps the open day's square in view; the day name is never crushed (D532, D537).

**Blocked by:** 05

**Status:** ready-for-agent

**Spec:** [SPEC.md](SPEC.md). Mockup: `docs/moodboard/day-strip/index.html`, demo A.

- [ ] At most 7 squares show at a time; the + square counts as one.
- [ ] The window start is kept as state and set on each page position change by the formula from 01; the window moves only when the open square would leave it, and just enough. It slides with the page, so the fill (D502) and the window move together.
- [ ] A half square shows at each cut edge when not all squares fit (D537).
- [ ] Today's lime outline, the tap on a square (opens that page), the screen-reader labels and the workout rule (a tap does nothing) stay.
- [ ] Flow tests with 12 days: 7 squares; the open square in view for the first, a middle and the last day; the name keeps its width; the half squares.

**Common to every ticket**
- [ ] Tests first (tdd). Flow tests in `test/flows/` by widget key and visible text, at 360 x 780 and 360 x 791 with real insets, EN 1.0 and RO 1.6.
- [ ] The card drag does not change (D518, D519, D522): its tests pass unchanged. Old day tests move to the new behaviour, never weakened.
- [ ] Run only the touched test files (repo CLAUDE.md); `flutter analyze lib test` is clean; `graphify.exe update .` after code changes.
- [ ] New texts in en and ro. No joke, tagline or flavour lines, and no hint text in the rail.
- [ ] Reuse the app's parts: the lift engine (`LiftList`), the trash target and its REMOVE THIS DAY? question, the store's move-day and remove-day changes, `PxIcon`. No look-alikes, no new package (D26).
- [ ] `docs/product-rules.md` stays true; a new decision goes into `docs/decisions.md` and `product-rules.md` in the same commit (ask the main session for the D-number; next free D539 on 15 Dec 2026).
- [ ] Work on branch `lift-feel` (or a branch from it); commit and push it. Never `main`, never the main checkout's branch `mockup/set-logging`. Tick the boxes and write a short "Built" section.
