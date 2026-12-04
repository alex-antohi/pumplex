# Round 1: rules keeper / product skeptic

Read: BRIEF.md, decisions.md (D1-D162), app-flow.md, setup.dart, plan_sheet.dart, plan.dart, chalk.dart, main.dart `_finishSetup`.

## 1. What the request collides with

| Decision | Collision | Fix |
|---|---|---|
| D47: setup has 4 steps | Questions as steps make 5 or 6. | Add no step. One small sheet opens from BUILD ME ONE on READY. |
| D5, D34, D123: no weekly plan, a cycle | None. The app never asked "days a week". | Add no "as often as you can" line. It is a remark (D134) and reads like a week target. |
| D89, D8: class lights the gear; MyGear = long-press in the CHALK rack | "Exactly what equipment" is MyGear. A new gear list is a second truth. | Show the CHALK gear rack widget. It writes `my_gear_v1`. No new key. |
| D158: READY GEAR row = class text | The row can differ from the rack the user just set. | Owner decides (Q1). |
| D52, D87: 6 body parts, six CHALK body tags | A new muscle picker. | Reuse the six body tags. No muscle level. |
| D133: no presets, reuse screens | A split picker (PPL, UPPER/LOWER) is a preset list. | The builder picks the split. No preset on screen. |
| D141, D149 | None. BUILD ME ONE already opens the plan sheet. | Keep. Open it with day 1 expanded. |
| D147: a plan choice is needed | Is a half-closed questions sheet a choice? | Yes. Closing builds from the defaults. |
| D162: a difficulty change does not touch the plan | "Update difficulty" can add a second difficulty control. | The button reads the profile difficulty. No second slider. Only the user's tap rebuilds, so D162 holds. |
| D136, D146: deletes ask first | MAKE ME ANOTHER deletes all days. | Shared dialog, text `summary.planReplace`. |
| D137: closing the sheet keeps changes | No cancel after a rebuild. | The confirm comes before the build. |
| D150, D151: open session, KEEP CHANGES? at FINISH | A rebuild in a workout breaks the day link. | The button is off while a session is open. |
| D98, D122 | None. Dead since D147. | Nothing. |
| D68: EN and RO | New texts need RO; RO is longer at 360 dp. | Reused widgets bring their texts. About 3 new keys. |
| D118: backup version 8 | Stored answers need a new key and version. | Store no answers. The plan and my gear are the answers. |

## 2. Where it goes wrong

- **Setup length.** Setup is body, class, difficulty, area, plan choice, plan sheet. More screens before the first set is the wrong way.
- **The gear question is asked twice.** The class step asks it (D8). A second question says the class was not the answer.
- **Body focus breaks small days.** Sofa has 3 moves a day. With ARMS + CHEST picked, a beginner gets no legs.
- **The fault is the builder.** Sofa Full A is squat, push, pull because `daySizes` cuts the pattern list. Questions do not fix this.
- **MAKE ME ANOTHER wipes own edits.** The build is deterministic. A second tap gives the same plan, so "another" is not true unless an input changed.
- **I HAVE MY OWN users.** The button replaces a pasted plan. The confirm is the only guard.
- **NEXT UP.** `setPlan` gives fresh day ids, so the history is safe. But the cycle starts at day 1 again.
- **No plan.** With 0 days, the button is the only way to a built plan. This is a real use.

## 3. Smallest build

1. **Builder fix, no UI.** Each day covers legs, push, pull and core at every size. Tests per class and mode.
2. **MAKE ME ANOTHER** on the YOUR PLAN row of EDIT PLAN, by PASTE MY LIST. It opens a small sheet: the six body tags (all lit = whole body), the CHALK gear rack, BUILD. With days in the plan, the shared confirm asks first.
3. **Setup.** BUILD ME ONE opens the same small sheet, then the plan sheet with day 1 open. One sheet, two doors.

Leave out: days per week, the "as often as you can" line, a muscle level, a split picker, a second difficulty slider, stored answers, a new backup version, a new setup step, random plans.

## 3 strongest claims

1. "Exactly what equipment" is MyGear (D89). Show the CHALK rack; add no second gear list.
2. The weak plans come from the builder. Fix it first.
3. MAKE ME ANOTHER is a delete: D136 confirm, off during a session, nothing new stored.

## 3 open questions for the owner

1. After the gear question, does the READY GEAR row show the class text or the lit tools?
2. Does MAKE ME ANOTHER replace the whole plan, or only days the user did not edit?
3. Does body focus change the split, or only add 1 move per day for the picked part?
