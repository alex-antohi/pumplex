---
title: Tutorial, Tips and Reminders (spec)
labels: [spec, ready-for-agent]
parent: MAP.md
status: written 15 Dec 2026; Fable review answered (D619, D640–D645); 8 owner questions open; waits for the owner's OK before /to-tickets
created: 2026-12-15
decisions: D544–D550, D600–D604, D610–D619, D640–D645 (Fable review); D646–D649 free for the owner answers
---

# Tutorial, Tips and Reminders: spec

**Mockup:** `docs/moodboard/tutorial/index.html`, variant B "Spotlight" (D618).
**Words:** **Tutorial**, **Tip**, **Nudge**, **Reminder**, **Coach bubble**, **Open set** in `GLOSSARY.md`.
**Rules in force:** `docs/product-rules.md`, section Tutorial.
**Build order:** this build ships LAST, after day-rail, swipe-log, burger 01–04 and the progression build are in `main`.
It teaches those real controls. It does not repeat their specs; it lists what it needs from each of them.

## Problem Statement

The app has no teaching. After the swipe-log build, a set logs with a swipe to the right on the open set, DONE is a
swipe to the right on an edited set, and a delete is a swipe to the left (D506–D511). There is no LOG SET button and no
hint text (D508, D510). A new player sees a list of numbers and does not know that the row moves. The only help is the
open-row nudge (D512), a small movement with no words.

Other controls are hidden too: hold an exercise name to lift it, hold a day name to move a day on the day rail, tap the
Buddy for tips and HISTORY, tap the level button for the Level menu, and the backup in the burger Menu. A player can use
the app for weeks and never find them.

A player who used the app before the swipe-log build knows LOG SET, the trash and DONE in the bar. After the update all
three are swipes.

## Solution

PUMPLEX teaches in four ways (decisions D544–D550, D600–D604, D610–D618):

- **Setup nudges.** In the Setup the slider thumbs move a little and back once; the head keeps its rings (D544, D212).
  No text.
- **The Tutorial: 3 steps in the first workout, on the real first set** (D545). (1) First set: a dim layer with two lit
  holes, the open row and the Coach bubble; a lime ring on the open row; the Buddy says to swipe it right; SKIP in the
  bubble (D618). (2) Edit and remove: the logged row nudges left once; the Buddy says a tap changes a set and a swipe left
  removes it. (3) FINISH: a ring on FINISH; the Buddy says to tap it.
- **Tips: nine first-time lines** (eight of D600 plus DONE of D545), one at a time, at most 2 per app open, each with a
  ring on its real control (D601, D603).
- **Reminders:** a line and a ring on the open row when the player seems stuck (2 short swipes, 2 taps on the row) or
  after 4+ weeks away (D613, D614).

The player controls it in the burger Menu, group 2: TIPS ON / TIPS OFF and REPLAY TUTORIAL (D590, D611, D612).
All seen flags live in the Save and the backup (D615).

## User Stories

### Setup

1. As a new player, I want each slider thumb (HEIGHT, MUSCLE, the mode slider) to move a little and back once when its step opens, so that I see it moves (D544).
2. As a new player, I want no tip text in the Setup, so that I make my lifter fast (D544).
3. As a new player, I want the head editor to keep its lime box and its BEARD / SKIN / HAIR tags, so that I still see where to tap (D218).
4. As a player with reduced motion, I want no thumb nudge, so that nothing moves by itself (D550).

### Tutorial step 1: the first set

5. As a new player, I want the first step to start when the LET'S GO burst ends, so that the step does not cover the burst.
6. As a new player, I want the screen to dim except the open set and the Coach bubble, so that I know where to look (D618).
7. As a new player, I want the dim layer to fade in for 0.2 s, so that it does not jump.
8. As a new player, I want a lime ring on the open set, so that I see the control the line talks about.
9. As a new player, I want the open-row nudge (D512) to play inside the ring, so that I see the row moves right.
10. As a new player, I want the Buddy to say "Swipe the set right to log it.", so that I know the gesture.
11. As a new player, I want my taps to go through the dim layer, so that the day swipe, CHALK and the number buttons still work.
12. As a new player, I want the + and − buttons and the keypad to work in the lit row, so that I can set my numbers first.
13. As a new player, I want the step to end when the set logs, so that the dim goes at once and the FIRST SET! burst plays.
14. As a new player who swipes to another day page, I want the spotlight to follow the open row there, so that the step still points at a real set.
15. As a new player on a greyed day with no open row (D501), I want the Buddy to say "Tap a set to open it.", so that I can start a set there.
16. As a new player, I want the line "Swipe further, past the middle." after two short swipes, so that I learn the half-width rule (D513).
17. As a new player, I want the line "Swipe, don't tap." after a tap on the open row outside its buttons and numbers, so that I stop tapping.
18. As a new player whose swipe on a set with no reps resists (D514), I want that resist not to count as a short swipe, so that the line stays right.
19. As a new player, I want SKIP on the edge of the Coach bubble with a 48 dp target, so that I can end the whole Tutorial in one tap (D547, D640).
20. As a new player who taps SKIP, I want no step to come back at launch, so that I am never taught twice.
21. As a new player who closes the app during step 1, I want the same step at the next open, so that I do not lose my place (D547).
22. As a new player who opens CHALK, the profile, the Menu, the Level menu or the DAY sheet during a step, I want the step hidden and shown again on Home, so that it never covers a sheet.

### Tutorial step 2: edit and remove

23. As a new player, I want step 2 after the FIRST SET! burst and the Buddy's lift, so that the steps do not fight the bursts (D549).
24. As a new player, I want my logged row to nudge left once, so that I see a logged row moves the other way.
25. As a new player, I want the Buddy to say "Tap a set to change it. Swipe it left to remove it.", so that I know both actions.
26. As a new player, I want a ring on the logged row, so that I see which row the line means.
27. As a new player, I want step 2 to end at my next log or any tap, so that it never holds me (D545).
28. As a new player, I want no forced action in step 2, so that I do not delete a real set to learn.

### Tutorial step 3: FINISH

29. As a new player, I want step 3 when no unlogged set is left (D454), so that FINISH is the next thing.
30. As a new player, I want the list to show FINISH in view with a ring on it, so that I can tap it.
31. As a new player, I want the Buddy to say "Tap FINISH to save the workout.", so that I know how to end.
32. As a new player, I want the Tutorial to end at SAVE, DISCARD or the 4-hour auto-save, so that it ends with the workout.
33. As a new player who taps KEEP GOING, I want step 3 to stay, so that it shows again when no set is left.

### The Tutorial in general

34. As a new player, I want the Tutorial to give no XP and no burst, so that the XP rules stay the same (D549).
35. As a new player, I want a step line to take the place of the Buddy's fact lines, so that the bubble says one thing.
36. As a new player, I want the step lines to wait for every burst and the Buddy's lift, so that no line hides behind a burst.
37. As a new player, I want no timer in the Tutorial, so that a long rest at the gym never moves it on (D547).
38. As a new player, I want no teaching of + / − or the keypad, so that the Tutorial stays short (D545).
39. As a player from before the update, I want step 1 only, once, on my next open set, with a ring and the line and no spotlight, so that I learn the new swipe (D548).
40. As a player from before the update, I want no step 2 or step 3, so that I am not taught what I know.

### Tips

41. As a player, I want one Tip at a time in the Coach bubble, so that I read one thing (D601).
42. As a player, I want at most 2 new Tips per app open, so that the app does not talk too much.
43. As a player, I want no Tip during a Tutorial step, a burst or the Buddy's lift, so that nothing stacks.
44. As a player, I want a Tip that cannot show to wait for its next trigger, so that I still get it later.
45. As a player, I want a Tip to end at the action it teaches, or at the next log or tap, so that it never blocks me.
46. As a player, I want the CHALK Tip at the first open of CHALK, in the Coach bubble at the top of the sheet with a ring on the body tags (D602).
47. As a player, I want the lifted-card Tip when CHALK closes after its first add, with a ring on the new card's title, so that I learn to hold the name to move it or drop it on the trash.
48. As a player, I want the plan-days Tip at the first Home open with 2 or more plan days, after my first workout and before the first set, so that I learn to swipe for other days and hold a day name to move it on the day rail.
49. As a player, I want the day page to nudge left once with that Tip, and a ring on the day name, so that I see the days move.
50. As a player, I want the Buddy Tip on the first set of my 2nd workout, after the burst and the lift, with a ring on the Buddy, so that I learn the Buddy tap.
51. As a player, I want the FORGE Tip at the first open of FORGE, at the top of the sheet with a ring on the MOVE slot.
52. As a player, I want the CRITICAL Tip after my first CRITICAL! burst, with no ring, so that I know a critical set gives 3 times the XP.
53. As a player, I want the level Tip after my first LEVEL burst, with a ring on the level button, so that I learn the Level menu and the profile door (D617).
54. As a player, I want the backup Tip after my 3rd SAVE, with a ring on the burger, so that I find SAVE BACKUP in the Menu.
55. As a player, I want the DONE Tip the first time a logged set opens for edit, with a ring on that row, so that I learn to swipe right to close it (D545).
56. As a player from before the update, I want the lifted-card, plan-days and backup Tips, and the others marked seen, so that I learn only new or moved controls (D604).

### Reminders

57. As a player after the Tutorial or SKIP, I want "Swipe further, past the middle." after two short swipes in a row, so that I learn the half rule (D613).
58. As a player after the Tutorial or SKIP, I want "Swipe the set right to log it." after two taps on the open row outside its controls, so that I learn the swipe again.
59. As a player back after 4 or more weeks with no workout, I want "Swipe the set right to log it." once on my first open row, so that I remember the swipe.
60. As a player, I want a Reminder as a line and a ring on the row, with no spotlight and no SKIP, so that it is small (D614).
61. As a player, I want at most 1 Reminder per app open, so that the app does not nag.
62. As a player, I want each Reminder trigger at most 3 times ever, and never again after I log 20 sets after it showed, so that it stops when I have learned.
63. As a player, I want no Reminder from an idle timer, so that long rests are not read as "stuck".

### Menu and settings

64. As a player, I want TIPS ON / TIPS OFF in the Menu's second group, so that I can stop Tips and Reminders (D590, D611).
65. As a player, I want TIPS to switch in place and keep the Menu open, like SOUND, so that I see the change.
66. As a player with TIPS OFF, I want the Tutorial and the open-row nudge to still work, so that SKIP stays the only way to end the Tutorial (D615).
67. As a player who turns TIPS ON again, I want the unseen Tips and Reminders back, so that I do not lose them.
68. As a player, I want REPLAY TUTORIAL to close the Menu and run all 3 steps, with the spotlight, on the next open row, so that I can learn again (D612).
69. As a player in a workout with sets logged, I want REPLAY TUTORIAL to start step 1 on the current open row, so that I do not wait for a new workout.
70. As a player, I want REPLAY TUTORIAL not to reset the Tips, so that I do not see them twice.

### Saved state

71. As a player, I want the seen flags and counts in the Save, so that the app remembers after a restart (D615).
72. As a player on a new phone, I want LOAD BACKUP to take the flags from the backup, so that I am not taught again.
73. As a player who loads an old backup with no flags, I want everything counted as seen, so that an old player is not taught.
74. As a player who taps DELETE CHARACTER, I want the flags cleared, so that the full Tutorial comes again with the new character.

### Access and language

75. As a player with reduced motion, I want the dim at once, a static ring and no nudge, so that nothing moves by itself (D550, D618).
76. As a screen-reader player, I want no spotlight, and the line read out with the action name (Log set), not the swipe, so that I can follow it (D550, D516).
77. As a screen-reader player, I want SKIP as its own button with its label, so that I can end the Tutorial.
78. As a Romanian player, I want every line in Romanian with "serie / seria" for a set (D616), so that the words match the app.
79. As a Romanian player, I want the FIRST SET! burst to read PRIMA SERIE!, so that it uses the same word.
80. As a player with big fonts, I want the bubble to grow and never cut a step line, so that I can read it.
81. As the owner, I want no joke, tagline or flavour line in any new line, so that the app stays plain.
82. As the owner, I want the rings and the bubble to be the app's own widgets, so that there are no look-alikes.

## Implementation Decisions

### The Teacher: one deep module, pure game code

- A new pure module (no Flutter widgets) decides what teaching shows. It holds the seen state and gets events. It gives
  back one **Lesson** or none. Home, CHALK and FORGE ask it and draw the answer; they hold no teaching rules.
- **Facts, not start / end pairs (D641).** At each ask the screen passes a facts snapshot: Home visible (no sheet,
  CHALK, FORGE, profile, Menu, Level menu or DAY sheet over it), a burst on, the Buddy's lift on, the new-area line
  pending, the open row (new set, edit of a logged set, none, greyed day), no unlogged set left, FINISH in view, plan day
  count, reduced motion, screen reader. A dropped burst (D576) can never leave the Teacher waiting.
- **About ten true events:** set logged; short swipe (released before half, not a D514 resist); a tap on the open row
  outside its buttons and numbers; a tap on a logged row; any other tap; CHALK add; FINISH result (SAVE, DISCARD, KEEP
  GOING, auto-save); CRITICAL seen; LEVEL seen; SKIP; REPLAY; TIPS ON / OFF; app open (see Q6).
- **Triggers repeat while unseen (D645):** each Tip trigger reads "each time X happens, while the Tip is unseen".
- Lesson out (a sketch; the names may change):

  ```
  Lesson(
    id,                 // step1, step2, step3, tip.chalk, …, reminder.swipeFurther
    textKey,            // tutorial.* or tip.*
    target,             // openRow | loggedRow(id) | finish | dayName | buddy | levelButton
                        // | burger | chalkBodyTags | forgeMove | newCardTitle | none
    spotlight: bool,    // step 1 only, and not for an old player or a screen reader
    nudge,              // none | openRowRight (D512) | loggedRowLeft | dayPageLeft
    skip: bool,         // Tutorial steps only
    place,              // homeBubble | sheetTop (CHALK, FORGE)
  )
  ```
- Priority, one line at a time in the Coach bubble: Tutorial step > progression's new-area line (D567) > Reminder > Tip.
  A lower one waits. The tutorial build owns this order; the progression build shows its line plain, and Home passes
  "new-area line pending" as a fact (D641, changes D573). A Tip that meets the new-area line waits for its next trigger (D567); a Reminder waits (D614).
- Caps live in the module: 2 new Tips per app open, 1 Reminder per app open, 3 shows per Reminder trigger, 20 sets after a
  show stops a trigger.
- The 4-week Reminder reads the date of the last saved workout from the store.

### Saved state

- One new store key holds the Teacher's state as JSON: a version number, each step's state (not started, shown, done),
  skipped, replay pending, each Tip seen, each Reminder trigger's show count and its sets count at the last show,
  TIPS OFF.
- The key goes in the backup file and in the restored keys of LOAD BACKUP. A backup with no key: all seen. DELETE
  CHARACTER clears it (D615).
- **Always written (D642).** At the first start of this build the app writes the key at once. LOAD BACKUP always writes
  an explicit value (today LOAD removes a key the file lacks). The backup version stays; a bad value in the key does not
  refuse the file (as D571). TIPS OFF: see Q2.
- **Who is an old player.** At the first start of this build, with no key: a player with sets (saved or in the open
  workout) is an old player (step 1 only, D548; Tips 2, 3 and 8, the others seen, D604; DONE and delete: see Q1). A
  player with no sets is new: the full Tutorial. A new player with a profile but no set gets step 1 at the next Home open, with the
  spotlight (no LET'S GO burst to wait for).

### Drawing: a teach layer per screen, the app's own widgets (D644)

- **Layers.** Home draws its teach layer in the app shell, over the lifter sprite and under the bursts. CHALK and FORGE
  draw theirs inside the sheet route. The ring and the spotlight hole are clipped to the list viewport. They hide while
  the list scrolls or the day pages move, and show again at rest; they do not track the rect each frame.

- **Targets.** Each taught control gets a target key that the overlay reads for its rect: the open set row, a logged
  row, FINISH, the day name on the day page, the Buddy, the level button, the burger, the body tags in CHALK, the MOVE
  slot in FORGE, the title of a new exercise card.
- **The ring (D619).** The head editor has no rings now (D218: lime tags), so this is a new shared widget: a pulsing
  lime outline round a target rect, static with reduced motion, with the look of the D618 mockup. Every step, Tip and
  Reminder uses it. The head editor keeps its tags.
- **The spotlight** (D618). A layer about 70% dark with two holes (the open row, the Coach bubble), 0.2 s fade in. It
  ignores pointers: every tap goes to the widget under it. It shows at rest only (see Layers). With reduced motion it shows at once. With a screen reader it is not drawn.
- **The bubble.** The step, Tip and Reminder lines use `CoachBubble`. On Home the bubble ignores pointers, hides its
  semantics and scales a tall bubble down, so SKIP is a sibling button on the bubble's edge, outside that box: its own
  tap, its own screen-reader node, a 48 dp target, key `tutorial.skip` (SKIP / SARI PESTE) (D640). An old player's step 1
  shows SKIP too. In the first workout a step line takes the place of `buddy.firstSet` and the fact lines. In CHALK and FORGE the same `CoachBubble` sits at the top of the sheet
  for the one line (D602).
- **REPLAY in mid workout:** step 1 runs on the current open row; step 2 starts after that set's burst and the Buddy's
  lift (there is no FIRST SET! then).
- **Nudges** are paint only and stop at a touch (as D517): the open-row nudge is the swipe-log one; the logged-row
  left nudge and the day-page left nudge are new uses of the same paint-only rule.
- **FINISH in view.** When step 3 starts, the list scrolls so FINISH is fully above the bottom inset, then the ring shows.

### What this build needs from the other builds

| Build | What the tutorial build needs | Owner of the change |
|---|---|---|
| swipe-log (D506–D517) | The swipe row reports a short release (released before half, not a D514 resist) and a tap on the row body outside its buttons and numbers. Its paint-only nudge takes a side (right for the open set, left for a logged row). Keys on the open row and logged rows. The screen-reader actions Log set, Done, Delete set (D516). | tutorial build adds the callbacks and the side; swipe-log keeps the behaviour |
| swipe-log | The D512 nudge runs as today; step 1 does not start a second nudge. | unchanged |
| day-rail (D528–D538, D620–D624) | A key on the day name of the day page (the hold that opens the rail). A paint-only left nudge of the day page for the plan-days Tip. The tip text names the hold (400 ms) that opens the day rail. | tutorial build |
| burger (D585–D598) | The Menu takes its groups as a list: add group 2, TIPS ON / TIPS OFF (switch in place, Menu stays open) and REPLAY TUTORIAL (closes the Menu). A key on the burger for the backup Tip's ring. | tutorial build adds the group |
| progression (D560–D577) | A key on the level button. "LEVEL seen" as an event and "burst on" as a fact. The new-area coach line (D567) ships plain in the progression build; Home passes "line pending" to the Teacher, which keeps a Tutorial step first and makes a Tip wait. **Changes D573** (D641). | tutorial build |
| Home (today) | Events for burst start / end (LET'S GO, FIRST SET!, CRITICAL!), the Buddy's lift start / end, a set logged, FINISH result, auto-save. | tutorial build |
| CHALK, FORGE | Keys on the body tags and the MOVE slot; CHALK add and close events. | tutorial build |
| Setup | One paint-only nudge of each slider thumb when its step opens (D544). | tutorial build |
| Backup | The Teacher key in the backup file and in LOAD BACKUP's restored keys. | tutorial build |

### Text keys (en / ro), drafts from tickets 02, 04, 05 (owner reviews, D283)

- `tutorial.logSet`, `tutorial.swipeFurther`, `tutorial.swipeNotTap`, `tutorial.openSet`, `tutorial.editRemove`,
  `tutorial.finish`, `tutorial.skip`, `tip.done`.
- `tip.chalk`, `tip.liftCard`, `tip.planDays`, `tip.buddy`, `tip.forge`, `tip.critical`, `tip.level`, `tip.backup`.
- `menu.tipsOn`, `menu.tipsOff`, `menu.replay` (D611).
- `workout.firstSet` ro changes to PRIMA SERIE! (D616).
- Screen-reader lines name the action (Log set, Done, Delete set) in place of the swipe (D550): a screen-reader variant
  of `tutorial.logSet`, `tutorial.editRemove` and `tip.done`.
- No joke, tagline or flavour line (owner, 29 Nov 2026).

## Testing Decisions

- A good test checks what the player sees and gets: the line in the bubble, the ring on the right control, the dim, SKIP,
  what is saved. It does not test the overlay's paint or the private state names.
- **Seam 1: the Teacher, pure unit tests.** Event lists in, Lesson out. Covers: step order and saved steps; SKIP;
  old player; Tip triggers and the 2-per-open cap; priority with the new-area line; Reminder triggers, caps and the 20-set
  stop; TIPS OFF / ON; REPLAY; LOAD with and without flags; DELETE CHARACTER. Prior art: the pure game tests (the plan
  and rules tests, the progression ladder tests).
- **Seam 2: the app flows in `test/flows/`** with `test/flows/support.dart`: a new character from setup to the first
  FINISH through the 3 steps; SKIP; restart in mid step; an old character gets step 1 only; each Tip once; the Menu TIPS
  row and REPLAY; LOAD BACKUP with an old file. The flow helpers that log, DONE and delete (swipe-log) stay the way to
  act. Prior art: `setup_test.dart`, `finish_test.dart`, `backup_test.dart`, the swipe-log flow file, the Menu flow.
- About 50 test files set their own start data, many with a profile and no sets (a "new player"). One switch in the
  global test config turns teaching off for every test; a teaching test turns it on (D643).
- Screen reader and reduced motion: flow checks with semantics on and `disableAnimations`. Prior art:
  `semantics_labels_test.dart`, `a11y_text_test.dart`.
- Both languages have every new key (the i18n test).
- While working, run only the touched test files and `flutter analyze lib test` (repo `CLAUDE.md`).
- **Device check** in each build ticket that changes the screen: `tools/phone/check.ps1` plus adb taps, both phones'
  sizes, EN and RO, a new character (setup to FINISH) and an existing character. Only `com.alex.pumplex`. One session
  uses a device at a time.

## Open questions for the owner (from the Fable review)

Each has the Fable advisor's recommended answer. The answers become D646–D649 (more numbers from the orchestrator if needed).

- **Q1. Do old players also learn DONE and delete?** The trash and the DONE button go and old players get no nudge.
  Recommended: yes. Old players get step 2 (ring, line, left nudge, no spotlight) after their first log, and the DONE Tip
  stays unseen for them. No step 3. Changes D548 and D604.
- **Q2. Is TIPS OFF a phone setting like SOUND?** Recommended: yes. Its own phone key, not in the backup; LOAD BACKUP and
  DELETE CHARACTER keep it. Refines D615.
- **Q3. LOAD of a backup with no teaching flags: all seen, or the old-player rule?** Recommended: the old-player rule
  (with Q1), so one rule in code and the player still learns the swipes. Changes D615.
- **Q4. A Buddy tap during a step?** Recommended: steps 1 and 3 keep their line (the tap does not change the bubble); in
  step 2 it ends the step like any tap.
- **Q5. When does step 3 show?** A first plan day has many sets, and most new players stop early. Recommended: when no
  unlogged set is left, or when the player scrolls FINISH into view (no auto-scroll then).
- **Q6. What is one "app open" for the caps?** Recommended: a cold start, or a return to the app on a new day.
- **Q7. Ship swipe-log and the tutorial in the same Play release?** Recommended: yes, so Play testers never get the
  swipes with no teaching. OPPO sideloads may differ.
- **Q8. Step 2 ends at "any tap" (D545); a tap on + for the next set ends it at once.** Recommended: step 2 ends at the
  next log, a tap on a logged row, or SKIP.

## Out of Scope

- A redesign of the Setup (CHARACTER, CLASS).
- Store, marketing or intro screens before the Setup.
- New Buddy art or animations.
- Phone notifications: a Reminder shows only inside the app.
- A tap-to-log setting (dropped, D610).
- Tips for features still on other maps (more sports, multiplayer): add when they land.
- Changes to how a swipe logs, closes or deletes (swipe-log spec), how the day rail moves days (day-rail spec), the Menu
  rows of D580–D598 (burger spec) or the Level menu (progression spec).

## Further Notes

- Inputs read: map tickets 01–05; burger spec (`wayfinder/burger-menu` c93fe6d2); swipe-log spec (`swipe-log` 2e6b60f2);
  progression spec (`wayfinder/progression` a824be88); day-rail spec (`lift-feel` c5e6fd1e).
- D603 said "level bar" and "check after burger 05": D617 (level button) and D585 (burger at the top left) settle both.
- Fable review (15 Dec 2026): 14 risks, 4 better options, 8 owner questions. Answered in the spec: D619 (new ring),
  D640 (SKIP beside the bubble), D641 (facts snapshot, priority owned here, changes D573), D642 (key always written),
  D643 (tests start with teaching off), D644 (teach layer per screen, at rest), D645 (triggers repeat while unseen).
- Suggested ticket order (to-tickets decides): (1) the Teacher and its saved key, backup, delete; (2) the shared ring,
  targets, the overlay and SKIP in the bubble, with step 1 on the swipe row; (3) steps 2 and 3 and the DONE Tip;
  (4) the Home Tips; (5) the CHALK and FORGE Tips; (6) Reminders; (7) the Menu TIPS group and REPLAY; (8) Setup thumb
  nudges; (9) old players, screen reader and reduced motion, then the device check.
