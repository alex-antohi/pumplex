# Round 3 brief: one plan screen, no variants (4 Dec 2026)

Read first: ../DESIGN.md (all of it, especially section 7, the owner's answers), round2-ux.md, round2-coach.md, round2-rules.md, and the mockups ../01-setup-build.html and ../02-make-another.html (open in a browser or read the HTML).

## The owner's new answers (verbatim)
"yes to all 6 questions, as well:
1. remove paste my lsit and all that functionality (low chance that it is going to have the proper wording for transaltion)
2. the my gear and focus on plan screen are added now, specially for build me one. think of ways to integrate this with the aleady existing screen, so we dont have variants of it. maybe always have a button like suggest exercises and build me one just auto clicks taht. start multiple agents for this as well.
3. replace paste my list with build a plan, or auto plan builder or something"

## The problem
Round 2 put a BUILD panel (MY GEAR, FOCUS, DIFFICULTY, BUILD) on top of the EDIT PLAN sheet. The owner sees it as a variant of the plan screen made only for BUILD ME ONE. He wants ONE plan screen, the same every time, with a plan-builder control that is always there. BUILD ME ONE in the setup should only open that screen and press that control for the user.

## Existing controls you can reuse (no look-alike screens; owner rule)
- EDIT PLAN sheet: lib/views/plan_sheet.dart (days, arrows, EDIT, trash, ADD EXERCISE, ADD DAY, DONE; PASTE MY LIST will go).
- CHALK: lib/views/chalk.dart, the VISUAL MAP (D87): six body tags, WHOLE BODY: JUMP, CARRY, CARDIO, the GEAR RACK (class tools lit, long-press = my gear, D89), the LOADOUT bar of picked words. CHALK opens with nothing picked (D143).
- The setup difficulty control (lib/views/setup.dart).
- The shared confirm dialog (D136).
- Decisions: docs/decisions.md. Never add joke or flavour lines.

## Settled (owner said yes)
Builder rules A-C + focus +1 move per day + MAKE ME ANOTHER variety; difficulty in the builder saves the profile mode; the line "NO WEEKDAYS. TRAIN AS OFTEN AS YOU CAN." stays; a tap lights a tool; Sofa + focus = 4 moves.

## The three concepts (one advisor champions each)
- A "CHALK asks": the plan-builder button opens the real CHALK (its body tags and gear rack ARE the focus and gear questions). CHALK gets one new action for this entry (for example BUILD MY PLAN), which fills the plan. No new picker anywhere.
- B "Suggest per day": every day has a SUGGEST control that fills or refreshes that day from its kind, the gear and the focus. The top button (replacing PASTE MY LIST) = suggest every day (and makes the days if there are none). Gear and focus are set once in one place.
- C "Plan header": the plan screen always shows a compact header strip GEAR · FOCUS · MODE (tap a part to change it with the existing control: the CHALK rack, the body tags, the difficulty control) and a BUILD A PLAN button. It is part of the plan screen at all times, not only for BUILD ME ONE.
