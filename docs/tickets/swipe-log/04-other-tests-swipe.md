# 04: Other tests log by swipe

**What to build:** The tests outside the flow folder log sets by a swipe too. Behaviour does not change; only the tests move. Runs beside ticket 03 (different files).

**Blocked by:** 02

**Status:** ready-for-agent

**Spec:** [SPEC.md](SPEC.md)

- [ ] Each test file outside `test/flows/` that logs through the bar key moves to a swipe on the open set (about 22 files). A small shared helper for them is fine.
- [ ] Taps of the bar key for DONE stay until ticket 05; tests of the bar widget itself stay until ticket 07.
- [ ] The bursts test that checks the LEVEL card against LOG SET also checks it against the open set (D411).
- [ ] Every touched file passes.

**Common to every ticket**
- [ ] Tests first (tdd). Flow tests in `test/flows/` by widget key and visible text, at 360 x 780 and 360 x 791 with real insets (top about 36 dp plus a bottom inset), EN 1.0 and RO 1.6.
- [ ] Old tests are moved to the new behaviour, never weakened. Run touched test files and each flow file one at a time; `flutter analyze lib test` is clean.
- [ ] New texts in en and ro. No joke, tagline or flavour lines (owner, 29 Nov 2026).
- [ ] Reuse the existing handlers: the LOG SET path, DONE and the set delete in the workout screen. No new package (D26). No `Dismissible` (it commits on a fling).
- [ ] `docs/product-rules.md` stays true; any new decision goes into `docs/decisions.md` and `product-rules.md` in the same commit (ask the main session for the D-number).
- [ ] Tick the boxes, write a short "Built" section, merge into `swipe-log` (fetch first, keep both sides' intent), rerun touched tests, push `swipe-log`. Never `main`.
