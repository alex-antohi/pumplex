# PUMPLEX flowchart

Date: 30 Nov 2026
Status: draft 1, from the owner's description
Source notes: screenmap/flow-notes.md

**Read screenmap/check-results.md first. It is newer and it wins.** The owner checked the app on 30 Nov 2026: R2 and R3 are cancelled, and there are three new rules (C2, C3, C5). This flowchart is not updated for them yet.

This file is the source of truth. Coding agents build the app from it. Where the notes disagree, the later owner answer wins: 1d > 1c > 1b > 1a > 1 > 6.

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

- HOME and ACTIVE WORKOUT are one screen in the code. Today empty = HOME. Today with moves = ACTIVE WORKOUT.
- EDIT PLAN, the EDIT sheet, CHALK, FORGE and the confirm dialog are each ONE reusable component. Never build a second look-alike screen.
- Some diagrams repeat a component (for example the confirm dialog) as several nodes. Each node is the same component.
- A subgraph is a group of nodes on one screen. A link to the group title goes to that screen.

## D0 Overview

```mermaid
flowchart TD
  ST(["APP START"]) --> C1{"Old-app data?"}
  C1 -- "yes" --> UP["UPGRADE scene<br>SAVE BACKUP and UPGRADE or NOT NOW"]
  UP -- "SAVE BACKUP and UPGRADE or NOT NOW" --> C2{"Profile saved?"}
  C1 -- "no" --> C2
  C2 -- "no" --> SU(["SETUP<br>CHARACTER, CLASS, AREA, READY<br>see D1"])
  C2 -- "yes" --> HOME["HOME<br>Today empty"]
  SU -- "LET'S GO!!!" --> HOME
  SU -- "BUILD ME ONE or I HAVE MY OWN" --> EP[["EDIT PLAN<br>see D2"]]:::sheet
  EP -- "DONE from READY" --> SU
  EP -- "DONE from HOME" --> HOME
  HOME -- "EDIT PLAN" --> EP
  HOME -- "START WORKOUT" --> AW["ACTIVE WORKOUT<br>Today has moves<br>see D3"]
  AW -- "WORKOUT DONE then cards close" --> HOME
  AW -- "NEW: CANCEL at 0 sets" --> HOME
  HOME -- "ADD EXERCISE" --> CH[["CHALK<br>see D4"]]:::sheet
  AW -- "ADD EXERCISE or + CHALK" --> CH
  EP -- "ADD EXERCISE" --> CH
  CH -- "DONE with Today empty" --> HOME
  CH -- "DONE with moves in Today" --> AW
  AW -- "pencil" --> ES[["EDIT sheet"]]:::sheet
  EP -- "move pencil" --> ES
  CH -- "FORGE IT" --> FG[["FORGE"]]:::sheet
  FG -- "BACK TO ADD EXERCISE or FORGE ANOTHER" --> CH
  HOME -- "tap lifter or XP bar" --> PR["PROFILE<br>see D5"]
  AW -- "tap lifter or XP bar" --> PR
  PR -- "BACK or small workout tile" --> HOME
  PR -- "DELETE CHARACTER then confirm" --> SU
  HOME -- "NEW: COPY A PAST DAY card" --> PS["PAST SESSIONS"]
  PS -- "NEW: tap a day then COPY TO TODAY" --> AW
  classDef new fill:#ff4fa3,stroke:#f3eefc,color:#120a1f
  classDef sheet fill:#2a1a45,stroke:#3fd1ff,color:#f3eefc
```

| From | Trigger | To | Status | Note |
|---|---|---|---|---|
| APP START | automatic | Old-app data? | EXISTS | Check for old-app data first. |
| Old-app data? | yes | UPGRADE scene | EXISTS | Buttons: SAVE BACKUP and UPGRADE, NOT NOW. |
| UPGRADE scene | SAVE BACKUP and UPGRADE or NOT NOW | Profile saved? | EXISTS | Both buttons go to the next check. |
| Old-app data? | no | Profile saved? | EXISTS | |
| Profile saved? | no | SETUP | EXISTS | Start at CHARACTER (D1). |
| Profile saved? | yes | HOME | EXISTS | Direct. No setup. If Today has moves, the same screen shows ACTIVE WORKOUT. |
| SETUP | LET'S GO!!! | HOME | EXISTS | The profile is saved only here. |
| SETUP | BUILD ME ONE or I HAVE MY OWN | EDIT PLAN | EXISTS | One component, two entry states (D1). |
| EDIT PLAN | DONE from READY | SETUP | EXISTS | Back to READY. |
| EDIT PLAN | DONE from HOME | HOME | EXISTS | Back to the opener. |
| HOME | EDIT PLAN | EDIT PLAN | EXISTS | NEW: the day of that card opens expanded (D2). |
| HOME | START WORKOUT | ACTIVE WORKOUT | EXISTS | The moves of the day go into Today. |
| ACTIVE WORKOUT | WORKOUT DONE | HOME | EXISTS | Through the WORKOUT COMPLETE! card (D3). |
| ACTIVE WORKOUT | CANCEL at 0 sets | HOME | NEW | See Open points. |
| HOME | ADD EXERCISE | CHALK | EXISTS | Button of the NO PLAN card. |
| ACTIVE WORKOUT | ADD EXERCISE or + CHALK | CHALK | EXISTS | Last card, or the dots row. |
| EDIT PLAN | ADD EXERCISE | CHALK | EXISTS | The move goes into the open day. |
| CHALK | DONE | HOME or ACTIVE WORKOUT | EXISTS | Back to the opener. With moves in Today, the opener shows ACTIVE WORKOUT. See Open points N6. |
| ACTIVE WORKOUT | pencil | EDIT sheet | EXISTS | |
| EDIT PLAN | move pencil | EDIT sheet | EXISTS | |
| CHALK | FORGE IT | FORGE | EXISTS | |
| FORGE | BACK TO ADD EXERCISE or FORGE ANOTHER | CHALK | EXISTS | |
| HOME / ACTIVE WORKOUT | tap lifter or XP bar | PROFILE | EXISTS | The workout stays, small. |
| PROFILE | BACK or small workout tile | HOME | EXISTS | Or ACTIVE WORKOUT, same screen. |
| PROFILE | DELETE CHARACTER then confirm | SETUP | EXISTS | As a new install. |
| HOME | COPY A PAST DAY card | PAST SESSIONS | NEW | R2. Where PAST SESSIONS opens is open (N4). |
| PAST SESSIONS | tap a day then COPY TO TODAY | ACTIVE WORKOUT | NEW | R2. |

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
  CL -- "NEXT" --> AR["AREA<br>step 3"]
  AR -- "swipe card or tap dot" --> AR
  AR -- "BACK" --> CL
  AR -- "NEXT" --> RD["READY<br>step 4<br>rows CLASS, GEAR, DIFFICULTY, AREA"]
  RD -- "BACK" --> AR
  RD -. "NEW: remove the row pencils. The user changes a value with BACK" .-> RN["NEW: READY rows have NO pencils"]:::new
  RD -- "BUILD ME ONE" --> EP[["EDIT PLAN<br>one component<br>entry 1: prefilled"]]:::sheet
  RD -- "I HAVE MY OWN" --> EP
  EP -- "DONE" --> RD
  RD -- "LET'S GO!!!" --> HM(["HOME<br>workout not started"])
  EP -.- EN["Entry 2 of EDIT PLAN: empty, day 1 only, expanded"]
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
| CLASS | NEXT | AREA | EXISTS | |
| AREA | swipe card or tap dot | AREA | EXISTS | |
| AREA | BACK | CLASS | EXISTS | |
| AREA | NEXT | READY | EXISTS | |
| READY | BACK | AREA | EXISTS | |
| READY | (row pencils) | none | NEW | Remove the pencils on the four rows. The user changes a value with BACK. |
| READY | BUILD ME ONE | EDIT PLAN | EXISTS | Entry 1: prefilled from class, difficulty and gear (D141). Opens the edited built plan again. |
| READY | I HAVE MY OWN | EDIT PLAN | EXISTS | Entry 2: empty. Day 1 only, expanded, no moves. Keeps its own plan, apart from the built plan. |
| EDIT PLAN | DONE | READY | EXISTS | Not to HOME. |
| READY | LET'S GO!!! | HOME | EXISTS | The plan chosen last is used. With no choice, HOME gets the built starter plan. |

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
  EP -- "PASTE MY LIST" --> PS[["PASTE MY LIST sheet<br>text box and READ IT"]]:::sheet
  PS -- "NEW: READ IT, days found" --> EP
  PS -- "NEW: READ IT, days found and days with moves" --> CO{{"NEW: confirm dialog<br>overwrite days that have moves?"}}:::new
  CO -- "yes: EDIT PLAN is filled" --> EP
  CO -- "no" --> PS
  PS -- "NEW: READ IT, nothing found" --> PS
  PS -- "close with no READ IT: no change" --> EP
  EP -- "DONE or close: the opener was READY" --> RDY
  EP -- "DONE or close: the opener was HOME" --> HM
  classDef new fill:#ff4fa3,stroke:#f3eefc,color:#120a1f
  classDef sheet fill:#2a1a45,stroke:#3fd1ff,color:#f3eefc
```

| From | Trigger | To | Status | Note |
|---|---|---|---|---|
| READY | BUILD ME ONE | EDIT PLAN | EXISTS | Prefilled. |
| READY | I HAVE MY OWN | EDIT PLAN | EXISTS | Empty plan: one open, empty day (`PlanSheet.initState`). |
| HOME | EDIT PLAN link | EDIT PLAN | NEW | The day of that card opens expanded. Now the app opens the day that was open last (`_lastOpenDay`), or all days closed. |
| HOME | MAKE A PLAN | EDIT PLAN | EXISTS | On the NO PLAN card (no plan) and on the LAST TIME card. |
| EDIT PLAN | tap the day or its pencil | Day expanded | EXISTS | |
| Day expanded | check | EDIT PLAN | EXISTS | The day collapses. |
| EDIT PLAN | arrow up or arrow down | EDIT PLAN | EXISTS | The day moves up or down. |
| EDIT PLAN | + ADD DAY | Day expanded | EXISTS | The new day is expanded. |
| EDIT PLAN | day trash | confirm dialog | EXISTS | Text: delete this day. |
| Day expanded | move trash | confirm dialog | EXISTS | Text: delete this move. Same component. |
| confirm dialog | yes or no | EDIT PLAN | EXISTS | Yes deletes. No keeps. |
| Day expanded | name tiles | Day expanded | EXISTS | Sets the day name. The same tile again clears it. |
| Day expanded | move arrows | Day expanded | EXISTS | Changes the order of the moves. |
| Day expanded | ADD EXERCISE | CHALK | EXISTS | On each expanded day. The move goes into this day. |
| CHALK | DONE | Day expanded | EXISTS | DONE only closes. The move is in the day already. |
| Day expanded | move pencil | EDIT sheet | EXISTS | |
| EDIT sheet | DONE | Day expanded | EXISTS | |
| EDIT PLAN | PASTE MY LIST | PASTE MY LIST sheet | EXISTS | |
| PASTE MY LIST sheet | READ IT, days found | EDIT PLAN | NEW | R3. EDIT PLAN is filled with the read days. Lines not found show in EDIT PLAN as a note. No preview. No USE THIS PLAN button. |
| PASTE MY LIST sheet | READ IT, days found and days with moves | confirm dialog | NEW | R3. Ask before the app overwrites days that have moves. |
| confirm dialog | yes | EDIT PLAN | NEW | The days are replaced. |
| confirm dialog | no | PASTE MY LIST sheet | NEW | No change. |
| PASTE MY LIST sheet | READ IT, nothing found | PASTE MY LIST sheet | NEW | The sheet stays open with a "nothing found" line (`summary.planNothing`). |
| PASTE MY LIST sheet | close with no READ IT | EDIT PLAN | EXISTS | No change. |
| EDIT PLAN | DONE or close | READY or HOME | EXISTS | Back to the opener. Close with no DONE keeps the changes (D137). From setup, DONE goes to READY. From HOME, EDIT PLAN saves and goes back to HOME. |

## D3 HOME and ACTIVE WORKOUT

```mermaid
flowchart TD
  subgraph HMG["HOME: Today empty. Swipe left or right"]
    NU["NEXT UP card<br>and OR cards: other plan days"]
    LT["LAST TIME AGAIN card<br>only with no plan"]
    NP["NO PLAN card<br>FREE WORKOUT"]
    CP["COPY A PAST DAY card<br>only with past days"]
  end
  NU -- "START WORKOUT" --> MC
  LT -- "START WORKOUT" --> MC
  NU -- "EDIT PLAN" --> EP[["EDIT PLAN"]]:::sheet
  LT -- "MAKE A PLAN" --> EP
  NP -- "MAKE A PLAN" --> EP
  NP -- "ADD EXERCISE" --> CK[["CHALK<br>ADD TO TODAY"]]:::sheet
  CP -- "NEW: open the card" --> PSS["PAST SESSIONS"]
  PSS -- "tap a day" --> SD["SESSION DETAIL"]
  SD -- "NEW: COPY TO TODAY" --> MC
  AP(["App start or resume<br>after a training day"]) -- "automatic" --> RC["LAST TIME recap card"]
  RC -- "tap or after 4 seconds" --> NU
  subgraph AWG["ACTIVE WORKOUT: Today has moves. One card per move. Swipe"]
    MC["Move card<br>SET panel, tags, star, pencil, trash"]
    HI["History lines: past days of this move<br>newest first, max 5 days"]
  end
  MC -. "EXISTS" .- HI
  MC -- "log a set: minus, plus, tap number then keypad OK, tap object +1, hold object -1" --> MC
  MC -- "star: favorite on or off" --> MC
  MC -- "pencil" --> ES[["EDIT sheet"]]:::sheet
  ES -- "DONE or REMOVE" --> MC
  MC -- "trash" --> CD{{"confirm dialog"}}:::sheet
  CD -- "yes, moves left" --> MC
  CD -- "yes, last move gone" --> NU
  CD -- "no" --> MC
  MC -- "ADD EXERCISE last card, or + CHALK" --> CK
  CK -- "DONE" --> MC
  MC -- "NEW: CANCEL, shows at 0 sets, asks nothing" --> NU
  MC -- "WORKOUT DONE, after the first set" --> WC["WORKOUT COMPLETE! card<br>sets and XP"]
  WC -- "automatic, closes by itself" --> QS{"Today against the plan day?"}
  QS -- "Today differs from the plan day" --> KP[["KEEP CHANGES FOR NEXT TIME?<br>KEEP or NOPE"]]:::sheet
  QS -- "no plan day" --> SV[["SAVE AS A PLAN DAY?<br>SAVE AS or NOPE"]]:::sheet
  QS -- "same as the plan day" --> NU
  KP -- "KEEP or NOPE" --> NU
  SV -- "SAVE AS or NOPE" --> NU
  NU -- "tap lifter or XP bar" --> PR(["PROFILE<br>see D5"])
  MC -- "tap lifter or XP bar" --> PR
  classDef new fill:#ff4fa3,stroke:#f3eefc,color:#120a1f
  classDef sheet fill:#2a1a45,stroke:#3fd1ff,color:#f3eefc
```

Reading note: "NU" stands for the whole HOME screen. A link into NU means: go to HOME with the workout not started. A link into MC means: go to ACTIVE WORKOUT.

| From | Trigger | To | Status | Note |
|---|---|---|---|---|
| App start or resume | automatic, after a training day | LAST TIME recap card | EXISTS | |
| LAST TIME recap card | tap or after 4 seconds | HOME | EXISTS | |
| NEXT UP or OR card | START WORKOUT | Move card | EXISTS | The moves of the day go into Today. One tap. |
| LAST TIME AGAIN card | START WORKOUT | Move card | EXISTS | Only with no plan. |
| NEXT UP or OR card | EDIT PLAN | EDIT PLAN | EXISTS | NEW: opens with the day of that card expanded (D2). |
| LAST TIME AGAIN card | MAKE A PLAN | EDIT PLAN | EXISTS | |
| NO PLAN card | MAKE A PLAN | EDIT PLAN | EXISTS | Only with no plan. |
| NO PLAN card | ADD EXERCISE | CHALK | EXISTS | This is the only ADD EXERCISE button on HOME (D142). The button is ADD TO TODAY in CHALK. |
| COPY A PAST DAY card | open the card | PAST SESSIONS | NEW | R2. Remove the card's own day browser (arrows, date, move names). N4 is open: where PAST SESSIONS opens and where BACK goes. |
| PAST SESSIONS | tap a day | SESSION DETAIL | EXISTS | |
| SESSION DETAIL | COPY TO TODAY | Move card | NEW | R2. The moves go into Today. The screen shows ACTIVE WORKOUT. |
| Move card | log a set | Move card | EXISTS | Minus and plus on KG and REPS. A tap on a number opens the keypad sheet (OK). A tap on the object in the scene gives +1 set and XP. A hold gives -1 set. A level up shows a LEVEL card that closes by itself. |
| Move card | star | Move card | EXISTS | Favorite on or off. |
| Move card | History lines | none | EXISTS | The card shows the past days of the move, one line per day with every set. Newest first. Max 5 days (D111, D116). |
| Move card | pencil | EDIT sheet | EXISTS | R1 (D4): for a forged move the sheet gets a NEW button. |
| EDIT sheet | DONE or REMOVE | Move card | EXISTS | |
| Move card | trash | confirm dialog | EXISTS | |
| confirm dialog | yes, moves left | Move card | EXISTS | |
| confirm dialog | yes, last move gone | HOME | EXISTS | |
| confirm dialog | no | Move card | EXISTS | |
| Move card | ADD EXERCISE or + CHALK | CHALK | EXISTS | ADD EXERCISE is the last card. + CHALK is in the dots row. |
| CHALK | DONE | Move card | EXISTS | Back to the opener. |
| Move card | CANCEL | HOME | NEW | Shows while the workout has 0 sets. Asks nothing. The moves leave Today. WORKOUT DONE takes over after the first set. |
| Move card | WORKOUT DONE | WORKOUT COMPLETE! card | EXISTS | Shows after the first logged set. |
| WORKOUT COMPLETE! card | automatic | Check on Today | EXISTS | Closes by itself (now after 3 seconds). |
| Check on Today | Today differs from the plan day | KEEP CHANGES FOR NEXT TIME? sheet | EXISTS | Buttons KEEP and NOPE. |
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
    ET["EDIT TILES<br>hide or show tiles"]
    RS["Results: move cards"]
  end
  OP(["Opener<br>HOME, ACTIVE WORKOUT or EDIT PLAN"]) -- "ADD EXERCISE or + CHALK" --> PK
  PK -- "tap a body part: filter only" --> PK
  PK -- "long press a tool: my gear on or off" --> PK
  PK -- "tap a tool" --> RS
  PK -- "MOVE SELECTION" --> MS
  MS -- "tap a tile" --> RS
  MS -- "pencil" --> ET
  ET -- "check" --> MS
  RS -- "FILTERS" --> PK
  RS -- "x on a word: drops the word. Variation chips" --> RS
  RS -- "ADD TO TODAY or add to the day: IN TODAY or IN THE DAY. CHALK stays open" --> RS
  RS -- "REMOVE on a card in Today" --> CD1{{"confirm dialog"}}:::sheet
  CD1 -- "yes or no" --> RS
  RS -- "FORGE IT at the end, or NO SUCH MOVE" --> FO[["FORGE<br>MOVE, TOOL, PATTERN words, BODY and MUSCLE chips, NICKNAME keyboard"]]:::sheet
  CHG -- "DONE" --> OP
  FO -- "BACK TO ADD EXERCISE" --> RS
  FO -- "FORGE IT, needs a move" --> AN["ANVIL reveal"]
  AN -- "automatic" --> NI["NEW ITEM! card"]
  NI -- "FORGE ANOTHER: words kept" --> PK
  NI -- "tap the card: hint ADDED TO TODAY" --> OP
  OP2(["Opener<br>workout card pencil<br>or plan-day move pencil"]) -- "pencil" --> ES
  ES[["EDIT sheet<br>one entry to edit a move"]]:::sheet -- "variation chip, MOVE EARLIER, MOVE LATER: sheet stays" --> ES
  ES -- "SWAP, with sets: confirm dialog first. The first pick takes the place" --> PK
  ES -- "REMOVE" --> CD2{{"confirm dialog"}}:::sheet
  CD2 -- "yes: the move goes" --> OP2
  CD2 -- "no" --> ES
  ES -- "DONE" --> OP2
  ES -- "NEW: edit forged move button, forged moves only" --> FE["FORGE edit mode"]
  FE -- "SAVE or BACK" --> ES
  FE -- "MELT" --> CD3{{"confirm dialog"}}:::sheet
  CD3 -- "yes: the move is deleted" --> OP2
  CD3 -- "no" --> FE
  RLP["NEW: REMOVED<br>long press on the move name that opens FORGE"]:::new -. "D83 changes" .-> FE
  classDef new fill:#ff4fa3,stroke:#f3eefc,color:#120a1f
  classDef sheet fill:#2a1a45,stroke:#3fd1ff,color:#f3eefc
```

| From | Trigger | To | Status | Note |
|---|---|---|---|---|
| Opener | ADD EXERCISE or + CHALK | CHALK picker | EXISTS | Openers: HOME NO PLAN card, ACTIVE WORKOUT, EDIT PLAN day. |
| Picker | tap a body part | Picker | EXISTS | A body part only filters. It does not open results (U6). |
| Picker | long press a tool | Picker | EXISTS | Turns the tool on or off in my gear (D89). |
| Picker | tap a tool (or a move word) | Results | EXISTS | |
| Picker | MOVE SELECTION | MOVE SELECTION tiles | EXISTS | |
| MOVE SELECTION tiles | tap a tile | Results | EXISTS | |
| MOVE SELECTION tiles | pencil | EDIT TILES | EXISTS | Hide or show tiles. |
| EDIT TILES | check | MOVE SELECTION tiles | EXISTS | |
| Results | FILTERS | Picker | EXISTS | |
| Results | x on a word, variation chips | Results | EXISTS | |
| Results | ADD TO TODAY or add to the day | Results | EXISTS | Button shows IN TODAY or IN THE DAY after the add. CHALK stays open. |
| Results | REMOVE on a card in Today | confirm dialog | EXISTS | |
| confirm dialog | yes or no | Results | EXISTS | |
| Results | FORGE IT at the end, or NO SUCH MOVE | FORGE | EXISTS | FORGE is a sheet on top of CHALK. |
| FORGE | BACK TO ADD EXERCISE | Results | EXISTS | Back to CHALK. |
| FORGE | FORGE IT | ANVIL reveal | EXISTS | Needs a move (D83). From HOME the move goes into Today (D79). From EDIT PLAN it goes into the plan day. |
| ANVIL reveal | automatic | NEW ITEM! card | EXISTS | |
| NEW ITEM! card | FORGE ANOTHER | Picker | EXISTS | Words kept. |
| NEW ITEM! card | tap the card | Opener | EXISTS | N2: back to the opener. The label of the TO TODAY exit is not checked. |
| CHALK | DONE | Opener | EXISTS | DONE only closes. |
| Opener | pencil | EDIT sheet | EXISTS | Workout card pencil and plan-day move pencil open the same sheet. |
| EDIT sheet | variation chip, MOVE EARLIER, MOVE LATER | EDIT sheet | EXISTS | The sheet stays. |
| EDIT sheet | SWAP | CHALK picker | EXISTS | With sets: a confirm dialog first. |
| EDIT sheet | REMOVE | confirm dialog | EXISTS | |
| confirm dialog | yes | Opener | EXISTS | The move goes. |
| confirm dialog | no | EDIT sheet | EXISTS | |
| EDIT sheet | DONE | Opener | EXISTS | |
| EDIT sheet | edit forged move button | FORGE edit mode | NEW | R1. Shows for a forged move only. Label not decided (Open points). |
| FORGE edit mode | SAVE or BACK | EDIT sheet | NEW | Now both close FORGE. R1: they return to the EDIT sheet. |
| FORGE edit mode | MELT | confirm dialog | EXISTS | The move is deleted after yes. |
| confirm dialog | yes (after MELT) | Opener | EXISTS | |
| confirm dialog | no (after MELT) | FORGE edit mode | EXISTS | |
| Move name | long press | FORGE edit mode | NEW | REMOVE this link (R1). D83 changes. |

## D5 PROFILE

```mermaid
flowchart TD
  OP(["HOME or ACTIVE WORKOUT<br>tap lifter or XP bar"]) --> PR["PROFILE<br>the workout is a small tile at the top left"]
  PR -- "tab BODY" --> BD["BODY tab<br>DELETE CHARACTER"]
  PR -- "tab CLASS" --> CL["CLASS tab"]
  PR -- "tab AREA" --> AR["AREA tab<br>mark colour buttons"]
  BD -- "tab CLASS or swipe" --> CL
  CL -- "tab AREA or swipe" --> AR
  AR -- "tab BODY or swipe" --> BD
  BD -- "DELETE CHARACTER" --> CD{{"confirm dialog"}}:::sheet
  CD -- "yes" --> SU(["SETUP<br>CHARACTER, as a new install"])
  CD -- "no" --> BD
  PR -- "SAVE BACKUP" --> SB(["Phone Save as"])
  PR -- "LOAD BACKUP" --> LF(["Pick a file"])
  LF -- "NEW: file picked" --> CD2{{"NEW: shared confirm dialog<br>replaces the data"}}:::new
  CD2 -- "yes: the data is replaced" --> PR
  CD2 -- "no" --> PR
  PR -- "session tile" --> PS["PAST SESSIONS<br>newest first"]
  PS -- "tap a day" --> SD["SESSION DETAIL"]
  SD -- "BACK or phone back" --> PS
  SD -- "NEW: COPY TO TODAY" --> AW(["ACTIVE WORKOUT<br>moves in Today"])
  PS -- "BACK or phone back" --> PR
  CP(["HOME: COPY A PAST DAY card"]) -- "NEW: open the card" --> PS
  PR -- "BACK, phone back or small workout tile" --> HM(["HOME or ACTIVE WORKOUT"])
  classDef new fill:#ff4fa3,stroke:#f3eefc,color:#120a1f
  classDef sheet fill:#2a1a45,stroke:#3fd1ff,color:#f3eefc
```

| From | Trigger | To | Status | Note |
|---|---|---|---|---|
| HOME or ACTIVE WORKOUT | tap lifter or XP bar | PROFILE | EXISTS | The workout shrinks to a small tile. |
| PROFILE | tabs BODY, CLASS, AREA, or swipe up or down | The setup screen of that property | EXISTS | No BACK or NEXT. Saves at once. The profile editor reuses the setup views (`LifterEditor`). |
| AREA tab | mark colour buttons | AREA tab | EXISTS | |
| BODY tab | DELETE CHARACTER | confirm dialog | EXISTS | The button sits on the BODY tab only. |
| confirm dialog | yes | SETUP | EXISTS | CHARACTER, as a new install. |
| confirm dialog | no | BODY tab | EXISTS | |
| PROFILE | SAVE BACKUP | Phone Save as | EXISTS | |
| PROFILE | LOAD BACKUP | Pick a file | EXISTS | |
| Pick a file | file picked | shared confirm dialog | NEW | R4. Use the shared dialog (`confirmRemove`). Remove the separate dialog (`confirmReplaceBackup`). |
| shared confirm dialog | yes | PROFILE | EXISTS | The data is replaced. |
| shared confirm dialog | no | PROFILE | EXISTS | No change. |
| PROFILE | session tile | PAST SESSIONS | EXISTS | |
| PAST SESSIONS | tap a day | SESSION DETAIL | EXISTS | |
| SESSION DETAIL | BACK or phone back | PAST SESSIONS | EXISTS | |
| SESSION DETAIL | COPY TO TODAY | ACTIVE WORKOUT | NEW | R2. |
| PAST SESSIONS | BACK or phone back | PROFILE | EXISTS | |
| HOME COPY A PAST DAY card | open the card | PAST SESSIONS | NEW | R2. N4 is open: where it opens and where BACK goes. |
| PROFILE | BACK, phone back or small workout tile | HOME or ACTIVE WORKOUT | EXISTS | Chain: SESSION DETAIL, PAST SESSIONS, PROFILE, HOME. |

## NEW work for agents

Do not change anything else. Reuse the components named in the diagrams.

1. Remove the pencils on the READY rows (D1).
   - Files: `lib/views/setup.dart` (`SummaryView`, `_SummaryRow`).
   - Done: READY shows the rows CLASS, GEAR, DIFFICULTY and AREA with no pencil. BACK still works on each step. The user changes a value with BACK.
2. HOME EDIT PLAN link opens with the day of that card expanded (D2, D3).
   - Files: `lib/views/plan_sheet.dart` (`PlanSheet`, `_lastOpenDay`), `lib/views/workout.dart` (the HOME card links).
   - Done: the EDIT PLAN link on a NEXT UP or OR card opens EDIT PLAN with the day of that card expanded. The other days stay collapsed. EDIT PLAN from READY does not change.
3. CANCEL button in ACTIVE WORKOUT (D3).
   - Files: `lib/views/workout.dart`, `lib/store.dart` (to take the moves out of Today).
   - Done: the button CANCEL shows while the workout has 0 sets. It asks nothing. The moves leave Today. The app shows HOME (workout not started). After the first set, WORKOUT DONE shows and CANCEL does not.
4. R1: edit a forged move from the EDIT sheet (D4).
   - Files: `lib/views/exercise_edit.dart` (`ExerciseEditSheet`), `lib/views/forge.dart` (`ForgeScreen`, edit mode), `lib/views/workout.dart` (remove the long press on the move name), `lib/views/plan_sheet.dart` (the plan-day move uses the same sheet).
   - Done: for a forged move only, the EDIT sheet has a button that opens FORGE in edit mode. SAVE and BACK return to the EDIT sheet. MELT asks a confirm dialog and then deletes the move. The long press on the move name does nothing. A move that is not forged shows no button. The long press is a part of D83: record a new D-number.
5. R2: COPY A PAST DAY uses PAST SESSIONS (D0, D3, D5).
   - Files: `lib/views/workout.dart` (`_CopyDay`), `lib/views/profile.dart` (`SessionDetail`, PAST SESSIONS list).
   - Done: the card COPY A PAST DAY has no day browser (no arrows, date or move names). It opens PAST SESSIONS. A tap on a day opens SESSION DETAIL. SESSION DETAIL has a COPY TO TODAY button. The moves go into Today. The screen shows ACTIVE WORKOUT. Wait for the owner answer N4 before you build where PAST SESSIONS opens and where BACK goes.
6. R3: PASTE MY LIST fills EDIT PLAN (D2).
   - Files: `lib/views/plan_sheet.dart` (`_PasteSheet`, `PlanSheet`), `assets/i18n/en.json` (and the RO file).
   - Done: READ IT fills EDIT PLAN with the read days and closes the paste sheet. The preview and the USE THIS PLAN button are gone. If days with moves exist, a confirm dialog (`confirmRemove`) asks before the overwrite. No: the paste sheet stays open and nothing changes. Nothing found: the paste sheet stays open and shows a "nothing found" line (`summary.planNothing`). Lines not found show in EDIT PLAN as a note when other lines were found.
7. R4: LOAD BACKUP uses the shared confirm dialog (D5).
   - Files: `lib/views/profile.dart` (`confirmReplaceBackup`), `lib/main.dart` (the call at the load), `lib/pumplex.dart` (`confirmRemove`).
   - Done: after the file pick, the shared dialog (`confirmRemove`) asks. The text says what the load replaces (the profile too, when the backup keeps it: `keepsProfile`). The function `confirmReplaceBackup` is removed. Yes loads. No changes nothing.
8. Optional cleanup: remove the unreachable edit mode of the summary.
   - Files: `lib/main.dart` (`_editing` is never set true), `lib/views/setup.dart` (the `editing` parameter of the setup views).
   - Done: no `_editing` flag and no dead branch. The setup, the profile editor and READY work as before.

## Open points (owner must decide)

1. N4. R2: PAST SESSIONS opens in the profile, or as a sheet on HOME? Where does BACK go? (Notes 1d. Still open.)
2. N6. HOME, NO PLAN card, ADD EXERCISE, CHALK, ADD TO TODAY, DONE. The owner said this ends on HOME. In the app a Today with moves is the active workout, so DONE shows the workout cards. Which one does the owner want?
3. CANCEL. This is an assumption of the notes, not the owner's words: CANCEL shows while the workout has 0 sets, asks nothing, and the moves leave Today. Is this right?
4. The label of the R1 button in the EDIT sheet (for example EDIT FORGED MOVE). The owner must name it.
5. R1 changes D83 (the long press on a forged move). The build needs a new D-number from the owner.
6. The label of the TO TODAY exit of the NEW ITEM! card is not checked on a phone. By N2, a tap on the card goes back to the opener. Does the owner want a TO TODAY button too?
