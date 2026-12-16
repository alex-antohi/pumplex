# Status bar back, one top bar (D675, D676): report

Branch `claude/status-bar`, from `main-next` (3da45368). Proposal: D675 in
[docs/moodboard/ui-polish/REPORT.md](../../moodboard/ui-polish/REPORT.md).
Shots (`test/shots_test.dart`, 360 x 790 dp, 33 dp status bar):
[before](../../moodboard/status-bar/before/) and
[after](../../moodboard/status-bar/after/), Home and the profile, EN 1.0 and
RO 1.6.

## Built

| What | Where |
|---|---|
| The status bar (clock, network, battery) shows. The navigation bar stays hidden; a swipe from the edge shows it for a moment (`BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE`; `IMMERSIVE_STICKY` with only `HIDE_NAVIGATION` below Android 11). Set in `onPostResume` (after Flutter's own resume) and on every window focus. | `android/.../MainActivity.kt` (`statusBarOnly`) |
| Dart sets no `SystemUiMode` any more: `hideSystemBars()` is gone (start and resume). Reason: Flutter's `SystemUiMode.manual` with only `SystemUiOverlay.top` is not sticky: the first tap anywhere shows the navigation bar and the app does not get that tap. | `lib/main.dart` |
| `systemBarStyle`: light status icons (`statusBarBrightness: dark` for iOS), status bar colour transparent, so the top bar's own `panel` colour fills the status bar height (also on Android 15+, where the status bar colour is ignored). | `lib/main.dart` (the `AnnotatedRegion`) |
| One top bar on every phone (key `top-bar`): the status bar height, 2 dp, one 44 dp row, 6 dp, the 5 dp border. The row: burger (Home only), PUMPLEX logo, 10 dp, then the full two-line `LevelButton` (Home) or the info line (`top-info`, setup and profile) in the rest. The logo shrinks only if the right part would be under 120 dp. | `lib/main.dart` (`_TopBar`) |
| Removed: the camera-hole detection (`_TopBar._hole`, `MediaQuery.displayFeaturesOf` cut-outs), the hole bar (`_holeBar`), the two-row no-hole bar (logo row + level row / info row), and the compact level button face (`LevelButton.compact`, `_compactFace`, D680). Nothing else used them (Graphify `callers`, grep). | `lib/main.dart`, `lib/views/level_menu.dart` |

The level button fits at RO 1.6 on 360 dp: the bar caps text at 1.3, and
the button gets about 158 dp (the D589 hole part was about 156 dp). No
fallback is needed.

Height: with a 33 dp status bar the bar is 90 dp; the old two-row bar was
about 109 dp (the world gets about 19 dp). On a phone that used the hole
bar (57 dp in the 40 dp cut-out height) the bar is now 97 dp: 40 dp of the
world goes to the status bar. That is the price of D675.

## Tests

- New `test/flows/top_bar_test.dart` (12 tests, real fonts): 360 x 780
  (24 dp status bar) and 360 x 791 (36 dp), bottom inset 24 dp, EN 1.0 and
  RO 1.6, with and without a centre cut-out: the bar starts at 0 and is
  status bar + 57 dp (one row); burger, logo and level button are below the
  status bar and above the border, left to right on one row; the button is
  at least 44 dp high and 120 dp wide; LVL, title and XP bar are inside it.
  The profile: the same height, no burger, no button, the info right of the
  logo.
- `test/app_test.dart`: "the phone bars are hidden (D81)" became "the status
  bar shows (D675)": no `SystemChrome.setEnabledSystemUI*` call at start or
  resume; the style has light icons and a transparent status bar.
- `test/workout_layout_test.dart`: the 5 camera-hole top bar tests are gone
  (their checks are in `top_bar_test.dart`). `_phone360` keeps its 40 dp top
  inset as a status bar and loses the cut-out (the top bar is 97 dp, was 57).
- `test/setup_test.dart` `_onScreen`: the text rect is now measured as
  painted (`getTransformTo`). The info line right of the logo is scaled down
  by its `FittedBox`; the old check used the unscaled size.
- `scene_window_test.dart` and `title_row_test.dart`: no number changed. The
  scene keeps its window, and the list positions are measured from the
  scene, so the bar height does not reach them.
- Runs: the touched files + all of `test/flows`: **688 passed, 0 failed**.
  `flutter analyze lib test`: no issues. `flutter build apk --debug`
  (arm64): built, so the Kotlin compiles. Not run on a phone.

## Decision rows (for the orchestrator; decisions.md not edited)

| D | Decision | Date | Notes |
|---|---|---|---|
| D675 | **The phone's status bar shows.** The clock, the network and the battery show at the top; the camera hole sits in the status bar, never on the app. The navigation bar stays hidden; a swipe from the edge shows it for a moment. The status icons are light; the top bar's colour fills the status bar height. | 16 Dec 2026 | Owner (UI polish audit, D675 proposal). **Changes D81** (the phone's bars are hidden, immersive sticky): only the navigation bar is hidden now. Built in MainActivity, not with a Flutter `SystemUiMode` (manual mode is not sticky). |
| D676 | **One top bar on every phone.** Under the status bar, one 44 dp row: the burger (Home), the PUMPLEX logo, then the level button (Home, the two-line box of D560) or the info line (setup, profile) in the rest of the row. No camera-hole layout and no level row. | 16 Dec 2026 | Owner, with D675. **Replaces** D115 (the whole camera-strip layout: logo left of the hole, level right of it, content in the inset height; and the no-hole variant with content under the inset and a second line); in D563 the level row under the logo row and "right of the hole"; in D585 "with one centre camera hole the burger and the logo sit left of the hole"; in D589 the hole part and the free level row (the logo row right of the logo stays the button's place); D680 as a whole (compact face, kept level row height). |

## product-rules.md lines to change (not edited)

- Line 61, old: "The level button sits at the top right: right of a centre
  camera hole, or on the level row (full width) on other phones. It is a
  pressable box: LVL n and the title on line 1, the XP bar on line 2, a small
  arrow at the right. On phones with no centre camera hole the level row
  keeps its old height: the button is one compact line (LVL n, title, XP
  bar, arrow) and its tap area is 44 dp. (D560, D563, D564, D680)"
  New: "The level button sits at the top right, on the logo row right of the
  logo, on every phone. It is a pressable box: LVL n and the title on line 1,
  the XP bar on line 2, a small arrow at the right. (D560, D564, D676)"
- Line 281, old: "The burger sits at the top left of the top bar, before the
  PUMPLEX logo. With a centre camera hole, the burger and the logo sit left
  of the hole. (D585, D115)"
  New: "The burger sits at the top left of the top bar, before the PUMPLEX
  logo. (D585, D676)"
- Line 284, old: "The top bar part right of the camera hole is free for the
  level button. On other phones, the level row is free. (D589)"
  New: "The top bar is one row under the phone's status bar: the burger and
  the logo at the left, the level button (or the info line) in the rest.
  (D589, D676)"
- New line (near 281): "The phone's status bar shows (clock, network,
  battery); the navigation bar is hidden and a swipe shows it for a moment.
  The top bar's colour fills the status bar. (D675)"

## Phone check (OPPO CPH2781, 16 Dec 2026)

Mno asked for it after the build. Release arm64 build with the upload key,
`--build-number 2030` (the phone had version code 4029), `adb install -r`.
Shots: [docs/moodboard/status-bar/phone/](../../moodboard/status-bar/phone/).

- Open: clock, Wi-Fi, signal and battery show, light on the top bar colour; the burger, the logo and the level button sit in one row under them; no navigation bar.
- A tap on the card works at once; no navigation bar comes up.
- The level button opens the Level menu; the status bar stays.
- A swipe up from the bottom edge shows the navigation bar over the app; 5 s later it is hidden again.
- Home key, then open the app again: the status bar shows, the navigation bar is hidden.

## Phone steps (for the next phone check)

1. Install the TEST app (`com.alex.pumplex`) and open Home: the clock,
   network and battery show at the top, light on the dark top bar; the
   camera hole is inside the status bar, above the burger, logo and level
   button.
2. Tap the card, the day and the level button: no navigation bar comes up,
   and each tap works the first time.
3. Swipe up from the bottom edge: the navigation bar shows for a moment and
   hides again; the back gesture still works.
4. Leave the app (home key), open it again, and open and close the Menu
   sheet and a FINISH dialog: the status bar stays, the navigation bar stays
   hidden. Check the profile (BODY) and a new character's setup too.
