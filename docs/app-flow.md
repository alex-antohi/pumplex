# PUMPLEX app flow

> **HISTORY (23 Dec 2026).** This is how the app worked in November 2026. Do not build from it.
> The code and its tests are the truth. What the app does now is in [features.md](features.md).

> **NOTE (1 Dec 2026): this document is version 11. It is from before 1 Dec 2026.**
> The flowchart of 1 Dec 2026 ([screenmap/flowchart.md](../screenmap/flowchart.md)) is newer, but it is history too.
> These places are now wrong:
> - §4.4 and §4.2 (last bullet), "one session per calendar day": a workout is a session (D150).
> - §3 step 4 (Summary) and §2 row 5: the rows have no pencils (D158); LET'S GO!!! needs a plan choice (D147).
> - §1 diagram and §4.2 "Today" and "World scene": no starter moves after the setup; no workout is started by LET'S GO!!! (D147).
> - §4.2 "An empty Today": the COPY A PAST DAY card is removed (D148); an added exercise from HOME does not start a workout (D152).
> - §4.2 "The exercise card": the long press on a forged title is removed; edit from the EDIT sheet (D153). The card shows the last date (D159).
> - §4.2 "CHALK" and "FORGE": CHALK opens with nothing picked and stays on the list after an add (D143, D144, D145); the NEW ITEM! card has no FORGE ANOTHER and closes after 3 seconds (D154).
> - §4.2 and §4.3: FINISH and CANCEL are always visible and ask first; CANCEL deletes the session's sets and XP (D151). There is no WORKOUT DONE tag (D156).
> - §4.3 XP table ("First set of the day", "first 10 sets a day"): the bonuses count by the session (D160).
> - §4.1 and §5: PAST SESSIONS shows one row for each session, under the day it was started (D150).
> - §6 "Restore a backup": after LOAD BACKUP no card from before the load stays (D157).
> - §4.2 "Over the sky": the UNDO chip stays visible next to the set (D155).

Date: 28 November 2026. Status: draft v11 (matches the code, with D50–D54, D84, D93–D110).
Read with [app-brief.md](app-brief.md), [data-schema.md](data-schema.md),
`pumplex.drawio` and [docs/moodboard/](moodboard/README.md).

Status key: **exists** = in the app now. **later** = waits for the design team or the rules table.

## 1. Overview

The app has 3 parts:

1. **One-time upgrade** (only on a phone with old-app data): save a backup file, then turn the old
   sessions into XP and delete the old kg / reps data.
2. **Initial setup** (first launch): character, class, difficulty, starting area.
3. **Play** (any time): open the workout, count the working sets, get XP and levels.

There is no calendar plan, no START TRAINING clock and no I WORKED button.
The user opens the app when they want, like a video game.

The whole app is **one screen**. Views are scenes of that screen. A change of view is a
camera move (zoom in, zoom out or slide), and the one character glides to its new place.
The app never pushes a new route for a view, so it never flashes a blank screen.

```mermaid
flowchart TD
    launch([Open the app]) --> old{Old-app data?}
    old -- yes --> migrate[Upgrade: save backup file first]
    migrate -- saved --> setupDone
    migrate -- NOT NOW / no file --> setupDone
    old -- no --> setupDone{Setup done?}
    setupDone -- no --> char[Character: sliders]
    char --> cls[Class: swipe the card, difficulty slider]
    cls --> area[Starting area: swipe the card, the class picks the default]
    area --> summary[Summary: READY? LET'S GO]
    summary --> work
    setupDone -- yes --> work[Workout = home: the world with the lifter, filter tags, exercise carousel]

    work -- each set --> xp[XP, critical sets, level-up intro card]

    work -. tap the lifter or the level bar .-> lifter[Lifter profile under the minimised workout: last-session tile, lifter editor]
    lifter -. tap the small workout .-> work
    lifter -. BODY, CLASS, DIFFICULTY, AREA .-> edit[The setup screen under the small workout, no BACK / NEXT, saves at once]
    edit -. tap the small workout .-> work
```

## 2. Screens (scenes)

| # | Scene | Status | Purpose |
|---|---|---|---|
| 0 | Upgrade | exists | Only with old-app data. SAVE BACKUP & UPGRADE, or NOT NOW. |
| 1 | Character | exists | WoW-style: the character large in the centre on a pedestal. Sex toggle; sliders HEIGHT (1.50–2.00 m), WEIGHT (50–200 kg) and MUSCLE, with the current height and weight on the right. A lime box marks the head: tap it for skin, hair and facial hair (D45). Changes live. No ⋮ menu button on the first setup. The sprite comes from the 5×5 body atlas. |
| 2 | Class select | exists | One big card (lifter, class name, equipment, loadout, 3 tags, description). Swipe to change the class, both ways, round and round; dots under the card (D46). Under them the DIFFICULTY slider (its 6 stops show as ticks), the mode name on the right (D47). No titles in the view. NEXT: STARTING AREA. |
| 3 | Difficulty | removed | Now the slider on the class step (D47). |
| 4 | Starting area | exists | A swipe card like the class card: the area scene with the lifter in it, the name, the line, what you hit, "YOUR PATH'S HOME" on the default; dots under it (D47). The class picks the default area. |
| 5 | Summary | exists | Class, equipment, difficulty, area. Tap a row to change it. LET'S GO (or SAVE when editing). |
| 6 | Hub | removed | No hub (D49): the app opens on the workout. The level and XP bar is in the PUMPLEX bar there; tap the lifter in the world for the body sliders. |
| 7 | Workout | exists | The home screen (D49). It fills the screen, no card (D75): the world (area scene with the lifter) on top, the Today carousel under it (D79, D82), with the weight strip and the dots row. No targets (D52), no filter tags (D82). Tap the object = +1 set to the exercise shown, hold = −1. Area marks stay in the world. No bottom bar. |
| 8 | Reward | exists | A burst in the world shows the XP of each set (D95). CRITICAL! on a critical set. Freeze-frame intro card for level-ups (D96, D110). No achievement burst (D35). Not a separate screen. |
| 9 | Past sessions | removed | Now the past-sessions card of the lifter profile (D59). |
| 10 | Gear | removed | No gear (D38). |
| 11 | Menu | removed | No ⋮ menu (D59). SAVE BACKUP and LOAD BACKUP are in the lifter profile (D103). |
| 12 | Lifter profile | exists | Tap the lifter (or the level bar) on the workout: the workout shrinks to a square arena tile (D61); beside it the last-session tile; the lifter editor takes the rest, starting on BODY (D62). A tab row BODY / CLASS / AREA sits above the editor (D102). Swipe it up / down or tap a tab; changes save at once (D60). Tap the session tile: the past-sessions list takes the space and the lifter is the tile. Tap the arena tile to go back. |

Removed: the preloader, START TRAINING and its clock, I WORKED / I RESTED and UNDO,
the 7-day pattern, rest days, rest-day stats and the preview pages.
Removed on 22 Nov 2026: the workout tools SWAP, FIRST, SKIP, REMOVE and the ADD card (D32),
the streak and the hub's "This week" card (D34), and the achievements and milestones (D35).

## 3. Initial setup

Show it on the first launch. Later, the lifter card of the lifter profile opens the same screens under
the small workout (D60): BODY the character screen, CLASS and DIFFICULTY the class screen, AREA the area
screen. There they have no BACK / NEXT and every change saves at once. BACK / NEXT exist only in the first setup.

1. **Character.**
   - The body editor is a card (D63) as tall as its content (D64). Pick male or female (the buttons have screen-reader names). Sliders (D45):
     - HEIGHT, 1.50 M to 2.00 M. Only the current value shows, above the slider on the right.
     - WEIGHT, 50 KG to 200 KG. Only the current value shows, the same way. It picks the fat column of the atlas.
     - MUSCLE, with no value and no end labels.
     No hint text: a lime outline box around the head shows it can be tapped.
     The user never types a weight or a height. The values are saved as 0–100 (`height`, `fat`, `muscle`).
   - No random button. No ⋮ menu button (D59).
   - **Tap the head** (inside the lime box): the camera zooms onto the head and the panel shows SKIN (light, deep),
     HAIR (brown, blonde) and FACIAL HAIR (none, beard; both bodies). The DONE button (or a tap on the head,
     or Android back) zooms out. The looks come from `tools/moodboard/looks.mjs`
     (`assets/body/looks/`): skin and hair are recolours of the body atlas, the beard is an overlay.
   - Sprites: the design team's 5×5 body atlas (`assets/body/body_atlas.png`, a copy of
     `docs/moodboard/creator/body_atlas.png`). Fat and muscle each have stops at 0/25/50/75/100,
     per sex. The app shows the nearest cell for in-between values.
   - HEIGHT has five body models (D64), one per slider stop: the body cell loses or repeats pixel rows (chest 19,
     hips 37, shins 48 and 50; −4, −2, 0, +2, +4 rows), the same rows in every layer, so the outfit and the looks
     stay lined up. The pixel size does not change.
2. **Class select and difficulty** (design: `docs/moodboard/README.md` "Class select", D46, D47).
   - No step kicker, title or subtitle in the view: the PUMPLEX bar says "CLASS · STEP 2 OF 4".
   - One big card fills the top (D46): the user's lifter (from step 1), standing on the class info at
     the bottom of the card (D64): only the class name in its colour and the equipment, in big type
     (D76; no loadout, tags or description). No stat table. The
     card's hard shadow takes the class colour. The lifter gets the biggest whole-number scale that
     leaves room for the texts; the texts scroll on a short phone.
   - Swipe the card left for the next class, right for the one before, round and round. Dots under
     the card show the class (each dot has a 48 dp tap box); tap a dot to jump. No class buttons and no freeze-frame card here.
     One class per equipment type.
     Proposed names, kept in `lib/game/content.dart`. The ids are the design ids (D31) and never change:

     | Equipment | Class | Id | Colour |
     |---|---|---|---|
     | No equipment | Scrapper | `scrapper` | orange |
     | Basic home gym | Bargain Bruiser | `bruiser` | sky |
     | Lots of free weights | Plate Paladin | `paladin` | lime |
     | Lots of machines | Cablemancer | `cablemancer` | violet |

   - **Difficulty** (D47, D74, D76): a card above the class card with the mode name on the right, who the mode is for, then the slider (6 stops). The mode name is in
     its rarity colour. No ladder and no freeze-frame card. Names in `lib/game/content.dart`:
     Sofa, Warm-up, Sweat, Pain, Brutal, Nightmare Mode (D28). Ids: `sofa`, `warmup`, `sweat`,
     `pain`, `brutal`, `nightmare`. The numbers per mode are in `lib/game/rules.dart` (XP) and `lib/game/exercises.dart` (levels):

     | Mode | Exercise levels shown (D51) | XP multiplier |
     |---|---|---|
     | Sofa | beginner | 1.0 |
     | Warm-up | beginner | 1.2 |
     | Sweat | beginner, intermediate | 1.4 |
     | Pain | beginner, intermediate | 1.6 |
     | Brutal | all | 1.8 |
     | Nightmare | all | 2.0 |

   - NEXT: STARTING AREA.
   - The preview shows the body the user made in step 1, in the class outfit (D25).
3. **Starting area** (design: `docs/moodboard/README.md` "Starting areas", D47).
   - No titles in the view: the PUMPLEX bar says "STARTING AREA · STEP 3 OF 4".
   - 5 areas. Each area has an object to hit, a set-mark style and a stamp for every 5th set:

     | Area | Id | Object | Set marks | Stamp | Default for |
     |---|---|---|---|---|---|
     | Riptide Shore | `riptide` | treasure chest | shells | PEARL! | — |
     | Gainsgard Keep | `gainsgard` | wall | tally marks | SLASHED! | Plate Paladin |
     | Rustbelt Flats | `rustbelt` | barrel | spray-painted Xs | TAGGED! | Scrapper |
     | Arcade Underpass | `arcade` | punch machine | tickets | COMBO! | Bargain Bruiser |
     | Frostbite Summit | `frostbite` | ice block | flags up a slope | SUMMIT! | Cablemancer |

   - The ids are the design ids (D36). The id is also the design's folder name in
     `assets/areas/`. Old saved ids (`beach`, `castle`, `summit`) migrate once
     ([data-schema.md](data-schema.md) §5.3).
   - The class picks the default area until the user picks one. The user can choose any area.
   - A new area shows on today's workout at once, also after sets (D64). A new class or difficulty changes
     today's workout only before its first set.
   - One swipe card like the class card: the arena fills the card (D63) at the biggest whole-number
     scale for its height (the sides may be cut, never stretched; the sky colour fills any room above)
     with the lifter standing in it; only the name and "YOUR PATH'S HOME" on the default area sit
     at the bottom (D76: no line, no what you hit).
     Swipe both ways, round and round; dots under the card.
   - The scenes are the design team's PNG layers (`assets/areas/<area id>/`). `tools/app/area_art.mjs`
     turns their `anim.json` files into `lib/game/area_art.dart`.
   - NEXT: READY?.
4. **Summary** ("STEP 4 OF 4 · READY?"). Its DIFFICULTY row opens the class step. LET'S GO saves the profile. If old sessions were upgraded, the welcome burst shows their XP.

## 4. Play

### 4.1 Hub (removed) and the lifter profile

There is no hub screen (D49), no bottom bar and no menu (D59). The app opens on the workout (§4.2).

- **Level and XP bar:** in the PUMPLEX bar on the workout. The level title shows right of the PUMPLEX logo (D96). A small arrow on the bar opens the lifter profile. On a phone with one small centre camera hole, the logo and title sit left of the hole and the level sits right of it, in the height of the top inset (D115). On any other phone the bar content stays under the inset, the bar colour fills the inset, and the bar's top padding is 2 dp. The bar has fixed heights: its text grows to 1.3 times at most.
- **Lifter profile** (D59, D62): tap the lifter in the world, or the level bar. The workout and the lifter
  shrink into a square tile at the top left that shows only the arena (D61).
  - Beside it: the **last-session tile** (date, sets, XP). Under them: the **lifter editor**, starting on BODY.
  - **The lifter editor** is the setup screen of one property, without BACK / NEXT (D60): BODY (the character
    screen, in a card), CLASS (the class card with the difficulty slider) or AREA (the area card, with a row of 5 mark colour buttons, D110: NATURAL, and SKY, ORANGE, VIOLET and PINK from levels 5, 10, 15 and 20). A tab row
    BODY / CLASS / AREA sits above it: the shown tab is lit, and a tap jumps to a property (D102). It is also a vertical
    carousel (D63): flick up for the next property, down for the one before, round and round (down from BODY is
    AREA); it reacts to the flick and slides the next one in (D64). The head panel has a DONE button. Every change
    saves at once; a slider saves when it is let go, so each body change is one entry in the history.
  - **SAVE BACKUP and LOAD BACKUP** sit in the free space beside the session tile. They have a quiet look
    (D103). LOAD BACKUP asks first: it replaces the data.
  - **Tap the session tile:** the past-sessions list takes the space (every training day, newest first). A
    tap on a row opens that day in full. A BACK button sits in the free tile space. The lifter becomes a tile
    (class, difficulty, area). Tap the lifter tile to get the editor back.
  - There is no lifter card and no GEAR row (D60, D62).
  - Tap the arena tile to make the workout full screen again.
- **The phone's back button** goes one level up in the lifter profile (D105): the head panel → the editor,
  a past day → the list → the editor, the editor → the workout. On the workout and in the first setup it leaves the app (D60).

### 4.2 Workout

Design: `docs/moodboard/README.md` "Workout screen", with the
owner's rules (the code and its tests).

- The exercises come from free-exercise-db (D50). The app keeps only the common ones (D67, D69), in
  `assets/exercises/exercises.json`. There are no targets (D52).
- **The world** on top: see "World scene" below. It adds sets to the exercise shown under it. The workout
  has no card around it (D75) and no filter tags (D82). The class shows in the lifter's outfit.
- **Today** (D79, D82): one card per exercise variation, for one day. The lifter makes the list; the app
  picks nothing, except the 3 starter moves on the first day (D98). Swipe left or right to change the card,
  round and round. Dots under the card show the Today cards, with no total. Each dot has a 24 x 44 dp tap
  box (D100). The "+ CHALK" button sits at the right end of the dots row. With sets on the card, a set count
  sits at the left end: "n / m SETS", where m is the number of sets of the last day (D111). With no last
  day it says "n SETS".
  The exercise part takes all the room under the world (D116): the card is as tall as that room on every
  card, so nothing jumps.
  - An empty Today shows the COPY A PAST DAY card (it copies the cards of a past day, with no sets) and the
    OPEN CHALK card.
  - A card picked in CHALK that is not in Today shows after the Today cards, with a thin line on top, until
    you swipe away. Its first set adds it. It has no trash and no EDIT button.
- **The exercise card:** the title is the exercise picked (D75). Right of it: a HARD badge when the move is
  above your mode, an EDIT button (a pencil), a trash button and a star button (44 dp each, D100, D112). A
  long-press on the title of a forged move opens FORGE in edit mode (D78). Under the title:
  - the past days of this exercise (D111, D116): one line per day, newest first. The date sits in a fixed
    column, then every set (`19 NOV 102×4 · 72×12`). A move with no values shows its number of sets. A day
    of another variation of the same move shows that variation's name after the sets, only when room is
    left. The card shows as many past days as fit, at most 5, and at least 1. A line scrolls sideways only
    when its sets are longer than the line. With no past day there is no line;
  - under them the tool and the body part · muscle of the exercise, as read-only tags. There are
    no mastery bolts (D121);
  - then the weight strip and the dots row. The card does not move after a set. It scrolls up and down
    only on a short screen.
  - There is no subtitle and no sets line (D74): the sets show in the world. The variation chips are not
    on the card any more (D111). They are in the EDIT sheet.
  - The trash always asks first (D112): REMOVE? with the number of sets and XP that go too, or REMOVE FROM
    TODAY? at 0 sets. KEEP or REMOVE.
- **EDIT sheet** (D112, `lib/views/exercise_edit.dart`): opens from the pencil. It has:
  - the **variation chips** of the move (D55, D57, D106). A tap on a chip picks that exercise and the sheet
    stays open. A chip with no exercise is greyed out; a chip with a thin border also changes another
    modifier. Each group (EQUIPMENT, ANGLE, GRIP and so on) has its own line. The first group's name sits
    above the chips; a later group shows a small name label before its first chip, unless its chips name it
    already. A group wider than a line wraps chip by chip (D106). CHALK result cards use the same chips;
  - MOVE EARLIER and MOVE LATER: they change the order of Today and keep the sheet open (two buttons, no
    drag and drop; each is off at the end of the list);
  - SWAP EXERCISE: it closes the sheet and opens CHALK. The next exercise added there takes the place of
    the card. With sets today, a dialog asks first, like the trash;
  - REMOVE: it closes the sheet and asks, like the trash.
- **Weight strip** (D84, D85, D100, D101, D107, D111): on a weighted move (barbell, dumbbell, kettlebell, cable,
  machine, Smith machine, EZ bar) a strip sits between the card and the dots. It shows from the start.
  Bodyweight, bands, balls and cardio have no strip.
  - Before the first set it sets the coming set (SET 1). After a set it edits the set just done.
  - Weights use the decimal sign of the language (62,5 in Romanian), in the strip, the keypad and the day
    view (D120). The keypad takes both signs.
  - The SET n line holds the label and, to its right, the trail of today's sets (`1 · 72×12`). The trail
    shows from the first set and scrolls sideways. A tap on a pip edits that set. The trail has no row of
    its own, so the strip has the same height with and without sets.
  - The - and + steppers step 2.5 kg or 1 rep. A hold repeats by 5. Each stepper has a 48 x 44 dp tap box
    around a 34 dp button.
  - A tap on a number opens the arcade keypad (digits, and a point for kg). The unit (KG or REPS) shows.
    The value is selected: the first key replaces it, DEL clears it. OK and DEL have dark, readable text.
  - Set k of today starts with the values of set k of the last day (D111). With no such set, it carries the values of the set before. Carried values
    are muted. The hold that takes a set back takes its values too. Weight and reps never change XP.
- **CHALK** (D113, D114; `lib/views/chalk.dart`, `lib/game/chalk.dart`) is the only way to the whole catalog. It
  searches all exercises. The class is a hint, never a filter (D89). "+ CHALK" or the OPEN CHALK card opens it.
  - **Picker.** The lifter stands in the middle with six body tags (SHOULDERS, ARMS, LEGS / CHEST, CORE,
    BACK), the WHOLE BODY words under it (JUMP, CARRY, CARDIO), the GEAR RACK (one pixel icon per tool) and
    OR SAY THE MOVE (the 5 moves of the class, then "+n"). A rack label has one size and two lines (a long
    word has its own two-line text, KETTLE / BELL). The tools of your class and your gear are lit and come
    first. A long-press on a tool adds it to my gear or removes it. A picked word is lime. A word that
    gives no exercise is dimmed but still works.
  - **Results.** A body tag, a tool or a move word opens the results. They slide in (200 ms; no motion with
    reduced motion). The header has ← FILTERS, the picked words with × (a drop that leaves no word opens
    the picker), and the number of cards (1 EXERCISE, N EXERCISES). WHICH MOVE? shows the move words that still match,
    on one line; it is gone once a move word is picked.
  - **Cards.** A card matches when one of its variations has every picked word (D114). The move words
    come from the base name of the card. The card shows all its variations. It has a title, an info line
    (body part, tool, N WAYS) and, under it, a line with the name of the picked variation. The variations
    are the axis chips of the exercise card (grip, angle, tool; one group per line, D117). A card with one
    variation has no chips. The card opens on the variation that is in Today. The order of the
    variations: the ones that match and use your gear first, then the other matches, then the rest.
  - **Button.** ADD TO TODAY adds the selected variation, and CHALK stays open. Then the card shows a
    status line IN TODAY with a check icon and a quiet REMOVE button. A tap on REMOVE takes it out. With
    sets today there is no REMOVE. There is no DO IT and no "+" per variation.
  - **FORGE IT.** With matches, a quiet FORGE IT button ends the list. With no match, an empty slot says
    NO SUCH MOVE. with FORGE IT, and OR DROP ONE says what each drop brings back. FORGE IT opens the FORGE
    card (below).
  - **DONE** at the bottom closes CHALK, clears the words and goes to the first Today card. A SWAP that
    waits ends when CHALK closes with no pick.
- **FORGE** (D83; `lib/views/forge.dart`) makes a move of your own, from the CHALK words. It is a short card
  with MOVE, TOOL and PATTERN slots, a typed move, BODY with its muscles (GUESSED until a tap) and an
  optional nickname on the arcade keyboard. FORGE IT puts the move into Today and selects it. After the
  reveal, FORGE ANOTHER goes back to CHALK and TO TODAY closes on the new card (it clears the CHALK words).
  In edit mode (a long-press on a forged card's title) the bar has SAVE, BACK and MELT (delete; a dialog
  asks first when the move has sets).
- **Accent text** (D119): in the light theme, a bright accent used as text on a light panel takes a darker
  shade of the same hue (contrast 4.5:1 or more). The dark theme does not change.
- **No tools:** no skip. To skip an exercise, swipe past it.
- **World scene:** the area's scene from the design PNG layers, with the lifter and the area's object.
  - TAP THE OBJECT: one working set of the exercise shown in the carousel.
  - HOLD THE OBJECT: take the last set back.
  - Each set plays the object's hit frames and shakes the scene in hard steps (320 ms). A starburst
    says "+n XP" (D95). On every 5th set it shows the area's stamp, with the XP under it.
    The first set of the day says "FIRST SET!". A critical set says "CRITICAL!" (D94).
    A set after the 10th of one exercise shows a grey burst with "+1 SET" and "0 XP".
    There is no CRUSHED (D52).
  - On the first day, Today starts with 3 starter moves of the class, in 3 body parts (D98).
  - The marks stay in the world, in the area's mark style, in groups of five. Once every mark spot is
    used, the marks start again at the first spot in a new colour per lap (sky, orange, violet, pink;
    the first round is all one colour, D75; with a mark colour picked, the first round has that colour and the
    later laps use lime and the other lap colours, D110),
    and the number of sets shows in the top corner of the world (D74).
  - The carousel never moves on by itself.
- **Recap card** (D97): on the first open after a training day, LAST TIME shows the sets and XP of that day. A tap closes it. It closes by itself after 4 seconds. It shows once per training day.
- **Over the sky:** a hint tag. It is the area's tap hint until the card has a set, then HOLD = UNDO (D100). The minimised workout has no hint.
- **Tip:** on the first workout, until the first set, a tag says "Only working sets count".
- No sound (D41).
- Reduced motion: no scene animation.
- The workout is home: Android back leaves the app from here. Tap the lifter for the body sliders.
- Not used from the design board: the I WORKED button, the running clock and "SESSION n"
  (owner decisions D6 and D7, now pinned by tests). There is one session per calendar day (§4.4).

### 4.3 XP and level

The numbers come from [rules.md](rules.md) (draft v1). They are all in `lib/game/rules.dart`.

| Source | XP |
|---|---|
| Working set | 10 × difficulty multiplier (1.0 → 2.0, 6 modes). No targets (D52): only the first 10 sets of one exercise a day count; after that 0. A loaded move pays the full mode rate (D93). |
| Critical set | 8% chance, ×3 (D94). The burst says "CRITICAL!". There is no snackbar. The roll is repeatable (seed: date, exercise, set number). |
| First set of the day | +50. |
| Legacy | 150 for each old-app workout day (beta). |
| Old streak bonus | No new streak XP (D34). The bonus that old sessions had is saved once as `streak` XP events. |
| Old achievements | No new achievement XP (D35). The saved `achievement` XP events stay. |
| Old workouts | Sessions from before D50 lose their exercise lists. Their XP is saved once as a `workout` XP event (D54). |

- Sets and first-set XP are computed from the sessions, so a rule change updates them.
  Legacy XP and the old streak and achievement XP are saved XP events.
- Level curve (Habitica): 25 × L for levels 1–4, 150 at level 5, then
  round((0.25 L² + 10 L + 139.75) / 10) × 10. Level 30 needs 660 (D19: the formula wins).
- A level-up shows the freeze-frame intro card with "LEVEL n". It adds the new title on a title level, or a joke line on the other levels (D96).
- A level gives a level title (D96) and, at levels 5, 10, 15 and 20, a mark colour (D110). There is no gear (D38) and there are no achievements (D35).
- Mastery is removed (D121): there are no bolts on the exercise card.
- Not built yet (later in rules.md): the difficulty climb, character stats,
  bounties, new game+. Embers are part of the streak, so they are gone (D34).
- Each session stores the class, difficulty and area it used, and the exercises with sets, so its XP
  stays the same when the profile changes later (for example, after joining a gym).
- A class, difficulty or area change applies to today's session only if it has no sets yet.
  Otherwise today keeps its own, and the change shows from the next day. The filters go back to
  the new defaults at once.

### 4.4 The session rule (owner's decision: one session per calendar day)

There is no I WORKED button. The calendar day decides:

1. **One session per calendar day.** All set marks (and workout changes) on the same day belong to that day's session.
2. The session **opens** with the first mark or change of the day.
3. A later calendar day starts a new session. (A workout that goes past midnight becomes 2 sessions.)
4. A day with no working sets does not count: no XP, not in the history.

### 4.5 The streak (removed)

- There is no streak, no streak count and no week target (D34, 22 Nov 2026).
- The streak bonus that old sessions earned stays as saved XP ([data-schema.md](data-schema.md) §5.4).

## 5. History

- Training days, newest first: date, sets, time from the first to the last mark, class, area, XP,
  and the sets with a tally per exercise. Today shows first, marked TODAY.
- Days from before D50 show OLD EXERCISE LIST and no exercise lines (D54).
- Old saves (legacy sessions from the old app): date and time, if the old clock was used.
- Shown in the past-sessions list of the lifter profile (D59). A tap on a day opens it in full, with a line per logged set (SET 2 · 32 KG × 5 REPS). Equal sets in a row share one line (SET 1–5 · 32 KG × 5 REPS, D103).

## 6. Special cases

| Case | What the app does |
|---|---|
| First launch with old-app data | The upgrade scene. SAVE BACKUP & UPGRADE opens Android's "Save as". Only if the file is saved: old workout days become legacy sessions with XP, then the old keys are deleted. Cancel or NOT NOW: nothing changes, the scene comes back on the next launch. |
| App closed during a workout | The marks are saved. Open the app the same day to continue. |
| Wrong mark | Hold the area's object in the workout scene. |
| Restore a backup | LOAD BACKUP in the lifter profile (D103). It asks first, then it replaces all game data. Version 7 is the current file. A version-3 file loses its achievements list, and the app works out its old streak XP again. Old version-2 backups go through the same migration (legacy sessions + XP, no profile, so the setup runs again). Old-app keys on the phone are only deleted by the upgrade. Old class and area ids in the file become the design ids. |
| Saved data with old class or area ids | On launch, `speedy`, `rogue`, `warrior` and `mage` become `scrapper`, `bruiser`, `paladin` and `cablemancer` (D31), and `beach`, `castle` and `summit` become `riptide`, `gainsgard` and `frostbite` (D36), one time. The old text is kept first ([data-schema.md](data-schema.md) §5.2, §5.3). |
| First launch after the streak and achievements went (D34, D35) | One time: the old streak bonus of each session is saved as XP. The `achievements_v1` key is deleted. No one loses XP ([data-schema.md](data-schema.md) §5.4). |

## 7. Data

The saved data follows [data-schema.md](data-schema.md). The code is in `lib/game/model.dart`
(choices at the top of the file) and `lib/store.dart`.

| Key | Content |
|---|---|
| `profile_v1` | Profile + character (current values), `schemaVersion`, `createdAt`. |
| `body_history_v1` | Every saved slider change, with its time. |
| `sessions_v3` | Map date → session: class, difficulty, area, first and last mark, legacy, exercise list. |
| `xp_events_v1` | Saved XP events (legacy, and the old streak and achievement XP). |
| `favorites_v1`, `my_gear_v1` | Favorite exercises and my gear. In the backup. |
| `today_v2`, `custom_exercises_v1` | The Today list and the forged moves. The forged moves are in the backup (D78); a backup file with no forged moves keeps the ones on the phone. |
| `workout_card_v1`, `workout_variants_v1`, `recap_seen_v1` | UI state on the phone (the card shown, the variations picked, the recap). Not in the backup. |
| `gear_v1`, `chaos`, `cel`, `sound` | Removed (D38–D41). Deleted on start. |
| `class_ids_v0_backup` | The profile and sessions text from before the class id migration (D31). |
| `area_ids_v0_backup` | The profile and sessions text from before the area id migration (D36). |
| `streak_xp_frozen_v1` | True once the old streak XP is saved as XP events (D34). |

The key `achievements_v1` (achievement id → unlock time) is deleted on start (D35).

The old keys `sessions_v2`, `logs_v2`, `swaps_v2`, `session_started_ms` and `snooze2_*` are
deleted by the one-time upgrade, after its backup file is saved.
