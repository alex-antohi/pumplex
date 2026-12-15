# 03: The direct rail (5 days or fewer) and 1 day

**What to build:** With 5 plan days or fewer, all days fit in the rail and the spot goes straight to the place under the finger, with no sliding. With 1 day, the day still lifts so the lifter can drop it on the trash.

**Blocked by:** 02

**Status:** ready-for-agent

**Spec:** [SPEC.md](SPEC.md). Mockup: `docs/moodboard/day-strip/index.html`, demo A.

- [ ] 5 days: 5 places of 64 dp. 2 to 4 days: wider places that fill the rail (D529, D533). The held day is one place wide.
- [ ] The spot is the place under the finger, with 8 dp of hysteresis (`railSlots` / the direct rule from 01). No step timer runs in this mode.
- [ ] 1 day: the rail shows only its spot; a drop in the rail changes nothing; the trash works (D529).
- [ ] Flow tests: 1, 2, 4 and 5 days; the hysteresis (a finger on the line does not flip the spot); drop at each end.

**Common to every ticket**
- [ ] Tests first (tdd). Flow tests in `test/flows/` by widget key and visible text, at 360 x 780 and 360 x 791 with real insets, EN 1.0 and RO 1.6.
- [ ] The card drag does not change (D518, D519, D522): its tests pass unchanged. Old day tests move to the new behaviour, never weakened.
- [ ] Run only the touched test files (repo CLAUDE.md); `flutter analyze lib test` is clean; `graphify.exe update .` after code changes.
- [ ] New texts in en and ro. No joke, tagline or flavour lines, and no hint text in the rail.
- [ ] Reuse the app's parts: the lift engine (`LiftList`), the trash target and its REMOVE THIS DAY? question, the store's move-day and remove-day changes, `PxIcon`. No look-alikes, no new package (D26).
- [ ] `docs/product-rules.md` stays true; a new decision goes into `docs/decisions.md` and `product-rules.md` in the same commit (ask the main session for the D-number; next free D539 on 15 Dec 2026).
- [ ] Work on branch `lift-feel` (or a branch from it); commit and push it. Never `main`, never the main checkout's branch `mockup/set-logging`. Tick the boxes and write a short "Built" section.
