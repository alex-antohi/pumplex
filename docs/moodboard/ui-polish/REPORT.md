# UI polish pass: audit (before)

Date: 16 Dec 2026. Branch `claude/ui-polish-b91c8c`.
Method: `test/shots_test.dart` with `SHOTS_DIR` (174 shots, 360 x 790 dp,
EN 1.0 / 1.3 / 1.6, RO 1.0 / 1.6). Skills: impeccable (audit, polish) and
ui-polish. No phone was used.

The run gave **no overflow errors** in any config. Romanian at 1.6 fits on
every screen I checked. The look is strong and consistent: one ink border
weight, hard shadows, two fonts (Anton for titles, Space Mono for numbers and
speech). Most of the findings below are small.

Out of scope (progression owns them): the top bar, the level bar, the
profile header and its BACK button.

## Before shots

Each sheet shows the same screen side by side: EN 1.0 and RO 1.6.

| Sheet | Screens |
|---|---|
| ![](before/home-menu.png) | Home LAST TIME (EN, RO 1.6), Menu sheet (EN, RO 1.6) |
| ![](before/workout-rows.png) | Logged rows + FINISH (EN, RO 1.6), open row in a plan day (EN, RO 1.6) |
| ![](before/chalk.png) | CHALK start (EN, RO 1.6), CHALK search result, ADD TO TODAY done (RO 1.6) |
| ![](before/forge-profile.png) | FORGE (EN, RO 1.6), profile BODY tab, AREA tab (RO 1.6) |
| ![](before/setup.png) | Setup step 1 (EN, RO), step 2 class + mode (EN) |
| ![](before/finish-dialog.png) | FINISH THE WORKOUT? (EN, RO 1.6), day result, no-plan FINISH |
| ![](before/day-workouts-plan.png) | Past day, WORKOUTS tab, plan day, no plan |

## Ranked findings

P1 = fix before the next release. P2 = fix in this pass if you agree.
P3 = small.

| # | P | Kind | Where | Finding | Fix |
|---|---|---|---|---|---|
| 1 | P1 | Touch size | `BrutalButton(small: true)`, `lib/pumplex.dart:301` | A small button is about 38-40 dp high: BACK in FORGE, the sex buttons in setup, DISCARD and KEEP GOING in the FINISH dialog, the dialog KEEP / DELETE pair. That is below 48 dp. | Give the small button a 48 dp tap area (an invisible margin around the same visual box). The look does not change. |
| 2 | P1 | Touch size | CHALK word chips, `lib/views/chalk.dart:206` | The GEAR / FOCUS word chips are 40 dp high. | Set the height to 48 dp, or keep 40 dp visual with a 48 dp tap area. |
| 3 | P2 | Touch size | Mod chips on CHALK cards, `lib/views/mod_chips.dart:85` | The gear / load / grip chips are about 31 dp high. D79 fixes the chip area at 5 rows, so a 48 dp chip does not fit. | Make the tap area grow into the gaps between the chips (about 36 dp). The visual chip and the layout stay the same. |
| 4 | P2 | Inconsistent control | FORGE bottom row (EN) | BACK is a small button (about 38 dp) and FORGE IT is a large one (about 52 dp) in the same row. The two bottoms do not line up. | Make BACK the same height as FORGE IT in this row (as setup step 2 already does with BACK / LET'S GO!!!). |
| 5 | P2 | Inconsistent control | Day name sheet `lib/views/day_sheet.dart:87`, `lib/views/set_log.dart:235` | These two sheets use Flutter's `showModalBottomSheet`, not `showBrutalSheet`. Their border, colour and slide timing differ from CHALK and the Menu. | Move both to `showBrutalSheet` (280 ms up, 200 ms down, ink top border). |
| 6 | P2 | Type scale | Past day card, mod-chip group labels (`mono(10.5)`), set detail lines | The smallest text is 10-10.5 sp mono. It is hard to read at the gym. | Raise the 10 / 10.5 sp mono lines to 11 or 12 sp where the layout has room. Check RO 1.6 again. |
| 7 | P3 | Glyph | Day title progress `1/1 ✓`, `lib/views/day_title.dart:48` | Anton has no ✓ glyph. The phone draws it from a system font (a different style); the test shots show a box. | Draw the check with `PxIcon('check')`, as CHALK does in "✓ IN TODAY". |
| 8 | P3 | Test gap | `test/shots_test.dart` | The keypad shot looks for `log-kg-value`, which no longer exists after swipe-log. The shots had no Menu and no RO 1.6 app config. | Menu shot and `dark-ro-x1.6` added in this branch. Fix or remove the keypad step. |

Checked and fine: spacing on the 4 / 8 scale, card alignment, contrast of
ink and chalk white on the night panels, RO overflow, the day squares (under
44 dp on purpose, D475).

## Motion and feedback (your ask)

What the app has now:

- Every button press moves 2-3 dp into its shadow for 90 ms, with a light
  haptic (`Pressable`). Reduced motion turns the movement off.
- Sheets slide up in 280 ms and down in 200 ms (D524).
- The delete and question dialogs use Flutter's default fade.
- No list row, card or menu row has an entry motion.

Each new motion below changes how the app feels, so each one is a proposed
decision. All of them are off with reduced motion (D207, D486), and none
blocks a tap.

| Proposed | What | Detail |
|---|---|---|
| D670 | Press pulse | After a tap is let go, a `BrutalButton` scales to 1.05 and back in 140 ms ("heartbeat"). The press into the shadow stays as it is. |
| D671 | Dialog entry | `askDialog` dialogs drop in from 16 dp above with a fade in 180 ms, and leave with a 120 ms fade. They match the sheet style better than the default fade. |
| D672 | Sheet rows stagger | The rows of the Menu sheet and the CHALK start come in one after the other: each row fades in and moves up 8 dp, 30 ms after the row before it, for 160 ms. |
| D673 | Progress pop | When a set logs, the day title count (`2/5`) scales to 1.15 and back in 160 ms. |
| D674 | Card entry | A new exercise card (ADD TO TODAY, TAP FOR NEW EXERCISE) grows in from 0.95 with a fade in 180 ms. Other cards slide down to make room. |

## Proposed by Mno during the pass (not built here)

| Proposed | What | Detail |
|---|---|---|
| D675 | Show the phone's status bar | The app stops hiding the clock and network bar (`hideSystemBars`, `SystemUiMode.immersiveSticky`, `lib/main.dart:44`). The top bar then sits under the status bar, so the camera hole never covers app content. The navigation bar can stay hidden (`SystemUiMode.manual` with only `SystemUiOverlay.top`). This replaces the camera-strip layout of D115 (logo left of the hole, level right of it) and touches D585, D589. It changes the top bar, which the progression build owns, so it goes to the orchestrator as its own ticket after progression merges. |

The "responsive" part is already good: no overflow at RO 1.6, and the FORGE
and FINISH layouts already move buttons to a new row at large text.

## What I need from you

Tell me which numbers to fix (1-8) and which motion rows to build
(D670-D674). I recommend 1, 2, 4, 5, 7 and D670, D671.
