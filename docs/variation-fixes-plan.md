# Variation fixes: the core problem and the rules

Date: 3 Dec 2026. Status: **rules reviewed; the owner answered all 9 questions on 3 Dec 2026; not built.**
Source: the owner's list of issues, 4 audits of all 147 cards (564 variants), a data-model review and a coach review.

## The owner's examples

- One-Arm Bench Press makes no sense.
- Shoulder Press opens on Band (or Kettlebell).
- Shoulder Press shows "Setup: Standard / Plate-Loaded".
- "Position: Standard": what is standard?
- Setup = Towel: delete it.
- "Angle" on Bicep Curl.
- Barbell Shoulder Press becomes "Military Press".

## The core problem

The model has no idea of a **normal version**. Every variant is "the base plus some modifiers", and "no modifier" carries all the meaning. This one gap causes all 7 examples:

1. **The default is an accident.** The app sorts by fewest modifiers, then by shortest name (`lib/game/exercises.dart:216`). "Band Shoulder Press" wins because it is short. 14 cards open on Bands, 16 on Cable.
2. **"No value" hides a real value.** Every axis shows the same global label, "Standard" (`exercises.dart:131`). On Shoulder Press, "no position" means Standing for a barbell and Seated for a machine. The chip cannot say which.
3. **Gear details sit next to lift choices.** `setup` holds Plate-Loaded, Towel, Ab Wheel, Trap Bar, Leg Press, Captain's Chair, and the cardio machines. A lifter chooses an angle or a grip. A lifter does not choose "plate-loaded".
4. **The grid allows everything that a `not` rule does not stop.** A person must think of every bad mix. Nothing says "a barbell has no one-arm version", so One-Arm Smith Upright Row and One-Arm Barbell T-Bar Row exist.
5. **Old database names win over composed names.** A frozen id keeps its old name. So the barbell press is "Standing Military Press", and we also see "Palms-In", "Underhand", "Supinated", "One-Legged", "Alternate", "DB".

## The rules (conceptual fixes)

### R1. Each card has a normal version per tool, and the CHALK rack picks the tool

**Owner's choice (3 Dec 2026): the default follows the CHALK rack, not the class gear.**

- Each card names its **normal variant for each tool**. Example: Shoulder Press + Dumbbell = Seated Dumbbell Shoulder Press.
- Each card also ranks its tools, most typical first (the coach's order). Example: Shoulder Press = Barbell, Dumbbell, Machine, Smith, Cable, Kettlebell, Bands.
- The default = the normal variant of the **first card tool that is lit in the CHALK rack** (`litTools`: class gear + Bodyweight + the user's adds - the user's removes, `lib/game/chalk.dart:208`).
- The card's rank decides, not the rack order. Example: a Paladin has Barbell and EZ Bar lit; Bicep Curl ranks EZ Bar first, so it opens on EZ Bar Curl.
- If no card tool is lit, use the card's first tool (the global normal version, for example Barbell for Deadlift).
- Pick order on a card (`variantFor`, `lib/store.dart:691`): the variant picked last > a favorite > the one used today > **the rack default**. The rack default replaces only the last step (`g.variants.first` today). A rack change never moves a card that has a pick.
- Rings: always last in a card's rank (D90 step 2: a ring lift is the bodyweight lift made harder).
- Bodyweight is always lit. So rank it honestly: where the bodyweight version is the typical one (Dip, Pull-Up, Crunch, Push-Up), it is first, for every class.
- The sort "fewest modifiers, shortest name" stays only to order the chips. It never picks the default.
- Bands is near the end of most rankings, so it is the default only when nothing better is lit.

### R2. No "Standard" chip: every axis says its real value

- Each tool states the real default value of each axis it uses. Examples: position Standing (barbell press), Seated (machine press); hand Overhand (pull-up); attach Straight Bar (pushdown); type Forward (lunge).
- The chip shows that word, never "Standard".
- If an axis has only one value for the selected tool, hide it.

### R3. Only lift choices become chips; gear details do not

- Lift choices: angle, grip width, grip (hand), stance, arms/legs (side), position, type, attachment.
- Gear details are never chips:
  - **Plate-Loaded**: merge into Machine (Chest Press, Shoulder Press).
  - **Towel**: delete all 5 (Bicep Curl, Leg Curl, Row, Dead Hang, Towel Triceps Extension card). Old ids become aliases.
  - **Ab Wheel, Trap Bar, Leg Press, Captain's Chair**: each becomes a tool value or a named type, or merges into its plain lift.
  - **Cardio machines**: the machine is the type. The `setup` copy goes.
- **Bands and Chains** (owner's choice, 3 Dec 2026): keep them on Barbell Bench Press, Squat and Deadlift as values of the **Load** chip: Plain / Bands / Chains. The separate `bands` and `chains` axes go. Load already holds Weighted and Band Assisted on other cards. The default word is "Plain", never "Standard" (R2). The ids stay frozen.

### R4. Each tool lists its axes; a short list of impossible mixes is checked by the build

*Changed after the pre-apply review: a global whitelist would delete real lifts (Seated Lateral Raise, Lying Leg Curl, Wide-Grip Push-Up, Feet-Elevated Ring Row).*

- Each card + tool lists the axes it allows (CARDS already does this). An axis the tool does not list cannot appear.
- The build also fails on these impossible mixes, on every card:
  - One Arm / Alternating on Barbell, Smith Machine or EZ Bar (a T-bar/landmine row is the one exception, see the owner questions).
  - Angle on a lift with no bench and no body tilt.
  - Grip width on Dumbbell, Kettlebell or single-handle Cable.
- This replaces "think of every `not`".

### R5. A bench on a curl is a position, not an angle

- Curls (Bicep, Hammer) get position values: **Standing, Seated, Incline Bench**. The angle axis goes from all curls.

### R6. Names always come from the parts; old names become search words

- Name = tool + non-default values + base. "Barbell Shoulder Press", never "Military Press".
- An id stays frozen. Its name does not. The old name goes into search words.
- One word for one meaning: Neutral Grip (not Palms-In, Hammer Grip), Reverse Grip (not Underhand, Supinated), Overhand Grip (not Pronated), One Leg (not Single-Leg, One-Legged), Alternating (not Alternate), Dumbbell (not DB).

### R7. One exercise, one row: merge duplicates

- **Stiff-Legged Deadlift -> Romanian Deadlift** (owner's choice, 3 Dec 2026). Barbell, Dumbbell and Smith Machine Stiff-Legged become aliases of the same-tool RDL. The `type` axis leaves the RDL card. Saved sets and favorites still find the old ids. "Stiff-Legged" becomes a search word.
- **Split Squat card -> Lunge card** (owner's choice, 3 Dec 2026). One card, "Lunge", rank 16.
  - Type: Forward (default), Reverse, Walking, Lateral, Static (the split squat), Bulgarian.
  - Tools: Bodyweight, Dumbbell, Barbell, and Smith Machine (Static and Bulgarian only, as today).
  - About 19 variants, under the cap of 30.
  - Names: "Dumbbell Static Lunge" is not a gym name. Keep "Split Squat" and "Bulgarian Split Squat" as the composed words for Static and Bulgarian (a name rule per value, like `name.move.<base>.<value>`).
  - Old database ids stay. Old grid ids (`split squat|...`) become aliases of the new `lunge|...` ids. The old card key `move:split squat` must still find the card (favorites, Today).
- Plate-Loaded Chest/Shoulder Press -> Machine (see R3).
- Captain's Chair Knee Raise -> Hanging Knee Raise.
- Kneeling Barbell Ab Rollout -> Barbell Ab Rollout (it is always kneeling).
- Head-Supported Rear Delt Raise -> Incline Dumbbell Reverse Fly.
- T-Bar Row with Handle: one T-bar row with an attachment chip, or merge.
- Machine Lat Pulldown vs Cable Lat Pulldown: one station; keep one.
- Alternating vs One-Arm Kettlebell Floor Press: check, then merge or keep.

### R8. A variant lives on the card of its own lift

- Long Jump: Lateral Bound goes to its own card or a drill card.
- Jump Squat: Star Jump, Rocket Jump, Tuck Jump, Box Jump go to a jump card (D90 already folds jumps).
- Nordic Curl: Glute-Ham Raise is a different lift.
- Skullcrusher: "Bodyweight Triceps Extension" is not a skullcrusher.
- Concentration Curl: Seated Close-Grip Barbell version is not a concentration curl.
- Rear Delt Row: Bodyweight version is an inverted row.
- Leg Press: Smith Machine Leg Press is not a leg press.

### R9. The `type` axis holds only ways of doing the lift

- "Low" (Crossover) is a pulley height: it goes to attachment or position.
- "Knee Raise" (Step-Up) stays only if the coach agrees it is a real variant.
- Each card names the word for "no type" (R2).

## Nonsense list (delete, or keep with a reason)

| Variant | Why |
|---|---|
| One-Arm Smith Machine Upright Row | A Smith bar cannot go one-arm. |
| ~~One-Arm Barbell T-Bar Row~~ | **Kept** (owner, Q9): the Meadows row, the one R4 exception. |
| All 5 Towel variants | The owner's call. |
| Barbell Side Bend | Side load on the spine. |
| Standing Dumbbell Concentration Curl | A concentration curl is seated. |
| Smith Machine Leg Press | Not a leg press. |
| ~~One-Arm (Incline) Dumbbell Bench Press~~ | **Owner's choice (3 Dec 2026): keep it.** It is a real dumbbell variant. R4 still forbids One Arm on Barbell and Smith bench. |

## Defaults by class (coach's view, top 25 cards)

This table shows the result of R1 for each class with its plain rack (no adds or removes). Use it to check the per-card tool ranking. Scrapper / Bruiser / Paladin / Cablemancer. "-" = no card tool is lit, so the card's first tool is used.

| Card | Scrapper | Bruiser | Paladin | Cablemancer |
|---|---|---|---|---|
| Bench Press | - | Dumbbell | Barbell | Smith |
| Squat | Bodyweight | Dumbbell (goblet) | Barbell | Smith |
| Shoulder Press | - | Seated Dumbbell | Standing Barbell | Machine |
| Push-Up | Push-Up | Push-Up | Push-Up | Push-Up |
| Bicep Curl | - | Dumbbell | EZ Bar | Cable |
| Bent-Over Row | - | Dumbbell | Barbell | - |
| Romanian Deadlift | One-Leg (bodyweight) | Dumbbell | Barbell | Smith |
| Pull-Up | Pull-Up | Pull-Up | Pull-Up | Assisted Machine |
| Deadlift | - | Kettlebell | Barbell | Smith/Machine |
| Lat Pulldown | - | - | - | Cable |
| Crunch | Crunch | Ball | Crunch | Machine |
| Calf Raise | Standing | Standing Dumbbell | Standing Barbell | Standing Machine |
| Fly | - | Dumbbell | Dumbbell | Cable |
| Lunge | Lunge | Dumbbell | Barbell | - |
| Lateral Raise | - | Dumbbell | Dumbbell | Cable |
| Dip | Dip | Dip | Dip | Machine |
| Triceps Pushdown | - | Band | - | Cable |
| Leg Curl | - | Ball | - | Lying Machine |
| Skullcrusher | - | Dumbbell | EZ Bar | Cable |
| Reverse Curl / Shrug / Face Pull / Upright Row / Hack Squat / Hip Abduction / Ab Rollout | Today these open on Cable, Band or Barbell. Global defaults should be EZ Bar / Barbell / Cable / Barbell / Machine / Machine / Ab Wheel. | | | |

## Questions for the owner

1. ~~Class or rack?~~ **Decided: the CHALK rack** (see R1).
2. ~~Bands and Chains~~ **Decided: keep them as a Load chip** (see R3).
3. ~~Stiff-Legged vs Romanian~~ **Decided: merge into Romanian Deadlift** (see R7).
4. ~~One-Arm Dumbbell Bench Press~~ **Decided: keep it** (see the nonsense list).
5. ~~Lunge vs Split Squat~~ **Decided: one card, Lunge** (see R7).

All 5 questions are answered. The pre-apply review added questions 6-9 (see below).

## Pre-apply review (3 Dec 2026)

4 agents wrote the to-be version of all 147 cards on paper (`docs/variation-fixes-draft.md`). 1 critic checked the plan against the code. 3 reviewers searched the draft for odd results and for differences between the 4 parts. The mechanical checks passed: no "Standard", no banned words, no one-arm bar lift, one NORMAL per tool. The findings below settle the rest.

### Settled by the lead (editorial and technical)

**S1. The default words.** One list for every card. A card may use its own word only where the list says "per card".

| Axis | Default word |
|---|---|
| angle | Flat |
| side | Two Arms / Two Legs |
| width | Medium Grip |
| hand | Overhand Grip (per card where the lift is not overhand, e.g. Neutral Grip on Seated Cable Row) |
| stance | Shoulder Width |
| load | Plain |
| position | per card + tool (Standing, Seated, Lying, Kneeling) |
| type | per card (Forward on Lunge, Conventional on Deadlift, Regular elsewhere) |
| attach | per card (Straight Bar, Rope ...) |

**S2. The name grammar.**
- Order: [side] [position or angle] [width] [hand] [tool] [attach] [type] base. Example: "One-Arm Standing Neutral-Grip Dumbbell Shoulder Press".
- A default value is never in the name ("Dumbbell Shoulder Press", not "Seated Dumbbell Shoulder Press").
- The tool word shows only when the card has 2 or more tools ("Leg Extension", "Good Morning").
- In names, a modifier before a noun takes a hyphen: One-Arm, One-Leg, Close-Grip, Reverse-Grip, Band-Assisted. Axis values (chip text) have no hyphen.
- No word twice: "One-Leg Leg Extension" becomes "One-Leg Extension"; "Close-Grip Reverse-Grip Lat Pulldown" becomes "Close Reverse-Grip Lat Pulldown".
- A gym word may replace a composed word, per card + value: Static -> "Split Squat", Bulgarian -> "Bulgarian Split Squat", angle Decline on rows -> "Feet-Elevated", Wide Stance on Dumbbell Squat -> "Sumo", hand Reverse on Wrist Curl -> "Reverse" (palms down).
- Ball: the tool is one (D90), but the name says the real ball: "Medicine Ball" on throws and twists, "Exercise Ball" on stability lifts.

**S3. Data stays compatible.**
- In the data, the default stays empty (null). Only the chip label changes, per card + tool. Ids do not change.
- Bands/Chains: old ids stay as they are. The UI shows the old `bands`/`chains` values on the Load chip.
- A removed row becomes an alias of the closest kept row. A row with no close target (Towel Bicep Curl, Towel Triceps Extension card) is deleted; its saved sets go to the card's normal variant.
- An old card key (`move:split squat`) needs a key alias, because aliases today work only on exercise ids.
- A merged row takes the score of the kept row. The HARD badge may change for old sets. That is accepted.
- Every new or changed name needs its Romanian form; the build already fails without it (D90). Old names (en and ro) become search words.

**S4. Card fixes from the review.**
- Rank Bodyweight first on Dip, Pull-Up and Crunch (R1).
- Deadlift ranks Dumbbell before Kettlebell.
- Bench Press EZ Bar: its only row is Close-Grip, so EZ Bar's width default is Close Grip there (name: "EZ Bar Bench Press").
- Triceps Kickback: the normal is One-Arm Dumbbell Kickback.
- Front Squat Kettlebell: the normal is the goblet hold, not Double Kettlebell. "Double" is a count, not a chip.
- Pull-Up: "Negative" leaves Load; it becomes a type (tempo). Load "Plain" goes from Pull-Up.
- Skullcrusher: the 2 one-arm "Triceps Extension" rows: check whether they are lying or overhead, then put them on the right card.
- Kneeling High Pulley Row: Kneeling is the only position, so the name drops it ("High Pulley Row").
- Running Drill and Cardio Machine are collection cards: their type holds drills or machines. R9 does not apply to them.
- Fast Skipping -> "Skipping"; Carioca Quick Step -> "Carioca"; Calf Raise on a Dumbbell -> see the owner questions.
- Trap Bar: a type on the Deadlift card ("Trap Bar Deadlift"). Bench Dip: a type on Dip. Ab Wheel: a type on Bodyweight Ab Rollout, and its normal ("Ab Wheel Rollout"). Leg Press Calf Raise: a type on Machine Calf Raise.

### Questions for the owner (from the review)

6. ~~Homeless variants~~ **Decided (3 Dec 2026): make both cards.**
   - New **Jump** card (Bodyweight, pattern plyo): type Box Jump (normal), Star Jump, Rocket Jump, Tuck Jump, Lateral Bound. They leave Jump Squat and Long Jump.
   - New **Glute-Ham Raise** card (pattern hinge, Bodyweight, on a GHD): it leaves Nordic Curl.
   - Old ids stay; only `base` changes. Rank, pattern and score come from the moved rows. Both cards need en and ro names and search words. Check the D90 rule "the 14 jump cards fold into about 4" still holds.
7. ~~More duplicates~~ **Decided (3 Dec 2026): merge all 5.** What each merge does (from today's cards):
   - **Hip Thrust / Glute Bridge:** Bodyweight Hip Thrust -> alias of Glute Bridge; Single-Leg Hip Thrust -> alias of One-Leg Glute Bridge. Hip Thrust keeps Barbell (normal) and Dumbbell: on a bench, it is a different lift from the floor bridge.
   - **Crossover -> Fly:** the Crossover card goes. Cable Crossover -> alias of Cable Fly. Low Cable Crossover (low to high) -> alias of Incline Cable Fly. One-Arm Cable Crossover -> One-Arm Cable Fly (Fly gets One Arm on Cable). Band Crossover -> Band Fly (Fly gets the Bands tool).
   - **Reverse Fly:** Incline Dumbbell Reverse Fly (a grid row) -> alias of Lying Dumbbell Reverse Fly (the real row; chest on the bench). Head-Supported Rear Delt Raise now points to Lying too.
   - **Swing:** the Dumbbell Swing card goes into the Kettlebell Swing card. The card is renamed **Swing**: Kettlebell (normal, ranked first), Dumbbell. Old key `move:kettlebell swing` needs a key alias (S3).
   - **Calf Raise on a Dumbbell:** the card goes. It is an alias of Standing Dumbbell Calf Raise.
8. ~~Odd tools~~ **Decided (3 Dec 2026): delete all 3.** Saved sets keep working through aliases:
   - Cable Deadlift -> alias of Pull-Through (the cable hinge).
   - Machine Deadlift -> alias of Barbell Deadlift.
   - Inverted Bicep Curl -> alias of Reverse-Grip Inverted Row (the same body position, palms up).
   - Result: Deadlift keeps Barbell, Dumbbell, Kettlebell (+ Trap Bar type, Load chip). Bicep Curl has no Bodyweight row left, so a Scrapper or a Cablemancer without cable opens on the card's first tool (EZ Bar). A Cablemancer opens Deadlift on Barbell (no lit tool).
9. ~~One-Arm T-Bar Row~~ **Decided (3 Dec 2026): keep it as the one exception** to "no one-arm on a barbell" (R4). Name: "One-Arm T-Bar Row"; search words: Meadows Row, landmine row. The build check lists this one id as allowed.

All owner questions (1-9) are answered. Next step: apply the rules to every card in the generator.

## Build notes (critic round 2, 3 Dec 2026)

Second round: plan vs code (Sonnet), draft vs plan (Haiku), lifter's check (Sonnet). These notes win over the sections above where they differ.

**B1. New mechanisms the build must add** (the code cannot express the plan without them):
- Per card + tool: a **tool rank** and one **normal** variant (data from CARDS, written to the app data). Per card + tool + axis: the **default word** (en + ro).
- **One shared helper** for the rack default, used at all 4 places that use `variants.first` today: `lib/store.dart` `variantFor` (~:702), favorites (~:671), Today plans (~:996), `lib/game/chalk.dart` (~:1370). It skips made-up variants.
- `chipVariant`: when the tool changes, a value equal to the new tool's default maps to null (and back). Example: Barbell "Seated" -> Dumbbell, where Seated is the default. Otherwise it makes a made-up copy of the normal.
- **Card-key aliases** (`move:split squat` -> `move:lunge`, `move:kettlebell swing` -> `move:swing`, `move:crossover` -> `move:fly`, removed one-variant cards -> their target). `_picked` and favorites remap old keys on load.
- `groupKeyOf` resolves `movedMoves` targets through `resolveId` (`lib/game/exercises.dart` ~:258).
- Tool-qualified gym names (`name.move.<base>.<tool>.<value>`), for S2 words that apply to one tool only (Sumo on Dumbbell Squat).

**B2. Ids.** A grid id is built from `base`. Every grid row that moves card (Lunge, Swing, Jump, Glute-Ham Raise, Fly) gets a new id; each old grid id becomes a `GRID_ALIAS` entry. Check that no new id collides with an old one. Database row ids never change. **No alias chains:** every alias points straight to a kept row (`checkFrozen` refuses A -> alias). Remove the `movedMoves` entry `move:glute-ham raise` (the new card takes that key).

**B3. Contradictions settled.**
- Head-Supported Rear Delt Raise -> Lying Dumbbell Reverse Fly (Q7 wins over R7).
- Cable Crossover -> **Decline Cable Fly** (high to low), not Cable Fly. Low Cable Crossover -> Incline Cable Fly.
- Inverted Bicep Curl -> **Dumbbell Bicep Curl** (an arm lift keeps an arm target; this replaces the target in Q8).
- Towel rows (static alias targets): Towel Bicep Curl -> Dumbbell Bicep Curl; Towel Leg Curl -> Exercise Ball Leg Curl; Towel Row -> Inverted Row; Towel Dead Hang -> Dead Hang; Towel Triceps Extension -> Bench Dip.
- R7 leftovers: Alternating and One-Arm Kettlebell Floor Press stay as two (different lifts); T-Bar Row handle becomes an attachment chip; Machine Lat Pulldown -> alias of Cable Lat Pulldown.
- Ab Wheel, Trap Bar: types (S4 wins over R3).
- The class default table above is **stale**. The build writes a new table from the rules into its report; check that one, not the old one.
- No lit tool on a card: the card opens on its first ranked tool (the most typical version). The D89 mark already shows "not your gear".

**B4. Words (from the lifter's check; these replace S1/S2 where they differ).**
- side default: **Both Arms / Both Legs**.
- load default: **Straight Weight** on Bench, Squat, Deadlift (with Bands, Chains); **Bodyweight** on Pull-Up and Dip (with Weighted, Band-Assisted).
- type default: the card's own word if it names one (Forward, Conventional); else the base name (Push-Up, Deadlift). No "Regular", no "Static".
- Lunge type values: Forward, Reverse, Walking, Lateral, **Split Squat**, **Bulgarian Split Squat**. Smith Machine's normal on Lunge is Split Squat.
- Name order: [position or angle] [side] [width] [hand] [tool] [attach] [type] base ("Standing One-Arm Neutral-Grip Dumbbell Shoulder Press").
- EZ Bar Bench Press keeps "Close-Grip" in its name (gym word).
- Search words: Back Squat (Barbell Squat), Air Squat and Bodyweight Squat (Squat), Meadows Row (One-Arm T-Bar Row), Stiff-Legged Deadlift (RDL), Split Squat (Lunge).

**B5. Tests that must change** (they encode today's rows): `test/variations_test.dart` legacy name stems (~:46-64) and grid ids (~:152, 199-207); `test/app_test.dart` ~:453-542 (Trap Bar setup, Towel rows, bands/chains axes, Dip count and axes, movedMoves keys); `test/exercise_alias_test.dart`. Change a test only where the plan changed the behaviour, and say which decision.

**B6. Counts.** Cards: 147 - 5 (Crossover, Dumbbell Swing, Calf Raise on a Dumbbell, Split Squat, Towel Triceps Extension) + 2 (Jump, Glute-Ham Raise) = **144**. Jump cards become 5 (Jump Squat, Jumping Lunge, Long Jump, Running Drill, Jump); D90 said "about 4"; the owner chose the new card (Q6). Cap 30 per card holds (Lunge about 19). Plate-Loaded merges must not collide with existing Machine rows.

## Where to fix

In the generator rules (`tools/exercise_variants.mjs` CARDS/GRID) and the axis labels in `lib/game/exercises.dart`. Do not edit the JSON by hand: every run makes the grid rows again. Ids stay frozen (D90); removed rows become aliases.

## Raw audit notes

The 4 per-card audits came from cheap agents. Some of their "GAP" notes were wrong (Front Squat, Arnold Press, Side Plank and Sumo Deadlift are cards already). Check each card against the rules above. Do not copy the audit lines.
