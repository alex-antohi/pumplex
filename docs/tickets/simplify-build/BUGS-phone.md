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
