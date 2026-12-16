# PUMPLEX

A gym log game: the lifter's own pixel character lives in a small world and lifts with them.

## Language

**Buddy**:
The lifter's own created character, shown in the world, who talks through the **Coach bubble**. On screen it is called the character.
_Avoid_: Avatar, mascot, lifter sprite, lifter or body (for the character)

**Home**:
The one workout scene: the **Buddy** in a fixed scene, and under it the day's exercises as one list that runs to the bottom edge, with no bar. Sets are logged here; there is no separate start.
_Avoid_: Buddy hub, active workout, workout mode, lobby, dashboard

**Session**:
One workout, open from the first logged set to FINISH (save or discard), or to the auto-save after 4 hours with no new set. On screen it is called a workout.
_Avoid_: Workout run, active workout

**Save**:
All the player's own data in one document: profile, body history, workouts, plan, forged exercises, variants and gear. XP is not part of it; XP comes from the sets.
_Avoid_: Store, save file, data (for the whole)

**Backup**:
A copy of the **Save** in a file, made with SAVE BACKUP and read back in full with LOAD BACKUP.
_Avoid_: Export, old data, upgrade file

**Coach bubble**:
The speech bubble over the **Buddy** that shows one coach line at a time.
_Avoid_: Chat, tooltip, speech box

**Dialogue bar**:
The row of buttons at the bottom of the screen through which the lifter answers the **Buddy**. Home has none (D508): LOG SET is a swipe on the **Open set**.
_Avoid_: Toolbar, action bar, menu

**Menu**:
The list of app things (not the character) that opens from the burger icon: language, sound, backup, contact, the privacy policy and DELETE CHARACTER (D580). The **Profile** keeps the character.
_Avoid_: Settings screen, options, drawer (for the whole), Dialogue bar

**Burger**:
The `PxIcon('menu')` at the top left of the top bar on **Home**, before the logo. A tap opens the **Menu** as a bottom sheet (D585, D588).
_Avoid_: Hamburger, menu button, drawer icon

**Exercise card**:
One **Exercise** in the **Home** list, as a card with a border: the title row (name, counter), the set rows and + ONE MORE SET. It can be lifted.
_Avoid_: Card panel, exercise panel

**Open set**:
The one set row in the **Home** list that shows its weight and reps dials. LOG SET logs it; a logged set opened again is edited, not logged.
_Avoid_: Active card, current set, picked card

**Day page**:
One page of the **Home** list that a sideways swipe shows before the first set, in plan order: a **Plan day**, LAST TIME when there is no plan, or + NEW WORKOUT, which makes a new **Plan day**. The page follows the finger. There is no wrap.
_Avoid_: Day row, day tab, ladder

**Day rail**:
The row of narrow **Plan days** in the lower half of the **Home** while a **Day page** is lifted. The lifted day goes into its empty spot.
_Avoid_: Day strip, day row, day shelf

**Day title row**:
The row under the scene with the day name, its progress and the day squares. A tap on the name opens the DAY sheet.
_Avoid_: Sign, day sign, header

**Lift**:
A long press that picks up an **Exercise card** or a **Day page**. The lifter moves it to a new place (a day on the **Day rail**) or drops it on the trash.
_Avoid_: Drag handle, reorder mode

**Log a set**:
To record one finished set with a swipe to the right on the **Open set** (D506). "Done" and FINISH mean only the end of the whole workout (a logged set open for edit closes with DONE, a swipe to the right).
_Avoid_: Done (for a set), complete a set

**Delete a set**:
A swipe to the left on a logged set (D509, D511). A set has no trash icon.
_Avoid_: Remove set button, trash on a set

**Plan**:
All of the lifter's **Plan days**, shown as **Day pages** on the **Home**.
_Avoid_: Program, schedule, split

**Plan day**:
One saved day of the lifter's plan, with its exercises; it stays for later weeks. Changes on its card change it.
_Avoid_: Template, routine, quest (in speech)

**One-off workout**:
A workout repeated from the LAST TIME **Day page**, shown only when the lifter has no **Plan**. It is not a **Plan day** unless the lifter saves it as one.
_Avoid_: Free workout, custom workout, empty workout

**Forge**:
To make the lifter's own exercise, on a page inside CHALK. A forged exercise can be edited or melted.
_Avoid_: Create, custom exercise

**Exercise**:
One movement the lifter logs sets of, such as a bench press. "Move" is only a verb.
_Avoid_: Move (as a noun), movement, lift

**Variant**:
One version of an **Exercise** (for example incline or with dumbbells), picked in CHALK. Each variant is its own card.
_Avoid_: Variation

**Gear**:
The equipment the lifter has, which decides the exercises a plan can use.
_Avoid_: Equipment, tool, loadout

**Mode**:
How hard the lifter's plan is, from Sofa to Nightmare. It shapes the plan, not the XP.
_Avoid_: Difficulty, level (for the mode)

**Critical set**:
A set that by chance gives 3 times the XP, shown with CRITICAL!.
_Avoid_: Crit, lucky set

**Title**:
The name a level gives the lifter, for example Rep Goblin; some title levels also open a **Mark colour**.
_Avoid_: Rank, badge

**Mark colour**:
The colour of the marks the lifter's sets leave in the area scene, picked on the AREA tab.
_Avoid_: Ink (in speech), mark tint

**Profile**:
The lifter's page, opened from the level bar, with the tabs BODY, CLASS, AREA and WORKOUTS.
_Avoid_: Lifter profile, character screen, settings

**Past sessions**:
The saved **Sessions**, newest first and read only, on the WORKOUTS tab of the **Profile**; on screen, PAST WORKOUTS.
_Avoid_: History, log book

**Setup**:
The two first-launch steps, CHARACTER and CLASS (with the **Mode**), that make the lifter and the first **Plan**.
_Avoid_: Onboarding, wizard, character creation
