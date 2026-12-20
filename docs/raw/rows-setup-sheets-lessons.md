# Set rows, one-screen setup, sheets: lessons (main session notes, 20 Dec 2026)

## The effort

- Goal: the owner's list of 20 Dec 2026: set rows as in a photo, no variation chips, weight always
  editable, no DIFFICULTY, class by a swipe on the lifter, NEED A PLAN? YES / NO, EN | RO toggle in
  setup, no "Build your character", setup full screen with no card, a dropped day stays gone until the
  answer, BUILD A PLAN in the burger Menu, the profile as a sheet with BODY and CLASS joined, an
  arrow-down on every sheet. Added later the same day: JUMP, CARRY and CARDIO leave the FOCUS options;
  the Menu row reads BUILD A PLAN FOR ME.
- Design: a grill of 20 questions in 5 rounds (AskUserQuestion, 4 questions a round, one option marked
  Recommended). No mockup (owner). The owner's photo is the reference for the set rows.
- Spec and tickets: docs/tickets/rows-setup-sheets/ (SPEC.md parts A-H, README.md with the owner calls
  and the assumptions, tickets 01-14, set-rows-photo.jpg).
- Built in one cloud session. Sonnet subagents, each in its own git worktree, in waves by file overlap.
  The main session merged each branch into claude/confident-albattani-0t5lpi, ran analyze and the
  cross-ticket tests, and pushed. Main moved by fast-forward to b904378 on 20 Dec 2026.
- Final checks: analyze clean. Full suite once: 1459 pass, 13 skipped, 6 failed; the 6 were old tests
  of BUILD A PLAN on the list, moved to the Menu row. No phone check (no phone in the cloud).

## Owner calls (20 Dec 2026)

- A tap on the check logs a set (no hold, no fire). A tap on a lit check un-logs it; its values stay.
  No trash, no DONE on a set row. Logged look: lime check, white numbers. Each row keeps its own
  planned value.
- A bodyweight move has a live WEIGHT box ("—" until the lifter types kg).
- One setup screen. NEED A PLAN?: nothing lit at the start; LET'S GO!!! waits for YES or NO. Class swipe
  shows name, gear and dots. Language: EN | RO toggle.
- Without DIFFICULTY a built plan day has 4 exercises (Sweat).
- The lifter does not pick a variation: CHALK adds the gear's default one.
- BUILD A PLAN FOR ME: always in the Menu; with a plan it asks REPLACE YOUR PLAN? first.
- Profile: a sheet at 82% (as CHALK), tabs LIFTER | AREA | WORKOUTS.
- The arrow-down closes the sheet; every sheet has it.
- Days and cards both stay gone until the REMOVE question is answered.

## What worked

- The grill with Recommended options was fast. The owner picked most options and wrote short own
  answers where none fit ("all sets are always expanded and you just uncheck", "the lifter doesn't get
  a variation").
- Each ticket named the test files and the widget keys to grep. The agents found most of the old tests.
- Waves by file overlap: tickets that touch different files ran side by side (set rows, setup, sheets,
  CHALK). The main session merged one branch at a time.
- Expand, migrate, contract on the set rows: 01 built the new rows and left the old code; 02 added the
  bodyweight weight; 03 removed the dead code.
- Analyze and the cross-ticket tests after each merge found the clashes early.
- The main session removed each merged worktree and its local branch at once.

## What went wrong

- Agent worktrees start from origin/main, not from the integration branch. The first wave did not
  have the ticket folder; the agents copied it in, which gave add/add conflicts on the ticket files at
  the merge. Fix: the first step of every brief is
  `git merge --ff-only <integration branch>`.
- Agents ran only the test files of their own keys. When a control moves, other test files still look
  for it by its visible text: BUILD A PLAN (home_test, day_pages_test, flows/plan_test), the profile
  page (top_bar_test, menu_test). Lesson: grep the visible text too, not only the keys, and run the
  full suite once at the end. It found 6.
- Git merged two tickets cleanly, but the code broke: ticket 07 used `_lifter`, which ticket 09
  removed. Analyze found it. Lesson: run analyze after every merge.
- Three tickets (04, 06, 07) changed test/flows/setup_test.dart. Each merge had a conflict. Keep both
  intents and adapt the texts (ÎNAINTE: CLASA went with the second step).
- A removed control left a text that names it: the Buddy hint said "tap LOG SET". Lesson: when a
  control goes, grep its label in assets/i18n.
- 4 CPUs for up to 5 agents: tests ran with `-j 2`. Ticket 01 (set rows) took 38 minutes.
- A shots_test run in Romanian took more than 10 minutes and was stopped.

## The cloud session

- The container had no Flutter. Flutter 3.35.7 (the CI version) came from storage.googleapis.com.
- The Android SDK needs dl.google.com. A personal cloud environment "pumplex" allows it and has a
  setup script that installs Flutter. The script is not proven until a fresh session starts on it.
- No phone, no adb and no graphify in the cloud. Those steps stay with the owner.
- An APK from the cloud has another signing key. It cannot replace com.alex.pumplex on either phone,
  and uninstall is forbidden. The owner got a preview APK: applicationId com.alex.pumplex.preview,
  name PUMPLEX PREVIEW, built in a detached worktree, the id change not committed.

## Agent choices to check on the phone (open)

- Uncheck in the middle: the later sets move up; the unchecked values go to the first open row.
- A check out of order logs that row's values as the next set.
- Planned grey is 60% ink, lighter than the photo, for 4.5:1 contrast.
- Every sheet is 40 dp taller (the arrow strip), CHALK and the profile too.
- The Buddy hint now says "...instead: tap a check."
- NEED A PLAN? label, YES and NO sit on one row.
