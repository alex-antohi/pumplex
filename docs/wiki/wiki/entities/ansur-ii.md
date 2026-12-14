---
title: ANSUR II
aliases: [ANSUR, US Army anthropometric survey]
type: entity
created: 2026-12-13
updated: 2026-12-14
tags: [data, proportions, science]
sources: [grill_2026-12-13.md]
---

# ANSUR II

US Army body measurement survey (2012): 4,082 men and 1,986 women, 93 hand measurements each (stature, weight, girths, breadths, depths, landmark heights). It is the only scientific body dataset in pumplex and the source of the engine's real proportions.

## Details

- Files: `docs/moodboard/lifter-3d/blender/pilot/shape_plan/balance/ansur/ANSUR_II_{MALE,FEMALE}_Public.csv`.
- No body-fat or muscle column. The [[spec]] estimates each person's body fat % with the US DoD tape equation, then fits every measure on fat mass and lean mass per height (FMI and FFMI) instead of BMI, so a lifter and an overweight person of the same weight get different shapes.
- Limits: soldiers, few very lean, very obese or very muscular people. Female muscle 4 and both superhero bodies lie outside the data ([[muscle-exaggeration]]).
- The old stylised generator also used it, with a game breadth factor (KB 1.65) on top ([[state]]); the new engine drops that.

## Related

- [[spec]]: how the fits are made
- [[body-engine-inputs]]: fat and muscle steps map onto the fits
- [[muscle-exaggeration]]: goes beyond the data
- [[grill-2026-12-13]]: the owner asked for correct proportions
- [[state]]: earlier use in the old generator
- [[style-rule]]: ANSUR II is now only a limit against impossible sizes
