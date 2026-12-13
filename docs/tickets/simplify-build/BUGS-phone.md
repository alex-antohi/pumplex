# Phone test of simplify-build (tickets 01–03)

13 Dec 2026. Build: `63694f7`, arm64 release, `com.alex.pumplex` on OPPO CPH2781 (360 x 791 dp).
No app code changed. Screenshots: `docs/moodboard/simplify-build/phone/` (half size).
The bugs were not compared with `main`, so some can be older than this effort.

## Bugs, most severe first

| # | Step | Expected | Seen | Screenshot |
|---|---|---|---|---|
| 1 | HOME → + NEW WORKOUT → press the phone back key at PLAN DAY \| JUST TODAY \| BACK | Same as BACK: the bar shows NEXT \| LOG SET (D388, D397) | The app closes to the phone home screen. Seen 2 of 2 times. At the next start the app opens on HOME. No data is lost. | `01-back-chooser-before.png` (before back) |
| 2 | Make a second plan day (+ NEW WORKOUT → PLAN DAY → DONE), then look at HOME before the first set. Also a JUST TODAY card. | The card and the thin rows fit (D375, D388) | The exercise title loses its top margin and the letters touch the scene. The + NEW WORKOUT row is cut by the bar or is off screen until you scroll the rows. On an empty card, free space stays above the clipped rows. | `02-rows-squeeze-two-days.png`, `02-title-cut-day2.png` |
| 3 | In a workout, tap the Buddy to read a TIP (font size 1.0). In RO at font 1.6, log the last exercise. | The full text shows | The bubble stops at 3 lines with "…". EN: "Elbows about 45 degrees from your sid…". RO: "Mișcă-te co…". RO 1.6: "Apasă GATA! când termi…". Ticket 03 saw it at 1.6; it also occurs at 1.0. | `03-tip-cut-en.png`, `03-tip-cut-ro.png`, `03-finish-hint-cut-ro-16.png` |
| 4 | Set `font_scale` to 1.6, open HOME | The header fits | The ">" after "XP" is cut at the right edge. The level bar shrinks to a thin mark. | `04-header-cut-font16.png` |
| 5 | Log sets without reps, then tap the Buddy until the HISTORY fact | A clear line with a unit | "Last time: 62.5×—." (dash for reps, no KG) | `05-history-dash.png` |
| 6 | Log 8 or more sets | The loot pile is visible | Shells and pearls sit behind the UNDO button. Cosmetic. | `06-loot-behind-undo.png` |

## Worked

- First LOG SET starts the workout; FIRST SET! +60 XP; LEVEL burst after it (also LEVEL 6 with NEW TITLE and SKY).
- XP: 10 per set, "+1 SET" from set 11, UNDO of set 11 keeps the XP.
- UNDO of the only set: no workout stays, XP and level go back.
- FINISH dialog: SAVE, DISCARD, KEEP GOING; phone back and a tap outside keep the workout.
- DISCARD removes sets and XP, also after an app kill.
- SAVE opens the next plan day. Result lines: sets against last time, exercises, XP, new best (100 kg), next day.
- Result lines stay after app to background and back; a Buddy tap replaces them.
- App kill with an open workout: it opens again with its sets. Kill before the first set: no workout.
- Day rows: tap swaps the card, EMPTY row, LAST TIME row, rows fold after the first set.
- No plan, with history: opens on LAST TIME, 1 tap logs a set.
- Buddy cycle in a workout: TIPs, then HISTORY, then round again.
- Keypad (100 kg), NEXT between 2 exercises, EN and RO switch.
- KEEP CHANGES and SAVE AS A PLAN DAY? still open after SAVE (expected until T4). Phone back there acts as NOPE.

## Not tested

- Auto-save after 4 hours: it needs a change of the phone clock. I did not change system settings for it.
- Setup, LET'S GO!!! order, the empty card with no history: they need a new character (no data was cleared).
- MAKE A PLAN on the empty card (same reason).
- CRITICAL! (random, not seen), sound, haptics.
- Tickets 04–09 (not merged). Interim: edits of a plan day before the first set stay in memory only (ticket 02).

## State of the test app now

LVL 7, 30/220 XP, no plan days (removed for the no-plan test), language EN, font size 1.0.

---

# Round 2: tickets 04, 06 and 07

13 Dec 2026. Build: `5374723`, arm64 release, same phone. No app code changed.
Screenshots: `docs/moodboard/simplify-build/phone/r2/` (half size).

## Bugs, most severe first

| # | Step | Expected | Seen | Screenshot |
|---|---|---|---|---|
| R2-1 | On a plan day, pick an exercise in CHALK: EDIT → SWAP → ADD TO TODAY → DONE, or the ADD EXERCISE page → ADD TO TODAY → DONE | The card shows the picked exercise (D79, D384) | The card shows the **first** exercise of the day. The next LOG SET goes to the wrong exercise. Seen 4 times (2 swaps, 2 adds; in a workout and before the first set). | `01-before-swap.png` → `01-after-swap-first-card.png`, `01-before-add.png` → `01-after-add-first-card.png` |
| R2-2 | RO, font size 1.6: EDIT → SCOATE, or ȘTERGE PERSONAJUL | The button word fits | "PĂSTREAZĂ" breaks inside the word ("PĂSTREAZ / Ă"). The same dialog shape is used for other questions. | `02-keep-button-remove-ro-16.png`, `02-keep-button-delete-ro-16.png` |
| R2-3 | EN: open EDIT (pencil), or a card in CHALK | The label says GEAR (D415) | The label says EQUIPMENT | `03-edit-equipment.png` |
| R2-4 | In a workout, REMOVE an exercise that has sets, then tap NEXT on its NOT IN THE PLAN card | Check: NEXT goes to a plan exercise that is still to do | The off-plan card moves to the end, so NEXT opens the ADD EXERCISE page. There NEXT and LOG SET are off; only a swipe goes back. The exit sign also counts the off-plan exercise (1/3). | `04-not-in-the-plan.png`, `04-next-to-add-page.png` |

## Worked

- 06: DELETE CHARACTER → CHARACTER (sex, head, HEIGHT, MUSCLE) → CLASS with MODE → LET'S GO!!! burst → DAY 1 with
  3 exercises → LOG SET. 3 taps to the first set. FIRST SET! +60 XP, then the LEVEL 2 burst. Phone back on CLASS
  goes to CHARACTER. Setup fits at font 1.6 in Romanian.
- 07: only the level bar opens the profile. BACK, BODY | CLASS | AREA | WORKOUTS, no workout tile. Phone back:
  head editor → BODY, one workout → list, tab → home, delete question → closed. WORKOUTS has the list, a
  read-only workout and the 3 data buttons. Fits at font 1.6, EN and RO.
- 04: EDIT holds variants, SWAP, MOVE EARLIER / LATER, REMOVE. CHALK has no REMOVE. REMOVE with sets asks
  "1 SET STAYS IN THIS WORKOUT" and keeps a NOT IN THE PLAN card with no pencil. UNDO of its last set removes the
  card. SWAP asks nothing and keeps the sets. MOVE LATER works and stays after an app kill. Plan edits before the
  first set stay after an app kill. DISCARD keeps plan edits. SAVE shows no KEEP CHANGES sheet.

## Seen again from round 1 (already assigned)

Coach tip cut with "…" (now also "La fel ca data trecută. La următoarea, o re…"), card title and + NEW WORKOUT cut
with day rows.

## Notes for the owner (not bugs against the spec)

- A new character has WEIGHT 125 KG at 1.75 m. D401 says weight keeps its default.
- DELETE CHARACTER keeps the chosen language (RO stays on the new setup, the phone is EN).
- The head editor shows two BACK buttons. Both go to BODY.

## Not tested

- **Auto-save: not yet.** I did not change the phone clock (a system setting; it needs the owner's own OK).
  Instead a DAY 1 workout stays open with 1 set from 13 Dec 20:10. At the first app open after 14 Dec 00:10 the
  workout must be saved, and the Buddy must give its result line once.
- SAVE BACKUP and LOAD BACKUP (they open the share sheet and the file picker of the phone; ticket 09 changes them).
- THE DAY IS FULL (12 exercises), a forged exercise, CRITICAL!, sound, haptics. Tickets 05, 08, 09.

## State of the test app now

New character (Scrapper, Sofa mode), 2 plan days, LVL 2, one open DAY 1 workout with 1 set, language EN,
font size 1.0.

# Round 3: tickets 05 and 08, and the fixes for round-1 bugs 1–6

13 Dec 2026, build c5fd90e, OPPO CPH2781 (360 x 791 dp). Screenshots: `docs/moodboard/simplify-build/phone/r3/`.
Round-2 bugs 1–3 were not tested again (a fix is in progress).

## Bugs, most severe first

| # | Step | Expected | Seen | Screenshot |
|---|------|----------|------|------------|
| R3-1 | A plan day with other plan days, before the first set: look at the area above the day rows. EN font 1.0, and RO font 1.6 | T5: the rows stay below the card, and each row is readable | The next part of the card is cut by the rows area. At 1.0 only a thin dashed strip shows. At 1.6 in RO, "+ ÎNCĂ O SERIE" is cut through the letters. The list scrolls. | `01-sliver-above-day-row.png`, `01-one-more-set-cut-ro-16.png` |
| R3-2 | DAY sheet → REMOVE DAY (also MELT in FORGE) | Button words are in the middle, as in the LOAD BACKUP question | KEEP / REMOVE and KEEP / MELT sit at the left of their buttons. Cosmetic. | `02-remove-day-labels-left.png` |

## Round-1 bugs 1–6: all fixed

- 1: phone back on the + NEW WORKOUT chooser brings back NEXT | LOG SET. The app stays open.
- 2: the card title is not cut. LAST TIME and + NEW WORKOUT stay on one full line.
- 3: at RO 1.6 the coach bubble grows and shows the full tip.
- 4: at RO 1.6 the level bar goes under "NIV n XP >". The logo is whole.
- 5: the Buddy says "Last time: 1 set." for a set with no weight and no reps.
- 6: on Arcade Underpass, 12 loot boxes sit above UNDO.

## Ticket 05: worked

- Pencil on a plan day: name, MOVE EARLIER / LATER, REMOVE DAY (asks), DONE. Rename and MOVE work.
- One-off card: the pencil gives SAVE AS PLAN DAY and DONE.
- + NEW WORKOUT: PLAN DAY adds an empty day and opens CHALK. JUST TODAY opens an empty one-off and CHALK.
- 7 days: PLAN DAY is off and the Buddy says "PLAN IS FULL."
- No plan: BUILD A PLAN and ADD EXERCISE. BUILD A PLAN makes DAY 1 and DAY 2.
- The day rows scroll. The chooser and the DAY sheet fit at font 1.6 in Romanian.

## Ticket 08: worked

- FORGE opens from CHALK with its look and BACK. Phone back: FORGE → CHALK → closed.
- With nothing picked, FORGE IT is off and says PICK AN EXERCISE.
- A tap during the reveal jumps to NEW ITEM!. Phone back during the reveal closes at once.
- The new exercise is on the card one time. After SWAP it takes the place of the old one. A swapped exercise
  with sets stays as NOT IN THE PLAN (D387).
- Its EDIT sheet has the pencil → EDIT EXERCISE. MELT asks "ITS 2 SETS GO TOO" and "IT LEAVES 1 PLAN DAY",
  then removes it.

## Backup

- SAVE BACKUP writes the file to Download and says BACKUP SAVED. LOAD BACKUP asks, then loads: a set logged
  after the save is gone, and the XP and the open workout come back.
- Forged exercises are not in the backup file yet (D78, `lib/game/forge.dart`). They stayed on this phone only
  because the load did not remove them. A load on an empty phone was not tested.

## Not tested

- **Auto-save: still not.** The DAY 1 workout from 20:10 is gone: I saved it at about 20:25, because ticket 05
  needs a start without an open workout. A new open DAY 1 workout has its last set at 13 Dec 20:41. At the first
  app open after 14 Dec 00:45 it must be saved, and the Buddy must give its result line one time.
- BUILD A PLAN with no gear (the GEAR rack first), SAVE AS PLAN DAY (only seen, not tapped), THE DAY IS FULL,
  CRITICAL!, sound, haptics.

## State of the test app now

2 plan days, LVL 4, one open DAY 1 workout (squat sets, 4 cards), 2 forged exercises, area Arcade Underpass,
language EN, font size 1.0. One new file in Download: `pumplex_backup_2026-12-13 (1).json`.

# Round 4: all 9 tickets (NOT COMPLETE)

13 Dec 2026, build ba2566f, OPPO CPH2781. Screenshots: `docs/moodboard/simplify-build/phone/r4/`.
The phone turned to landscape at about 21:02 (auto-rotate is on). The portrait tests are still to do.

## Bugs, most severe first

| # | Step | Expected | Seen | Screenshot |
|---|------|----------|------|------------|
| R4-1 | Turn the phone to landscape on the home, before the first set | The home stays readable, or the app stays in portrait | The day title "DAY 2 TODAY" lies on top of the exercise name and the card. The scene is gone. The app has no orientation lock. No ticket or decision names landscape; it can be older than the simplify work. | `01-landscape-title-over-card.png` |

## Passed so far

- The data from the build before opens: the open workout, the XP and the past workouts stay.
- R2-1: SWAP shows the picked exercise. (ADD is still to test.)
- R2-3: the label says GEAR in EDIT and in CHALK.
- R2-4 (D436): NEXT on a NOT IN THE PLAN card goes to the next plan exercise.
- R3-2: KEEP and REMOVE are in the middle (REMOVE DAY question). (MELT is still to test.)
- 09: SAVE BACKUP, LOAD BACKUP asks, then loads. A second save is identical to the first one, with the chosen
  variant (one-leg glute bridge) and the 2 forged exercises.
- 09: a version-8 file and a broken file both show NOT A PUMPLEX BACKUP. NOTHING CHANGED.
- 09: a past workout shows TIME 26:42 (first set to FINISH), and no class or area.

## Not tested yet

R2-2, R3-1, ADD from CHALK, the full pass at font 1.0 and at 1.6 in Romanian, auto-save.
