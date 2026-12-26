# Lessons: unused code, texts and icons removed (26 Dec 2026)

Owner request: "also remove code and files that nothing uses".

- Removed 69 icons that no code loads (in 3 sizes, plus the 23 move pictures). Left in the app: 16 icons and the 13 tool icons.
- The drawings stay in docs/moodboard/icons and docs/moodboard/move-picker. `node tools/moodboard/icons.mjs` makes them again. Copy an icon to assets/icons only when a screen uses it.
- `PxIcon('$id')` builds the file name, so a search for the file name finds nothing. Check the values that each caller passes.
- Removed 24 texts in EN and RO. A key can be built at run time (`chalk.$key`, `class.$id.name`): check these patterns before you remove a key.
- Removed ChalkPick (CHALK for a plan day), the FORGE pick callback, the fold and hidden-move settings of CHALK, IconText, IconTapButton, ChipSection and the info line of the top bar (its text was always empty or hidden).
- A removal makes new unused code. Run the search again after each removal.
- Kept: helpers that only tests use, and FORGE, which is hidden on purpose.
- The 111 `axis.*` and `mod.*` texts of the old variation chips are gone too (owner: "Remove them"), with the test lines that asked for them. Exercise names come from the `name.*` and `move.*` texts: keep those.
- `node tools/app/art_check.mjs` reports down.png and grip.png as new. This was so before the removal.
