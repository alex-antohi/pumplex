# PUMPLEX features

The full feature list, moved out of the README. Checked against the code on 23 December 2026.
The code and its tests win over this list.

- **Setup:** one screen. Pick the sex, tap the head for the face (skin, hair, facial hair), set the
  HEIGHT (1.50–2.00 m), WEIGHT (50–200 kg) and MUSCLE sliders, swipe to a class (or tap an arrow beside its name), answer
  NEED A PLAN? with YES or NO, then LET'S GO!!!. There is an EN | RO switch in the top bar.
- **Classes:** four classes by equipment: Scrapper (no gear), Bargain Bruiser (basic home gym), Plate
  Paladin (free weights) and Cablemancer (machines). The ids are `scrapper`, `bruiser`, `paladin` and
  `cablemancer`. The character wears the class outfit. The class gear decides which exercises come first.
- **Home is the workout:** the world with the lifter on top, the day's exercises as one list under it.
  There is no start button: the first logged set starts the workout.
- **Set rows:** each row has a number, a WEIGHT box, a REPS box and a check. A tap on the check logs
  the set; a tap on a lit check un-logs it, and its values stay. The boxes open a number keypad.
  + ONE MORE SET adds a row. The rows start with the values of the last workout.
- **Weight and reps** are a log only. They never change the XP. Cardio has no boxes.
- **FINISH** asks SAVE, DISCARD or KEEP GOING. A workout with no new set for 4 hours is saved by itself.
  A workout can run over midnight, and a day can have more than one.
- **Plan:** up to 7 days that repeat. YES in the setup or BUILD A PLAN FOR ME in the Menu makes one from
  the gear. The day squares or a sideways swipe change the day before the first set. Drag the grip (six
  dots) of a day name or an exercise title, or hold the name, to move it or to drop it on the trash. A new workout can start with no plan.
- **CHALK:** the exercise picker. 533 exercises from free-exercise-db and our own list, in one list. Two
  rows of chips filter it: the body part (ALL, six parts, JUMP, CARRY, CARDIO) and the tool. The
  exercises for the class gear come first. With a tool chip lit, a card adds a variation of that tool.
- **FORGE (hidden for the launch):** make an exercise that is not in the list from a move, a tool and a
  pattern, with a nickname. CHALK has no way in now; a forged exercise from a backup still shows.
- **The Buddy:** the lifter says one coach line at a time: the coming set, the next exercise. A tap gives
  tips, last time, the best set and the history of the exercise.
- **XP:** 10 XP for each set, +50 for the first set of a workout, and an 8% chance of a critical set (×3).
  Every set counts. The numbers are in [rules.md](rules.md).
- **Levels:** the level button in the top bar opens the Level menu: the XP, what opens next and the
  whole reward ladder. A level-up shows as a burst over the world and needs no tap. The highest level
  counts: a removed set never closes something that is open.

  | Opens | At level |
  |---|---|
  | 10 titles | 1, 3, 6, 10, 15, 20, 25, 30, 40, 50 |
  | 5 areas | Riptide Shore 1, Gainsgard Keep 8, Rustbelt Flats 13, Arcade Underpass 18, Frostbite Summit 28 |
  | Mark colours | Sky 6, Orange 10, Violet 15, Pink 20 |

- **Areas:** each area is a pixel-art scene with its own object, marks and sounds.
- **Profile:** a sheet with three tabs. LIFTER has the body, face and class; AREA has the areas and mark
  colours; WORKOUTS has the past workouts. Changes save at once.
- **Menu:** BUILD A PLAN FOR ME, LANGUAGE, SOUND, SAVE BACKUP, LOAD BACKUP, CONTACT, PRIVACY POLICY and
  DELETE CHARACTER.
- **Backup:** one file with everything the lifter made. LOAD BACKUP checks the whole file first, then
  asks, then replaces the data. The format is in [data-schema.md](data-schema.md).
- **Offline:** no account and no server. All data stays on the phone.
- **English and Romanian.**
- **Not in the app:** a streak, achievements, gear items, set targets, a difficulty choice, lost XP for rest days.
- **Design art:** Anton and Space Mono fonts (`assets/fonts`, OFL), pixel icons (`assets/icons`), class
  outfits and area scenes.
