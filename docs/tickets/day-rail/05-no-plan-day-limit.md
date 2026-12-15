# 05: No limit on plan days

**What to build:** The lifter can have any number of plan days. Nothing says the plan is full (D531).

**Blocked by:** None (can start immediately)

**Status:** built

**Spec:** [SPEC.md](SPEC.md). Mockup: `docs/moodboard/day-strip/index.html`, demo A.

- [x] The plan keeps all its days: the constructor no longer cuts the list to 7. The saved data does not change (a list of real days).
- [x] A backup with any number of days loads; the other backup checks (unique day ids) stay. An older app version cuts such a plan to 7 days: accepted (D538).
- [x] The store's "plan is full" state goes. + NEW WORKOUT and its square always show; PLAN DAY and SAVE AS PLAN DAY always work; the PLAN IS FULL bubble and its en and ro strings go. Find every use with the code graph (`callers`, `affected` on the cap and the full state), not only these.
- [x] New day ids stay unique for any number of days.
- [x] Tests: a plan with 12 days keeps 12; + NEW WORKOUT, PLAN DAY and SAVE AS PLAN DAY at 8+ days; no PLAN IS FULL; a 12-day backup loads. Change the tests that use 7 as a limit.
- [x] Until ticket 06 lands, the day squares may overflow with more than 7 days: note it in Built, do not fix it here.

**Common to every ticket**
- [ ] Tests first (tdd). Flow tests in `test/flows/` by widget key and visible text, at 360 x 780 and 360 x 791 with real insets, EN 1.0 and RO 1.6.
- [ ] The card drag does not change (D518, D519, D522): its tests pass unchanged. Old day tests move to the new behaviour, never weakened.
- [ ] Run only the touched test files (repo CLAUDE.md); `flutter analyze lib test` is clean; `graphify.exe update .` after code changes.
- [ ] New texts in en and ro. No joke, tagline or flavour lines, and no hint text in the rail.
- [ ] Reuse the app's parts: the lift engine (`LiftList`), the trash target and its REMOVE THIS DAY? question, the store's move-day and remove-day changes, `PxIcon`. No look-alikes, no new package (D26).
- [ ] `docs/product-rules.md` stays true; a new decision goes into `docs/decisions.md` and `product-rules.md` in the same commit (ask the main session for the D-number; next free D539 on 15 Dec 2026).
- [ ] Work on branch `lift-feel` (or a branch from it); commit and push it. Never `main`, never the main checkout's branch `mockup/set-logging`. Tick the boxes and write a short "Built" section.

## Built

- `maxPlanDays` and the store's `planFull` are gone. `Plan` keeps every day; `readBackup` still checks unique day ids only. `freshPlanDayId` already finds a free id at any size (tested at 12 and 13).
- Every use changed: `addPlanDayWith`, `saveTodayAsDay`, `daySquares` (the + square always shows), the DAY sheet's SAVE AS PLAN DAY, `DayEndBlock.newOff`, and the PLAN IS FULL bubble (`_sayFull`, `buddy.hub.planFull` in en and ro).
- Tests: a 12-day plan, 12 saves, 13 adds, a 12-day backup and a duplicate-id backup; flows at 8 days for + NEW WORKOUT (opens CHALK, no PLAN IS FULL).
- Known, for ticket 06: with 7 or more days plus the + square the day squares overflow the row (24 px at 8 days), the + square can sit off screen and cover the DAY button. The 8-day flow tests ignore the overflow error and swipe to + NEW WORKOUT; SAVE AS PLAN DAY at 8+ days is covered at store level (12 saves). Move that flow to 8+ days when 06 lands.
