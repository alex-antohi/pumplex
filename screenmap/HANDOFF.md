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
| 1 | `screenmap/check-results.md` | The owner's phone check: round 1 (steps 1.1 to 3.5) and round 2, all steps (sections 6, 7 and 8). The check is finished: PASS 74, FAIL 26. 15 work items C1 to C15, with his words. | Newest. It wins. |
| 2 | `screenmap/flowchart.md` | The flowchart: 6 Mermaid diagrams (D0 to D5), a link table for each, "NEW work for agents", open points. | Draft 16 (1 Dec 2026). It also has the screens found by a walk of the night app. Updated for check-results C1 to C15 (the finished check) and for the owner's answers (check-results section 9). |
| 3 | `screenmap/flow-notes.md` | All findings: the owner's flow in his order, the reuse audit, answers, the as-is links from the code (section 6). | Background. Some early sections are stale; later sections win (1d > 1c > 1b > 1a > 1 > 6). |
| 4 | `screenmap/flow-check-plan.md` | The 101-step manual test plan, 6 parts. | Source of the HTML page. |
| 5 | `screenmap/flow-check-plan.html` | The same plan with pass / fail boxes, a Notes column, RESET and COPY RESULTS. Made by the script below. | Generated. Do not hand-edit. |
| 6 | `screenmap/build-check-plan.mjs` | Makes file 5 from file 4: `node screenmap/build-check-plan.mjs` (Node 22, no packages). Since 1 Dec 2026 it also reads the raw results block of file 1 and puts those marks and notes in the page (round 1 in version 2 of the plan: PASS 31, FAIL 8, 1 note, 3 steps CHECK AGAIN). Marks saved in the browser win over them. | |
| 7 | `screenmap/flowchart.html` | The view of file 2 with the diagrams as static SVG. Made by the script below. | Generated. Do not hand-edit. Stale as soon as file 2 changes. |
| 8 | `screenmap/build-flowchart.mjs` | Makes file 7 from file 2. Run `node screenmap/build-flowchart.mjs`, then open `http://localhost:8765/` in a browser. The page draws the diagrams (Mermaid 10.9.1 from a CDN) and the script writes the file and stops. | |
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
| 4 | (REMOVED by D166) PASTE MY LIST: keep the found / not found preview and USE THIS PLAN; add a CANCEL or BACK button; confirm before USE THIS PLAN overwrites | wanted | check-results C4 |
| 5 | After LET'S GO no workout is started (HOME, Today empty) | wanted; changes D98 | check-results C5 |
| 6 | Remove the COPY A PAST DAY card | wanted | check-results C6 |
| 7 | EDIT PLAN from a HOME card opens with that card's day expanded | wanted, not built | check-results C7 |
| 8 | CANCEL and FINISH (the end button, label FINISH) are both visible at all times in an active workout, and both open the shared confirm dialog first. CANCEL, yes: the logged sets are deleted, HOME, workout not started | wanted; replaces the old CANCEL assumption | check-results C10 |
| 9 | Edit a forged move: the EDIT sheet looks the same as for any exercise; the name of a forged move has an edit icon and a tap on it opens FORGE (edit). No extra button. SAVE returns like BACK. MELT has a trash icon. The long press on the move name goes away | wanted; changes D83 | check-results C14 |
| 10 | Optional cleanup: LOAD BACKUP uses `confirmRemove` in the code. The owner already sees the right dialog (step 6.12) | optional | flowchart.md item 10 |
| 11 | Optional: remove the dead `_editing` summary mode | optional | flowchart.md item 11 |
| 12 | Moves added from HOME (NO PLAN card, CHALK, DONE) do not start the workout. HOME shows a card with the picked moves. Build with items 5 and 8: they need the same state | wanted, new rule; answers N6 | check-results C8 |
| 13 | The filters are removed when the user leaves the exercise selection in CHALK. Build with item 2 | wanted, new rule | check-results C13 |
| 14 | The move card shows the last date of the move with weight, reps and sets. First find out what failed in step 4.3 | wanted; cause not known | check-results C9 |
| 15 | A workout is a session: START WORKOUT always starts a new, empty workout; FINISH makes it a past session; CANCEL deletes only its sets. Changes the one-day-one-session rule | wanted, new rule; needs a D-number | check-results C16 |
| 16 | CANCELLED: FORGE ANOTHER. The button is removed (item 19) | cancelled by Q32 | check-results section 12 |
| 17 | LET'S GO!!! needs a plan choice (BUILD ME ONE or I HAVE MY OWN); with none, a message. I HAVE MY OWN with no exercise counts; HOME then shows the NO PLAN card | wanted | check-results C17, Q34 |
| 18 | CHALK from the swap icon opens with the words of the swapped exercise (exception to item 2) | wanted | check-results C18 |
| 19 | The NEW ITEM! card has no button, closes by itself after 3 seconds, then the first CHALK screen shows | wanted | check-results C19, Q31, Q32 |
| 20 | The NEW ITEM! card says ADDED TO THE DAY from a plan day | wanted | check-results C20 |
| 21 | LOAD BACKUP leaves no cards from before the load | wanted (a bug) | check-results C21 |
| 22 | One UNDO chip stays visible next to the set and undoes the newest set | wanted | check-results C22, Q33 |
| 23 | No WORKOUT DONE tag on HOME; after FINISH the screen is "not started" | wanted | check-results C23 |

**Cancelled. Do not build:**
- R2 (COPY A PAST DAY opens PAST SESSIONS / SESSION DETAIL with COPY TO TODAY). Cancelled by item 6.
- R3 (READ IT fills EDIT PLAN directly, no preview, no USE THIS PLAN). Cancelled by item 4.

`flowchart.md` is updated for this list (draft 16, 1 Dec 2026). Its work list and its open points use the same numbers as this section and section 6.

## 6. Open questions for the owner

On 1 Dec 2026 the owner answered Q1 to Q38 (check-results sections 9 to 14). He also answered Q39 (section 15): the XP bonuses count by the workout. No question is open. The documents for a build were written on 1 Dec 2026 (see "Documents for the build" in `flowchart.md`): `docs/decisions.md` D143 to D162, `docs/data-schema.md` section 7 (the session data design), `docs/rules.md` section 1, a note in `docs/app-flow.md`, `screenmap/flow-check-plan.md` version 3 (the HTML is not rebuilt) and `screenmap/test-map.md`. The owner answered the four points of the data design (Q40 to Q43, check-results section 16). All questions Q1 to Q43 are answered; none is open. The data design needs no separate approval from him (he said so on 1 Dec 2026): the documents must reflect what he established. What he did not establish in it is only how the data is stored, and the tests of its section 7.8 must prove that. Note his answer to Q37: the calendar date does not end a workout; only FINISH or CANCEL does.

Items 5, 8, 12, 15 and 23 must be built together from that model. Item 14 needs a look in the code first.

New questions do not go in the chat. They go in `open-questions.md` (see section 8).

## 6b. Screens that the flowchart does not have

`screenmap/unlinked-screens.md` (1 Dec 2026): 14 screens or cards (U1 to U14), 7 taps or exits (T1 to T7) and 10 links that the app does differently (X1 to X10). Made from a code audit by three agents and a walk of the night app on the phone (`com.alex.pumplex.night`). On 1 Dec 2026 an agent walked the night app and added the certain points to the flowchart (draft 7). Section 6 of that file says for each point: added, a question, or left out. Four points became questions Q17 to Q20 in `open-questions.md`; the owner answered them on 1 Dec 2026 (check-results section 10). No question is open. The flowchart is complete for the owner's wanted flow (all questions answered); it is not complete as a map of every screen of the app.

Phone notes: adb is at `%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe`. The owner allowed taps on 1 Dec 2026 for this walk only. Flutter gives no useful uiautomator tree; use screenshots. Do not tap START WORKOUT, the scene object, or anything that adds or deletes data without his word.

## 6c. Taps to each goal

`screenmap/tap-counts.md` (1 Dec 2026): 23 goals with the number of taps in the wanted flow and now, and a verdict. Counted from the flowchart, not on the phone. The "acceptable" rule in it is the agent's rule. Two goals are over the rule: a free workout from HOME (5 taps, 1 more than now, because of item 12) and a full own plan by hand (29 taps, one time). The owner has not answered to it yet.

Phone walk of 1 Dec 2026, what went wrong: the agent tapped START WORKOUT on a day that was already finished today. The app opened the workout with the day's real sets on the cards. The only exits were FINISH (forbidden for the agent), a removal of the moves (it deletes the sets and their XP) or phone back. The agent stopped and left the phone on the workout screen. It also changed set 3 of SMITH MACHINE BENCH PRESS from an empty weight to 0 KG. Lesson: do not tap START WORKOUT on a phone with real data when the day already has sets; there is no safe way out until CANCEL is built.

Second phone walk of 1 Dec 2026: the owner said the night app (`com.alex.pumplex.night`) is a test setup and that an agent may change anything in it. The main agent's fork did the walk: SAVE BACKUP first (`Download/pumplex_backup_2026-12-01 (1).json` on the phone), then FINISH, a level up, FORGE, DELETE CHARACTER, the whole setup, and LOAD BACKUP at the end. Most "from the code" rows of the flowchart are now "seen on the phone" (draft 8); the new facts are in `flowchart.md`, section "Seen on the phone in the second walk", and the status of each item is in `unlinked-screens.md`, sections 6 and 7. Not reached: the UPGRADE scene, SEE IT, SAVE AS A PLAN DAY?. U3 (the CHALK preview card) is dead code. Final phone state: HOME, NEXT UP PUSH DAY with 3 moves, LVL 11, 140/280 XP. Lesson: LOAD BACKUP leaves the cards that were in Today before the load; and the trash of a card can delete real sets, so read the dialog text before REMOVE.

## 6d. The build and the phone test (1 Dec 2026)

- The flowchart is built on branch `flow-build`: work items 1 to 9, 12 to 15 and 17 to 23 (20 items). Not built: items 10 and 11 (optional cleanups); item 16 is cancelled. Three build agents worked in their own worktrees and a fourth merged them; their notes are `screenmap/build-notes-A.md`, `-B.md`, `-C.md` and `-merge.md`.
- Checks on `flow-build`: `flutter analyze` with no issues; `flutter test` 419 passed, 14 skipped, 0 failed (382 passed before the build).
- After the build the owner answered Q44 to Q51 (check-results section 17). Two answers changed the build: the UNDO chip is on every card with sets and undoes the last set of that card; opening I HAVE MY OWN is a plan choice. Both are built.
- Phone test: `screenmap/phone-test-results.md`. Three test agents, one after another, on an OPPO CPH2781. No step failed. The build was installed as a separate app, PUMPLEX TEST (`com.alex.pumplex.flowtest`), because the phone refused it over the night app (another signing key). To build it that way, change `applicationId` and `app_name` in the Android build file for the build only; do not commit that change.
- The conversion of old data was tested by a load of a backup of the old night app: every number matched. An update of an existing install in place was NOT tested on a phone.
- Known bugs and rough spots: `screenmap/known-bugs.md`. B1 is not to be fixed (the owner's decision).
- All questions Q1 to Q51 are answered. `flow-check-plan.html` is still the old page with the owner's marks; `flow-check-plan.md` is version 3.

## 7. What to do next, in order

1. **Wait for the owner.** He decides the next step. The likely ones are below.
2. **Update the flowchart.** DONE on 1 Dec 2026 for section 5 (draft 6, items 1 to 14). After each later change of `flowchart.md`, make `flowchart.html` again with `build-flowchart.mjs`. The page has static SVG, because the owner's viewer shows a local file with no scripts. Mermaid rules that kept the diagrams valid: quote every node label and every edge label, ids of letters and digits only, no `( ) [ ] { } | # ;` in unquoted text, NEW links start with "NEW: ", NEW nodes use `:::new`.
3. **Update the check plan.** DONE on 1 Dec 2026 (version 2, 101 steps). Changed: 2.13, 2.15, 2.20 to 2.26, 3.2, 3.7, 5.6. New steps have a letter: 2.16a, 2.16b, 2.24a to 2.24c. The R2 steps 3.9 to 3.13 are removed. Steps 2.22 to 2.24 have `[ ] again` in the Pass column: the build drops their round 1 mark and note and shows CHECK AGAIN. Saved marks in the owner's browser use the step number as key, so keep the numbers of unchanged steps.
4. **Round 2 of the check.** DONE on 1 Dec 2026: all steps are recorded (check-results sections 6, 7 and 8, read from the open page). The owner then answered all open questions in the answer page; they are recorded (check-results section 9) and the flowchart is draft 6. Next: the tap-count analysis when the owner says the flow is complete, or a build when he asks. `flow-check-plan.md` is updated for it (steps 3.6 and 3.8; no step has `[ ] again` now), but **`flow-check-plan.html` is NOT rebuilt**: the owner asked that his page is not changed while he checks. Rebuild it only when he says so. Steps 4.1 to 6.16 have no result yet. The owner pastes the text from COPY RESULTS, or the agent reads the open page without a reload; add it to `check-results.md` (keep his words as written).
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
- PROFILE has no BACK button. The small workout card returns to the workout. The owner wants this kept (C15). The first flowchart was wrong here.
- Do not ask the owner questions in the chat (said on 1 Dec 2026). Add each question to `screenmap/open-questions.md`. When the owner says the check steps are finished: read his results, read the questions again, and drop each question that his results answer. If questions are left, run `node screenmap/build-questions.mjs` and open `open-questions.html` at `http://localhost:8766/open-questions.html` (launch config `flow-pages`). The page has an answer box for each question. Read his answers from the page and record them.
- A PASS with a note is also a wish. The owner said on 1 Dec 2026: "if a test is passed but with notes, add what is in the noited in the flowchart". Put the content of the note in the flowchart, the same as for a FAIL.
- Never lose the owner's marks and notes on the check page. Open the page with `node screenmap/serve.mjs` at `http://localhost:8766/` (in the Claude app: the launch config `flow-pages`). There the browser saves the marks, and they win over the results in the page. A page opened as a local file in the Claude app's browser pane has no storage: marks made there are lost on a reload. Before a rebuild or a reload, read the marks from the open page and add new ones to `check-results.md`.

## 9. What was verified, and what was not

- Verified in the code at `df7923d`: the reuse audit, the profile edit, the class / difficulty effects, the FORGE exits, the HOME cards, the paste sheet (removed later, D166).
- Verified in a browser: the 6 diagrams render; the check page (boxes, counter, notes, saved state, RESET, COPY RESULTS).
- Not verified: each link of the 6 diagrams against the notes (only D1 and D3 were looked at); the as-is links of `flow-notes.md` section 6 on a phone; the cause of item 5 (`seedStarterToday` in `lib/main.dart` is the guess); the check page at phone width.
