# 07: Phone check on the OPPO

**What to build:** The owner tries the new day drag and a long plan on the OPPO.

**Blocked by:** 04, 06

**Status:** ready-for-agent

**Spec:** [SPEC.md](SPEC.md). Mockup: `docs/moodboard/day-strip/index.html`, demo A.

- [ ] Build the arm64 release with the upload key from `lift-feel` (repo CLAUDE.md: the OPPO `LRV4L7TSW8T4BECU` runs a release build with TEST data; next build number 2013 or higher). Install with `adb install -r`; never uninstall or clear data; never touch `com.alex.gym_app` or `com.alex.gym_app.anca`.
- [ ] With adb `input motionevent` and screencaps: lift a day with 7 days and with 4 days, show the rail, the held day and the dimmed title row; add days past 7 and show the squares window. A Sonnet agent reads the screenshots and reports in text.
- [ ] Feel cannot be judged from screenshots: say so, and ask the owner to try the drag.
- [ ] If the phone is locked, stop and tell the owner (never type the PIN).

**Common to every ticket**
- [ ] Tests first (tdd). Flow tests in `test/flows/` by widget key and visible text, at 360 x 780 and 360 x 791 with real insets, EN 1.0 and RO 1.6.
- [ ] The card drag does not change (D518, D519, D522): its tests pass unchanged. Old day tests move to the new behaviour, never weakened.
- [ ] Run only the touched test files (repo CLAUDE.md); `flutter analyze lib test` is clean; `graphify.exe update .` after code changes.
- [ ] New texts in en and ro. No joke, tagline or flavour lines, and no hint text in the rail.
- [ ] Reuse the app's parts: the lift engine (`LiftList`), the trash target and its REMOVE THIS DAY? question, the store's move-day and remove-day changes, `PxIcon`. No look-alikes, no new package (D26).
- [ ] `docs/product-rules.md` stays true; a new decision goes into `docs/decisions.md` and `product-rules.md` in the same commit (ask the main session for the D-number; next free D539 on 15 Dec 2026).
- [ ] Work on branch `lift-feel` (or a branch from it); commit and push it. Never `main`, never the main checkout's branch `mockup/set-logging`. Tick the boxes and write a short "Built" section.
