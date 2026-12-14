# Home list lessons (main session notes, 14 Dec 2026)

## The effort

- Goal: the owner's 10 changes to the workout screen. The Home becomes one list: fixed scene, one
  scrolling list of all exercises of the day, one open set row, logged sets edit in place with a
  trash, day pages by sideways swipe, Buddy HISTORY, W1/R1 button inputs.
- Design: grill-with-docs with the owner (D440–D452), a Fable advisor review answered by the owner
  (D453–D462), the owner's input prototype from another session (D463). Spec and tickets in
  docs/tickets/home-list/ (SPEC.md, tickets H1–H5). Clickable prototype in
  docs/moodboard/simplify/home-list.html.
- Build order (D462): H1 list and open set; H4 Buddy HISTORY in parallel; H2 logged sets and H5 button
  inputs after H1; H3 day pages after H2.
- During the build the owner added D464–D472 (one LAST line, exact keypad weight, reps 1–99,
  bodyweight weight greyed, RO FINISH = TERMINĂ, no LOG SET without reps, weight/reps colours,
  LAST TIME edits make DAY 1, reps start at 8, exact weight steps).
- Merged into main as dbd1a01 on 14 Dec 2026. Final checks: analyze clean, 16 flow files pass one at a
  time, full suite 965 pass / 17 skipped. OPPO phone rounds 1–5.

## What worked

- One OPPO tester session for the whole effort, told the new commit after each merge. Each round found
  2–6 real bugs that widget tests missed: HISTORY text wrapping and shrinking, two LAST lines, a Buddy
  line left in the old language, a cut FINISH shadow, the open row out of view after MOVE/REMOVE,
  Romanian accents into a button border, a LAST TIME pick lost after a swipe, '1 REPS', '1 kilos'.
- Each phone bug got a failing test first, in test/flows/phone_rN_test.dart (one file per round). The
  bugs stay fixed.
- The tester asked owner questions it could not settle (GATA vs GATA!, a set with no reps giving XP,
  +10 from 22 kg giving 30). These became owner decisions D467, D468, D472.
- The ticket session that knew an area also fixed the later bugs in it (H2 took most fixes after its
  ticket merged), instead of a new session.
- Sessions left hand-over notes (h1-handover.md, h2-handover.md, h3-handover.md) in the shared notes
  folder for the next ticket.
- The tester left the phone in English at font 1.0 with no open workout after each round.

## What went wrong

- Two sessions fixed the same bug. I sent round-5 bug 1 to H2; the owner told the tester to fix it too.
  H2 had already pushed its fix before my "skip it" message arrived (it was queued behind its turn),
  so it had to revert. Lesson: give each bug one owner, and tell the owner which session has it.
- Messages to a busy session queue behind its turn. Do not assume a "change of plan" message lands
  before the session acts.
- D-number clashes: a peer said "next free D440" when D440 was taken; sessions picked D-numbers on their
  own (H5 took D464 for a fix; H2 took D470 for a bug). Lesson: the main session hands out the
  D-numbers in each brief and keeps the "next free" count.
- A session widened a decision on its own (D470 grew to cover SWAP/MOVE/REMOVE and replaced D391/D429).
  It flagged it, and the owner accepted. Lesson: a session that changes an owner rule must say so in
  its report, and the main session asks the owner before the merge.
- docs/decisions.md grew to 345+ rows, 181 KB, at least 133 replaced. Agents could not read it whole.
  Fix: docs/product-rules.md (merged 1d9aeda), only the rules in force, grouped by screen, with
  D-numbers. CLAUDE.md now says: update product-rules.md in the same commit as a new decision.
  The name docs/rules.md was taken by the XP and game numbers table.
- The phone tester tried screen recording to check an animation; the OPPO blocks it, and one
  screenrecord process stayed on the phone until a restart. Lesson: no screenrecord on the OPPO; check
  the end state with screenshots.
- The OPPO was locked with its PIN once; the tester stopped and asked the owner (correct).
- Starting sessions from an automated turn (a session's report) is refused by the app. The main session
  must propose a card, or start it on the owner's own message. H3 started from a card the owner clicked.
- Removing worktrees on Windows: folders stay locked by Gradle/Dart daemons. Remote branch deletion was
  blocked by the auto-mode guard; the owner deletes merged remote branches.

## Process facts

- Flow test files grew from 8 to 16 (buddy_history, logged_sets, owner_rules, phone_r1–r5 added).
  Still run one at a time.
- The tester ran flows + app_test in one command once (284 tests); the main session still re-ran each
  flow file alone before the merge.
- Owner input design came from a separate session as a prototype (docs/moodboard/number-inputs, not
  committed) and research (docs/number-input-options.md). The ticket linked the absolute paths and said
  "read, do not copy or commit".
- The ticket H5 session chose an inline layout (number between its buttons) because the prototype
  layout pushed the exercise title off screen; the owner accepted.
