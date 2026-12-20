# Set rows, one-screen setup, sheets: spec

**Labels:** ready-for-agent
**Status:** written 20 Dec 2026 (part H added the same day), from the owner's list and a grill of 20 questions (owner, 20 Dec 2026).
**Branch:** `claude/confident-albattani-0t5lpi` (this spec and its tickets).
**Reference:** [set-rows-photo.jpg](set-rows-photo.jpg) (owner, 20 Dec 2026) for the set rows.
**Mockup:** none (owner, 20 Dec 2026: no mockup; the photo is the reference).
**Decisions:** no D numbers (the decision log is retired, owner 16 Dec 2026). Each owner call below has "(owner, 20 Dec 2026)".
**Not built yet.**

## Problem Statement

The owner wants a simpler app in seven parts:

1. The set rows are hard to read: one open row with LOG SET (press and hold), done rows in lime, ghost rows
   dashed. The weight of a bodyweight move cannot be typed.
2. The CHALK result cards have variation chips. The owner does not want the lifter to pick a variation.
3. The setup has two screens and a DIFFICULTY slider. The body sits on a card. A 5-second plan message
   comes after LET'S GO!!!. The language is only in the Menu, which setup does not have.
4. A day or a card dropped on the trash comes back into the list while the REMOVE question shows.
5. BUILD A PLAN sits at the end of the Home list.
6. The profile is a full page with BACK, not a sheet like the Menu and the Level menu. BODY and CLASS
   are two tabs, on cards.
7. A sheet closes only with a swipe down, the back button or a tap outside. There is no visible control.

## Solution

### A. Set rows as in the photo (owner, 20 Dec 2026)

- Every set row is always open. There is no "open row" any more. One row, left to right:
  the set number (pink, big), the WEIGHT box, "×", the REPS box, the CHECK button (with the brutal
  shadow). See [set-rows-photo.jpg](set-rows-photo.jpg).
- A row that is not logged shows its planned values in grey (as in the photo). A value that the lifter
  typed shows in bright white.
- Each row keeps its own planned value. A value typed in row 1 does not change rows 2-4 (owner:
  "Each row stays").
- A tap on a box opens the existing arcade keypad (`ArcadeKeypad`, digits only) for that row and that
  value. Keypad only (owner, 17 Dec 2026): no system keyboard, no step buttons.
- A tap on the CHECK logs the set: no hold, no fire. The check fills lime with a dark check mark; the
  numbers turn white (owner: "Lime check, white numbers"). The set sound, haptic, XP and bursts stay
  as on LOG SET now.
- A tap on a lit CHECK un-logs the set (owner: "you just uncheck"). The row keeps the values it had
  (80 × 8 stays 80 × 8, white); only the check goes dark. Its XP goes, the same as a set deleted now.
  A second tap logs it again with the same values. There is no trash and no DONE on a set row.
- The values of a logged set can change: a tap on its box opens the keypad; the set stays logged.
- + ONE MORE SET stays under the rows.
- The weight is always editable (owner: "Bodyweight weight live"). A bodyweight move (push-up,
  pull-up) has a live WEIGHT box: grey "—" until the lifter types extra kg (a vest, a belt).
- Cardio: a row has the set number and the CHECK only, as cardio has no weight and reps now.
- The "next set" (the first row that is not logged) still drives the Buddy line and the hub bar.

### B. CHALK without variation chips (owner, 20 Dec 2026)

- The variation chips go from the CHALK result cards (`ModChips`, `ChipFlow`).
- A card shows its move on the gear's default variation (D492) and adds that one. The lifter does not
  pick a variation (owner: "the lifter doesn't get a variation").
- Search still finds a move by any of its words. The card adds the default variation.
- Exercises already in a plan or in the history keep their variation. FORGE and the plan builder do not
  change.

### C. One setup screen (owner, 20 Dec 2026)

- Setup has ONE screen. The CLASS screen goes. DIFFICULTY goes.
- The screen is full screen on the dot background: no body card, no card shadow. The head editor is
  full screen too.
- The title "Build your character" (`body.title`) goes.
- Top to bottom: the lifter; male / female toggles; EDIT FACE; under the lifter the class name, its gear
  and one dot per class; HEIGHT, WEIGHT, MUSCLE; NEED A PLAN? with YES and NO; LET'S GO!!!.
- A sideways swipe on the lifter changes the class (reuse `SwipeCarousel` and `ClassCardText` of
  `ClassView`). The lit dot is the shown class. A tap on the head still opens the head editor.
- NEED A PLAN? YES / NO: neither is lit at the start. LET'S GO!!! is grey and off until the lifter taps
  one (owner: "Nothing; LET'S GO waits"). YES: LET'S GO!!! builds the first plan, as the plan message's
  YES does now. NO: no plan; the lifter adds exercises as they go.
- The plan message with the 5-second countdown (`askPlan`, `PlanMessage`) goes.
- Language: an EN | RO toggle at the top right of the setup screen, in the top bar (owner: "EN | RO
  toggle"). The lit language is lime. It is the Menu's EN | RO (`_LanguageRow`), moved into one shared
  widget. One tap changes the language at once.
- The top bar's info line in setup ("CHARACTER · STEP 1 OF 2") goes: there are no steps.
- Without DIFFICULTY, a built plan day has 4 exercises, and the plan builder keeps out variations above
  Sweat (owner: "4"; this is Sweat, index 2). `Profile.difficultyId` stays in the data as a field that
  does nothing, so old backups and test fixtures still load.

### D. Stay gone until the answer (owner, 20 Dec 2026)

- A day or an exercise card dropped on the trash stays gone while its question shows (REMOVE THIS DAY?,
  REMOVE <NAME>?).
- KEEP (or a close of the question): the day or card comes back at its old place.
- REMOVE: it is removed, as now.
- A card that needs no question (no sets, not the last of a plan day) goes at once, as now.

### E. BUILD A PLAN FOR ME in the Menu (owner, 20 Dec 2026)

- BUILD A PLAN leaves the end of the Home list.
- The burger Menu has a row BUILD A PLAN FOR ME, in a group of its own, first in the Menu.
- The row is always in the Menu. Before the first set it works; after the first set it is greyed and off.
- With a plan, it asks REPLACE YOUR PLAN? first (the shared question dialog, KEEP / REPLACE).
- With no gear set, the GEAR rack opens first, as now (`buildPlanFromGear`). The rack's button also
  reads BUILD A PLAN FOR ME.

### F. The profile as a sheet, with LIFTER (owner, 20 Dec 2026)

- The profile opens as a bottom sheet with the Menu's component (`showBrutalSheet`), 82% of the screen
  (`kChalkSheetFraction`, owner: "Same as CHALK"). No BACK button.
- It opens from the PROFILE button of the Level menu, and on the AREA tab from an area row, as now.
  The Level menu closes first.
- The tabs: LIFTER | AREA | WORKOUTS (owner). LIFTER joins BODY and CLASS: the same screen as the one
  setup screen, without NEED A PLAN?, LET'S GO!!! and the language toggle. Full, no card. Every change
  saves at once, as now.
- One workout open in full: the tabs stay on top; a tap on WORKOUTS, or the phone's back, shows the list.
- The phone's back: head editor part → whole head → LIFTER; a workout → the list; else the sheet closes.

### G. The arrow-down on every sheet (owner, 20 Dec 2026)

- Every sheet that `showBrutalSheet` opens has an arrow-down icon at its top right: the Menu, the Level
  menu, the profile, the DAY sheet, CHALK, FORGE, the GEAR rack, the day name sheet and the keypad.
- A tap on the arrow closes the sheet, the same as a swipe down (owner: "Closes the sheet").
- A drag that starts on the arrow moves the sheet down, the same as a drag on the sheet (`SheetDrag`).
- The arrow sits in a top strip of the sheet (40 dp high, the arrow's tap target 48 x 40 at the right).
  The strip is a drag handle too. Content never sits under the arrow.

### H. FOCUS without JUMP, CARRY and CARDIO (owner, 20 Dec 2026)

- The FOCUS options are the six body parts only. JUMP, CARRY and CARDIO go from the FOCUS picker
  (CHALK and the plan sheet).
- A saved focus with them loads without them. The plan builder takes no WHOLE BODY word from the focus.
- ADD EXERCISE with no focus keeps the JUMP, CARRY and CARDIO rows; search still finds those moves.

## User Stories

1. As a lifter, I see all the sets of an exercise as rows of weight × reps, with a check at the end.
2. As a lifter, I tap a grey number, type the value on the keypad, and it shows in white.
3. As a lifter, I tap the check and the set is logged: the check is lime, I hear the set sound.
4. As a lifter, I tap a lime check by mistake, tap it again, and my set is back with the same values.
5. As a lifter on push-ups with a vest, I type 10 kg in the weight box.
6. As a lifter, I pick a move in CHALK and add it with one button, with no variation choice.
7. As a new lifter, I make my character on one screen: I swipe the lifter to pick a class, set my body,
   say if I need a plan, and tap LET'S GO!!!.
8. As a new lifter who reads Romanian, I tap RO at the top right before I start.
9. As a lifter, I drop a day on the trash; it stays gone while the question shows; KEEP puts it back.
10. As a lifter, I open the Menu and tap BUILD A PLAN FOR ME; with a plan, the app asks first.
11. As a lifter, I open my profile from the Level menu as a sheet, change my class on LIFTER, and close
    it with the arrow or a swipe down.
12. As a screen-reader user, each set row reads its number, weight, reps and LOGGED or NOT LOGGED; the
    check is a button "Log set" / "Unlog set"; the arrow is a button "Close".
13. With reduced motion, the check, the class swipe and the sheets change at once.

## Implementation Decisions

- Reuse, never look-alikes: `ArcadeKeypad` (keypad), `NumberValue` (boxes, if it can take the photo look;
  else change it, no copy), `PxIcon('check')`, `SwipeCarousel` + `ClassCardText` (class swipe),
  `_LanguageRow`'s toggle (moved into a shared `LanguageToggle`), `showBrutalSheet` / `SheetDrag`
  (sheets), `MenuRow` (the Menu row), `confirmRemove` / `askDialog` (REPLACE YOUR PLAN?),
  `buildPlanFromGear` and `LogStore.buildFreshPlan` (the plan), `LiftList` (the drag to the trash),
  `LifterEditor` / `EditorTabs` (the profile).
- New icon: `PxIcon('down')`, pixel art in the same style and sizes as `next.png` (assets/icons, 2.0x and
  3.0x).
- Store: "uncheck" is `removeSet` that keeps the row's values as the row's planned values (a new store
  call if needed). The per-row planned value (`plannedSetLog`) stops following an untouched row above.
- Difficulty: `store.difficulty` returns 2 (Sweat) for every lifter. `DifficultyCard`, the
  `difficulty.*` texts, `askPlan` / `PlanMessage` and `Scene.classSelect` go.
- The profile state (`_lifter`, `_prop`, `_sessionId`, `_head` in `main.dart`) moves into the sheet.
- No new package.
- New texts (en and ro): NEED A PLAN? (`setup.needPlan`, RO "AI NEVOIE DE UN PLAN?"), BUILD A PLAN FOR ME
  (RO "FĂ-MI UN PLAN"), REPLACE YOUR PLAN? (RO "ÎNLOCUIEȘTI PLANUL?"), REPLACE (RO "ÎNLOCUIEȘTE"),
  LIFTER (RO "PERSONAJ"), and the screen-reader labels of the check and the arrow. YES and NO reuse
  `plan.yes` / `plan.no`. No joke, tagline or flavour lines (owner, 29 Nov 2026).
- CLAUDE.md: the "Work style" lines on set rows (LOG SET, DONE, the trash in the open row) change to the
  check and the uncheck (ticket 01).

## Testing Decisions

- Tests first (tdd). Flow tests by widget key and visible text at 360 x 780 and 360 x 791 with real
  insets, EN 1.0 and RO 1.6.
- Old tests move to the new behaviour or go with the code they test. Never weaken one.
- Run only the touched test files; `flutter analyze lib test` is clean.
- Phone check on both phones (`com.alex.pumplex` only). Both flows where a screen is in both: the first
  setup and the profile's LIFTER.

## Out of Scope

- Removing the `difficultyId` field from the data and the backup.
- A minimized sheet (a bar that opens the sheet again). The arrow closes.
- Units (kg or lb) and a header row over the set rows.
- Moving an exercise to another day.
- New languages.
