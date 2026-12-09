# PUMPLEX features

The full feature list, moved out of the README. Owner decisions (D-numbers) are in [decisions.md](decisions.md) and win over this list.

- **First launch:** a WoW-style character screen (sex; HEIGHT 1.50–2.00 m,
  WEIGHT 50–200 kg and MUSCLE sliders; tap the head for skin, hair and facial
  hair, D45; sprite from the 5×5 body atlas), class by equipment, difficulty,
  starting area and LET'S GO.
- **Classes:** Scrapper, Bargain Bruiser, Plate Paladin, Cablemancer (ids
  `scrapper`, `bruiser`, `paladin`, `cablemancer`, D31). The character wears
  the class outfit.
- **Difficulty:** 6 modes from the design board (Sofa to Nightmare Mode), a
  slider on the class step (D47). Harder modes give more exercises, sets and XP.
- **Starting areas:** 5 areas from the design board (Riptide Shore, Gainsgard
  Keep, Rustbelt Flats, Arcade Underpass, Frostbite Summit; ids `riptide`,
  `gainsgard`, `rustbelt`, `arcade`, `frostbite`, D36). Each area card
  shows the scene art. The class picks the default area; the user can pick any.
  Picked on a swipe card, like the class (D47).
- **No hub, no bottom bar, no menu** (D49, D59): the app opens on the workout.
  The level and XP bar sits in the PUMPLEX bar. Tap the lifter (or the level
  bar): the workout shrinks into a window at the top left and the lifter
  profile shows under it. Tap the small window to go back. There is no
  streak (D34).
- **Workout** (D48): one card with the world (the area scene with the lifter)
  on top, the filter tags, and an exercise carousel under it: swipe through
  every exercise the filters show, with a star for favorites.
  Tap the object = one working set of the exercise shown, hold = one less;
  the marks stay in the world. The exercises come from free-exercise-db,
  filtered by class, difficulty, body part and favorites (D50–D53). No
  targets (D52). No reps, no kilos, no I WORKED button, no clock.
- **Free-form sessions:** one session per calendar day, no buttons to start
  or stop. The rule is in [docs/app-flow.md](docs/app-flow.md) §4.4.
- **One screen:** the whole app is one screen. Views change with a camera zoom or slide.
- **Setup** has 4 steps (D47): character, class with the difficulty slider (swipe
  one big class card, both ways, round and round, D46), starting area (a swipe
  card too) and the summary. The freeze-frame intro card shows on level-ups.
- **XP** from [docs/rules.md](docs/rules.md): sets × difficulty (no targets,
  the first 10 sets of an exercise a day count), 8% critical sets (x3, D94),
  +50 for the first set of the day. A loaded move pays the full mode rate (D93).
  The burst shows the XP, FIRST SET! on the first set, and a grey burst after
  set 10 (D95). Habitica level curve. A level gives a level title (10 titles up
  to level 50, shown right of the PUMPLEX logo, D96). The level-up card shows
  the new title, or a joke line on the other levels. Levels 5, 10, 15 and 20
  open mark colours (D110).
- **Recap:** a recap card shows LAST TIME on the first open after a training day (D97).
  The first day starts with 3 starter moves in Today (D98).
- **No gear** (D38), **no streak bonus and no achievements** (D34, D35). The XP
  that the streak and achievements gave before stays.
- **Old-app data:** a one-time upgrade saves a backup file first, then
  turns the old sessions into XP and deletes the old kg / reps data.
- **Lifter profile** (D59–D62): the workout shrinks to a square arena tile;
  beside it the last-session tile; the lifter editor (the setup screens,
  without BACK / NEXT) takes the rest: swipe it up / down for BODY, CLASS,
  AREA. Changes save at once. Tap the session tile for the sessions carousel.
  The phone's back button goes one level up in the profile, and leaves the app
  from the workout (D105).
- **Design art:** Anton and Space Mono fonts (`assets/fonts`, OFL), pixel
  icons (`assets/icons`), class outfits and area scenes.
