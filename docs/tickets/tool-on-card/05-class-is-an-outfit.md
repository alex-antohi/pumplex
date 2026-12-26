# 05: The class is only an outfit

**What to build:** The class choice in the setup and in the LIFTER tab shows the name and the outfit, and says nothing about gear. The class gear code is gone. An old save or backup still loads, and the lifter keeps the outfit.

**Blocked by:** 02

**Status:** built

**Spec:** [SPEC.md](SPEC.md), part 5 and 6. Mockup: `docs/moodboard/smart-rows/tool-on-card.html`.

- [x] The gear line under the class name is gone in the setup and in the LIFTER tab, in both languages. Its texts are deleted. The class names stay.
- [x] The gear of each class, the first moves of each class, the class order of the tools, and the code for "my gear" and the picks per card are gone. Search the whole repo, with the tools folder.
- [x] The backup still reads and writes the two old values ("my gear" and the picks per card) and checks them as now, so an old and a new file both load. The values have no effect. A test holds this, with a broken value too.
- [x] A save with each class loads and keeps its outfit.
- [x] The code that fills a saved day when old exercises are gone takes the usual tool and never reads the log. A test logs a set and the filled day stays the same.
- [x] The SIDE QUEST code, which no screen shows, does the same.
- [x] Tests that only used the class gear to make a day use a plain helper. Tests of the class gear itself are deleted.
- [x] Look at both screens after the line is gone: no empty gap where it was.

**Common to every ticket** (see [README.md](README.md))
- [x] Tests first. An old test that describes the old behaviour moves with this ticket. Do not weaken other tests.
- [x] 360 dp, both languages, text size 1.0 and 1.6: nothing is cut and nothing overflows.
- [x] Only the touched test files run and pass. `flutter analyze lib test` is clean.
- [x] The boxes are ticked and a short "Built" section says what changed and what is not checked.

## Built

- The setup and the LIFTER tab show the class name only. The 8 gear texts are deleted. The text block is
  24 dp lower (`setupTextHeight` 48, was 72), so there is no gap.
- Deleted: the class gear, the first moves of each class, the tool rack order, "my gear", the picks per card,
  `store.chalkCards`, `GameClass.equipment` and the `fits` filter of the day builder.
- `rackDefault(card)` is the usual tool: the normal variation of the first ranked tool.
- The two old keys stay in the save and in the backup. A backup keeps their good parts, as before.
  An import checks them as before. They have no effect.
- A filled day and SIDE QUEST use the usual tool. They do not read the log or the tool memory.
- `tools/exercise_select.mjs` has no class table. It writes the same app list, move names and review file.
  `tools/score_report.md` now has one curve for the list and one for each body part.
- Tests: `test/class_outfit_test.dart` is new. `test/fixtures/cards.dart` replaces `chalkCards`.
- `test/workout_layout_test.dart` (D79) now compares the middle of each title, not its top. A long name
  is scaled down to one line, so its top moves by less than 1 dp. The workout screen has no fault.

**Not checked:**

- No check on a phone and no TalkBack check (ticket 06).
- The full test suite did not run. The changed test files and the other test files of the changed areas ran.
