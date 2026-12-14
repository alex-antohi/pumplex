# 04: Remove the old edit paths

**What to build:** The Home loses SWAP, the variant chips, the pencil and the EDIT sheet; the rules around them change (D483, D487–D493).

**Blocked by:** 01

**Status:** done

**Spec:** [SPEC.md](SPEC.md)

- [x] SWAP, the variant chips, the edit pencil and the EDIT sheet are gone with their code and texts (D487, D488). A forged exercise is still edited in FORGE from CHALK.
- [x] NOT IN THE PLAN is gone (D489).
- [x] One day may hold several variants of one exercise; the same variant once (CHALK shows IN THE DAY). Card titles show the variant's full name (D490).
- [x] The 10-set XP cap is gone: every logged set earns XP (D491).
- [x] CHALK opens each exercise on the gear's default variant (D492).
- [x] CHALK's preview cannot log a set. Old data is fixed once: an old off-plan exercise with sets is added to the end of its plan day; no backup version bump (D493).
- [x] + NEW WORKOUT makes the plan day only on the first CHALK pick; closing CHALK with no pick makes nothing. The same for the first plan day with no plan (D483).
- [x] Until ticket 07, the trash path for an exercise is the screen-reader action and a test hook only; note it in "Built".

**Common to every ticket**
- [x] Tests first (tdd). Flow tests in `test/flows/` by widget key and visible text, at 360 x 780 and 360 x 791 with real insets (top about 36 dp plus a bottom inset), EN 1.0 and RO 1.6.
- [x] Old tests are moved to the new behaviour, never weakened. Run touched test files and each flow file one at a time; `flutter analyze lib test` is clean.
- [x] New texts in en and ro. No joke, tagline or flavour lines. On-screen word REMOVE (D414).
- [x] Reuse: `showChalkSheet`, the DAY sheet, `PxIcon('trash')`, the shared confirm dialog. No new package (D26).
- [x] `docs/product-rules.md` stays true; any new decision goes into `docs/decisions.md` and `product-rules.md` in the same commit (ask the main session for the D-number).
- [x] Tick the boxes, write a short "Built" section, merge into `home-cards` (fetch first, keep both sides' intent), rerun touched tests, push `home-cards`. Never `main`.

## Built

- Removed: SWAP, the variant chips on the card, the edit pencil, the EDIT sheet (`exercise_edit.dart`), NOT IN THE PLAN, the CHALK preview, the 10-set XP cap, `set_capped.wav`, and their texts and tests.
- New: `views/mod_chips.dart` (the CHALK chips), `views/remove_exercise.dart` (`askRemoveExercise`, the D479 question; ticket 07 can reuse it).
- A forged exercise has a pencil on its CHALK card; it opens FORGE (D488).
- **Until ticket 07** the only way to remove an exercise is the screen-reader REMOVE action on the card title. There is no way to move a card on the Home.
- The D493 fix runs on each load of the plan (also after a backup import). A second run changes nothing. No backup version bump.
- Follow-ups, not done here: the CHALK results view for chosen words (`setChalk`) has no way in for the lifter now; `pickVariant` / `variantFor` pick memory has no UI writer; the unused `swap` icon asset stays.
- Ticket 07: a move on LAST TIME must call the view's `_keepCards` so that it makes DAY 1 (D470). The old move test on LAST TIME went with MOVE.
- Fixed on the way: REMOVE of the only card of the only plan day made DAY 1 again from LAST TIME.
