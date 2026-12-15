# 05: No limit on plan days

**What to build:** The lifter can have any number of plan days. Nothing says the plan is full (D531).

**Blocked by:** None (can start immediately)

**Status:** ready-for-agent

**Spec:** [SPEC.md](SPEC.md). Mockup: `docs/moodboard/day-strip/index.html`, demo A.

- [ ] The plan keeps all its days: the constructor no longer cuts the list to 7. The saved data does not change (a list of real days).
- [ ] A backup with any number of days loads; the other backup checks (unique day ids) stay. An older app version cuts such a plan to 7 days: accepted (D538).
- [ ] The store's "plan is full" state goes. + NEW WORKOUT and its square always show; PLAN DAY and SAVE AS PLAN DAY always work; the PLAN IS FULL bubble and its en and ro strings go. Find every use with the code graph (`callers`, `affected` on the cap and the full state), not only these.
- [ ] New day ids stay unique for any number of days.
- [ ] Tests: a plan with 12 days keeps 12; + NEW WORKOUT, PLAN DAY and SAVE AS PLAN DAY at 8+ days; no PLAN IS FULL; a 12-day backup loads. Change the tests that use 7 as a limit.
- [ ] Until ticket 06 lands, the day squares may overflow with more than 7 days: note it in Built, do not fix it here.

**Common to every ticket**
- [ ] Tests first (tdd). Flow tests in `test/flows/` by widget key and visible text, at 360 x 780 and 360 x 791 with real insets, EN 1.0 and RO 1.6.
- [ ] The card drag does not change (D518, D519, D522): its tests pass unchanged. Old day tests move to the new behaviour, never weakened.
- [ ] Run only the touched test files (repo CLAUDE.md); `flutter analyze lib test` is clean; `graphify.exe update .` after code changes.
- [ ] New texts in en and ro. No joke, tagline or flavour lines, and no hint text in the rail.
- [ ] Reuse the app's parts: the lift engine (`LiftList`), the trash target and its REMOVE THIS DAY? question, the store's move-day and remove-day changes, `PxIcon`. No look-alikes, no new package (D26).
- [ ] `docs/product-rules.md` stays true; a new decision goes into `docs/decisions.md` and `product-rules.md` in the same commit (ask the main session for the D-number; next free D539 on 15 Dec 2026).
- [ ] Work on branch `lift-feel` (or a branch from it); commit and push it. Never `main`, never the main checkout's branch `mockup/set-logging`. Tick the boxes and write a short "Built" section.
