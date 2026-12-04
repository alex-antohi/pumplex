# BUILD ME ONE redesign: debate brief (4 Dec 2026)

## The owner's request (verbatim)
"maybe create a few questions so build me one does a better job at creating a plan. i would skip how many days a week and just say as often as you can and instead ask muslces you wanna work, exactly what equipment etc and make the user go trgough the plan creation screen, just with fewer steps so they see that screen as well and if they want to create a plan they know how.
also on edit plan a button for make me another plan so you can update difficulty or something. debate all this ... create some mockups ... we'll update the plan later"

## How BUILD ME ONE works now
- Code: `starterCycle` in lib/game/plan.dart:146, `buildFromPatterns`, `dayVariant` (rack default; HARD falls back to easiest).
- Called from the setup summary (lib/views/setup.dart ~1073, `_pickBuilt`) and lib/main.dart:399.
- Inputs: class, difficulty mode (Sofa..Nightmare), lit gear (`MyGear.lit`, lib/game/chalk.dart).
- Days: Scrapper or Sofa/Warm-up = Full A + Full B; Sweat/Pain = Upper + Lower; Brutal/Nightmare = Push/Pull/Legs.
- Moves per day: 3,3,4,5,6,8 by mode. Each day = fixed pattern list (lib/game/plan.dart:19), most common fitting move per pattern.
- Then the EDIT PLAN sheet (lib/views/plan_sheet.dart) opens with that plan (D141). The plan is a cycle of up to 7 days, no weekdays; NEXT UP takes the next day.
- Known weak points: only class+mode decide the split; small days cut the list early (Sofa Full A = squat, hpush, hpull: no core, no arms); same plan for everyone with the same class+mode; nobody is asked what they want to train or what gear they really have.

## Must read
- docs/decisions.md (owner decisions win; D52 no targets, D89 gear/MyGear, D98, D131, D133 no presets + reuse screens, D136 delete confirm, D141, D147 plan choice, D158 READY rows, D162 class/difficulty change in PROFILE does not touch the plan). Read each D-number in its own topic only.
- docs/app-flow.md (screens and setup steps).
- lib/views/setup.dart, lib/views/plan_sheet.dart, lib/game/plan.dart, lib/game/chalk.dart (gear rack, body parts).
- Memory rules from the owner: reuse existing mechanics (pick an exercise = CHALK, edit = EDIT sheet, trash icon; no look-alike screens). Never add joke or flavour lines to UI.
- GymStreak (competitor) for contrast: plans by days/week and location, 5-6 moves, a new AI workout each session. Do not copy it.
