# PUMPLEX: notes for Claude and its agents

## Testing (keep it fast)
- While working, run only the test files your change touches, plus any that fail:
  `flutter test test/app_test.dart test/palette_atlas_test.dart`.
  Find them by the widget keys and names you changed (`grep` the test folder).
- Never run the whole `flutter test` suite while iterating. Run it once at the
  very end of a finished change, and only if the owner wants it.
- `flutter analyze lib test` is quick: run it before you report.
- Screenshot tests (`test/shots_test.dart`) only run with `SHOTS_DIR` set.

## The phone
The phone checks run on the owner's PC. A cloud session has no phone, adb or
PowerShell: tell the owner that the phone check is open
(docs/wiki/concepts/cloud-session.md). The app and data limits below always apply.
- One command checks the TEST app on the phone: build, install, open the head
  editor, swipe, screenshots and memory:
  `powershell -File tools/phone/check.ps1 -Build -Out docs/moodboard/<topic> -Name <name>`
  Then read the screenshots: the card is inside the screen, its shadow shows,
  and nothing is clipped or overlaps.
- Check both flows when a screen exists in both: a new character (first setup)
  and editing an existing character (profile -> LIFTER tab).
- On the phone, reach the screen you need with the app's own features: the
  workout FOCUS filter (e.g. ARMS for the curl cards), the exercise filters,
  search, ADD EXERCISE. Do not swipe through cards hunting for one.
- Only `com.alex.pumplex` (test data, free to use). NEVER touch
  `com.alex.gym_app.anca` or `com.alex.gym_app`: they hold real data.
- Install with `adb install -r`. Never uninstall, never clear app data.
- Run `adb devices` first: two phones are in use.
  - Samsung `RZCW713YH4L`: 1080 x 2340 px, 360 x 780 dp at density 3.
    check.ps1 uses it by default.
  - OPPO CPH2781 `LRV4L7TSW8T4BECU`: 1080 x 2372 px, 360 x 791 dp at density 3.
    Here `com.alex.pumplex` is a release build with TEST data (owner,
    12 Dec 2026): tap, log, add and delete freely. check.ps1's debug APK
    cannot replace it, so build the arm64 release with the upload key and
    `adb install -r`, then drive the app with adb taps and screenshots.
- adb: `"$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" -s <serial>`.
- The phone stays awake on the cable (`svc power stayon usb`). Never type the
  lock PIN: if the phone is locked, stop and tell the owner.

## Work style
- Design changes: a mockup page in docs/moodboard/ first, when asked.
- The tests are the rules. Change a behaviour only when the owner asks, and move its test with it. There is no decision log (owner, 16 Dec 2026), and docs/rules.md is an old draft, not a source of rules: put lessons in docs/raw/ and run /wiki ingest.
- Reuse the app's existing screens and controls. Never build look-alikes.
  Pick an exercise = CHALK (`showChalkSheet`), edit a forged exercise = FORGE
  (from the pencil on its CHALK card; D488), remove = `PxIcon('trash')`,
  edit icon = `PxIcon('edit')`. A set row is always open: number, WEIGHT box,
  REPS box and a check (owner, 20 Dec 2026). A tap on the check logs the set;
  a tap on a lit check un-logs it (its values stay). No trash, no DONE, no
  swipes on a set row.
  If reuse needs a refactor (for example a pick callback), do the refactor.
  Name the widget to reuse in every agent brief that adds a screen or control.
- No joke, tagline or flavour remark lines in new UI (owner, 29 Nov 2026).
  Say so in every agent brief that adds text. Existing remark sets (for
  example the `levelup.*` lines) are the owner's call: ask before you change them.

## Code map (Graphify)
Only on the owner's PC: graphify is a Windows exe. In a cloud session, use grep.
- A code graph of this repo is in graphify-out/ (not in git). It costs no tokens.
- Before you grep or read many files, ask the graph. Exe: `$env:USERPROFILE\.local\bin\graphify.exe`.
  `def NAME` (where defined), `callers NAME`, `callees NAME`, `importers FILE`,
  `tests NAME`, `outline FILE`, `affected NAME` (what a change breaks).
- `outline` can pick a file with the same name: check the path in the output.
- After you change code, run `graphify.exe update .` (free, no LLM).
- If graphify-out/ is missing, run `graphify.exe update .` once (about 1 minute).

## Project knowledge
- Project knowledge goes in docs/wiki, not in auto-memory. At the end of each ticket, add its lessons to docs/raw/ and run /wiki ingest. (The wiki skill reads raw files from docs/raw/, next to docs/wiki.)
