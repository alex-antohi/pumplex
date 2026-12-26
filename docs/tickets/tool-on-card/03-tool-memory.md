# 03: The card remembers the tool

**What to build:** A card shows the tool that the lifter used last for that exercise. A lifter who changes Bench Press to dumbbell and adds it sees a dumbbell on Squat too. A gym regular who likes cables for curls still sees a barbell on Squat.

**Blocked by:** 02

**Status:** built

**Spec:** [SPEC.md](SPEC.md), part 3 and 7. Mockup: `docs/moodboard/smart-rows/tool-on-card.html`.

- [x] One pure module gives the tool for a card from the log, the plan and the open page. It has no store and no UI. The picker only draws the answer.
- [x] The three lines of the tool rule, in order, each with a test: picked in this sheet; last tool on the open page, in the last logged set, on another plan day; then the usual tool, or another one if the lifter left it.
- [x] "Left" and "logged most" are as in spec part 3. "Left" looks at the whole card, without the focus. The other lines look only at the tools that the card shows now.
- [x] First day: Bench Press changes to dumbbell and is added. Squat, Shoulder Press, Deadlift and Romanian Deadlift show dumbbell. Bicep Curl still shows EZ bar.
- [x] A log with a barbell bench press and a cable curl: Squat shows barbell.
- [x] An exercise that was added, never logged and then removed leaves no memory.
- [x] Old exercise ids in the log and the plan are resolved. Ids that the list does not have are skipped.
- [x] The log is read one time when the sheet opens and one time after an add, not for each card.
- [x] Nothing new is saved.

**Common to every ticket** (see [README.md](README.md))
- [x] Tests first. An old test that describes the old behaviour moves with this ticket. Do not weaken other tests.
- [x] 360 dp, both languages, text size 1.0 and 1.6: nothing is cut and nothing overflows.
- [x] Only the touched test files run and pass. `flutter analyze lib test` is clean.
- [x] The boxes are ticked and a short "Built" section says what changed and what is not checked.

## Built

- `ToolMemory` in `lib/game/picker.dart` gives the tool of a card from the log, the plan and the open page.
  It also gives the tools that the lifter left.
- The sheet reads them when it opens and after an add. `cardTool` in `lib/game/chalk.dart` is gone.
- "Logged most" counts the logged workouts of a tool, on all cards.
- Another plan day gives its saved exercises, with no padding for missing ids.
- Nothing new is saved.
- One flow test moved (`test/flows/edit_paths_test.dart`): the day holds an incline dumbbell press,
  so the bench press card now shows Dumbbell.

**Not checked:**

- No check on a phone and no TalkBack check (ticket 06).
- The full test suite did not run. The test files that use the picker ran.
