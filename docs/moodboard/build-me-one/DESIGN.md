# BUILD ME ONE and MAKE ME ANOTHER: design after the debate (4 Dec 2026)

A proposal only. Nothing is built, and no decision is added yet. The owner answers section 6, then the plan is updated.

- The owner's request: [debate/BRIEF.md](debate/BRIEF.md).
- The debate: three Fable advisors (UX designer, strength coach, rules keeper), two rounds: [debate/](debate/).
- Mockups (current, sections 9-11): [05-plan-cards.html](05-plan-cards.html) (YOUR PLAN with the GEAR and FOCUS cards, DAY n names), [06-add-exercise-rows.html](06-add-exercise-rows.html) (the grouped ADD EXERCISE rows) and [07-home-and-day-names.html](07-home-and-day-names.html) (HOME with MAKE A PLAN, the day-name keyboard). Older: [03-plan-strip.html](03-plan-strip.html) and [04-build-and-suggest.html](04-build-and-suggest.html) (section 8), [01-setup-build.html](01-setup-build.html) and [02-make-another.html](02-make-another.html) (section 2). All built on [kit.css](kit.css) (the real app colours, fonts and controls).

## 1. What the advisors agree on

1. **The builder is the main fault, not the missing questions.** Small days cut the pattern list early. Today a Scrapper on Sofa gets 4 HARD moves out of 6, and some days have no core or no pull. Fix the builder first. It needs no UI (section 3).
2. **One BUILD panel at the top of the EDIT PLAN sheet.** BUILD ME ONE in the setup and MAKE ME ANOTHER later use the same panel on the same sheet. The user builds the plan on the real plan screen, and so learns that screen. The setup stays at 4 steps.
3. **No days-per-week question.** The plan stays a cycle with no weekdays (as now).
4. **Only three inputs:** gear, focus and difficulty. Goal, experience, session time and injuries are left out: with no targets (D52), they would not change the plan.
5. **MAKE ME ANOTHER replaces the whole plan.** It asks the shared confirm first (KEEP / REPLACE). It is off while a workout is open. Past sessions and XP do not change. NEXT UP starts at DAY 1.
6. **Focus adds moves. It does not change the split.** There are no B days.

## 2. The flow

### In the setup (BUILD ME ONE)
1. READY (step 4): the user taps **BUILD ME ONE**, as now.
2. The EDIT PLAN sheet opens with the BUILD panel open on top:
   - **MY GEAR:** the CHALK gear rack, lit from the class and "my gear". A tap lights or puts out a tool, and saves "my gear".
   - **FOCUS:** the six body tags (CHALK). Pick up to 2. None picked = a balanced plan.
   - One fixed line: **NO WEEKDAYS. TRAIN AS OFTEN AS YOU CAN.** (the owner's words; see question 2).
   - **BUILD.**
   - There is no difficulty row here: the user picked it in step 2.
3. BUILD fills the days. The panel folds into one summary line (GEAR · FOCUS · MODE) with a **MAKE ME ANOTHER** chip. DAY 1 is open, so the user sees its moves with the real controls (arrows, EDIT, trash, ADD EXERCISE, ADD DAY).
4. **DONE**, then **LET'S GO!!!**

The shortest path is 4 taps (3 today). If the user closes the sheet with no BUILD, the default plan is built, as now (D141).

### Later (MAKE ME ANOTHER)
1. EDIT PLAN: a **MAKE ME ANOTHER** chip sits next to PASTE MY LIST. With no days in the plan, the chip says **BUILD ME ONE**.
2. A tap opens the same panel, with the last FOCUS and the current gear filled in, plus a **DIFFICULTY** row (the setup's six-rung control, on the current mode).
3. **BUILD** → if the plan has days, the confirm dialog: **REPLACE YOUR PLAN? ALL DAYS GO.** KEEP / REPLACE.
4. The new plan shows, with DAY 1 open.

## 3. The builder rules (coach, checked over the real data)

The coach ran these rules in a node copy of `lib/game/plan.dart` over `exercises.json`, for 4 classes × 6 modes. They still need a test in the Dart code.

- **A. Pick a move that is not HARD.** For each pattern, take the most common move whose variant is not HARD for the mode.
- **B. Else one step HARD, never more.** If there is none, take the first move with a score of at most mode + 2. If there is none of those either, leave the slot out.
- **C. New list heads,** so a 3-move day is legs + 2 of push, pull and core:
  - Full B: hinge, vpull, flex, vpush, single…
  - Lower: squat, hinge, single, antiext, calves…
  - Result: every class and mode gets legs, push, pull and core in each cycle, and no day is short.
- **Focus.** First all the base days are built. Then each day gets +1 move from a focus body part (the two parts take turns). The base loses no move. Sofa days then have 4 moves (see question 4).
- **MAKE ME ANOTHER, same answers.** Avoid the moves of the current plan, but:
  - keep the first move of each day (the first 2 from Sweat on);
  - take a new move only if it is still common (rank ≤ 60); else keep the old one.

  Measured: Paladin on Brutal changes 8 of 18 moves; Bruiser on Sweat 5 of 8; Scrapper on Sofa only 1 of 6 (little gear, an easy mode). A third build gives the first plan again. Nothing random.

**Worked example** (from the run). A Scrapper on Sofa with Arms + Core, and bodyweight and rings lit:
- Full A: Squat, Knee Push-Up, Inverted Row + Bench Dip (arms).
- Full B: Glute Bridge, Band-Assisted Pull-Up, Crunch + Dead Bug (core).

## 4. Settled by me (manager), from the debate

| Point | Choice | Why |
|---|---|---|
| Panel or separate sheet | Panel on the EDIT PLAN sheet | The owner asked that the user go through the plan creation screen. All three advisors agree in round 2. |
| Hint lines on the first build | None. DAY 1 open is the lesson. | D134, D135 (no remark lines). The real controls are on screen. |
| CHALK opened with the day's body tags | No | D143: CHALK opens with nothing picked. |
| Last answers | Only FOCUS is new data. Keep it on the phone, not in the backup. | Gear is already "my gear" (`my_gear_v1`). The backup version stays. |
| Pull-up bar slot in the rack | No | D90 (no new tools). Band-Assisted Pull-Up stays a bodyweight variant. |

## 5. Decisions this would add or change (draft)

- **New A.** BUILD ME ONE and MAKE ME ANOTHER are one BUILD panel at the top of the EDIT PLAN sheet: MY GEAR, FOCUS (0–2 body parts), BUILD; DIFFICULTY only in MAKE ME ANOTHER. The setup stays at 4 steps. Changes D141.
- **New B.** In the panel, a tap lights a tool or puts it out, and saves "my gear". CHALK keeps the long-press. Changes D89.
- **New C.** BUILD on a plan with days asks the shared confirm, then replaces the whole plan. It is off during a workout. Extends D136, D146.
- **New D.** The builder: rules A–C, focus +1 move per day, MAKE ME ANOTHER variety (section 3). Changes D122, D123.
- **New E.** The last FOCUS is kept on the phone only.
- Depends on question 1: the DIFFICULTY row saves the profile mode (changes D162) or is for the build only.
- Depends on question 2: the fixed line is an exception to D134.

## 6. Questions for the owner

1. **Difficulty in MAKE ME ANOTHER.** You asked to update the difficulty there. Should BUILD also save it as your profile mode? It then changes the XP rate and the HARD marks everywhere (D93, D162). My pick: **yes**. One mode for everything; otherwise the new plan shows HARD on most moves.
2. **The line "NO WEEKDAYS. TRAIN AS OFTEN AS YOU CAN."** It uses your words, but D134 removes remark lines. Keep it or cut it? My pick: **keep**. It answers "how many days?" before the user asks.
3. **Tap to light a tool in the panel** (CHALK uses a long-press). OK? My pick: **yes**. In the panel the rack is a question, not a filter.
4. **Sofa + a focus = 4 moves a day** (Sofa is 3 now). OK? My pick: **yes**. Only when the user picks a focus.
5. **MAKE ME ANOTHER changes little for a Scrapper on Sofa** (1 of 6 moves), because little gear and an easy mode leave few choices. OK, or should it say so? My pick: **accept it**. A changed focus or gear gives a new plan.
6. **Build order:** builder fixes first (no UI), then the panel? My pick: **yes**. The fixes help every user at once.

## 7. Owner answers (4 Dec 2026)

- **Questions 1–6: yes to all.** The difficulty in MAKE ME ANOTHER saves the profile mode. The line "NO WEEKDAYS. TRAIN AS OFTEN AS YOU CAN." stays. A tap lights a tool in the panel. Sofa with a focus gets 4 moves. A small change for a Scrapper on Sofa is accepted. The builder fixes come first.
- **Remove PASTE MY LIST** and all of its functionality (READ IT, the found / not found preview, USE THIS PLAN, D146). Reason: a pasted list rarely has words that match the translated names.
- **No variants of the plan screen.** MY GEAR and FOCUS must not be a panel made only for BUILD ME ONE. Find a way to fit them into the existing plan screen. Owner's idea: the plan screen always has a button such as SUGGEST EXERCISES, and BUILD ME ONE only taps it for the user.
- **Replace PASTE MY LIST with a plan builder button** (a name such as BUILD A PLAN or AUTO PLAN).
- Sections 2 and 5 change with this. The next round decides how ([round 3](debate/)).

## 8. Round 3: one plan screen (chosen concept)

Three Fable advisors each argued for one concept and scored all three ([round3-A-chalk.md](debate/round3-A-chalk.md), [round3-B-suggest.md](debate/round3-B-suggest.md), [round3-C-header.md](debate/round3-C-header.md)).

| Concept | Owner fit (avg) | Ease for a new user (avg) | Build cost, 10 = cheap (avg) | Main weak point |
|---|---|---|---|---|
| A: CHALK asks | 6.0 | 5.3 | 5.7 | The variant moves into CHALK: a second CHALK mode, and a tool tap with two meanings. |
| B: Suggest per day | 7.0 | 7.0 | 4.7 | Gear and focus still need a place of their own (a third surface). One day alone cannot balance the cycle. |
| C: Plan header | 7.0 | 7.0 | 5.7 | A new user is not asked for a focus. The strip takes about 74 dp. |

**Chosen: C, plus the per-day SUGGEST EXERCISES of B.** C gives gear, focus and mode one permanent home on the plan screen, so there is no BUILD-only panel and no CHALK mode. B's SUGGEST EXERCISES is the owner's own idea, and it fills an empty day after ADD DAY.

### The plan screen (always the same)

- **Strip** under the title: `GEAR 2 TOOLS | FOCUS NONE | MODE SOFA` (44 dp). A tap on a cell opens the existing control inline under the strip, one at a time: the CHALK gear rack (a tap lights a tool), the six body tags (pick up to 2), the setup difficulty control. A second tap closes it.
- The line `NO WEEKDAYS. TRAIN AS OFTEN AS YOU CAN.`
- The chip **BUILD A PLAN** in the place of PASTE MY LIST. It builds every day from the strip values. On a plan with days it asks first: `REPLACE YOUR PLAN?` / `ALL DAYS GO.` / KEEP / REPLACE. It is off while a workout is open.
- Each open day: **SUGGEST EXERCISES**. An empty day is filled at once from its type (no type = full body) and the strip values. A day with moves asks `REPLACE THIS DAY'S MOVES?` / KEEP / REPLACE.
- The rest stays: the days, arrows, EDIT, trash, ADD EXERCISE, ADD DAY, DONE.
- There is no MAKE ME ANOTHER chip. BUILD A PLAN is the same control, with or without days.

### The flows

- **Setup, BUILD ME ONE:** opens the plan screen and presses BUILD A PLAN for the user (no dialog: there are no days yet). The plan shows with DAY 1 open. The user can tap FOCUS, pick ARMS, and press BUILD A PLAN again.
- **Setup, I HAVE MY OWN:** opens the same screen with nothing pressed.
- **Later:** EDIT PLAN is the same screen. Change a strip value, then BUILD A PLAN (or SUGGEST EXERCISES on one day).
- **MODE:** a change in the strip saves the profile mode (owner answer 1).

### What this replaces

- Section 2 (the BUILD panel and the MAKE ME ANOTHER chip) is replaced by this section.
- Draft decision New A becomes: "The plan screen has a GEAR | FOCUS | MODE strip, BUILD A PLAN and, per day, SUGGEST EXERCISES. BUILD ME ONE presses BUILD A PLAN."
- New: PASTE MY LIST is removed (D125 and D146 are marked removed). Map: [paste-removal-map.md](paste-removal-map.md).

### Open for the owner

1. In the setup, BUILD ME ONE builds a balanced plan at once, so a new user may never see FOCUS. OK, or should FOCUS open first, with BUILD A PLAN marked?
2. SUGGEST EXERCISES on a day with moves: replace all of them, or keep the first move (B's proposal)?

## 9. Round 4: GEAR and FOCUS cards, grouped ADD EXERCISE (current design)

The owner asked what the strip does for someone who builds a plan by hand. Answer: almost nothing. FOCUS did nothing, and GEAR and MODE already had homes. The owner then gave new ideas ([ROUND4-BRIEF.md](debate/ROUND4-BRIEF.md)). Three Fable advisors reviewed them: [round4-ux.md](debate/round4-ux.md), [round4-coach.md](debate/round4-coach.md), [round4-rules.md](debate/round4-rules.md). **This section replaces sections 2 and 8.**

### YOUR PLAN screen (the same for everyone)

- **Title row:** the YOUR PLAN sticker, and **BUILD A PLAN** at the right, where PASTE MY LIST was.
- **No MODE.** The builder and the rows use the profile mode.
- **GEAR and FOCUS:** two cards side by side in one row, in the style of CHALK's VIBE SELECTION header.
  - Folded: GEAR shows the lit tool icons. FOCUS shows the picked parts, or `NONE`.
  - A tap opens that real CHALK section under the row, one at a time. GEAR opens the GEAR RACK, and a tap lights or puts out a tool (saved as "my gear", `my_gear_v1`). FOCUS opens the six body tags, and more than one can be picked.
- The line `NO WEEKDAYS. TRAIN AS OFTEN AS YOU CAN.` sits above DAY 1.
- The days as now: type chips, arrows, EDIT, trash, ADD EXERCISE, ADD DAY, DONE.
- **SUGGEST EXERCISES is dropped.** The grouped rows already suggest moves for an empty day, in 3 or 4 taps.

### ADD EXERCISE: the grouped rows (CHALK's first screen)

- This is **CHALK itself**, its results with no word picked. It is not a second screen. All three ADD EXERCISE buttons open it: the plan day, HOME and the workout. `< FILTERS` opens the visual map (body tags, gear rack, move selection), as today.
- **One row per body part.** The row header is the part name, with a FOCUS tag on focus parts, and `MORE >` at the right. MORE opens CHALK with that body word picked.
- **Row order:** the FOCUS parts first. Then the parts of the day type (for example LEG DAY: LEGS, CORE). Then the rest: LEGS, CHEST, BACK, SHOULDERS, CORE, ARMS. A last WHOLE BODY row holds JUMP, CARRY and CARDIO. JUMP, CARRY and CARDIO are not FOCUS options.
- **Inside a row:** only moves that fit "my gear", at most 6, then MORE.
  - Each move shows its rack default variant. If that variant is HARD for the mode, it shows the easiest one that fits (the builder rule).
  - Order: the builder's pick first, then the common moves, with the patterns taking turns (not 5 curls in a row).
  - A move already in the day is left out.
- **One tile = one move**, folded (about 140 × 88 dp): the move name, the variant, and `+`.
  - `+` adds the move to the day. The screen stays, and the tile shows `IN THE DAY` (D144).
  - A tap on the name opens the existing move card with its variation chips.
- The rows scroll sideways (more moves of a part) and down (the next part). DONE stays fixed at the bottom. FORGE IT is at the end of the list.
- **GEAR and FOCUS are hints, never filters** (D89): no body part is hidden, and the moves that do not fit are behind MORE. Reason: CHALK search is AND over the picked words, so a multi-select filter would show almost nothing.

### BUILD A PLAN and BUILD ME ONE

- **BUILD A PLAN** reads GEAR (what fits) and FOCUS (+1 move per day; with more parts than days, the parts take turns). The first tile of a FOCUS row is the move the builder would pick.
- On a plan with days, it asks first: `REPLACE YOUR PLAN?` / `ALL DAYS GO.` / KEEP / REPLACE. It is off during a workout.
- **BUILD ME ONE** in the setup opens YOUR PLAN and presses BUILD A PLAN.

### Stored values

- GEAR = `my_gear_v1`: one value, already in the backup.
- FOCUS = one value for the whole app, kept on the phone (`plan_focus_v1`), not in the backup, not per day.

### Settled by me (manager)

| Point | Choice | Why |
|---|---|---|
| A second grouped screen, or CHALK | CHALK's first screen, for all ADD EXERCISE buttons | One CHALK (the owner's rule: no look-alike screens). |
| FOCUS as a filter or as the order | The order | A filter hides squats from an ARMS user and breaks CHALK's AND search. |
| Limit on FOCUS parts | No limit (the owner said "multiple") | With more parts than days, the builder lets the parts take turns. |
| SUGGEST EXERCISES | Dropped | The rows do the same job, and it saves about 50 dp per open day. |
| The round 2 rule "the builder saves the mode" | Dropped | MODE is no longer on the plan screen. |

### Decisions this changes (draft, from the rules advisor)

- D87 and D86: CHALK opens on the grouped rows, and the visual map moves behind FILTERS.
- D82: the first CHALK screen changes.
- D89: on the plan screen, a tap lights a tool (CHALK keeps the long-press).
- D123 and D134: BUILD A PLAN goes in the title row. PASTE MY LIST is removed, and D125 and D146 are marked removed.
- D141 and D122: the builder rules.
- These stay: D143 (nothing picked when CHALK opens; FOCUS only orders the rows), D144, D133, D158, D162.

### Open for the owner

1. On a LEG DAY with FOCUS ARMS: which row comes first, ARMS (your focus, my pick) or LEGS (the day type, the coach's pick)?
2. Should HOME and the workout ADD EXERCISE also open the grouped rows (my pick: yes, one CHALK), or only the plan?
3. Moves that do not fit your gear: keep them behind MORE only (my pick), or show them dim at the end of each row?

## 10. Owner corrections to section 9 (4 Dec 2026)

These override section 9 where they differ.

1. **A day type is only a name.** FULL BODY, LEG DAY and the others do not change the rows. (The builder still uses the day kinds to make its days. That is a separate thing.)
2. **GEAR and FOCUS filter. They do not sort.**
   - FOCUS picked: only the rows of the picked body parts show. FOCUS NONE: all six parts show, in a fixed order (LEGS, CHEST, BACK, SHOULDERS, CORE, ARMS), then WHOLE BODY.
   - GEAR: only moves and variants that use a lit tool show. A chip for a tool that is not lit is hidden.
   - The rows are per body part, so this is not CHALK's AND search: each row has one body word.
3. **All moves of a body part show.** No limit of 6, and no MORE.
4. **Each item in a row is the full exercise card, as in CHALK:** the move name and its variation chip rows (EQUIPMENT, TYPE, ANGLE…), and ADD TO DAY / IN THE DAY. A row is a sideways carousel of these cards (swipe for the next move of that part). Scroll down for the next part.
5. A move can show in two rows when its variants train different parts. Example for a Scrapper: Push-Up shows in CHEST, and its Close Grip variant (triceps) also shows in ARMS. The card in a row shows only the variants of that part (changed by D184).

**Real numbers for a Scrapper (bodyweight and rings lit), FOCUS ARMS + CORE:** ARMS has 6 moves (Push-Up, Dip, Dead Hang, Support Hold, Chin-Up Hold, Doorframe Curl). CORE has 20 moves (Crunch, Plank, Hanging Leg Raise, Sit-Up, Russian Twist…).

**Decision impact:** "a filter" changes D89 (the class and the gear are hints, never filters) for this screen. CHALK's own visual map (behind FILTERS) keeps D89.

**"HOME and the workout"** in question 2 of section 9 means the other two ADD EXERCISE buttons that exist today: on the HOME screen (the FREE WORKOUT / NO PLAN card, D142, D152) and inside a started workout (the last card). It does not mean a home-workout type.

### Open for the owner

1. Should the ADD EXERCISE on HOME and in a started workout also open these rows, with the same GEAR and FOCUS filter (my pick: yes, so there is one CHALK)? Or only ADD EXERCISE in a plan day?
2. A FOCUS part with no move that fits your gear (rare): hide the row (my pick), or show the empty row?

## 11. Final owner answers (4 Dec 2026) — build this

These close the open questions of sections 9 and 10. The decisions are D166–D173 in `docs/decisions.md`.

1. **Every ADD EXERCISE opens the grouped rows** (in a plan day, on HOME, in a started workout). One CHALK. (Owner: yes.)
2. **A FOCUS part with no fitting move:** the row is hidden. (Manager's pick, owner left it to me.)
3. **FOCUS NONE:** all six parts in the fixed order LEGS, CHEST, BACK, SHOULDERS, CORE, ARMS, then WHOLE BODY (JUMP, CARRY, CARDIO). (Manager's pick.)
4. **Row header:** the part name and the place in the row only, for example `ARMS  1 / 6`. No move count.
5. **HOME with no plan:** under the FREE WORKOUT card with ADD EXERCISE, a second card of the same style, MAKE A PLAN. It opens the plan screen. Mockup 07.
6. **Day names:** a new day is named DAY 1, DAY 2 … in order. The name is a little translucent and shows a pencil, so it reads as editable. A tap opens our keyboard (the FORGE ArcadeKeyboard). An empty name goes back to DAY n. Mockup 07.

Build order (branch `planV2`, from the co-designer's `world-buttons-c`): builder rules, PASTE MY LIST out and BUILD A PLAN in, day names, grouped rows in CHALK, HOME card, then the GEAR and FOCUS cards on the plan screen.

## 12. Owner round 2 (4 Dec 2026)

The decisions are D174–D181 in `docs/decisions.md`.

- **D174:** HOME with no plan has one card. It is FREE WORKOUT with ADD EXERCISE. Under it sits a MAKE A PLAN button. There is no second card.
- **D175:** The plan screen has no day type picker. A day shows only DAY n or the name the lifter typed.
- **D176:** In ADD EXERCISE, a sideways swipe moves exactly one card and snaps.
- **D177:** The line NO WEEKDAYS. TRAIN AS OFTEN AS YOU CAN. is removed.
- **D178:** FOCUS shows JUMP, CARRY and CARDIO under the six body tags. Each picked word gives its own row in ADD EXERCISE.
- **D179:** ADD EXERCISE has no FILTERS and no map. The GEAR and FOCUS cards sit at the top of the rows. FORGE IT stays at the end.
- **D180:** A plan day header shows no move count.
- **D181:** The HOME workout card lists all its moves above START WORKOUT. There is no "+N MORE".

Q7 bench press default and Q9 Scapular Pull-Up: see debate/round6-coach-picks.md (being written).

## 13. Owner round 3 (4 Dec 2026)

- **D184:** The ADD EXERCISE rows only filter. A move shows in a row when at least one of its variants that fit the gear trains that part. Its card is the full CHALK card, opened on the rack default among the variants of that part. Example: Push-Up in ARMS is the full Push-Up card, opened on Close Grip. Bench press cause: Squeeze variants were tagged triceps. So the ARMS row cut the Bench Press card down to the two Squeeze variants: only ANGLE chips and Squeeze as default. The data is fixed in D182, and the cut itself is removed in D184. D184 changes D171.
- **D185:** The character setup has no plan step. The summary has no GOT A PLAN?, no BUILD ME ONE and no I HAVE MY OWN, and the menu summary has no PLAN row. GO starts the app with no plan. HOME shows FREE WORKOUT with ADD EXERCISE and MAKE A PLAN (D174). A plan is made from MAKE A PLAN or EDIT PLAN.
