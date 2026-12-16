# Train B screens: report

Branch: `claude/train-b-screens-2a5e4c`

## Built
1. **WEIGHT slider in setup.** `CreateView._bodyPanel` (`lib/views/setup.dart`) shows the same `_BodySlider` WEIGHT in setup and in the profile BODY tab. `bodyStage` panel is now `236 + 64 * k` for both flows, so a bigger text takes room from the lifter, not from the sliders. The new character saves `bodyKg` (and `fat` follows) as before.
2. **EDIT FACE sign.** A lime chip with `PxIcon('edit')` and the text beside the face square (`ValueKey('head-edit')`). It opens the head editor like the square. i18n: `body.editFace` = "EDIT FACE" / "EDITEAZĂ FAȚA" (ro "EDITEAZĂ" is the app's word for edit: `forge.editMove`). Screen reader: `a11y.headOpen` is now "Edit face" / "Editează fața" (button). The chip itself is excluded from semantics (one reader item). It is in the setup and in the profile BODY tab (one widget).
3. **CHALK: no scrollbar.** `ChalkScroll` no longer builds a `Scrollbar`. Scrolling works. The bottom fade stays (it is not a scrollbar). Removed the unused `minThumb` argument.
4. **FORGE: bottom line removed.** The "PICK AN EXERCISE" / "ALEGE UN EXERCIȚIU" line (`forge-need-move`) is gone; key `forge.needMove` removed from en + ro. The pink MOVE slot still shows what is missing.

## Tests
Run one by one, all pass: `setup_test`, `app_test`, `class_screen_test`, `body_slider_steps_test`, `body_card_scale_test`, `chalk_rows_test`, `forge_test`, `semantics_labels_test`, `flows/setup_test`, `flows/profile_test`, `flows/menu_test`. `flutter analyze lib test`: no issues. Full suite not run.
New tests: new character saves weight 200 kg; EDIT FACE sign in en / ro at text 1.0 and 1.6 (on screen, no overflow, semantics label, tap opens head editor); CHALK has no `Scrollbar` and still scrolls. Changed: body_card_scale (panel 236 + 64k for both; setup card = edit card), body_slider_steps (WEIGHT in both flows), flows/setup, setup_test, app_test (WEIGHT present in setup), forge_test (no hint).

## Decision rows (proposed, D700-D709)
- **D700** (replaces the "no WEIGHT" part of D401). Old D401: "The CHARACTER step shows only sex, the head (tap to edit), HEIGHT and MUSCLE. WEIGHT, EN / RO and SOUND show only in the profile BODY tab. Language starts as the phone's language (D68), sound starts on, weight keeps its default." New: The CHARACTER step shows sex, the head, HEIGHT, WEIGHT and MUSCLE (the same sliders as the profile BODY tab). The new character saves the picked weight. EN / RO and SOUND stay in the Menu only (D539). Owner, 16 Dec 2026: "add the weight slider in character creation".
- **D701** An EDIT FACE chip (edit icon + text) sits beside the face square on the BODY card (setup and profile). It opens the head editor. Screen reader: "Edit face, button".
- **D702** CHALK shows no scrollbar. Scrolling and the bottom fade stay.
- **D703** FORGE shows no "PICK AN EXERCISE" line under FORGE IT. (Changes D83: the hint line under the button.)

## product-rules.md lines to change
- L262 `- The CHARACTER step shows sex, the head, HEIGHT and MUSCLE. (D401)` -> `... sex, the head, HEIGHT, WEIGHT and MUSCLE. (D401, D700)`
- L312 `- The weight has no effect in the game. It changes only the look and the body history. (D401)` -> keep, add D700.
- L315 `- EN / RO and SOUND show only in the Menu ...` -> keep.
- L219, L344 cite D401 for sound / language: no change.
- Add: the EDIT FACE chip (D701); CHALK has no scrollbar (D702); FORGE has no PICK AN EXERCISE line (D703). Remove any rule that names the D83 hint line or the CHALK scrollbar (check `grep -n -i "scrollbar\|PICK AN EXERCISE" docs/product-rules.md docs/decisions.md`).

## Phone steps (not run; no adb here)
1. Fresh install, setup CHARACTER at text 1.6: three sliders HEIGHT / WEIGHT / MUSCLE, none clipped, NEXT bar visible, lifter smaller but whole. Drag WEIGHT, then NEXT, LET'S GO. Profile BODY: WEIGHT shows the picked kg.
2. On CHARACTER and on profile BODY: the EDIT FACE chip sits right of the face square, does not touch the lifter or the sex buttons. Tap the chip: the head editor opens. Set ro and look again ("EDITEAZĂ FAȚA", may wrap to 2 lines).
3. CHALK (ADD EXERCISE, a FOCUS filter): no scrollbar on rows and on results; swipe up still scrolls.
4. FORGE (pencil on a CHALK card / new): no text under FORGE IT while no exercise is picked; the MOVE slot is pink.

## Open questions
- The chip color (lime, ink border) and place (right of the face) are my pick; no mockup. Owner may want it elsewhere.
- I kept the bottom fade in CHALK. Remove it too if the owner means "any scroll hint".
