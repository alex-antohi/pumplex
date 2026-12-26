# How simple loggers keep the first set short

> Audited 26 Dec 2026, when the report came to main. Corrected: GymStreak logs workouts free on iPhone. Section 8 is older than the Simplify work and the set rows of 20 Dec 2026: setup is one screen, and FORGE is hidden. The Hevy pages blocked the audit, so they are not checked again.

Ticket: `docs/tickets/simplify/10-research-simple-loggers.md`. Date: 13 Dec 2026.

## How to read this

- Every claim has a source link. "Verified" means a first-party page said it.
- Tap counts are my count from the written steps. I did not run the apps. Treat them as estimates.
- Hevy help pages (help.hevyapp.com) returned HTTP 403 to the fetch tool. Hevy facts come from hevyapp.com pages and search snippets of the help centre.
- `docs/gymstreak-gaps-draft.md` is about the exercise list (cards, chips, names). It has nothing on flow, screens or taps. It is not used here, except in the exercise-editor section.

## 1. Summary table

| | Hevy | Strong | GymStreak |
|---|---|---|---|
| Start (returning) | Workout tab, then "Start Routine" or "+ Start Empty Workout" | "Empty Workout" or a template | Plan is made for you; open today's session |
| Taps to first set, new user | Not verified (account step not stated) | Account first: all users are asked to sign up | Quiz, sign-up, paywall (reported), then plan |
| Taps to first set, returning | About 1 for a routine, then fill and check | About 1 for a template, then fill and check | Open session, then tick |
| End | "Finish" top right; "Discard Workout" to cancel | "Finish" top right; can finish any time | Not in the sources found |
| Add exercise | "+ Add Exercise" (many at once) | "Add Exercises" | "+", then "Add Individual Exercise" |
| Make exercise | Profile, Exercises, "Create" (library, not in the workout) | Exercises tab, "New"; also inside a live workout | Inside the workout page, via "+" |
| Edit exercise | Three dots, "Edit Exercise" | Hide by swipe; edit not described | Not found |
| Onboarding | Short; account unclear | Account required | Goal, days, length, equipment quiz |

## 2. Hevy

- Start. Workout tab, tap "+ Start Empty Workout". A stopwatch starts. [Hevy: start empty workout](https://www.hevyapp.com/features/start-empty-workout/)
- Routine start. Open the Workout tab and start a routine; it opens as a workout. A routine is a plan, a workout is the logged session. [Hevy tutorial](https://www.hevyapp.com/hevy-tutorial/), [Hevy help: log a workout](https://help.hevyapp.com/hc/en-us/articles/35361530647959) (via search snippet; fetch gave 403)
- Add exercise. Blue "+ Add Exercise". Many at once or one at a time. [source](https://www.hevyapp.com/features/start-empty-workout/)
- Previous sets, weight and reps are pre-filled when you did the exercise before. The user edits them. [source](https://www.hevyapp.com/features/start-empty-workout/)
- Log set. Type values, tap the check mark. The check starts the rest timer. One tap per set if the prefill is right. [tutorial](https://www.hevyapp.com/hevy-tutorial/)
- Per-exercise menu (three dots): reorder, replace, remove, superset, warm-up sets, note. One menu for all changes to an exercise inside a workout. [source](https://www.hevyapp.com/features/start-empty-workout/)
- End. "Finish" top right. A review shows duration, volume, set count; date, media and description are optional. "Discard Workout" cancels. A finish needs at least one set marked done (search snippet of the help centre; not verified on the page).
- Save a past workout as a routine: Profile tab, open the workout, three dots. [source](https://www.hevyapp.com/features/start-empty-workout/)
- Make exercise. Profile tab, Exercises, then "Create" top right. Fields: image, name, equipment, one primary muscle, secondary muscles, type (8 types). Duplicate an existing exercise from a live workout or a routine (three dots). Edit and delete: three dots on the exercise. [Hevy: custom exercises](https://www.hevyapp.com/features/custom-exercises/)
- Not verified: whether the "Add Exercise" screen has its own "Create" button. The page puts creation in the library.
- Limits on the free tier: 4 routines [tutorial](https://www.hevyapp.com/hevy-tutorial/), 7 custom exercises (help-centre search snippet; not verified on the page).
- Onboarding. The tutorial page says: download, make a routine or start an empty workout, add exercises, log. It does not say whether an account is required. Not verified.
- Taps, empty workout, my count: tab, start (2), add exercise (3), pick exercise and confirm (4-5), type or accept values, check (6+).

## 3. Strong

- Start. "Empty Workout" or choose a template. [Strong help: first workout](https://help.strongapp.io/article/229-my-first-workout)
- Add. "Add Exercises" on the Log Workout screen. Pick from the library or create one. [same](https://help.strongapp.io/article/229-my-first-workout)
- Log set. "Add Set", enter weight and reps, tap the check box. Swipe to delete a set. [same](https://help.strongapp.io/article/229-my-first-workout)
- End. "Finish" top right, any time, even with exercises not done. [same](https://help.strongapp.io/article/229-my-first-workout)
- Cancel. The article does not say. Not verified.
- Make exercise. iPhone: Exercises tab, "New". Android: three dots, "Create Exercise". Both: also during a live workout. [Strong help: create exercise](https://help.strongapp.io/article/97-create-custom-exercises)
- Hide exercise: swipe left in the list (not on Android). Edit or delete is not described. [Strong help: delete/hide](https://help.strongapp.io/article/99-how-do-i-delete-hide-existing-exercises)
- Templates. Save a workout as a template or update the template at the end of a workout. [Strong help category](https://help.strongapp.io/category/165-logging-a-workout)
- Onboarding. All users are asked to sign up before use (email, Facebook or Apple). On iOS, workouts logged before sign-up move into the account. [Strong help: account](https://help.strongapp.io/article/143-strong-account)
- Store listing. Free tier: unlimited workouts, 3 custom routines. [App Store](https://apps.apple.com/app/id464254577)
- Note: Strong's home page has no walk-through. The help centre is the primary source.

## 4. GymStreak

- Onboarding. A short set of questions: goal, training days, session length, equipment. Then a weekly plan. On iPhone, logging workouts is free (26 Dec 2026). [gymstreak.com](https://gymstreak.com)
- Release notes: AI coach onboarding builds the plan from goals, schedule, experience and equipment. [App Store](https://apps.apple.com/app/id1371187280)
- Paywall after the quiz and sign-up, with a 1-week trial. This is from a third-party review site, not first party. Not verified at the source.
- Log a set. Weight and reps, tick the set. Tick starts the rest timer. A demo shows above the inputs. [gymstreak.com](https://gymstreak.com)
- Start and finish. No help article found. Not verified.
- Change a workout. Ask the AI coach, or swap or shuffle during a workout (store listing). No menu steps found. [App Store](https://apps.apple.com/app/id1371187280)
- Add exercise. On the workout page, "+" then "Add Individual Exercise". [GymStreak help: custom exercise](https://help.gymstreak.com/en/articles/10-creating-a-custom-exercise)
- Make exercise. From the same add screen: folder icon, "+", details, Save, then select it and tap Done. Make is inside the add flow. [same](https://help.gymstreak.com/en/articles/10-creating-a-custom-exercise)
- Own plan. Switch to a fixed plan (menu), delete the generated sessions, "+" then Automatic Workout (pick a muscle) or Custom Workout (empty). [GymStreak help: own program](https://help.gymstreak.com/en/articles/9-creating-your-own-training-program)
- Game layer. Weekly streak (rest days do not break it), XP and ranks (Rookie to GOAT), daily and weekly quests, badges. All sit on top of the same log screen. [gymstreak.com](https://gymstreak.com)
- Onboarding reports from users: resets and sync bugs (third-party summary; not verified).

## 5. Game-like apps outside gym logging

Only a few primary sources were readable. Treat as weak evidence.

- Zombies, Run!. Setup is few choices: tracking mode, length, optional Zombie Chases, music. The story plays in your ears, so the screen needs little. Runs earn supplies that build a base. One mission free a week. [ZR: get started](https://zombiesrungame.com/news/Get-started-with-zr)
- Habitica. Three task types: Habit, Daily, To Do. Missed Dailies cost HP. A new user can start with Habits and To Dos only and add Dailies later. Avatar and gear sit behind the user icon and a Rewards tab. [Habitica wiki: task types](https://habitica.fandom.com/wiki/Task_Type_Choice:_Habit,_Daily,_or_To_Do) (community wiki; official overview page had no readable text)
- Not verified: Ring Fit, Fitocracy, Duolingo. I did not read them.

## 6. What keeps game apps fun with few screens (pattern, from the above)

- The game reacts to the same action the user already does. In GymStreak and Zombies, Run! the reward comes from the log or the run, not from a new screen.
- One home screen holds the reward state (rank, streak, base, avatar).
- Setup is a few answers, not a long wizard. Extra choices are added later (Habitica).
- Weekly goals, not daily ones, so a rest day does not punish (GymStreak streak).
- Story or sound carries the fun while the screen stays simple (Zombies, Run!).
- This is my reading of the sources. No source states it as a rule.

## 7. Patterns that shorten the path

1. Prefill from history. Hevy fills the last weight and reps. A returning user then only ticks.
2. The check mark is the only required input per set and also starts the rest timer.
3. Two start doors: empty workout, or a saved routine. Nothing is asked before the first exercise.
4. Finish at any time, from one button, with no check that all sets are done.
5. One per-exercise menu inside the workout (Hevy: reorder, replace, remove, note). No separate plan editor.
6. Add exercise and make exercise are close. Strong and GymStreak offer "create" inside the add flow. Hevy puts creation in the library and lets you duplicate inside a workout.
7. Save a finished workout as a routine or template. The plan comes from use, not from a setup step.
8. Onboarding is a short quiz (GymStreak) or none (Hevy empty workout). Strong forces an account, which is the longest path of the three.

## 8. Recommendation for PUMPLEX

These are my view. They are not from the sources.

- Make a returning user's path: open app, one tap to start (today's routine), tick sets. Prefill from last time.
- Keep START as one tap. Allow FINISH at any time. Drop CANCEL as a button; use one "discard" action inside FINISH (as Hevy does with "Discard Workout").
- Fold EDIT PLAN into a per-exercise menu inside the active workout (replace, remove, reorder, note). This removes one sheet.
- Merge CHALK (pick), FORGE (make) and the EDIT sheet into one exercise sheet. Pick is the default view; "make" is a button in that sheet; "edit" opens the same make form. Strong and GymStreak do this for pick plus make. The existing rule "reuse CHALK, EDIT sheet" in CLAUDE.md fits: reuse by merging, not by adding.
- Cut the 4-step setup to a short quiz of at most 3 answers (goal, days, equipment) like GymStreak, or to none, with defaults. Let the first workout start before setup is done.
- Keep the fun on the existing screens: XP, streak and character react to the logged set. Prefer weekly goals. Do not add screens for the game.
- Save any finished workout as a routine with one tap.

## 9. Could not verify

- Any real tap counts. I did not install or run the apps.
- Hevy help-centre pages (403). Hevy free-tier limit of 7 custom exercises, and the "at least one set done" rule, come from search snippets.
- Whether Hevy's "Add Exercise" screen has a "Create" button.
- Whether Hevy needs an account before the first log.
- How Strong cancels a workout, and how Strong edits (not hides) an exercise.
- GymStreak: how a workout starts and ends, the exact swap steps, and how to edit a custom exercise. Paywall timing is from a third-party review.
- Habitica's official overview text (page unreadable). Ring Fit, Fitocracy, Duolingo were not read.
- `docs/gymstreak-gaps-draft.md` has no flow data, so it gave no input to this note.
