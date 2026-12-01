# PUMPLEX flow work: handoff

Date: 1 Dec 2026. For: an agent that continues this work on another computer.
Read this file first. It tells you what exists, what is decided, and what to do next.

## 1. The job

The owner describes the wanted flow of the PUMPLEX app (a Flutter workout game). The agent's job:

1. Keep a flowchart that other agents can read and build from.
2. Ask the owner where the flow is unclear. Tell him which screens have no link.
3. Record the owner's check results from the phone.
4. Later, when the owner says the flow is complete: count the taps on each path to the goal. The goal is "the user has a workout to start" (HOME shows START WORKOUT). Report paths with too many taps.

Until now this was documentation only. **No app code was changed.** Build an item only when the owner asks for it.

## 2. State of the repo

- Repo: `github.com/alex-antohi/pumplex`, branch `main`. The code that was read is commit `df7923d` (pushed; it has D140 to D142).
- All flow files are in `screenmap/`. They are on the branch **`flow-handoff`** (pushed on 1 Dec 2026), not on `main`. The branch starts at `df7923d` and adds only these documents; it has no app code change. Get them with `git fetch origin` and `git switch flow-handoff`. If `screenmap/flow-notes.md` is missing, stop and ask the owner.
- The older screen map (`screenmap/index.html`, `pumplex-screen-map.drawio`, `shots/`, about 20 MB) is NOT on the branch. It exists only on the first computer. You do not need it.
- Do not merge `flow-handoff` into `main` unless the owner asks.
- `.claude/launch.json` on the first computer points to a temporary server script on that machine. It is not needed. Do not copy it.

## 3. The files, in reading order

| # | File | What it is | Trust |
|---|---|---|---|
| 1 | `screenmap/check-results.md` | The owner's phone check, round 1 (steps 1.1 to 3.5). 7 work items C1 to C7, with his words. | Newest. It wins. |
| 2 | `screenmap/flowchart.md` | The flowchart: 6 Mermaid diagrams (D0 to D5), a link table for each, "NEW work for agents", open points. | Draft 1. NOT updated for check-results (see section 5). |
| 3 | `screenmap/flow-notes.md` | All findings: the owner's flow in his order, the reuse audit, answers, the as-is links from the code (section 6). | Background. Some early sections are stale; later sections win (1d > 1c > 1b > 1a > 1 > 6). |
| 4 | `screenmap/flow-check-plan.md` | The 101-step manual test plan, 6 parts. | Source of the HTML page. |
| 5 | `screenmap/flow-check-plan.html` | The same plan with pass / fail boxes, a Notes column, RESET and COPY RESULTS. Made by the script below. | Generated. Do not hand-edit. |
| 6 | `screenmap/build-check-plan.mjs` | Makes file 5 from file 4: `node screenmap/build-check-plan.mjs` (Node 22, no packages). | |
| 7 | `screenmap/flowchart.html` | The view of file 2 with the diagrams as static SVG. | Stale as soon as file 2 changes (see section 7). |
| - | `screenmap/index.html`, `pumplex-screen-map.drawio`, `shots/` | An older screen map with app screenshots, made before this work. | Reference only. |

Also read in the repo: `docs/decisions.md` (the D-numbers; it wins over other docs) and `docs/app-flow.md` (v11, older than the plan and quest work; the code wins).

## 4. Facts you need to draw or build correctly

- **One screen, many states.** HOME and ACTIVE WORKOUT are the same screen in the code. Today empty = HOME (workout not started). Today with moves = ACTIVE WORKOUT. START WORKOUT puts the day's moves in Today.
- **Reuse is the owner's main rule.** One intention = one component. EDIT PLAN (`PlanSheet`), the EDIT sheet (`ExerciseEditSheet`), CHALK (`ChalkSheet`), FORGE (`ForgeScreen`) and the confirm dialog (`confirmRemove`) are each one component. Never build a look-alike screen. A component can get small changes.
- **Names.** Use the app's button names in CAPS. The plan screen has the title YOUR PLAN; the flowchart calls it EDIT PLAN. The owner says "finish workout"; the button is WORKOUT DONE.
- **Class, difficulty, gear.** The class sets the gear. BUILD ME ONE builds the plan from class, difficulty and gear. CHALK shows all exercises to every user; class and difficulty only change the order and the marks (D89). A class or difficulty change in the profile saves at once and does not rebuild the plan.
- **Profile edit.** A tap on the lifter or the XP bar opens it. Tabs BODY / CLASS / AREA reuse the setup screens, no BACK / NEXT, no READY screen. The `_editing` mode of the summary in `lib/main.dart` is never opened (dead code).

## 5. What is decided now (the list to build from)

This list merges `flowchart.md` ("NEW work for agents") with `check-results.md`. Where they differ, this list and `check-results.md` are right.

| # | Item | Status | Details in |
|---|---|---|---|
| 1 | READY rows have no pencils | wanted, not built | check-results C1 |
| 2 | CHALK opens fresh, with no state kept | wanted, new rule | check-results C2 |
| 3 | After an add, CHALK stays on the exercise selection | wanted, new rule | check-results C3 |
| 4 | PASTE MY LIST: keep the found / not found preview and USE THIS PLAN; add a CANCEL or BACK button; confirm before USE THIS PLAN overwrites | wanted | check-results C4 |
| 5 | After LET'S GO no workout is started (HOME, Today empty) | wanted; changes D98 | check-results C5 |
| 6 | Remove the COPY A PAST DAY card | wanted | check-results C6 |
| 7 | EDIT PLAN from a HOME card opens with that card's day expanded | wanted, not built | check-results C7 |
| 8 | CANCEL button in ACTIVE WORKOUT -> HOME, workout not started | wanted | flowchart.md item 3 |
| 9 | R1: the EDIT sheet gets a button that opens FORGE (edit) for a forged move; the long press on the move name goes away | wanted; changes D83 | flowchart.md item 4 |
| 10 | R4: LOAD BACKUP uses the shared confirm dialog | wanted | flowchart.md item 7 |
| 11 | Optional: remove the dead `_editing` summary mode | optional | flowchart.md item 8 |

**Cancelled. Do not build:**
- R2 (COPY A PAST DAY opens PAST SESSIONS / SESSION DETAIL with COPY TO TODAY). Cancelled by item 6.
- R3 (READ IT fills EDIT PLAN directly, no preview, no USE THIS PLAN). Cancelled by item 4.

`flowchart.md` still shows R2 and R3 in diagrams D0, D2, D3, D5 and in its work list (items 5 and 6). It has a warning line at the top. Updating it is the first open task (section 7).

## 6. Open questions for the owner

Ask these before a build of the item. He answers short; ask short.

1. Item 2: CHALK opens fresh on each open, or only from EDIT PLAN?
2. Item 3: in step 2.15 he wrote "it was added to today". CHALK was open from a plan day and step 2.16 passed. Was it only his wording, or does the button or the target need a fix?
3. Item 4: the confirm shows each time, or only when the plan has moves? Button label: CANCEL or BACK?
4. Item 5: OK to change D98 (starter moves in Today on the first day)? It needs a new D-number.
5. Item 6: does the LAST TIME "... AGAIN?" card stay? (It shows only with no plan and also copies a past day.)
6. Item 8: CANCEL shows only at 0 sets and asks nothing. This is the agent's assumption, not the owner's words.
7. Item 9: the label of the button in the EDIT sheet. And a new D-number, because it changes D83.
8. N6: HOME -> NO PLAN card -> ADD EXERCISE -> CHALK -> ADD TO TODAY -> DONE. The owner said this ends on HOME. In the app a Today with moves is the active workout. Which does he want?
9. NEW ITEM! card in FORGE: a tap closes it. Does he also want a button for that exit?
10. After a class or difficulty change in the profile the plan can disagree with the gear. Keep, or offer to build a new plan? (He did not answer yet.)

## 7. What to do next, in order

1. **Wait for the owner.** He decides the next step. The likely ones are below.
2. **Update the flowchart** for section 5: remove R2 and R3, add items 2, 3, 4, 5 and 6, in the diagrams, the link tables and the work list of `flowchart.md`. Then make `flowchart.html` again. The first agent rendered the Mermaid blocks in a browser and saved the page with static SVG, because the owner's viewer shows a local file with no scripts. Mermaid rules that kept the diagrams valid: quote every node label and every edge label, ids of letters and digits only, no `( ) [ ] { } | # ;` in unquoted text, NEW links start with "NEW: ", NEW nodes use `:::new`.
3. **Update the check plan** (`flow-check-plan.md`) for the same changes: steps 2.13, 2.15, 2.20 to 2.24, 2.26, 3.2 and the R2 steps. Run the build script. Saved marks in the owner's browser use the step number as key, so keep the numbers of unchanged steps.
4. **Round 2 of the check.** Steps 3.6 to 6.16 have no result yet. The owner pastes the text from COPY RESULTS; add it to `check-results.md` as round 2 (keep his words as written).
5. **Tap-count analysis**, when the owner says the flow is complete. First counts from a fresh install (taps on NEXT counted, sliders and swipes not): LET'S GO with no plan choice = 4; BUILD ME ONE, DONE, LET'S GO = 6; I HAVE MY OWN with one exercise from CHALK = 10. Only the first was re-checked.
6. **Build**, only when the owner asks, one item at a time. Record each new decision in `docs/decisions.md` with a new D-number.

## 8. Rules of this owner

- Write to him in short, simple English. One instruction per sentence. He prefers yes / no answers first.
- Never add joke or flavour lines to the UI or to documents.
- Read each D-number only in its own topic. The owner can change a decision; ask, then record it.
- Do not commit or push unless he asks. Work that is not for main goes on its own local branch.
- Give sub-tasks to low-cost agents (a cheaper model). The manager decides, briefs and checks.
- The phone: he uses it during the session. Do not send taps with adb unless he says the phone is free. Never swipe the class or area carousels sideways, never tap the scene object (it logs a set), do not press back on HOME. On 30 Nov a test tap landed while he used the phone, and a test RESET cleared his marks on the check page (they were put back). Do not run tests on a page he is using.
- State what you checked and what you did not check.

## 9. What was verified, and what was not

- Verified in the code at `df7923d`: the reuse audit, the profile edit, the class / difficulty effects, the FORGE exits, the HOME cards, the paste sheet.
- Verified in a browser: the 6 diagrams render; the check page (boxes, counter, notes, saved state, RESET, COPY RESULTS).
- Not verified: each link of the 6 diagrams against the notes (only D1 and D3 were looked at); the as-is links of `flow-notes.md` section 6 on a phone; the cause of item 5 (`seedStarterToday` in `lib/main.dart` is the guess); the check page at phone width.
