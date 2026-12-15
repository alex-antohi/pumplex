# Home cards: emulator re-test (15 Dec 2026)

## Set-up

- Emulator `Medium_Phone_API_36.1` only (emulator-5554, 1080 x 2400, density 420). No real phone was touched.
- Build: `home-cards` at 7ffcd9d8, x64 release APK, started with `--ez enable-impeller false`.
- Fresh data (app data cleared). A 5-day plan (later 7 days); days 1 and 2 trained, today moved to day 3, then more sets.
- EN at font 1.0, then RO at font 1.6 (set back to 1.0 at the end). No Flutter error in logcat.
- Screenshots: `docs/moodboard/home-cards/emu2/`.

## Bugs

### B5. The TODAY button hides the progress (0/n) too early (ticket 09, low) - FIXED (dc57a2fe, 15 Dec)

Fix: the row measures the name and the progress (`DayTitleRow._block`); the progress goes only when both do not fit the width the name has. No square count. Test: `other_days_test` (real fonts).

- **Steps:** EN, font 1.0, a 5-day plan. Open any day that is not today.
- **Expected:** Ticket 09 says progress goes away only with 6 or 7 squares.
- **Seen:** With 5 squares and the TODAY button the day name has a lot of free room (name ends at x 145 of 440), but "0/3" is not shown. On today's page (no button) it is shown.
- **Screenshot:** `21-startbounce.png`.
- **Area:** 09.

### B6. The trash covers the XP counter and the profile arrow while you lift (ticket 07 and 08, low) - FIXED (dc57a2fe, 15 Dec)

Fix: `lift-trash-place` sits at the top right of the part of the scene in view (the scene is cut above the view, so its top was in the header). Test: `lift_exercise_test`.

- **Steps:** Long press an exercise title or the day name, and hold.
- **Expected:** The trash does not hide part of the header.
- **Seen:** The trash (top right, 6 dp in) sits over the header row: it hides "NN/NNN XP", the end of the level bar and the profile arrow. It does not touch the bubble. The drop on it works.
- **Screenshots:** `22-lift-mid.png` (exercise), `25-lift-day-mid.png` (day).
- **Area:** 07 and 08 (the place of `lift-trash-place`).

### B2. (re-check) The bubble hides the arcade counter - FIXED (dc57a2fe, 15 Dec) (ticket 02, medium)

Fix: in the arcade the bubble starts 6 dp under the counter (`bubbleTop` in `workout.dart`); other areas keep top 54. Test: `scene_window_test` (EN and RO 1.6, 360 x 780 and 791). A tall bubble can still cover the machine body; the counter stays whole. The trash place (lift only) can cover the counter for the moment of a lift.

- **Steps:** Profile, AREA, Arcade Underpass. Back to Home. Log sets.
- **Seen:** The bubble (top at 336 px) covers the PUNCH-O-TRON counter every time. Only the top of the sign shows; the digits ("03" in the semantic tree) cannot be read. A 4 or 5 line bubble also covers the machine. The "SWOLE GAINZ" sign shows only "OLE" or "OLF".
- **Screenshots:** `31-arcade-home.png`, `32-arcade-logged.png`, `34-buddy-4.png`.
- **Area:** 02.

## Re-checked: fixed

- **B1 HISTORY too small: fixed.** A 13-set line ("Last time: 8 reps, 8 reps, ...") wraps at full size on 5 lines and fits the bubble (`34-buddy-4.png`). RO 1.6 lines also full size. I did not make a line long enough to need the ellipsis (13 sets did not).
- **B3 title out of view after DISCARD: fixed.** After DISCARD the list starts at the top and the title SQUAT shows.
- **B4 tail of a tall bubble: fixed.** In RO 1.6 the 4-line result bubble has its tail on the Buddy side, at head height (`46-ro-after-save.png`).

## Checked and fine

- **Scene (02):** 250 dp window, Buddy and floor in view, bubble beside the Buddy in EN 1.0 and RO 1.6. Result bubble stays on other day pages (same as the first report).
- **Title row and cards (05):** name, progress, squares (on = dark, today = green outline), violet bordered cards with hard shadow, 12 dp gap. DAY sheet shows only the name. Progress turns lime with a check when all exercises have a set.
- **Day swipe (06):** a slow swipe follows the finger and the title names slide (`10-swipe-mid.png`); a short swipe falls back to the same day (`11-swipe-end.png`); a flick moves one page. Order is plan order, then + NEW WORKOUT. Both ends stop (bounce at the ends not seen on a still, only no wrap). With 5 days and today on day 3, swipe right shows day 2 then day 1 and stops there.
- **Lift an exercise (07):** reorder works, list scrolls to the open row; the trash with no logged set and more cards left asks nothing (D479); the only exercise of a day asks "REMOVE SQUAT? DAY 3 GOES TOO." with KEEP and REMOVE (`28-only-ex-q.png`).
- **Lift a day (08):** the lifted page and the shrunk row (`25-lift-day-mid.png`); drop moved the day and the names took their new places; a drop on the trash asks REMOVE THIS DAY? (`26-day-trash-q.png`); KEEP leaves it.
- **Greyed days and TODAY (09):** other days at 60%, still usable (sets were logged on a non-today page); TODAY/AZI shows only when needed; it returns to today; hidden in a workout. At 7 days in RO 1.6 the name "PICIOARE MARE" is smaller but readable and not clipped (`44-ro-16-longname.png`, `42-ro-16-7days.png`).
- **Workout:** LOG SET, + ONE MORE SET (13 sets), FINISH (SAVE, DISCARD, KEEP GOING), result bubble and next day.

## Not tested

- LAST TIME exercise lift and the "only exercise of LAST TIME" rule; the 85% / 60% row sizes (not measured); lift of a day inside a workout (lift should be off; not tried).
- The bounce at the ends as motion; reduced motion (D486); TalkBack actions.
- The ellipsis of a very long HISTORY line (needs more than 13 sets); the other 4 areas; 360 x 791 dp; Impeller.
- Day names longer than about 14 letters at 7 days in RO 1.6.

## Re-check of the fixes (15 Dec 2026, build 86289bb1, emulator only)

x64 release, Impeller off. EN 1.0 and RO 1.6 (font set back to 1.0 at the end). Shots: `emu2/fix-*.png`.

- **B2 counter in Arcade: FIXED.** The counter ("00", "01") is readable with a 1 line bubble (`fix-b5-en-7days.png`), a 2 line tip (`fix-b6-en-lift-day.png` behind the lift; `fix-b2-en-buddy-2.png`), the 3 line result bubble (`fix-b2-en-result.png`), the HISTORY bubble with 8 lines and ellipsis cuts (`fix-b2-en-history-5.png`) and the 5 line RO 1.6 result bubble (`fix-b5-ro16-7days.png`). The bubble now starts at 431 px (36 dp lower). The tall bubble ends at 814 px, above the scene bottom (850), is not cut, and stays right of the Buddy. It covers the machine below the counter; the digits stay free. Long HISTORY lines are cut with an ellipsis per entry (D495).
- **B5 progress: FIXED.** With the TODAY/AZI button the progress shows when there is room: EN 1.0 at 7 days (`fix-b5-en-7days.png`), at 3 days (`fix-b5-en-3days.png`), RO 1.6 at 7 days ("PICIOARE MARE 0/1", `fix-b5-ro16-7days.png`), at 5 and 3 days ("ZIUA 5, 0/1", "ZIUA 3, 0/1" in the accessibility tree; `fix-b5-ro16-5days.png`, `fix-b5-ro16-3days.png`). The names stay readable. The EN 5-day case is the same code path as the 7 and 3 day cases (not shot).
- **B6 trash: FIXED.** The trash is now at the top right of the scene in view. In a lift of a card (`fix-b6-en-lift-card.png`) and of a day (`fix-b6-en-lift-day.png`) the XP text, the level bar and the profile arrow stay free. In Arcade the trash covers the counter during a lift: it sits over the PUNCH-O-TRON sign and the right part of the counter (the digits show as a cut "0"), the bubble is free. It goes away at the drop. Drop on the trash still asks (REMOVE THIS DAY?) and removes.
- **New, not a bug:** a day lift in a workout does nothing (lift off after the first set), a card lift still works in a workout.
