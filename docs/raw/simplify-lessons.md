# Simplify effort: what happened and what we learned (13 Dec 2026)

Written by the main Claude session that ran the effort. Merged into `main` as `08232a8`
(`Merge simplify-build`, then `Merge sb-phone-test`).

## The effort

- Goal (owner): "massively simplify the app without losing functionality, fun and character".
- Wayfinder map `docs/tickets/simplify/MAP.md`: 11 decision tickets (baseline, One home, One exercise
  editor, Setup, Profile, Rules and words, Buddy hub fit, New screen map, Spec, research, Save format).
- Spec `docs/tickets/simplify/SPEC.md`. Decisions D374–D421 from the grilling tickets; D422–D435 from a
  Fable advisor review of the spec; D436–D439 from the owner during the build.
- Prototype of the whole simple app: `docs/moodboard/simplify/new-screen-map.html`. Its before/after table:
  screens + sheets 17 → 10, dialogs 10 → 7, taps to a first set 9/2/3/5 → 3/1/1/2, end a workout 3–4 → 2,
  setup 4 → 2 steps, XP rules 11 → 5.
- 9 tracer-bullet build tickets in `docs/tickets/simplify-build/`, built on the integration branch
  `simplify-build` by parallel Sonnet sessions, each in its own worktree. Hard tickets (04, 09) got a Fable
  advisor before any code.
- Owner said all `com.alex.pumplex` data could be lost, so the save format change (backup v9) has no migration.

## The checks

- Flow tests: one session wrote `test/flows/` (8 files) from the spec's user stories, not from the code.
  Tests for unbuilt tickets were skipped "until ticket NN" and turned on at each merge. End: 207 tests pass.
  They found 1 real bug (a day row on the ADD EXERCISE card kept the card, `_openRow`).
- Whole suite once at the end: 996 pass, 17 skipped, 0 fail.
- OPPO phone tester: one session built `simplify-build` as an arm64 release, installed it with
  `adb install -r` on the OPPO and drove every flow with adb after each merge. 7 rounds, report in
  `docs/tickets/simplify-build/BUGS-phone.md`. It found about 20 bugs the widget tests missed: phone back
  closing the app on a chooser, the card clipped by day rows, cut coach tips, the header at font 1.6,
  words broken inside (PĂSTREAZĂ, ECHIPAMEN/T, KETTLE/BELL), the wrong card after CHALK, landscape layout,
  a scroll bar that did not paint.

## Lessons

1. No emulator. It was slow, shared behind a lock, needed a release x64 build (little space) and drew the
   lifter upside down with Impeller. It also shut down by itself. The owner stopped it. Build sessions
   finish with widget tests at 360 x 780 dp and text scale 1.6, then merge; the OPPO tester checks after.
2. Widget tests need real phone insets. The R5-2 scroll bar test passed with no padding, but on the phone
   the bar took the 36 dp status bar as its own inset and painted nothing in a 38 dp area. Test with a top
   inset of about 36 dp and a bottom inset.
3. Run `test/flows/` one file at a time. The whole folder in one run went out of memory on this PC.
4. `testWidgets` takes no skip reason; the flow tests use `skippedTest(..., skip: 'until ticket NN')`
   from `test/flows/support.dart`.
5. Romanian at text scale 1.6 is the hardest case. Rule: a one-word label shrinks, never breaks inside
   the word; two words may use two lines.
6. Owner rules decided during the build: D436/D439 NEXT on a NOT IN THE PLAN card goes to the next plan
   exercise and skips other off-plan cards; D437 the scene gets shorter so the whole card fits before the
   first set; D438 the app is portrait only.
7. The phone tester must not change system settings (clock, rotation) without the owner. Auto-save at 4 h
   was checked by tests only; the owner skipped the phone check.
8. PowerShell `>` corrupts binary `screencap` output; use Bash `adb exec-out screencap -p > file`.
9. Copy `android/key.properties` into a new worktree before a release build; never read it.
10. Windows keeps worktree folders locked (Gradle/Dart daemons) after `git worktree remove`; a restart frees
    them, then delete the folders.
11. Archive each session as soon as its work is merged (owner rule).

## Known gaps left

- `ChalkPick` in `chalk.dart` is dead code. The app still writes `plan_asked_v1`, which the backup omits.
- Files from `tools/import_original.mjs` no longer load (backup v9). Forged exercises are not in the backup (D78).
- A forged exercise on a NOT IN THE PLAN card has no pencil until FINISH (owner chose no change).
