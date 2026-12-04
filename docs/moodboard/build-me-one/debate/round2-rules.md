# Round 2: rules keeper answers UX and coach

## 1. Where they are right (I concede)

- **BUILD panel at the top of EDIT PLAN (UX).** The owner said "go through the plan creation screen". One sheet also follows D133. I drop my small sheet.
- **"As often as you can" line.** The owner asked for it. It is one fixed line, as an exception to D134.
- **Variety by `avoid`, move 1 of each day kept (coach).** It answers my claim that "another" gives the same plan.
- **Skip a move when every fitting variant is HARD (coach).** It is the next step of the 3 Dec fix.
- **Prefilled answers.** Gear is `my_gear_v1`, difficulty is the profile. Only FOCUS is new.

## 2. New collisions

| Proposal | Collides with | Fix |
|---|---|---|
| Panel closed with no BUILD (UX) | D147, D141: BUILD ME ONE is a choice; GO still builds | A close with no BUILD builds from the defaults. |
| Difficulty slider that saves to the profile (UX) | It changes the XP rate (D93) and HARD badges from a plan sheet; D162 | No slider. A read-only mode tag. |
| Difficulty for the build only (coach) | Two difficulty values in the app | Same fix. If the owner wants a slider, UX is right: one value. |
| A plain tap lights a tool (UX) | D89: a long-press lights | OK, the panel has no filter. Needs a D-text. |
| Three hint lines (UX) | D134 (the owner removed a hint, no new remark texts), D45 | No hints. Day 1 open is the lesson. |
| CHALK opens with the day's tags (UX) | D143: nothing picked | Drop it. |
| No dialog in setup with no edits (UX) | D146: ask every time | One rule: the plan has days = ask. |
| Focus day = S + 1 moves (coach) | D122 day sizes | A D-text, or the focus slot replaces the last move. |
| B day: Legs, Push, Legs, Pull (coach) | Two days with the label LEG DAY | Check `planDayLabel`; add A / B texts (EN, RO) if needed. |
| A pull-up bar slot (coach) | D90: only Rings/TRX is new | Leave out. The HARD skip covers it. |
| Saved FOCUS | D118: backup version 8 | A UI-state key, not in the backup (as D75, D76). |

## 3. Decisions to add or change (drafts)

- **D163.** BUILD ME ONE and MAKE ME ANOTHER are one BUILD panel at the top of the EDIT PLAN sheet: GEAR (the CHALK rack), FOCUS (the six body tags, 0 to 2), BUILD. The setup stays at 4 steps. Changes D141.
- **D164.** In the panel a tap lights a tool or puts it out, and saves my gear. CHALK keeps the long-press. Changes D89.
- **D165.** The panel has no difficulty control. It shows the profile mode. D162 stays.
- **D166.** BUILD on a plan with days asks the shared confirm first, then replaces the whole plan. It is off while a workout is open. Extends D136, D146.
- **D167.** A BUILD ME ONE sheet closed with no BUILD gives the default plan. Refines D147.
- **D168.** The builder: every day has legs, push, pull and core at every size; a focus part comes at least 2 times a cycle (a focus slot or a B day); a move with only HARD variants is skipped. Changes D122, D123.
- **D169.** MAKE ME ANOTHER avoids the moves of the current plan and keeps the first move of each day.
- **D170.** One fixed line under BUILD: no weekdays, train as often as you can. No other hint text. An exception to D134.
- **D171.** The last FOCUS is kept on the phone, not in the backup.
