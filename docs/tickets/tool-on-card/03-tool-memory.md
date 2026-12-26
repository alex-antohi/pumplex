# 03: The card remembers the tool

**What to build:** A card shows the tool that the lifter used last for that exercise. A lifter who changes Bench Press to dumbbell and adds it sees a dumbbell on Squat too. A gym regular who likes cables for curls still sees a barbell on Squat.

**Blocked by:** 02

**Status:** ready-for-agent

**Spec:** [SPEC.md](SPEC.md), part 3 and 7. Mockup: `docs/moodboard/smart-rows/tool-on-card.html`.

- [ ] One pure module gives the tool for a card from the log, the plan and the open page. It has no store and no UI. The picker only draws the answer.
- [ ] The three lines of the tool rule, in order, each with a test: picked in this sheet; last tool on the open page, in the last logged set, on another plan day; then the usual tool, or another one if the lifter left it.
- [ ] "Left" and "logged most" are as in spec part 3. "Left" looks at the whole card, without the focus. The other lines look only at the tools that the card shows now.
- [ ] First day: Bench Press changes to dumbbell and is added. Squat, Shoulder Press, Deadlift and Romanian Deadlift show dumbbell. Bicep Curl still shows EZ bar.
- [ ] A log with a barbell bench press and a cable curl: Squat shows barbell.
- [ ] An exercise that was added, never logged and then removed leaves no memory.
- [ ] Old exercise ids in the log and the plan are resolved. Ids that the list does not have are skipped.
- [ ] The log is read one time when the sheet opens and one time after an add, not for each card.
- [ ] Nothing new is saved.

**Common to every ticket** (see [README.md](README.md))
- [ ] Tests first. An old test that describes the old behaviour moves with this ticket. Do not weaken other tests.
- [ ] 360 dp, both languages, text size 1.0 and 1.6: nothing is cut and nothing overflows.
- [ ] Only the touched test files run and pass. `flutter analyze lib test` is clean.
- [ ] The boxes are ticked and a short "Built" section says what changed and what is not checked.
