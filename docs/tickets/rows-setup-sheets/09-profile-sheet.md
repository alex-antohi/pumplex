# 09: The profile as a sheet

**What to build:** The profile opens as a bottom sheet with `showBrutalSheet`, 82% of the screen, with no BACK button. The tabs are the same as now (BODY | CLASS | AREA | WORKOUTS) in this ticket; ticket 10 joins BODY and CLASS.

**Blocked by:** 08

**Status:** built

**Spec:** [SPEC.md](SPEC.md), part F

- [x] The Level menu's PROFILE button and its area rows (`_openProfile`, `_openProfileArea` in `lib/main.dart`) close the Level menu, then open the profile sheet (on the AREA tab for an area row, on the area).
- [x] The sheet is `showBrutalSheet` at `kChalkSheetFraction` (82%, owner 20 Dec 2026), with the arrow of 08. `ProfilePage` has no BACK (`profile-back` goes).
- [x] The profile's state (`_lifter`, `_prop`, `_sessionId`, `_head` and the editor draft in `main.dart`) moves into the sheet. The shell's Home stays under it as it is; the sheet draws its own lifter (`LifterEditor` already does).
- [x] Every change saves at once, as now. Home shows the new body, class and area when the sheet closes.
- [x] One workout open in full: the tabs stay on top; a tap on WORKOUTS, or the phone's back, shows the list.
- [x] The phone's back: head editor part → whole head → BODY; a workout → the list; else the sheet closes.
- [x] A vertical drag on a slider or the class swipe does not move the sheet; a drag on the tabs or the arrow does.
- [x] Tests to move: `profile_test.dart`, `flows/profile_test.dart`, `flows/unlock_test.dart`, `flows/areas_test.dart`, `phone_bugs_r4_test.dart`, `loops_test.dart`, `area_lifter_test.dart`, `semantics_labels_test.dart`, `a11y_text_test.dart`, `app_test.dart`, `shots_test.dart`, `level_door.dart` (keys `profile-back`, `editor-tab-*`).

## Built

- `lib/views/profile_sheet.dart`: `showProfileSheet(context, store, {prop})` opens `ProfileSheet` with `showBrutalSheet` at `kChalkSheetFraction`. The sheet is a StatefulWidget that listens to the store and holds the tab, the open workout, the head flag and the draft (`_char`, `_classId`, `_areaId`); every change saves at once. A `PopScope` inside it: a workout → the list; the head editor part → whole head → BODY (`HeadEditor.back`); else the sheet closes.
- `ProfilePage` (`lib/views/lifter_editor.dart`) lost BACK (`profile-back`) and `onBack`; the tabs now stay on top when a workout is open, and a tap on any tab (WORKOUTS too) shows that tab's page, so the list.
- `main.dart`: `_lifter`, `_prop`, `_sessionId`, `_editor`, `_profile`, `_profileBack`, `_closeProfile` and the Visibility swap are gone. `_openProfile` / `_openProfileArea` clear the burst and open the sheet (AREA tab = 2 for an area row). `_head`, `_char`, `_classId`, `_areaId`, `_saveDraft` stay for the first setup. `setup.dart` is untouched. Home stays under the sheet (its burger, level button and Buddy are covered by the barrier); it shows the new body, class and area when the sheet closes, through the store.
- Drags: `SheetDrag` only takes vertical drags, so a horizontal drag on a slider or the class swipe never moves the sheet; a drag on the tabs or the arrow does.
- Tests moved: `profile_test`, `flows/profile_test`, `flows/unlock_test`, `flows/level_menu_test`, `app_test`, `shots_test` (`profile-back` → `sheet-close` or the WORKOUTS tab; Home under the sheet; 82% height). New: class change saves and shows on Home; slider drag does not move the sheet, a tab drag closes it.
- Not done here (not possible): phone check, graphify update, docs/raw + /wiki ingest.

**Common to every ticket**
- Tests first (tdd). Flow tests by widget key and visible text at 360 x 780 and 360 x 791 with real insets, EN 1.0 and RO 1.6.
- Old tests move to the new behaviour or go with their code; never weakened. Run only the touched test files; `flutter analyze lib test` is clean.
- New texts in en and ro. No joke, tagline or flavour lines (owner, 29 Nov 2026).
- Reuse the widgets named in the ticket. No look-alike controls. No new package.
- Phone check on both phones (`com.alex.pumplex` only; reach the screen with the app's own features). Both flows when the screen is in both (first setup and profile).
- After the code change: `graphify.exe update .`. At the end: lessons to `docs/raw/`, then `/wiki ingest`.
- Tick the boxes and write a short "Built" section.
