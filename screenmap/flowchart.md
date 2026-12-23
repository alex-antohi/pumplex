# PUMPLEX flowchart

**HISTORY (23 Dec 2026).** This is the wanted flow of 1 Dec 2026. The app changed after it. Do not build from it: the code and its tests are the truth, and `docs/features.md` says what the app does now.

Date: 1 Dec 2026
Status: draft 16 (all questions Q1 to Q43 are answered; the documents for the build are written, see "Documents for the build"; with the owner's answers to Q1 to Q39, check-results.md sections 9 to 15, and the workout state model; the diagrams were reviewed against the tables on 1 Dec 2026), from the owner's description, the finished phone check and the owner's answers to the open questions. It also has the owner's answers to Q17 to Q20 (check-results.md, section 10).
Source notes: screenmap/flow-notes.md, screenmap/check-results.md

Draft 8 has what a second walk of the night app showed (1 Dec 2026, with test data that the walk could change): most rows that said "from the code" are now seen on the phone. Draft 7 added screens found by a walk of the night app on the phone (1 Dec 2026) and screens that screenmap/unlinked-screens.md documents from the code; the Note column says which is which.

Draft 6 has the owner's answers of 1 Dec 2026 (check-results.md, section 9) and the results of the phone checks of 30 Nov and 1 Dec 2026 (screenmap/check-results.md, C1 to C15). A note of the owner on a passed step is also in the flowchart. R2 and R3 are cancelled and are not in the diagrams. The COPY A PAST DAY card is not in the diagrams: the owner wants it removed (C6).

This file was the source of truth for the build of 1 Dec 2026. Where the notes disagree, the later owner answer wins: 1d > 1c > 1b > 1a > 1 > 6.

## How to read

Shapes:

- `[ ... ]` rectangle: a screen, a card or a state.
- `[[ ... ]]` double box: a sheet that opens on top of a screen.
- `{{ ... }}` hexagon: a confirm dialog.
- `{ ... }` diamond: a check that the app makes by itself.
- `([ ... ])` rounded box: a start point, an opener or a link to another diagram.
- Pink node or pink link text "NEW: ...": the app does not do this now. An agent must build it.
- Link text with no "NEW:" tag: EXISTS. The app does this now.

Each link has a trigger and a target. The trigger is a button name in CAPS, a tap, a swipe, a long press or "automatic".

Key facts:

- HOME and ACTIVE WORKOUT are one screen in the code. In the app now: Today empty = HOME, Today with moves = ACTIVE WORKOUT.
- NEW (C5, C8): the owner wants that a workout starts only with START WORKOUT. Moves in Today do not start it. HOME then shows a day card with those moves.
- EDIT PLAN, the EDIT sheet, CHALK, FORGE and the confirm dialog are each ONE reusable component. Never build a second look-alike screen.
- Some diagrams repeat a component (for example the confirm dialog) as several nodes. Each node is the same component.
- A subgraph is a group of nodes on one screen. A link to the group title goes to that screen.

## D0 Overview

```mermaid
flowchart TD
  ST(["APP START"]) --> C1{"Old-app data?"}
  C1 -- "yes" --> UP["UPGRADE scene<br>SAVE BACKUP and UPGRADE or NOT NOW"]
  UP -- "SAVE BACKUP and UPGRADE" --> SA(["Phone Save as"])
  SA -- "file saved" --> C2{"Profile saved?"}
  SA -- "cancelled: a message shows, UPGRADE stays" --> UP
  UP -- "NOT NOW" --> C2
  C1 -- "no" --> C2
  C2 -- "no" --> SU(["SETUP<br>CHARACTER, CLASS, AREA, READY<br>see D1"])
  C2 -- "yes" --> HOME["HOME<br>Today empty"]
  SU -- "NEW: LET'S GO!!!, no workout started" --> HOME
  SU -- "BUILD ME ONE or I HAVE MY OWN" --> EP[["EDIT PLAN<br>see D2"]]:::sheet
  EP -- "DONE from READY" --> SU
  EP -- "DONE from HOME" --> HOME
  HOME -- "NEW: EDIT PLAN, the day of that card expanded" --> EP
  HOME -- "START WORKOUT" --> AW["ACTIVE WORKOUT<br>Today has moves<br>see D3"]
  AW -- "NEW: FINISH asks first, then the cards close" --> HOME
  AW -- "NEW: CANCEL, always visible, asks first" --> HOME
  HOME -- "ADD EXERCISE" --> CH[["CHALK<br>see D4"]]:::sheet
  AW -- "ADD EXERCISE, the last card" --> CH
  EP -- "ADD EXERCISE" --> CH
  CH -- "DONE with Today empty" --> HOME
  CH -- "NEW: DONE, opened from HOME with moves added, workout not started" --> HOME
  CH -- "DONE, opened from ACTIVE WORKOUT" --> AW
  CH -- "DONE, opened from EDIT PLAN" --> EP
  AW -- "pencil" --> ES[["EDIT sheet"]]:::sheet
  EP -- "move pencil" --> ES
  CH -- "FORGE IT" --> FG[["FORGE"]]:::sheet
  FG -- "BACK TO ADD EXERCISE or FORGE ANOTHER" --> CH
  HOME -- "tap lifter or XP bar" --> PR["PROFILE<br>see D5"]
  AW -- "tap lifter or XP bar" --> PR
  PR -- "tap the small workout tile" --> HOME
  PR -- "DELETE CHARACTER then confirm" --> SU
  classDef new fill:#ff4fa3,stroke:#f3eefc,color:#120a1f
  classDef sheet fill:#2a1a45,stroke:#3fd1ff,color:#f3eefc
```

| From | Trigger | To | Status | Note |
|---|---|---|---|---|
| APP START | automatic | Old-app data? | EXISTS | Check for old-app data first. |
| Old-app data? | yes | UPGRADE scene | EXISTS | Buttons: SAVE BACKUP and UPGRADE, NOT NOW. |
| UPGRADE scene | SAVE BACKUP and UPGRADE | Phone Save as | EXISTS | U13. From the code, not seen on the phone (`lib/main.dart` 148). The same phone screen as in PROFILE. |
| Phone Save as | file saved | Profile saved? | EXISTS | X6. From the code, not seen on the phone. Goes on to the next check. |
| Phone Save as | cancelled | UPGRADE scene | EXISTS | X6. From the code, not seen on the phone. A message shows at the bottom for 4 seconds (no button) and the UPGRADE scene stays. |
| UPGRADE scene | NOT NOW | Profile saved? | EXISTS | Goes to the next check. Phone back on the UPGRADE scene leaves the app (T1, from the code, not seen on the phone). |
| Old-app data? | no | Profile saved? | EXISTS | |
| Profile saved? | no | SETUP | EXISTS | Start at CHARACTER (D1). |
| Profile saved? | yes | HOME | EXISTS | Direct. No setup. If Today has moves, the same screen shows ACTIVE WORKOUT. |
| SETUP | LET'S GO!!! | HOME | NEW | C5. HOME with no workout started. Now the app starts a workout: Today gets starter moves. The profile is saved only here. |
| SETUP | BUILD ME ONE or I HAVE MY OWN | EDIT PLAN | EXISTS | One component, two entry states (D1). |
| EDIT PLAN | DONE from READY | SETUP | EXISTS | Back to READY. |
| EDIT PLAN | DONE from HOME | HOME | EXISTS | Back to the opener. |
| HOME | EDIT PLAN | EDIT PLAN | NEW | C7. The link exists. NEW: the day of that card opens expanded (D2). |
| HOME | START WORKOUT | ACTIVE WORKOUT | EXISTS | The moves of the day go into Today. |
| ACTIVE WORKOUT | FINISH | HOME | NEW | X2. Seen on the phone, 1 Dec 2026: the button in the workout says FINISH; WORKOUT DONE with a check is the tag on HOME after a finished workout. The button is visible on every card, also on the ADD EXERCISE card. NEW (C10): a confirm dialog asks first. Then through the WORKOUT COMPLETE! card (D3). The label stays FINISH (the owner, 1 Dec 2026). |
| ACTIVE WORKOUT | CANCEL | HOME | NEW | C10. Visible at all times, next to FINISH. A confirm dialog asks first (D3). |
| HOME | ADD EXERCISE | CHALK | EXISTS | Button of the NO PLAN card. NEW: CHALK opens fresh (C2). |
| ACTIVE WORKOUT | ADD EXERCISE | CHALK | EXISTS | X1. Seen on the phone, 1 Dec 2026: only the last card (ADD EXERCISE, no dot of its own) opens CHALK. The dots row has no + CHALK button. This is what the owner wants (Q14). |
| EDIT PLAN | ADD EXERCISE | CHALK | EXISTS | The move goes into the open day. |
| CHALK | DONE | HOME, ACTIVE WORKOUT or EDIT PLAN | EXISTS | Back to the opener. The owner's note on step 5.7: EDIT PLAN when ADD EXERCISE was pressed in EDIT PLAN, HOME when it was pressed on HOME. |
| CHALK | DONE, opened from HOME with moves added | HOME | NEW | C8. The workout is not started. The card that was the NO PLAN card shows the picked moves (D3). Now the app starts the workout. |
| ACTIVE WORKOUT | pencil | EDIT sheet | EXISTS | |
| EDIT PLAN | move pencil | EDIT sheet | EXISTS | |
| CHALK | FORGE IT | FORGE | EXISTS | |
| FORGE | BACK TO ADD EXERCISE or FORGE ANOTHER | CHALK | EXISTS | |
| HOME / ACTIVE WORKOUT | tap lifter or XP bar | PROFILE | EXISTS | The workout stays, small. |
| PROFILE | tap the small workout tile | HOME | EXISTS | Or ACTIVE WORKOUT, same screen. PROFILE has no BACK button; the owner wants it kept so (C15, steps 6.2 and 6.10). |
| PROFILE | DELETE CHARACTER then confirm | SETUP | EXISTS | As a new install. |

## D1 Setup

```mermaid
flowchart LR
  ST(["APP START, no profile<br>or DELETE CHARACTER"]) --> CH["CHARACTER<br>step 1"]
  CH -- "male or female, EN or RO, sliders HEIGHT WEIGHT MUSCLE" --> CH
  CH -- "tap the head" --> HP[["Head panel<br>SKIN, HAIR, FACIAL HAIR"]]:::sheet
  HP -- "DONE" --> CH
  CH -- "NEXT: CLASS" --> CL["CLASS<br>step 2<br>with DIFFICULTY slider"]
  CL -- "swipe card or tap dot, DIFFICULTY slider" --> CL
  CL -- "BACK" --> CH
  CL -- "NEXT: STARTING AREA" --> AR["AREA<br>step 3"]
  AR -- "swipe card or tap dot" --> AR
  AR -- "BACK" --> CL
  AR -- "NEXT: READY?" --> RD["READY<br>step 4<br>rows CLASS, GEAR, DIFFICULTY, AREA"]
  RD -- "BACK" --> AR
  RD -. "NEW: remove the row pencils. The user changes a value with BACK" .-> RN["NEW: READY rows have NO pencils"]:::new
  RD -- "BUILD ME ONE" --> EP[["EDIT PLAN<br>one component<br>entry 1: prefilled"]]:::sheet
  RD -- "I HAVE MY OWN" --> EP
  EP -- "DONE" --> RD
  RD -- "NEW: LET'S GO!!! after a plan choice, Today stays empty" --> HM(["HOME<br>workout not started"])
  RD -. "NEW: LET'S GO!!! with no plan choice does not go on. A message says: pick BUILD ME ONE or I HAVE MY OWN" .-> RM["NEW: LET'S GO!!! needs a plan choice"]:::new
  EP -.- EN["Entry 2 of EDIT PLAN: empty, day 1 only, expanded"]
  HP -- "tap the head area, no DONE" --> CH
  RD -- "LET'S GO!!!: a big text shows first" --> BU["LET'S GO!!! burst<br>a big text over the screen"]
  BU -- "automatic" --> HM
  CH -- "phone back" --> LV(["App closes"])
  CL -- "phone back" --> LV
  AR -- "phone back" --> LV
  RD -- "phone back" --> LV
  classDef new fill:#ff4fa3,stroke:#f3eefc,color:#120a1f
  classDef sheet fill:#2a1a45,stroke:#3fd1ff,color:#f3eefc
```

| From | Trigger | To | Status | Note |
|---|---|---|---|---|
| APP START | no profile, or DELETE CHARACTER | CHARACTER | EXISTS | |
| CHARACTER | male or female, EN or RO, sliders | CHARACTER | EXISTS | The lifter changes live. |
| CHARACTER | tap the head | Head panel | EXISTS | SKIN, HAIR, FACIAL HAIR. |
| Head panel | DONE | CHARACTER | EXISTS | |
| CHARACTER | NEXT: CLASS | CLASS | EXISTS | |
| CLASS | swipe card or tap dot, DIFFICULTY slider | CLASS | EXISTS | A class sets the gear and the default area. DIFFICULTY has 6 stops. Difficulty is part of the CLASS step. |
| CLASS | BACK | CHARACTER | EXISTS | |
| CLASS | NEXT: STARTING AREA | AREA | EXISTS | |
| AREA | swipe card or tap dot | AREA | EXISTS | |
| AREA | BACK | CLASS | EXISTS | |
| AREA | NEXT: READY? | READY | EXISTS | |
| READY | BACK | AREA | EXISTS | |
| READY | (row pencils) | none | NEW | C1. Remove the pencils on the four rows. The user changes a value with BACK. |
| READY | BUILD ME ONE | EDIT PLAN | EXISTS | Entry 1: prefilled from class, difficulty and gear (D141). Opens the edited built plan again. |
| READY | I HAVE MY OWN | EDIT PLAN | EXISTS | Entry 2: empty. Day 1 only, expanded, no moves. Keeps its own plan, apart from the built plan. |
| EDIT PLAN | DONE | READY | EXISTS | Not to HOME. |
| Head panel | tap the head area | CHARACTER | EXISTS | T7. Seen on the phone, 1 Dec 2026: a tap on the big head closes the panel with no DONE. The panel has the title YOUR HEAD and the rows SKIN (LIGHT, DEEP), HAIR (BROWN, BLONDE) and FACIAL HAIR (NONE, BEARD). |
| READY | LET'S GO!!! | LET'S GO!!! burst | EXISTS | U8. Seen on the phone, 1 Dec 2026: a pink star with the text LET'S GO!!! and confetti over the screen, for about 2 seconds. |
| LET'S GO!!! burst | automatic | HOME (wanted), ACTIVE WORKOUT (now) | EXISTS | Seen on the phone, 1 Dec 2026, after BUILD ME ONE: the burst closes by itself. Then the app shows the ACTIVE WORKOUT of the first plan day (FULL BODY A 0/3, first card SQUAT), not HOME. This is the behaviour that item 5 changes (C5). |
| CHARACTER, CLASS, AREA or READY | phone back | App closes | EXISTS | T1. Seen on the phone, 1 Dec 2026 on the CLASS step: phone back closes the app. On the next open the setup starts again at CHARACTER. Use BACK to go one step back. |
| CLASS, AREA or READY | NEXT buttons | next step | EXISTS | X10. Seen on the phone, 1 Dec 2026: the real labels are NEXT: CLASS (on CHARACTER), NEXT: STARTING AREA (on CLASS) and NEXT: READY? (on AREA). READY has BACK and LET'S GO!!!, the question GOT A PLAN? and the buttons BUILD ME ONE and I HAVE MY OWN. |
| READY | LET'S GO!!! | HOME | NEW | C5. No workout is started: Today stays empty and HOME shows the NEXT UP card with START WORKOUT. Now the app puts starter moves in Today, so it opens on ACTIVE WORKOUT. EXISTS: the plan chosen last is used. With no choice, HOME gets the built starter plan. |
| READY | LET'S GO!!! with no plan choice | READY | NEW | C17 (the owner's answer to Q23, 1 Dec 2026). The app does not go on. It tells the user to pick BUILD ME ONE or I HAVE MY OWN. Now the app goes on and builds a starter plan by itself. I HAVE MY OWN with no exercise counts as a choice: HOME then shows the NO PLAN card (the owner, Q34, 1 Dec 2026). |

## D2 EDIT PLAN

```mermaid
flowchart TD
  RDY(["READY"]) -- "BUILD ME ONE: prefilled" --> EP
  RDY -- "I HAVE MY OWN: empty, day 1 open" --> EP
  HM(["HOME<br>NEXT UP, OR cards"]) -- "NEW: EDIT PLAN link, the day of that card opens expanded" --> EP
  HM -- "MAKE A PLAN on the NO PLAN or LAST TIME card" --> EP
  EP["EDIT PLAN<br>all days collapsed"] -- "tap the day or its pencil" --> DX["Day expanded"]
  DX -- "check" --> EP
  EP -- "arrow up or arrow down: the day moves" --> EP
  EP -- "+ ADD DAY: new day, expanded" --> DX
  EP -- "day trash" --> CD{{"confirm dialog<br>delete this day or this move"}}:::sheet
  DX -- "move trash" --> CD
  CD -- "yes or no: back to EDIT PLAN" --> EP
  DX -- "name tiles, move arrows" --> DX
  DX -- "ADD EXERCISE" --> CK[["CHALK<br>see D4"]]:::sheet
  CK -- "DONE" --> DX
  DX -- "move pencil" --> ES[["EDIT sheet<br>see D4"]]:::sheet
  ES -- "DONE" --> DX
  EP -- "PASTE MY LIST" --> PS[["PASTE MY LIST sheet<br>text box, READ IT, preview, USE THIS PLAN"]]:::sheet
  PS -- "READ IT: the preview shows the moves found and the lines not found, or no move found" --> PS
  PS -- "NEW: USE THIS PLAN asks first, every time" --> CO{{"NEW: confirm dialog<br>this overwrites the existing plan"}}:::new
  CO -- "NEW: yes, EDIT PLAN gets the pasted days" --> EP
  CO -- "NEW: no" --> PS
  PS -- "NEW: BACK, EDIT PLAN as it was, unsaved changes kept" --> EP
  PS -- "phone back" --> EP
  EP -- "DONE or close: the opener was READY" --> RDY
  EP -- "DONE or close: the opener was HOME" --> HM
  classDef new fill:#ff4fa3,stroke:#f3eefc,color:#120a1f
  classDef sheet fill:#2a1a45,stroke:#3fd1ff,color:#f3eefc
```

| From | Trigger | To | Status | Note |
|---|---|---|---|---|
| READY | BUILD ME ONE | EDIT PLAN | EXISTS | Prefilled. |
| READY | I HAVE MY OWN | EDIT PLAN | EXISTS | Empty plan: one open, empty day (`PlanSheet.initState`). |
| HOME | EDIT PLAN link | EDIT PLAN | NEW | C7. The day of that card opens expanded. Now the app opens the day that was open last (`_lastOpenDay`), or all days closed. |
| HOME | MAKE A PLAN | EDIT PLAN | EXISTS | On the NO PLAN card (no plan) and on the LAST TIME card. X7, from the code, not seen on the phone: with a plan that has only empty days, the link says EDIT PLAN. Seen on the phone, 1 Dec 2026: with a plan, the FREE WORKOUT card (tag NO PLAN) has only ADD EXERCISE and no MAKE A PLAN link (Q17). |
| EDIT PLAN | tap the day or its pencil | Day expanded | EXISTS | Seen on the phone, 1 Dec 2026: the title is YOUR PLAN; PASTE MY LIST top right; the open day shows its name, the number of moves, the arrows, a check and a trash; the name tiles are FULL BODY, FULL BODY A, FULL BODY B, PUSH DAY, PULL DAY, LEG DAY, UPPER BODY, LOWER BODY; MOVES with arrows, pencil and trash for each; ADD EXERCISE, + ADD DAY and DONE. |
| Day expanded | check | EDIT PLAN | EXISTS | The day collapses. |
| EDIT PLAN | arrow up or arrow down | EDIT PLAN | EXISTS | The day moves up or down. |
| EDIT PLAN | + ADD DAY | Day expanded | EXISTS | The new day is expanded. |
| EDIT PLAN | day trash | confirm dialog | EXISTS | Text: delete this day. |
| Day expanded | move trash | confirm dialog | EXISTS | Text: delete this move. Same component. |
| confirm dialog | yes or no | EDIT PLAN | EXISTS | Yes deletes. No keeps. |
| Day expanded | name tiles | Day expanded | EXISTS | Sets the day name. The same tile again clears it. |
| Day expanded | move arrows | Day expanded | EXISTS | Changes the order of the moves. |
| Day expanded | ADD EXERCISE | CHALK | EXISTS | On each expanded day. The move goes into this day. NEW: CHALK opens fresh (C2, see D4). |
| CHALK | DONE | Day expanded | EXISTS | DONE only closes. The move is in the day already. |
| Day expanded | move pencil | EDIT sheet | EXISTS | |
| EDIT sheet | DONE | Day expanded | EXISTS | |
| PASTE MY LIST sheet | phone back | EDIT PLAN | EXISTS | T3. Seen on the phone, 1 Dec 2026: the sheet closes, EDIT PLAN is as it was. The sheet shows a text box with a sample list (Push day, Bench press 3x8, Overhead press 3x10) and READ IT. |
| EDIT PLAN | PASTE MY LIST | PASTE MY LIST sheet | EXISTS | |
| PASTE MY LIST sheet | READ IT | PASTE MY LIST sheet | EXISTS | The sheet shows, per day, the moves found and the lines not found. With nothing found it says that no move was found. The app does this now and it stays (C4). |
| PASTE MY LIST sheet | USE THIS PLAN | confirm dialog (overwrite) | NEW | C4. The button exists. NEW: the shared confirm dialog (`confirmRemove`) asks first: this overwrites the existing plan. It asks every time (the owner, 1 Dec 2026). |
| confirm dialog (overwrite) | yes | EDIT PLAN | NEW | EDIT PLAN gets the pasted days. |
| confirm dialog (overwrite) | no | PASTE MY LIST sheet | NEW | No change. |
| PASTE MY LIST sheet | BACK | EDIT PLAN | NEW | C4. A new button with the label BACK (the owner, 1 Dec 2026). EDIT PLAN is as it was. The user's unsaved changes are kept. |
| EDIT PLAN | DONE or close | READY or HOME | EXISTS | Back to the opener. Close with no DONE keeps the changes (D137). From setup, DONE goes to READY. From HOME, EDIT PLAN saves and goes back to HOME. |

## D3 HOME and ACTIVE WORKOUT

```mermaid
flowchart TD
  subgraph HMG["HOME: Today empty. Swipe left or right"]
    NU["NEXT UP card<br>and OR cards: other plan days"]
    LT["LAST TIME AGAIN card<br>only with no plan"]
    NP["NO PLAN card<br>FREE WORKOUT"]
    HD["NEW: REMOVED<br>the WORKOUT DONE tag after a finished workout"]:::new
    PC["NEW: day card with the moves picked in CHALK<br>workout not started"]:::new
  end
  RDY(["READY<br>see D1"]) -- "NEW: LET'S GO!!!, no workout started" --> NU
  NU -- "START WORKOUT" --> MC
  NU -. "NEW: also after a finished workout today, START WORKOUT starts a new workout with no sets" .-> SN["NEW: a workout is a session<br>FINISH makes it a past session"]:::new
  LT -- "START WORKOUT" --> MC
  NU -- "NEW: EDIT PLAN, the day of that card expanded" --> EP[["EDIT PLAN"]]:::sheet
  LT -- "MAKE A PLAN" --> EP
  NP -- "MAKE A PLAN" --> EP
  NP -- "ADD EXERCISE" --> CK[["CHALK<br>ADD TO TODAY"]]:::sheet
  AP(["App start or resume<br>after a training day"]) -- "automatic" --> RC["LAST TIME recap card"]
  RC -- "tap or after 4 seconds" --> NU
  subgraph AWG["ACTIVE WORKOUT: Today has moves. One card per move. Swipe"]
    MC["Move card<br>SET panel with set pips, n SETS tag, tags, star, pencil, trash, FINISH"]
    HI["History lines: past days of this move<br>the date, then weight, reps and sets<br>newest first, max 5 days"]
  end
  MC -. "EXISTS" .- HI
  NU -. "NEW: after FINISH, HOME is in the state workout not started, with no tag" .- HD
  NU -- "tap a dot: jump to that card" --> NU
  MC -- "tap a dot: jump to that card" --> MC
  MC -- "UNDO chip after a set: a tap takes back the set. NEW: the chip stays visible next to the set. Tap a set pip: that set is edited" --> MC
  MC -- "hold minus or plus on KG or REPS: steps of 5" --> MC
  MC -- "tap a small animal in the scene: it moves faster" --> MC
  MC -- "a set raises the level" --> LU["LEVEL UP card<br>closes by itself or on a tap"]
  LU -- "automatic or a tap" --> MC
  LU -- "SEE IT, only when the level unlocks a new mark colour" --> PR
  MC -- "log a set: minus, plus, tap number then keypad OK, tap object +1, hold object -1" --> MC
  MC -- "star: favorite on or off" --> MC
  MC -- "pencil" --> ES[["EDIT sheet"]]:::sheet
  ES -- "DONE, or REMOVE then confirm" --> MC
  MC -- "trash" --> CD{{"confirm dialog<br>REMOVE? sets go too, with their XP"}}:::sheet
  CD -- "yes, moves left" --> MC
  CD -- "yes, last move gone" --> NU
  CD -- "no" --> MC
  MC -- "ADD EXERCISE, the last card" --> CK
  CK -- "DONE, opened from the workout" --> MC
  CK -- "NEW: DONE, opened from HOME with moves added" --> PC
  PC -- "NEW: START WORKOUT" --> MC
  MC -- "NEW: CANCEL, always visible, next to FINISH" --> CC{{"NEW: confirm dialog<br>cancel the started workout?"}}:::new
  CC -- "NEW: yes, the sets of this workout and their XP are deleted, the level goes back if needed, HOME shows the card as before the start" --> NU
  CC -- "NEW: no" --> MC
  MC -- "NEW: FINISH, always visible, asks first" --> CF{{"NEW: confirm dialog<br>finish the workout?"}}:::new
  CF -- "NEW: no" --> MC
  CF -- "NEW: yes" --> WC["WORKOUT COMPLETE! card<br>sets and XP"]
  WC -- "automatic, closes by itself" --> QS{"Today against the plan day?"}
  QS -- "Today differs from the plan day" --> KP[["KEEP CHANGES FOR NEXT TIME?<br>KEEP or NOPE"]]:::sheet
  QS -- "no plan day" --> SV[["SAVE AS A PLAN DAY?<br>SAVE AS or NOPE"]]:::sheet
  QS -- "same as the plan day" --> NU
  KP -- "KEEP: the changes go into that plan day. NOPE: no change" --> NU
  SV -- "SAVE AS or NOPE" --> NU
  NU -- "tap lifter or XP bar" --> PR(["PROFILE<br>see D5"])
  MC -- "tap lifter or XP bar" --> PR
  classDef new fill:#ff4fa3,stroke:#f3eefc,color:#120a1f
  classDef sheet fill:#2a1a45,stroke:#3fd1ff,color:#f3eefc
```

Reading note: the cards in the HOME group are the cards of one screen; the user swipes between them. "NU" stands for the whole HOME screen. A link into NU means: go to HOME with the workout not started. A link into MC means: go to ACTIVE WORKOUT.

| From | Trigger | To | Status | Note |
|---|---|---|---|---|
| READY | LET'S GO!!! | HOME | NEW | C5. No workout is started. Today is empty. The NEXT UP card shows with START WORKOUT (D1). |
| App start or resume | automatic, after a training day | LAST TIME recap card | EXISTS | |
| LAST TIME recap card | tap or after 4 seconds | HOME | EXISTS | |
| NEXT UP or OR card | START WORKOUT | Move card | EXISTS | The moves of the day go into Today. One tap. Seen on the phone, 1 Dec 2026: on a day with a finished workout the cards open with the earlier sets of today already on them (for example 3 SETS, SET 3), and the day tag in the scene shows PUSH DAY 3/3 with a check (Q18). |
| NEXT UP or OR card | START WORKOUT, after a workout was finished today | Move card | NEW | C16 (the owner's answer to Q18, 1 Dec 2026). START WORKOUT always starts a new workout with no sets. A finished workout is a past session, also on the same day. Now the app opens the cards with the sets of the finished workout on them (seen on the phone). |
| HOME | tap a dot | the card of that dot | EXISTS | T5. Seen on the phone, 1 Dec 2026: three dots on HOME. A tap on a dot jumps to that card. |
| HOME | WORKOUT DONE tag | none | EXISTS | U7. Seen on the phone, 1 Dec 2026: the tag WORKOUT DONE with a check, bottom right in the dots row, after a finished workout. It has no tap. In the workout the same place has the FINISH button. |
| HOME | WORKOUT DONE tag | none | NEW | C23 (the owner's answer to Q29, 1 Dec 2026). REMOVE the tag. After FINISH and the confirm, HOME is in the state "workout not started", so there is no WORKOUT DONE label. |
| LAST TIME AGAIN card | START WORKOUT | Move card | EXISTS | Only with no plan. The card stays (the owner, 1 Dec 2026). |
| NEXT UP or OR card | EDIT PLAN | EDIT PLAN | NEW | C7. The link exists. NEW: it opens with the day of that card expanded (D2). |
| LAST TIME AGAIN card | MAKE A PLAN | EDIT PLAN | EXISTS | |
| NO PLAN card | MAKE A PLAN | EDIT PLAN | EXISTS | Only with no plan. |
| NO PLAN card | ADD EXERCISE | CHALK | EXISTS | This is the only ADD EXERCISE button on HOME (D142). The button is ADD TO TODAY in CHALK. NEW: CHALK opens fresh (C2, step 3.6). Seen on the phone, 1 Dec 2026: this card (tag NO PLAN, title FREE WORKOUT, text "Pick each exercise yourself.") also shows when a plan exists. It is the second card after NEXT UP, with only ADD EXERCISE (Q17). |
| NO PLAN card | (the card) | none | EXISTS | The card also shows when a plan exists. The owner (Q17, 1 Dec 2026): this is right. NO PLAN means a workout of today outside the plan, with exercises the user picks. No change. |
| CHALK | DONE, opened from HOME with moves added | Day card with the picked moves | NEW | C8 (step 3.8). HOME shows. The card that was the NO PLAN card shows the moves picked in CHALK. The workout is not started, if it was not started before the add. Now the app returns to HOME but it starts the workout (the owner, 1 Dec 2026). |
| Day card with the picked moves | START WORKOUT | Move card | NEW | C8. The card has only START WORKOUT. No ADD EXERCISE on it: the user adds more in CHALK before DONE (the owner, 1 Dec 2026). |
| COPY A PAST DAY card | (the card) | none | NEW | C6. Remove the card from HOME. It is not in the diagram. Seen on the phone, 1 Dec 2026: it is the third card, with the title TODAY IS EMPTY, the text "Copy a past day, or add exercises.", a left and a right arrow around a date (for example MON 30 NOV), the moves of that day, the button COPY 2 CARDS (the number follows the day) and the small text "CARDS ONLY, NOT THE SETS.". The left arrow goes to the older day. |
| Move card | log a set | Move card | EXISTS | Minus and plus on KG and REPS. A tap on a number opens the keypad sheet (OK). A tap on the object in the scene gives +1 set and XP. A hold gives -1 set. A level up shows a LEVEL card that closes by itself. Seen on the phone, 1 Dec 2026: minus and plus change the open set (SET 3, the pip showed 2.5x and the count stayed 3 SETS); the tap on the object added set 4, XP went 140 to 158, the counter in the scene went 03 to 04, and the UNDO chip showed. The keypad sheet has the digits, a dot, DEL and OK, and shows the value with KG or REPS; a tap outside it closes it with no change (T3). |
| Move card | UNDO chip, set pips, n SETS tag | Move card | EXISTS | U4, U5. Seen on the phone, 1 Dec 2026: after a set the dots row shows the tag "4 SETS" and a chip with an arrow and UNDO. A tap on UNDO takes back the newest set: XP went back to 140 and the tag to 3 SETS. The strip above KG and REPS has one pip per set, for example "1 . --x--" and "3 . 2.5x--"; the open set is marked. The chip shows for 5 seconds (from the code). A tap on a pip picks the set to edit (from the code, not seen). |
| Move card | UNDO chip | Move card | NEW | C22 (the owner's answer to Q29, 1 Dec 2026). The chip stays visible next to the set; it does not go away after 5 seconds. A tap undoes the set. The chip shows on every card that has a set; a tap undoes the last set of that card (the owner, Q45, 1 Dec 2026; this replaces Q33). |
| Move card | hold minus or plus | Move card | EXISTS | T6. Seen on the phone, 1 Dec 2026: a hold of about 2 seconds on the KG plus took the weight from empty to 45. |
| Move card | tap a small animal in the scene | Move card | EXISTS | U14. Seen in part on the phone, 1 Dec 2026: a small animal shows in the scene and was tapped. The effect (it moves faster, `lib/views/area_life.dart` 782) cannot be judged from a still picture. |
| Move card | a set raises the level | LEVEL UP card | EXISTS | U1. Seen on the phone, 1 Dec 2026: the screen dims and a pink card shows LEVEL 12 with one line of text under it. It closes by itself after a few seconds. The set that raised the level also showed CRITICAL! and a bigger XP number in the scene. |
| LEVEL UP card | SEE IT | PROFILE | EXISTS | U2. From the code, not seen on the phone (`lib/views/intro.dart` 195, `lib/main.dart` 536): level 12 unlocked no new mark colour, so the button did not show. It opens PROFILE on the AREA tab and drops the KEEP / SAVE question. |
| LEVEL UP card | (the card) | none | EXISTS | The owner (Q29, 1 Dec 2026): it closes by itself; keep it. |
| CHALK | a move is picked but is not in Today | CHALK preview card | DEAD CODE | U3. Not in the diagram. From the code, and NOT reachable: the card needs `selectExercise` in `lib/store.dart`, and nothing in `lib/` calls it (checked on 1 Dec 2026). On the phone, a close of CHALK with a picked word showed no such card. Treat it as code that nothing opens. |
| Move card | star | Move card | EXISTS | Favorite on or off. |
| Move card | History lines | none | NEW | C9 (step 4.3). Wanted: the card shows the last date the user did the move, with the weight, the reps and the sets. The code has history lines (one line per past day, max 5 days; D111, D116), but the owner saw nothing on the card (1 Dec 2026). Find the cause first (item 14). Seen on the phone, 1 Dec 2026: the cards of Smith Machine Bench Press and Glute Bridge show no history lines. |
| Move card | pencil | EDIT sheet | EXISTS | C14 (D4): for a forged move the name in the sheet gets an edit icon; a tap on the name opens FORGE (edit). |
| EDIT sheet | DONE, or REMOVE then confirm | Move card | EXISTS | REMOVE asks the confirm dialog first (D4). When the last move goes, HOME shows. |
| Move card | trash | confirm dialog | EXISTS | X9. Seen on the phone, 1 Dec 2026: the dialog says REMOVE? and "3 SETS GO TOO, WITH THEIR XP." (the number follows the move), with the buttons KEEP and REMOVE. The sets and their XP are deleted with the move. |
| confirm dialog | yes, moves left | Move card | EXISTS | |
| confirm dialog | yes, last move gone | HOME | EXISTS | |
| confirm dialog | no | Move card | EXISTS | |
| Move card | ADD EXERCISE | CHALK | EXISTS | X1. ADD EXERCISE is the last card. Seen on the phone, 1 Dec 2026: there is no + CHALK button in the dots row, and the last card has no dot of its own. The owner: ADD EXERCISE on the last card is what he wants; step 4.14 had the wrong text (C11, closed). |
| CHALK | DONE, opened from the workout | Move card | EXISTS | Back to the opener. |
| Move card | CANCEL | confirm dialog (cancel) | NEW | C10. CANCEL is visible at all times in an active workout, next to FINISH. It opens the shared confirm dialog (`confirmRemove`), the same as for a delete. Seen on the phone, 1 Dec 2026: there is no CANCEL in the workout now. Which sets it deletes: only the sets of this workout (the next rows). |
| confirm dialog (cancel) | yes | HOME | NEW | C10. The workout leaves the started state. The logged sets of this workout are deleted, and their XP too. HOME shows the same day card as before the start, with its moves and START WORKOUT, as if START WORKOUT was never tapped (the owner, 1 Dec 2026). |
| confirm dialog (cancel) | yes, which sets | HOME | NEW | C16 (the owner's answer to Q19, 1 Dec 2026). CANCEL deletes only the sets logged in the workout that START WORKOUT opened. Sets of an earlier, finished workout of today stay. |
| confirm dialog (cancel) | yes, the level | HOME | NEW | The owner's answer to Q21, 1 Dec 2026: when the removed XP takes the user below the level, the level goes back down too. |
| confirm dialog (cancel) | yes, workout started from the card with the picked moves | Day card with the picked moves | NEW | The owner's answer to Q22, 1 Dec 2026: HOME shows that same card with the picked exercises and START WORKOUT. |
| confirm dialog (cancel) | no | Move card | NEW | The workout stays. |
| Move card | FINISH | confirm dialog (finish) | NEW | C10. X2. Seen on the phone, 1 Dec 2026: the button is called FINISH, bottom right, on every card. The label stays FINISH (the owner, 1 Dec 2026). The button exists. NEW: it opens the shared confirm dialog first. |
| confirm dialog (finish) | yes | WORKOUT COMPLETE! card | NEW | Then as now. |
| confirm dialog (finish) | no | Move card | NEW | The workout stays. |
| WORKOUT COMPLETE! card | automatic | Check on Today | EXISTS | Closes by itself (now after 3 seconds). |
| Check on Today | Today differs from the plan day | KEEP CHANGES FOR NEXT TIME? sheet | EXISTS | Buttons KEEP and NOPE. KEEP: the changed exercises go into that plan day. NOPE: no change. The owner checked it: the app does this (C12, closed). |
| Check on Today | no plan day | SAVE AS A PLAN DAY? sheet | EXISTS | Buttons SAVE AS and NOPE. |
| Check on Today | same as the plan day | HOME | EXISTS | |
| KEEP or SAVE sheet | any button | HOME | EXISTS | Workout not started. |
| HOME or Move card | tap lifter or XP bar | PROFILE | EXISTS | The workout stays, small. |

The day tag in the scene (for example PUSH DAY 0/1) has no tap. The phone back button leaves the app. The sets are saved. On the same day the app opens on ACTIVE WORKOUT again.

## D4 CHALK, FORGE and the EDIT sheet

```mermaid
flowchart TD
  subgraph CHG["CHALK: one component"]
    PK["Picker<br>VIBE SELECTION body parts<br>GEAR RACK tools<br>MOVE SELECTION"]
    MS["MOVE SELECTION tiles"]
    ET["EDIT TILES<br>hide or show tiles<br>a minus on each tile, a HIDDEN list"]
    RS["Results: move cards"]
  end
  OP(["Opener<br>HOME, ACTIVE WORKOUT or EDIT PLAN"]) -- "ADD EXERCISE, or the swap icon of the EDIT sheet" --> PK
  PK -. "NEW: on each open, no body part, no tool and no move is kept" .-> FR["NEW: CHALK opens fresh, on the picker"]:::new
  PK -- "tap a body part: filter only" --> PK
  PK -- "long press a tool: my gear on or off" --> PK
  PK -- "tap a tool" --> RS
  PK -- "tap the MOVE SELECTION header: the tiles open or close in place" --> MS
  PK -- "FORGE IT above DONE, when the picked words give 0 exercises" --> FO
  MS -- "tap a tile" --> RS
  MS -- "pencil" --> ET
  ET -- "check" --> MS
  RS -- "NEW: FILTERS, all picked filters are removed, nothing is selected" --> PK
  RS -- "x on a word: drops the word. Variation chips" --> RS
  RS -- "NEW: ADD TO TODAY or add to the day, CHALK stays on the results, on the same card" --> RS
  RS -- "REMOVE on a card in Today" --> CD1{{"confirm dialog"}}:::sheet
  CD1 -- "yes or no" --> RS
  RS -- "FORGE IT at the end of the list" --> FO[["FORGE<br>MOVE, TOOL, PATTERN words, BODY and MUSCLE chips, NICKNAME keyboard"]]:::sheet
  CHG -- "DONE, or phone back, swipe down, tap outside" --> OP
  FO -- "BACK TO ADD EXERCISE: back to the exercise selection list" --> RS
  FO -- "FORGE IT, needs a move" --> AN["ANVIL reveal"]
  AN -- "automatic" --> NI["NEW ITEM! card"]
  AN -- "tap: TAP TO SKIP" --> NI
  FO -- "tap the MOVE, TOOL or PATTERN box" --> FC["Chip list for that box<br>+ TYPE THE MOVE, + TYPE THE TOOL, + TYPE THE PATTERN"]
  FC -- "tap a chip: the box is filled" --> FO
  FC -- "+ TYPE THE ..." --> KB["FORGE keyboard<br>letters with Romanian letters, DEL, SPACE, OK"]
  KB -- "OK" --> FO
  NI -- "NEW: the card has no button. It closes by itself after 3 seconds. Then the first CHALK screen shows. From a plan day the text is ADDED TO THE DAY" --> PK
  OP2(["Opener<br>workout card pencil<br>or plan-day move pencil"]) -- "pencil" --> ES
  ES[["EDIT sheet<br>one entry to edit a move"]]:::sheet -- "variation chip, MOVE EARLIER, MOVE LATER: sheet stays" --> ES
  ES -- "swap icon at the top right, with sets: confirm dialog first. The first pick takes the place. NEW: CHALK opens with the words of the swapped move" --> PK
  ES -- "REMOVE" --> CD2{{"confirm dialog"}}:::sheet
  CD2 -- "yes: the move goes" --> OP2
  CD2 -- "no" --> ES
  ES -- "DONE" --> OP2
  ES -- "NEW: tap the move name, it has an edit icon, forged moves only" --> FE["FORGE edit mode"]
  FE -- "NEW: SAVE or BACK return to the EDIT sheet" --> ES
  FE -- "MELT. NEW: MELT has a trash icon" --> CD3{{"confirm dialog"}}:::sheet
  CD3 -- "yes: the move is deleted" --> OP2
  CD3 -- "no" --> FE
  RLP["NEW: REMOVED<br>long press on the move name that opens FORGE"]:::new -. "NEW: D83 changes, this link is removed" .-> FE
  classDef new fill:#ff4fa3,stroke:#f3eefc,color:#120a1f
  classDef sheet fill:#2a1a45,stroke:#3fd1ff,color:#f3eefc
```

| From | Trigger | To | Status | Note |
|---|---|---|---|---|
| Opener | ADD EXERCISE | CHALK picker | EXISTS | Openers: HOME NO PLAN card, ACTIVE WORKOUT last card, EDIT PLAN day. There is no + CHALK button (X1, seen on the phone, 1 Dec 2026). The EDIT sheet swap icon opens CHALK too. Seen on the phone, 1 Dec 2026: the CHALK title is ADD EXERCISE and the picker shows the MOVE SELECTION fold open and the VIBE SELECTION fold with the body parts SHOULDERS, CHEST, ARMS, CORE, LEGS, BACK, the WHOLE BODY words JUMP, CARRY, CARDIO, and the GEAR RACK (TAP A TOOL) with BARBELL, EZ BAR, DUMBBELL, KETTLEBELL, BODY WEIGHT, CABLE, MACHINE, SMITH MACHINE, BANDS, BALL, RINGS / TRX. DONE is at the bottom. |
| CHALK | each open | Picker, fresh | NEW | C2. CHALK opens with no state kept: no body part, no tool, no move. It shows the picker, not the results. Now DONE clears the words; a close with no DONE keeps them. The owner checked it from EDIT PLAN (steps 2.13, 2.16a) and from HOME (step 3.6): it holds for each open. |
| Picker | tap a body part | Picker | EXISTS | A body part only filters. It does not open results. Seen on the phone, 1 Dec 2026: after a word is picked (CARDIO), the words that do not fit are dimmed. A tap on a picked word picks it off again and the picker stays. Seen on the phone, 1 Dec 2026: after SWAP and DONE the next CHALK from a workout still had the BARBELL word picked (this is the behaviour that C2 changes). |
| Picker | long press a tool | Picker | EXISTS | Turns the tool on or off in my gear (D89). |
| Picker | tap a tool (or a move word) | Results | EXISTS | |
| Picker | MOVE SELECTION | MOVE SELECTION tiles | EXISTS | T4. MOVE SELECTION and VIBE SELECTION are folds on the same screen, with a chevron: a tap on the header opens or closes the section. It is not a second screen. The tiles are PRESS, BENCH, FLY, PULLOVER, CURL, WRIST CURL, RAISE, ROW, SQUAT, LUNGE, DEADLIFT, HIP THRUST, BRIDGE, PULL-UP, PUSH-UP, DIP, EXTENSION, PUSHDOWN, KICKBACK, PULLDOWN, CRUNCH, PLANK, SHRUG (seen on the phone, 1 Dec 2026). |
| Picker | FORGE IT above DONE | FORGE | EXISTS | U9. Seen on the phone, 1 Dec 2026 with PLANK, LEGS and KETTLEBELL picked (0 exercises): a pink button with a hammer icon and FORGE IT shows above DONE. A tap opens FORGE with MOVE PLANK and TOOL KETTLEBELL filled in. |
| Picker | FORGE IT above DONE | (the button) | EXISTS | The owner (Q29, 1 Dec 2026): it stays as it is. |
| MOVE SELECTION tiles | tap a tile | Results | EXISTS | |
| MOVE SELECTION tiles | pencil | EDIT TILES | EXISTS | Hide or show tiles. Seen on the phone, 1 Dec 2026: the pencil on the fold header turns into a check, each tile gets a minus, and a HIDDEN list shows under the tiles. |
| EDIT TILES | check | MOVE SELECTION tiles | EXISTS | |
| Results | FILTERS | Picker | NEW | C13 (step 5.5). The link exists. NEW: FILTERS removes all picked filters. Nothing is selected on the first CHALK screen; the user starts again (the owner, 1 Dec 2026). |
| Results | x on a word, variation chips | Results | EXISTS | |
| Results | ADD TO TODAY or add to the day | Results | NEW | C3. After the add, CHALK stays on the results, on the same card. The user can add more or tap DONE. Now the app goes back to the picker after the add (step 2.15). EXISTS: the button shows IN TODAY or IN THE DAY after the add. The owner saw it from a plan day (step 2.15), from HOME (step 3.7) and in step 5.6. |
| Results | REMOVE on a card in Today | confirm dialog | EXISTS | X8. From the code, not seen on the phone: REMOVE shows only in Today mode and only for a move with no logged sets; in a plan day there is no REMOVE in CHALK. Seen on the phone, 1 Dec 2026: a move that is in Today and has sets shows a check and IN TODAY, with no REMOVE. In a plan day the add button says ADD TO DAY. Seen on the phone, 1 Dec 2026, second walk, in a plan day: a move that is in the day shows a check and IN THE DAY, with no REMOVE. |
| confirm dialog | yes or no | Results | EXISTS | |
| Results | FORGE IT at the end of the list | FORGE | EXISTS | FORGE is a sheet on top of CHALK. Seen on the phone, 1 Dec 2026: after the last card of a result list there is a button with a hammer icon and FORGE IT. NO SUCH MOVE was not seen. FORGE opens with the move word that was picked (SHRUG) already in the MOVE box. |
| FORGE | tap the MOVE, TOOL or PATTERN box | Chip list | EXISTS | U10. Seen on the phone, 1 Dec 2026 for TOOL and PATTERN (the MOVE box was not tapped). TOOL shows DUMBBELL, BARBELL, KETTLEBELL, CABLE, MACHINE, SMITH MACHINE, EZ BAR, BANDS, BALL, RINGS / TRX, TOWEL, BODYWEIGHT and + TYPE THE TOOL. PATTERN shows PUSH, PULL, SQUAT, HINGE, SINGLE LEG, CORE, JUMP, CARRY, CARDIO and + TYPE THE PATTERN. + TYPE THE MOVE is from the code, not seen (`lib/views/forge.dart` 487, 1043). The FORGE screen also has the BODY chips (CHEST, BACK, SHOULDERS, ARMS, LEGS, CORE), the MUSCLE chips, NICKNAME (OPTIONAL) with the hint TAP TO CARVE, and FORGE IT at the bottom. Second walk: the MOVE box was tapped too. It shows the move words (PRESS to SHRUG) and + TYPE THE MOVE. A second tap on the box closes the list. |
| Chip list | tap a chip | FORGE | EXISTS | From the code, not seen on the phone: the box is filled. |
| Chip list | + TYPE THE ... | FORGE keyboard | EXISTS | U10. Seen on the phone, 1 Dec 2026 for + TYPE THE TOOL: a keyboard of the app opens at the bottom, with the letters Q to M, the Romanian letters, DEL, SPACE and OK. OK with no text closed it and the chip list showed again. The NICKNAME keyboard is the same one (from the code, not seen). Second walk: the same keyboard opens for + TYPE THE MOVE and for the nickname box (TAP TO CARVE). |
| FORGE keyboard | OK | FORGE | EXISTS | Seen on the phone, 1 Dec 2026 (the chip list shows again). |
| ANVIL reveal | tap | NEW ITEM! card | EXISTS | U11. Seen on the phone, 1 Dec 2026: a card THE ANVIL with a hammer and the picked words, and TAP TO SKIP at the bottom. A tap skips the animation. From a workout, the move is in Today already while the reveal plays (the day tag went from 3/3 to 3/4). |
| FORGE | BACK TO ADD EXERCISE | Results | EXISTS | Back to the exercise selection list of CHALK. The owner wants it so (step 5.9). |
| FORGE | FORGE IT | ANVIL reveal | EXISTS | Needs a move (D83). From HOME the move goes into Today (D79). From EDIT PLAN it goes into the plan day. |
| ANVIL reveal | automatic | NEW ITEM! card | EXISTS | |
| NEW ITEM! card | FORGE ANOTHER | none | NEW | REMOVE the button (the owner, Q32, 1 Dec 2026). Now it exists and opens CHALK on the exercise list with the words of the forged move (seen on the phone). |
| NEW ITEM! card | tap the card | Opener | EXISTS | Now: a tap closes the card and goes back to the opener. It is replaced by the automatic close (the row below). A tap may still close the card early; it then goes to the same place, the first CHALK screen. The card shows NEW ITEM!, a tag (COMMON · MIX), the name, FORGED BY YOU, the rows BODY, TOOL and XP PER SET, and the text ADDED TO TODAY. |
| NEW ITEM! card | automatic, after 3 seconds | Picker | NEW | C19 (the owner's answers to Q26, Q31 and Q32, 1 Dec 2026): the card has no button. It closes by itself after 3 seconds. Then the first CHALK screen shows, with nothing picked (the last part is the agent's reading of "CHALK opens fresh"). The new move is already in Today or in the plan day. |
| NEW ITEM! card | (the text) | none | NEW | C20 (the owner's answer to Q27, 1 Dec 2026): when FORGE was opened from a plan day the card says ADDED TO THE DAY (or the name of the day), not ADDED TO TODAY. |
| CHALK | DONE | Opener | EXISTS | DONE only closes. NEW (C8): from HOME, the workout is not started (D3). |
| CHALK, keypad, EDIT sheet, FORGE | phone back, swipe down, tap outside | Opener | EXISTS | T3. Seen on the phone, 1 Dec 2026 for the keypad sheet (tap outside, no change) and for the PASTE MY LIST sheet (phone back). For the other sheets from the code, not seen. For CHALK and FORGE this close keeps the picked words now; C2 wants them cleared on each open. |
| Opener | pencil | EDIT sheet | EXISTS | Workout card pencil and plan-day move pencil open the same sheet. |
| EDIT sheet | variation chip, MOVE EARLIER, MOVE LATER | EDIT sheet | EXISTS | The sheet stays. |
| EDIT sheet | swap icon | CHALK picker | EXISTS | With sets: a confirm dialog first. Seen on the phone, 1 Dec 2026: the sheet has no SWAP word. It has a small swap icon at the top right, next to the move name. The sheet also has EQUIPMENT chips, the other chips of the move (for example ARMS / LEGS), MOVE EARLIER, MOVE LATER, REMOVE and DONE. A DONE in the CHALK that the swap opened closed the CHALK and the EDIT sheet together; EDIT PLAN showed as before. |
| EDIT sheet | swap icon | CHALK, with words picked | NEW | C18 (the owner's answer to Q25, 1 Dec 2026): from the swap icon CHALK opens with the body part, tool or move of the exercise that is swapped. This is the one exception to "CHALK opens fresh" (C2). |
| EDIT sheet | REMOVE | confirm dialog | EXISTS | |
| confirm dialog | yes | Opener | EXISTS | The move goes. |
| confirm dialog | no | EDIT sheet | EXISTS | |
| EDIT sheet | DONE | Opener | EXISTS | |
| EDIT sheet | tap the move name | FORGE edit mode | NEW | C14 (steps 5.13, 5.14). The EDIT sheet of a forged move looks the same as for any other exercise. For a forged move only, the name has an edit icon and a tap on the name opens FORGE in edit mode. There is no extra button. |
| FORGE edit mode | SAVE or BACK | EDIT sheet | NEW | Now both close FORGE. C14: SAVE saves the edits and returns to the screen the user came from, the same as BACK. |
| FORGE edit mode | MELT | confirm dialog | EXISTS | The move is deleted after yes. NEW (C14): the MELT button has a trash icon. |
| confirm dialog | yes (after MELT) | Opener | EXISTS | |
| confirm dialog | no (after MELT) | FORGE edit mode | EXISTS | |
| Move name | long press | FORGE edit mode | NEW | REMOVE this link (C14, step 5.15: it still opens FORGE now). D83 changes. |

## D5 PROFILE

```mermaid
flowchart TD
  OP(["HOME or ACTIVE WORKOUT<br>tap lifter or XP bar"]) --> PR["PROFILE<br>the workout is a small tile at the top left"]
  PR -- "tab BODY" --> BD["BODY tab<br>male or female, EN or RO, sliders HEIGHT WEIGHT MUSCLE<br>DELETE CHARACTER"]
  PR -- "tab CLASS" --> CL["CLASS tab<br>DIFFICULTY slider and the class card"]
  PR -- "tab AREA" --> AR["AREA tab<br>mark colour buttons"]
  BD -- "tap the head" --> HP[["YOUR HEAD panel<br>SKIN, HAIR, FACIAL HAIR"]]:::sheet
  HP -- "DONE" --> BD
  CL -- "DIFFICULTY slider" --> CL
  AR -- "mark colour buttons" --> AR
  BD -- "tab CLASS or swipe" --> CL
  CL -- "tab AREA or swipe" --> AR
  AR -- "tab BODY or swipe" --> BD
  BD -- "DELETE CHARACTER" --> CD{{"confirm dialog"}}:::sheet
  CD -- "yes" --> SU(["SETUP<br>CHARACTER, as a new install"])
  CD -- "no" --> BD
  PR -- "SAVE BACKUP" --> SB(["Phone Save as"])
  PR -- "LOAD BACKUP" --> LF(["Pick a file"])
  LF -- "file picked" --> CD2{{"confirm dialog<br>replaces the data"}}:::sheet
  CD2 -- "yes: the data is replaced" --> PR
  CD2 -- "no" --> PR
  PR -- "session tile" --> PS["PAST SESSIONS<br>newest first"]
  PS -- "tap a day" --> SD["SESSION DETAIL"]
  PS -- "LIFTER tile" --> PR
  SD -- "LIFTER tile" --> PR
  PR -- "SAVE BACKUP or LOAD BACKUP result" --> MG["Message at the bottom for 4 seconds<br>no button"]
  MG -- "automatic" --> PR
  CD2 -- "yes: the backup has no profile" --> SU
  PR -- "phone back with nothing open" --> OP
  SD -- "BACK or phone back" --> PS
  PS -- "BACK or phone back" --> PR
  PR -- "tap the small workout tile, it grows back" --> HM(["HOME or ACTIVE WORKOUT"])
  classDef new fill:#ff4fa3,stroke:#f3eefc,color:#120a1f
  classDef sheet fill:#2a1a45,stroke:#3fd1ff,color:#f3eefc
```

| From | Trigger | To | Status | Note |
|---|---|---|---|---|
| HOME or ACTIVE WORKOUT | tap lifter or XP bar | PROFILE | EXISTS | The workout shrinks to a small tile. |
| PROFILE | tabs BODY, CLASS, AREA, or swipe up or down | The setup screen of that property | EXISTS | No BACK or NEXT. Saves at once. The profile editor reuses the setup views (`LifterEditor`). A class or difficulty change does not touch the plan; it only changes the filters in CHALK. The owner wants it so (1 Dec 2026). Verify in the code that the app does this now. |
| AREA tab | mark colour buttons | AREA tab | EXISTS | Seen on the phone, 1 Dec 2026: the AREA tab shows the area scene, the area name (ARCADE UNDERPASS), the mark colour buttons (one picked, two more open, two with a lock) and the line "NATURAL . NEXT: LVL 15". A tap on a locked button did nothing. The open buttons were not tapped: they save at once. |
| PROFILE | tab BODY | BODY tab | EXISTS | Seen on the phone, 1 Dec 2026: male and female buttons, EN and RO buttons, the lifter, BUILD YOUR LIFTER with the sliders HEIGHT, WEIGHT and MUSCLE, and DELETE CHARACTER. |
| PROFILE | tab CLASS | CLASS tab | EXISTS | Seen on the phone, 1 Dec 2026: the DIFFICULTY slider with a stop name (BRUTAL MODE) and a line of text, and under it the class card (PLATE PALADIN, "LOTS OF FREE WEIGHTS") with dots. The slider and the card were not moved: they save at once. |
| BODY tab | tap the head | YOUR HEAD panel | EXISTS | Seen on the phone, 1 Dec 2026: the panel shows the head, the title YOUR HEAD, DONE, SKIN (LIGHT, DEEP), HAIR (BROWN, BLONDE) and FACIAL HAIR (NONE, BEARD). Nothing was picked. |
| YOUR HEAD panel | DONE | BODY tab | EXISTS | Seen on the phone, 1 Dec 2026. T2: phone back closes the panel (from the code, not tried). |
| PROFILE | phone back with nothing open | HOME or ACTIVE WORKOUT | EXISTS | T2. Seen on the phone, 1 Dec 2026: one press goes one level up: SESSION DETAIL, PAST SESSIONS, the PROFILE editor, then HOME. |
| PROFILE | SAVE BACKUP or LOAD BACKUP result | Message | EXISTS | U12. Seen on the phone, 1 Dec 2026: BACKUP SAVED. and BACKUP LOADED. show as a lime bar at the bottom for a few seconds, with no button. The other messages (not saved, load failed, not a backup file) are from the code (`lib/main.dart` 386). |
| Message | automatic | PROFILE | EXISTS | Seen on the phone, 1 Dec 2026. |
| BODY tab | DELETE CHARACTER | confirm dialog | EXISTS | The button sits on the BODY tab only. |
| confirm dialog | yes | SETUP | EXISTS | CHARACTER, as a new install. |
| confirm dialog | no | BODY tab | EXISTS | |
| PROFILE | SAVE BACKUP | Phone Save as | EXISTS | |
| PROFILE | LOAD BACKUP | Pick a file | EXISTS | |
| Pick a file | file picked | confirm dialog | EXISTS | The owner sees the same look as the REMOVE dialogs now (step 6.12). In the code it can still be a second function (`confirmReplaceBackup`); to merge it with `confirmRemove` is optional cleanup (item 10). |
| confirm dialog | yes | PROFILE | EXISTS | The data is replaced. |
| confirm dialog | yes, cards from before the load | PROFILE | NEW | C21 (the owner's answer to Q28, 1 Dec 2026): after the load the workout shows only what the backup has. Now the exercise cards from before the load stay (seen on the phone). |
| confirm dialog | yes, the backup has no profile | SETUP | EXISTS | X5. From the code, not seen on the phone: the app goes to CHARACTER. X9, from the code: the real labels of this dialog are LOAD and CANCEL (LOAD THIS BACKUP?), and of the DELETE CHARACTER dialog DELETE and KEEP (DELETE EVERYTHING?); the REMOVE dialog has KEEP and REMOVE (seen on the phone, D3). Seen on the phone, 1 Dec 2026, second walk: the dialog is LOAD THIS BACKUP? with the text "IT REPLACES ALL THE DATA ON THIS PHONE: LIFTER, SESSIONS, XP, FAVORITES AND GEAR." and the buttons CANCEL and LOAD. With a backup that has a profile, LOAD stays on PROFILE with the lifter, level and XP of the backup. The other dialogs seen: DELETE EVERYTHING? with KEEP and DELETE; MELT THIS MOVE? with KEEP and MELT; REMOVE FROM TODAY? with KEEP and REMOVE (a move with no sets). |
| confirm dialog | no | PROFILE | EXISTS | No change. |
| PROFILE | session tile | PAST SESSIONS | EXISTS | Seen on the phone, 1 Dec 2026: the tile is called LAST SESSION and shows the day, the sets and the XP (for example TUE 1 DEC, 10 SETS, +210 XP). PAST SESSIONS shows a list: the day, the number of exercises and sets, and the XP of each day. |
| PAST SESSIONS or SESSION DETAIL | LIFTER tile | PROFILE | EXISTS | U6. Seen on the phone, 1 Dec 2026: the tile at the top (LIFTER with the class, the difficulty and the area) goes to PROFILE, on the tab that was open last. From SESSION DETAIL it goes straight to PROFILE, not to PAST SESSIONS. |
| PAST SESSIONS | tap a day | SESSION DETAIL | EXISTS | |
| SESSION DETAIL | BACK or phone back | PAST SESSIONS | EXISTS | |
| PAST SESSIONS | BACK or phone back | PROFILE | EXISTS | |
| PROFILE | tap the small workout tile | HOME or ACTIVE WORKOUT | EXISTS | C15 (steps 6.2, 6.10). PROFILE has no BACK button. The small workout tile grows back to the workout. The owner wants it kept. Chain: SESSION DETAIL, PAST SESSIONS, PROFILE, then the tile. |

## Seen on the phone in the second walk (1 Dec 2026)

Facts about the app of today that are not in the tables above. The test data of the night app was changed for this walk and put back from a backup at the end.

- FINISH: the screen dims and a card WORKOUT COMPLETE! shows, with a line like "10 SETS · +210 XP". The FINISH button turns into the tag WORKOUT DONE with a check. The card closes by itself after about 3 seconds. Then HOME shows, or first the KEEP question.
- FINISH a second time on a day that was finished before: the same card with the same totals. No new XP.
- START WORKOUT on a day that was finished today opens the cards with the sets of today on them (question Q18).
- KEEP CHANGES FOR NEXT TIME? shows the name of the plan day and the buttons KEEP and NOPE. KEEP put the added move in the plan day (HOME then listed it). NOPE left the plan as it was.
- The day card on HOME lists the first 3 moves. With more moves it shows "+2 MORE".
- The trash of a move with no sets asks REMOVE FROM TODAY? (KEEP, REMOVE). With sets it asks REMOVE? and says that the sets go too, with their XP.
- The EDIT sheet of a forged move has no chips: only the name, the swap icon, MOVE EARLIER, MOVE LATER, REMOVE and DONE. A long press on the name of a forged move opens FORGE with the title EDIT MOVE and the buttons BACK, MELT and SAVE.
- PASTE MY LIST uses the keyboard of the phone. FORGE uses its own keyboard inside the app.
- A new character's first workout shows a small tag ONLY WORKING SETS COUNT in the scene.
- LOAD BACKUP, a possible bug: after the load, the workout still had the 4 cards that were in Today before the load, next to the cards of the backup. The sets, the XP, the level and the plan were the ones of the backup.

## The workout state model

Items 5, 8, 12, 15 and 23 all change one thing: when a workout is "started". Build them from this model, in one piece of work. It is made from the owner's answers (check-results.md, C5, C8, C10, C16, C23 and Q21, Q22, Q34). The owner confirmed the last cases on 1 Dec 2026 (Q35 to Q38). Nothing in this model is the agent's choice any more.

Now, in the code: Today with moves = the workout is started, and one calendar day is one session. Both rules go away.

Two states:

- NOT STARTED. HOME shows the day cards. No session is open. FINISH and CANCEL do not show. There is no WORKOUT DONE tag.
- STARTED. A session is open. The screen shows one card per move, with FINISH and CANCEL on every card.

What HOME shows in NOT STARTED:

| Case | Cards on HOME |
|---|---|
| The plan has days with moves | NEXT UP and the OR cards (each with START WORKOUT and EDIT PLAN), and the FREE WORKOUT card with the tag NO PLAN (ADD EXERCISE) |
| No plan, or an own plan with no moves | The NO PLAN card (ADD EXERCISE, MAKE A PLAN). With past sessions also the LAST TIME AGAIN card |
| The user picked moves in CHALK from the NO PLAN card | The NO PLAN card is replaced by a card that lists the picked moves, with only START WORKOUT. The picked moves wait there; no session is open |

What each action does:

| Action | From | Result |
|---|---|---|
| LET'S GO!!! in the setup (after a plan choice) | setup | NOT STARTED. Nothing is picked. No starter moves are put in Today |
| START WORKOUT on a plan day card | NOT STARTED | A new session opens with the moves of that day and no sets, also when a workout was finished earlier today. STARTED |
| START WORKOUT on the card with picked moves | NOT STARTED | A new session opens with the picked moves. STARTED |
| START WORKOUT on the LAST TIME AGAIN card | NOT STARTED | A new session opens with the moves of the last session, no sets. STARTED |
| ADD EXERCISE on the NO PLAN card, then CHALK and DONE | NOT STARTED | The moves are picked. Still NOT STARTED |
| ADD EXERCISE on the last card, then CHALK and DONE | STARTED | The moves are added to the open session. Still STARTED |
| Log a set, UNDO | STARTED | The set and its XP belong to the open session |
| Trash on a move | STARTED | As now. When the last move goes, the session ends like CANCEL with no confirm, and HOME shows |
| FINISH, then yes, with at least one set | STARTED | WORKOUT COMPLETE!, then the KEEP or SAVE question when it applies, then the session becomes a past session. NOT STARTED. Nothing is picked |
| FINISH, then yes, with no set | STARTED | Nothing is saved. No WORKOUT COMPLETE! card. HOME shows, like after CANCEL (the owner, Q35) |
| CANCEL, then yes | STARTED | The sets of this session and their XP are deleted. The level goes back down if the XP falls below it. The session is not saved. NOT STARTED. HOME shows the card the workout was started from: the plan day card, the LAST TIME AGAIN card, or the card with the picked moves (the picked moves are kept) |
| Open PROFILE and come back | both | The state does not change |
| Close the app and open it again, also on a later day | STARTED | The open session shows again, with its sets. The calendar date does not end a session (the owner, Q37). Now the app starts a new session on a later day; this changes |
| LOAD BACKUP, then LOAD | both | All data is the data of the backup. NOT STARTED, unless the backup itself holds an open session. No card from before the load stays |

Rules for the data:

- A session starts with START WORKOUT and ends only with FINISH or CANCEL and the confirm (or when its last move is removed). The calendar date has no effect on it.
- A session has its own moves and sets. A day can have more than one session. PAST SESSIONS shows one row for each finished session (the owner, Q36); the running session is not in the list (Q40). A session that runs over midnight shows under the day it was started (the owner, Q38).
- XP and the level follow the sets: a deleted set takes its XP back.
- The XP bonuses count by the session, not by the day: each session gets its own +50 XP for its first set and its own count to set 11 of one exercise (the owner, Q39).
- The plan changes only by EDIT PLAN, by KEEP after FINISH, by SAVE AS, and by USE THIS PLAN. START WORKOUT, CANCEL and FINISH with NOPE never change the plan.
- The history lines on a move card (item 14) read the past sessions.

## Documents for the build

All were written or updated on 1 Dec 2026. Read them before a build, in this order:

1. This file: the diagrams, "The workout state model" and "NEW work for agents".
2. `docs/decisions.md`, D143 to D162: one decision for each new rule of the owner. Each row names its work item here. It wins over the other docs in `docs/`.
3. `docs/data-schema.md`, section 7: how a workout session is saved when it is not tied to the day. It has the keys of today with file and line, the new keys, what each action writes, the XP and the level, the step that converts old data, the backup file, the risks to test, and a table "work item to what it needs". Nothing of it is built. Every rule in it that the user can see comes from the owner's decisions (D143 to D162) and his answers (Q1 to Q43). The rest is how the data is stored (key names, ids, the order of writes): that is for the builder to get right and for the tests of section 7.8 to prove. It needs no separate approval from the owner.
4. `docs/rules.md`, section 1: the XP rules with D160 (bonuses by the session) and D151 (CANCEL).
5. `screenmap/test-map.md`: for each work item, the tests that break and the tests to write. The tests run with `flutter test`.
6. `screenmap/flow-check-plan.md`, version 3: the manual check for the owner after a build (154 steps). `flow-check-plan.html` is NOT rebuilt; rebuild it only with the owner's word, because it holds his marks.
7. `screenmap/HANDOFF.md` (the owner's rules, section 8) and `screenmap/check-results.md` (the owner's words behind each item).

`docs/app-flow.md` is old (version 11). It has a note at the top with the places that are now wrong. Do not build from it.

Facts the documents found in the code (1 Dec 2026):

- Item 14: the history lines were taken off the move card on purpose, in commit `0a275b3`. The data behind them is still in the store (`lastDaysSets`, `lib/store.dart`). The build puts the lines back and adds the date.
- Item 21: the load of a backup never clears the cards of the current workout (`importBackup`, `lib/store.dart`). That is the cause of the old cards.
- Item 22: UNDO of "the newest set" needs a new saved field, because the data does not record which move had the newest set.
- Nearly every widget test assumes "Today has moves = the workout is started". Make one shared test helper for the new state before the build of items 5, 8, 12 and 15.

Order of the build: items 5, 8, 12, 15, 21 and 23 together, from the workout state model and section 7 of the data schema. The other items can be built one at a time.

## NEW work for agents

Do not change anything else. Reuse the components named in the diagrams. The numbers are the same as in screenmap/HANDOFF.md, section 5. Build an item only when the owner asks for it.

1. C1: remove the pencils on the READY rows (D1).
   - Files: `lib/views/setup.dart` (`SummaryView`, `_SummaryRow`).
   - Done: READY shows the rows CLASS, GEAR, DIFFICULTY and AREA with no pencil. BACK still works on each step. The user changes a value with BACK.
2. C2: CHALK opens fresh (D4).
   - Files: `lib/views/chalk.dart` (`ChalkSheet`, the words in `store.chalk`), `lib/store.dart` (`setChalk`).
   - Done: when CHALK opens, no body part, no tool and no move is picked. It shows the picker, not the results. This holds for each open from EDIT PLAN, from HOME and from a workout, after DONE and after a close with no DONE (back, swipe down). The one exception is the swap icon of the EDIT sheet (item 18).
3. C3: after an add, CHALK stays on the exercise selection (D4).
   - Files: `lib/views/chalk.dart` (`ChalkPick`), `lib/views/plan_sheet.dart` (`_openChalk`).
   - Done: after ADD TO TODAY or the add to a plan day, CHALK shows the same results list, on the same card. The button shows IN TODAY or IN THE DAY. The user can add more or tap DONE. This holds for ADD TO TODAY and for the add to a plan day.
4. C4: PASTE MY LIST gets a BACK button and a confirm (D2).
   - Files: `lib/views/plan_sheet.dart` (`_PasteSheet`, `_paste`), `lib/pumplex.dart` (`confirmRemove`), `assets/i18n/en.json` (and the RO file).
   - Done: READ IT, the found / not found preview and USE THIS PLAN stay as they are. The paste sheet has a new BACK button: it returns to EDIT PLAN as it was, with the user's unsaved changes kept. USE THIS PLAN opens the shared confirm dialog (`confirmRemove`) before it overwrites the plan. Yes: EDIT PLAN gets the pasted days. No: the paste sheet stays open and nothing changes. The confirm shows every time, also when the plan is empty.
5. C5: after LET'S GO!!! no workout is started (D0, D1, D3).
   - Files: `lib/main.dart` (`_finishSetup`), `lib/store.dart` (`seedStarterToday`). The cause is a guess; verify it first.
   - Done: after LET'S GO!!! the app shows HOME. Today is empty. The NEXT UP card shows with START WORKOUT. Test the three paths: BUILD ME ONE, I HAVE MY OWN, and no plan choice. This changes D98 and touches D138: record a new D-number.
6. C6: remove the COPY A PAST DAY card (D3).
   - Files: `lib/views/workout.dart` (`_CopyDay`, `_copyKey`, the `past` list), `lib/store.dart` (`copyDay`, `pastDays`: remove them only if the LAST TIME AGAIN card does not use them), the i18n keys `today.empty`, `today.emptyHint`, `today.copy*`.
   - Done: HOME has no COPY A PAST DAY card. The LAST TIME AGAIN card stays (the owner, 1 Dec 2026).
7. C7: EDIT PLAN from a HOME card opens with the day of that card expanded (D2, D3).
   - Files: `lib/views/plan_sheet.dart` (`PlanSheet`, `_lastOpenDay`), `lib/views/workout.dart` (the HOME card links).
   - Done: the EDIT PLAN link on a NEXT UP or OR card opens EDIT PLAN with the day of that card expanded. The other days stay collapsed. EDIT PLAN from READY does not change.
8. C10: CANCEL and FINISH are always visible and ask first (D0, D3).
   - Files: `lib/views/workout.dart`, `lib/store.dart` (to take the moves out of Today).
   - Done: in an active workout CANCEL and FINISH are both visible at all times, also at 0 sets. The end button keeps the label FINISH (the owner, 1 Dec 2026). CANCEL is next to FINISH. Each opens the shared confirm dialog (`confirmRemove`) first. CANCEL, yes: the sets logged in this workout are deleted (only these, see item 15), the level goes back down when the removed XP takes the user below it, the workout is not started any more and HOME shows the card as it was before the start (also the card with the picked exercises of item 12). FINISH, yes: the WORKOUT COMPLETE! card, as now. No: the workout stays. Build it together with items 5 and 12. After CANCEL and yes: the XP of the deleted sets is removed too, and HOME shows the same day card as before the start, with START WORKOUT.
9. C14 (was R1): edit a forged move from the EDIT sheet, by a tap on the name (D4).
   - Files: `lib/views/exercise_edit.dart` (`ExerciseEditSheet`), `lib/views/forge.dart` (`ForgeScreen`, edit mode), `lib/views/workout.dart` (remove the long press on the move name), `lib/views/plan_sheet.dart` (the plan-day move uses the same sheet).
   - Done: the EDIT sheet of a forged move looks the same as for any other exercise. For a forged move only, the name has an edit icon, and a tap on the name opens FORGE in edit mode. No extra button. SAVE saves and returns to the EDIT sheet, the same as BACK. MELT has a trash icon, asks a confirm dialog and then deletes the move. The long press on the move name does nothing. The long press is a part of D83: record a new D-number.
10. Optional cleanup (was R4): LOAD BACKUP uses the shared confirm dialog in the code (D5). The owner already sees the right dialog (step 6.12).
    - Files: `lib/views/profile.dart` (`confirmReplaceBackup`), `lib/main.dart` (the call at the load), `lib/pumplex.dart` (`confirmRemove`).
    - Done: after the file pick, the shared dialog (`confirmRemove`) asks. The text says what the load replaces (the profile too, when the backup keeps it: `keepsProfile`). The function `confirmReplaceBackup` is removed. Yes loads. No changes nothing.
11. Optional cleanup: remove the unreachable edit mode of the summary.
    - Files: `lib/main.dart` (`_editing` is never set true), `lib/views/setup.dart` (the `editing` parameter of the setup views).
    - Done: no `_editing` flag and no dead branch. The setup, the profile editor and READY work as before.
12. C8: moves added from HOME do not start the workout (D0, D3).
    - Files, to verify: `lib/views/workout.dart` (HOME and the workout are one screen; the NO PLAN card), `lib/store.dart` (Today, a "started" state).
    - Done: HOME, NO PLAN card, ADD EXERCISE, CHALK, ADD TO TODAY, DONE ends on HOME. The card that was the NO PLAN card shows the picked moves. The workout is not started. It starts with START WORKOUT. Build it together with item 5 and item 8: the three items need the same "workout not started, Today has moves" state. The card has only START WORKOUT. The app starts the workout now (the owner saw it); that is the part to change.
13. C13: the filters are removed when the user leaves the exercise selection (D4).
    - Files: `lib/views/chalk.dart` (`ChalkSheet`, the words in `store.chalk`), `lib/store.dart` (`setChalk`). Build it together with item 2.
    - Done: FILTERS, or any other exit of the exercise selection, removes the picked filters. The next exercise selection has only the filters picked new. FILTERS removes all picked filters: nothing is selected on the first CHALK screen.
14. C9: the move card shows the last day of the move (D3).
    - Files, to verify: `lib/views/workout.dart` (the move card, the history lines).
    - Done: the card of a move shows the last date the user did the move, with the weight, the reps and the sets. The owner saw nothing about past workouts on the card (step 4.3). The cause is known: commit `0a275b3` took the history lines off the card; the store still has the data (`lastDaysSets`). Put the lines back on the card and show the date of the last session with its weight, reps and sets (`docs/data-schema.md` 7.4). Do not build a second history view.
15. C16: a workout is a session (D3).
    - Files, to verify: `lib/store.dart` (the sessions, Today), `lib/views/workout.dart`, `lib/main.dart`.
    - Done: START WORKOUT always starts a new workout with no sets on the cards, also when a workout was finished earlier today. FINISH makes the workout a past session. Two workouts on one day are two past sessions. CANCEL deletes only the sets of the open workout. The docs say that one calendar day is one session and that a later day starts a new session (docs/app-flow.md); both change (a session ends only with FINISH or CANCEL), so record a new D-number. Design it together with items 5, 8 and 12: all need the same started / not started state.
16. CANCELLED. It was: FORGE ANOTHER opens the first CHALK screen. The owner removed the FORGE ANOTHER button (Q32). See item 19.
17. C17: LET'S GO!!! needs a plan choice (D1).
    - Files: `lib/views/setup.dart` (`SummaryView`), `lib/main.dart` (`_finishSetup`), the i18n files.
    - Done: on READY, LET'S GO!!! with neither BUILD ME ONE nor I HAVE MY OWN chosen does not leave the setup. It tells the user to pick one of the two. I HAVE MY OWN counts as a choice as soon as the user opens it, also when he closes it with no DONE and adds no exercise (the owner, Q34 and Q49); HOME then shows the NO PLAN card.
18. C18: CHALK from the swap icon opens with the words of the swapped exercise (D4).
    - Files: `lib/views/exercise_edit.dart` (the swap), `lib/views/chalk.dart`.
    - Done: a tap on the swap icon opens CHALK with the body part, tool or move of the exercise that is swapped already picked. All other opens of CHALK have nothing picked (item 2).
19. C19: the NEW ITEM! card closes by itself after 3 seconds (D4).
    - Files: `lib/views/forge.dart` (the reveal and the loot card).
    - Done: the NEW ITEM! card has no button; FORGE ANOTHER is removed. The card closes by itself after 3 seconds. Then the first CHALK screen shows, with nothing picked. The forged move is already in Today or in the plan day.
20. C20: the NEW ITEM! card text from a plan day (D4).
    - Files: `lib/views/forge.dart` (`forge.revealHint`), the i18n files.
    - Done: when FORGE was opened from a plan day the card says ADDED TO THE DAY (or the name of the day). From Today it says ADDED TO TODAY.
21. C21: LOAD BACKUP leaves no old cards (D5).
    - Files, to verify: `lib/main.dart` (the load), `lib/store.dart` (Today).
    - Done: after LOAD BACKUP the workout shows only the cards of the backup. The cause is known: `importBackup` never clears the saved cards of the current workout (`docs/data-schema.md` 7.6).
22. C22: the UNDO chip stays visible (D3).
    - Files: `lib/views/workout.dart` (`_CountSlot`, the undo timer).
    - Done: the UNDO chip does not go away after 5 seconds. It stays next to the set. Changed by the owner on 1 Dec 2026 (Q45): the chip shows on every card that has a set, and a tap undoes the last set of that card.
23. C23: no WORKOUT DONE tag on HOME (D3).
    - Files: `lib/views/quest_done.dart` (the tag), `lib/views/workout.dart`.
    - Done: after FINISH and the confirm, HOME is in the state "workout not started" and shows no WORKOUT DONE tag. Build it with item 15.

Cancelled. Do not build:

- R2: COPY A PAST DAY opens PAST SESSIONS and SESSION DETAIL with COPY TO TODAY. Cancelled by item 6.
- R3: READ IT fills EDIT PLAN directly, with no preview and no USE THIS PLAN. Cancelled by item 4.

## Open points

No open point is left for the owner. He answered all of them on 1 Dec 2026, in the check page and in the answer page (screenmap/open-questions.md, screenmap/check-results.md section 9). The numbers below are the old numbers; links in the tables use them.

1. ANSWERED: CHALK opens fresh on each open (steps 2.16a, 3.6).
2. ANSWERED by reading: step 2.15 was only wording (step 3.7). Check the button label in a plan day at the build.
3. ANSWERED: the confirm on USE THIS PLAN shows every time. The new button is BACK.
4. ANSWERED by reading (the note on step 2.26): the app must not start a workout after LET'S GO!!!. This changes D98; record a new D-number at the build.
5. ANSWERED: the LAST TIME AGAIN card stays.
6. ANSWERED: CANCEL and FINISH are visible at all times and both ask a confirm dialog (steps 4.4, 4.5, 4.8).
7. ANSWERED: no button for the forged move; a tap on the name with the edit icon (steps 5.13, 5.14). This changes D83; record a new D-number at the build.
8. ANSWERED: N6. HOME, the card shows the picked moves, the workout is not started (step 3.8).
9. ANSWERED by reading: no extra button on the NEW ITEM! card (step 5.12 passed with no note).
10. ANSWERED: a class or difficulty change does not touch the plan; it only changes the filters in CHALK. Verify that the app does this now.
11. ANSWERED: the card with the picked moves has only START WORKOUT. The app starts the workout now; it must not.
12. ANSWERED: the move card showed nothing about past workouts. The cause is for the agent to find in the code (item 14).
13. ANSWERED: after CANCEL the sets and their XP are deleted, and HOME shows the same day card as before the start.
14. ANSWERED: step 4.14 had the wrong text. ADD EXERCISE on the last card is what the owner wants. No change.
15. ANSWERED: the question after FINISH works as the owner wants. No change.
16. ANSWERED: FILTERS removes all picked filters.

For the agent, before a build (not questions for the owner):

- Items 5, 8, 12, 15 and 23 share one model. It is written in "The workout state model" above; build these items together from it. The first notes on it were: (1) a workout session is open only between START WORKOUT and FINISH or CANCEL; (2) Today can hold moves while no session is open (after LET'S GO!!!, after CHALK from HOME, after CANCEL); (3) sets belong to a session, and a day can have more than one session. The owner answered the two open cases on 1 Dec 2026: after CANCEL the level goes back with the XP (Q21), and HOME shows the card the workout was started from, also the card with the picked moves (Q22). After FINISH, HOME is in the state "not started" with no WORKOUT DONE tag (Q29).
- Item 14: find why the move card showed nothing.
- Open point 10: verify in the code what a class or difficulty change does.
- New D-numbers: for the change of D98 (item 5), of D83 (item 9), and of the one-day-one-session rule (item 15).

Answers to Q21 to Q30 (the owner, 1 Dec 2026, in the answer page): see screenmap/check-results.md, section 11, and items 8, 12 and 17 to 23.

Answers to Q31 to Q34 (the owner, 1 Dec 2026): see screenmap/check-results.md, section 12, and items 17, 19 and 22. Q35 to Q37 are answered too (check-results.md, section 13). Q38 is answered too (section 14). No question is open.

The four points of the data design are answered (Q40 to Q43, check-results.md section 16, docs/data-schema.md 7.9): PAST SESSIONS shows only finished workouts; LEVEL UP shows again after a CANCEL; the LAST TIME card shows the newest workout finished before today; on the day of the update a running second workout stays open with all the sets of that day. No question is open.

Answers to Q44 to Q51 (the owner, 1 Dec 2026, after the build): see screenmap/check-results.md, section 17. Two change the build: the UNDO chip is on every card and undoes the last set of that card (item 22); opening I HAVE MY OWN is a plan choice (item 17). The others confirm what was built. Bug B1 (MELT) is not to be fixed.
