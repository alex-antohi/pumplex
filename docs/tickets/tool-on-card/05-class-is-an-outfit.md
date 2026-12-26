# 05: The class is only an outfit

**What to build:** The class choice in the setup and in the LIFTER tab shows the name and the outfit, and says nothing about gear. The class gear code is gone. An old save or backup still loads, and the lifter keeps the outfit.

**Blocked by:** 02

**Status:** ready-for-agent

**Spec:** [SPEC.md](SPEC.md), part 5 and 6. Mockup: `docs/moodboard/smart-rows/tool-on-card.html`.

- [ ] The gear line under the class name is gone in the setup and in the LIFTER tab, in both languages. Its texts are deleted. The class names stay.
- [ ] The gear of each class, the first moves of each class, the class order of the tools, and the code for "my gear" and the picks per card are gone. Search the whole repo, with the tools folder.
- [ ] The backup still reads and writes the two old values ("my gear" and the picks per card) and checks them as now, so an old and a new file both load. The values have no effect. A test holds this, with a broken value too.
- [ ] A save with each class loads and keeps its outfit.
- [ ] The code that fills a saved day when old exercises are gone takes the usual tool and never reads the log. A test logs a set and the filled day stays the same.
- [ ] The SIDE QUEST code, which no screen shows, does the same.
- [ ] Tests that only used the class gear to make a day use a plain helper. Tests of the class gear itself are deleted.
- [ ] Look at both screens after the line is gone: no empty gap where it was.

**Common to every ticket** (see [README.md](README.md))
- [ ] Tests first. An old test that describes the old behaviour moves with this ticket. Do not weaken other tests.
- [ ] 360 dp, both languages, text size 1.0 and 1.6: nothing is cut and nothing overflows.
- [ ] Only the touched test files run and pass. `flutter analyze lib test` is clean.
- [ ] The boxes are ticked and a short "Built" section says what changed and what is not checked.
