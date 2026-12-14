# 04: Remove the old edit paths

**What to build:** The Home loses SWAP, the variant chips, the pencil and the EDIT sheet; the rules around them change (D483, D487–D493).

**Blocked by:** 01

**Status:** ready-for-agent

**Spec:** [SPEC.md](SPEC.md)

- [ ] SWAP, the variant chips, the edit pencil and the EDIT sheet are gone with their code and texts (D487, D488). A forged exercise is still edited in FORGE from CHALK.
- [ ] NOT IN THE PLAN is gone (D489).
- [ ] One day may hold several variants of one exercise; the same variant once (CHALK shows IN THE DAY). Card titles show the variant's full name (D490).
- [ ] The 10-set XP cap is gone: every logged set earns XP (D491).
- [ ] CHALK opens each exercise on the gear's default variant (D492).
- [ ] CHALK's preview cannot log a set. Old data is fixed once: an old off-plan exercise with sets is added to the end of its plan day; no backup version bump (D493).
- [ ] + NEW WORKOUT makes the plan day only on the first CHALK pick; closing CHALK with no pick makes nothing. The same for the first plan day with no plan (D483).
- [ ] Until ticket 07, the trash path for an exercise is the screen-reader action and a test hook only; note it in "Built".

**Common to every ticket**
- [ ] Tests first (tdd). Flow tests in `test/flows/` by widget key and visible text, at 360 x 780 and 360 x 791 with real insets (top about 36 dp plus a bottom inset), EN 1.0 and RO 1.6.
- [ ] Old tests are moved to the new behaviour, never weakened. Run touched test files and each flow file one at a time; `flutter analyze lib test` is clean.
- [ ] New texts in en and ro. No joke, tagline or flavour lines. On-screen word REMOVE (D414).
- [ ] Reuse: `showChalkSheet`, the DAY sheet, `PxIcon('trash')`, the shared confirm dialog. No new package (D26).
- [ ] `docs/product-rules.md` stays true; any new decision goes into `docs/decisions.md` and `product-rules.md` in the same commit (ask the main session for the D-number).
- [ ] Tick the boxes, write a short "Built" section, merge into `home-cards` (fetch first, keep both sides' intent), rerun touched tests, push `home-cards`. Never `main`.
