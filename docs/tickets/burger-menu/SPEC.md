---
title: Burger menu (spec)
labels: [spec, ready-for-agent]
parent: MAP.md
status: owner OK 15 Dec 2026; build tickets in build/
created: 2026-12-15
decisions: D539–D543, D580–D598 (D591–D596 = Fable review answers; D597, D598 = owner)
---

# Burger menu: spec

## Problem Statement

The app settings sit in the profile. EN / RO and SOUND are on the BODY tab. SAVE BACKUP, LOAD BACKUP and DELETE CHARACTER are on the WORKOUTS tab. A player who wants to turn the sound off or save a backup must open the profile through the level bar and find the right tab. The profile should hold only the character. Google Play also needs a privacy policy link inside the app, and the app has none. The player also has no way to contact the developer from the app.

## Solution

A burger icon at the top left of the Home top bar opens the **Menu**: a bottom sheet that holds the app things. The five setting and data items move from the profile to the Menu, one place only. The Menu adds CONTACT, PRIVACY POLICY and a version line. The tutorial build later adds a TIPS group (D590, D611). The profile keeps only the character.

Menu rows, top to bottom (D580, D582, D590). A divider sits between groups. No group titles, no sheet title, text only:

1. LANGUAGE (EN | RO in the row), SOUND
2. TIPS ON / TIPS OFF, REPLAY TUTORIAL (added by the tutorial build, not by this spec's tickets)
3. SAVE BACKUP, LOAD BACKUP
4. CONTACT, PRIVACY POLICY
5. DELETE CHARACTER (danger look)

Last: `PUMPLEX 1.0.x`, a version line that is not a button.

Mockups: `docs/moodboard/burger-menu/menu-list.html` (the list) and `docs/moodboard/burger-menu/burger-place.html` (the burger place and the sheet).

## User Stories

1. As a player on Home, I want a burger icon at the top left of the top bar, so that I find the app settings in one known place.
2. As a player, I want a tap on the burger to open the Menu as a bottom sheet, so that Home stays behind it and I keep my place.
3. As a player in a workout, I want the burger to work after the first set too, so that I can turn the sound off at the gym.
4. As a player during the Buddy's lift or a burst, I want the burger to take my tap, so that the Menu never waits for an animation.
5. As a player, I want the burger only on Home, so that setup, the profile, CHALK, the DAY sheet, the head editor and a past workout stay clean.
6. As a player with a sheet open on Home, I want the sheet to cover the burger, so that two sheets never stack.
7. As a player, I want one phone back to close the Menu only, so that I never leave Home by mistake.
8. As a player, I want a tap outside, a swipe down or the burger to close the Menu, so that it closes the way other sheets close.
9. As a player, I want LANGUAGE to switch EN and RO in the row, so that I see the change at once and the Menu stays open.
10. As a player, I want the Menu texts to change language at once after a LANGUAGE tap, so that I can tap it back if I tapped by mistake.
11. As a player, I want SOUND to switch on and off in the row, so that I hear the result and the Menu stays open.
12. As a player, I want SAVE BACKUP to save the backup file as before and show its result line under the row, so that I know it worked, and the Menu stays open (D591).
13. As a player, I want LOAD BACKUP to ask the same question as before, so that I never replace my data by mistake.
14. As a player who cancels a confirm, I want the Menu to stay open, so that I can pick another row.
15. As a player who loads a backup, I want the Menu to close and Home to show the loaded data, so that I see the result.
16. As a player, I want DELETE CHARACTER to keep its danger look and its DELETE EVERYTHING? confirm, so that I never delete by mistake.
17. As a player who deletes the character, I want the Menu to close and setup to open, so that I can start again.
18. As a player in an open workout, I want LOAD BACKUP and DELETE CHARACTER to work with the same confirms, so that the rules are the same at all times (D543).
19. As a player on a new phone, I want to do setup and then LOAD BACKUP from the Menu, so that I get my old data back (D540).
20. As a player, I want CONTACT to open my email app with the PUMPLEX address, so that I can send a question or a bug.
21. As a player, I want PRIVACY POLICY to open the policy page in my browser, so that I can read what the app does with my data.
22. As a player with no browser or no email app, I want one line with the address, so that I can copy it by hand.
23. As a player who comes back from the browser or the email app (when Android keeps the app alive), I want the Menu still open, so that I continue where I was.
24. As a player, I want the version line at the bottom, so that I can tell the developer which version I use.
25. As a player with big fonts, I want the rows to wrap and the list to scroll, so that no text is cut.
26. As a player, I want every row at least 48 dp high and the burger tap area 44 dp, so that I hit them with sweaty fingers.
27. As a screen-reader player, I want the burger to say MENU / MENIU, so that I know what it opens.
28. As a screen-reader player, I want each row to say its text and state (SOUND ON, EN), so that I can use the Menu without sight.
29. As a player, I want the profile to show only the character (BODY: sex, head, HEIGHT, MUSCLE, WEIGHT; WORKOUTS: the list), so that it is about my lifter.
30. As a player, I want each moved item in one place only, so that I never wonder which copy is right.
31. As a player, I want the level bar to stay the only way into the profile, so that the Menu and the profile never mix (D279, D394).
32. As a player, I want the level title gone from the top bar, so that the burger and the logo have room left of the camera hole (D586).
33. As a player, I want my level title to show in a new place, so that I do not lose it (progression ticket 05, D586).
34. As a player who later gets the tutorial build, I want TIPS ON / OFF and REPLAY TUTORIAL as the second group, so that help sits near the settings (D590).
35. As the owner, I want the Menu to use the app's own sheet, font, colours and `PxIcon`, so that it looks like PUMPLEX.
36. As the owner, I want no joke, tagline or flavour line in the Menu, so that the Menu stays plain.
37. As the owner, I want the privacy policy link in the app, so that Google Play accepts the app.

## Implementation Decisions

**Burger (D585, D587, D541).**
- The Home top bar gets a bare `PxIcon('menu')` (asset exists) in ink, about 24 dp, no box, at the top left before the PUMPLEX logo. Tap area 44 × 44 dp with the `Pressable` press. A11y label `menu.open` (MENU / MENIU).
- The top bar shows the burger only when the scene is Home (before and during a workout). The same scene check that now shows the level on the bar decides it.
- With a centre camera hole, the burger and the logo sit left of the hole. The part right of the hole stays free for progression's level button (D589). The burger never uses it.

**Level title leaves the top bar (D586, changes D96).**
- The top bar stops showing the level title. Progression ticket 05 gives it a new place.
- Build rule (D597): the burger ticket may ship before progression's level button. Until the level button ships, the level title shows nowhere; the level and XP stay on the level bar.

**Menu sheet (D588, D542).**
- A new Menu widget opens with `showBrutalSheet`, the same call the DAY sheet uses. No title row: the sheet starts with LANGUAGE.
- Tap outside, the phone back, a swipe down or the burger closes it. One back closes the Menu only.
- The sheet scrolls when the rows do not fit (big fonts, small phones).
- The open Menu listens to the app language and the sound state, so its texts change while it is open (D593). The sheet is its own route: a Home rebuild does not reach it.

**Rows (D580–D584, D590).**
- All rows use one new Menu row widget (D594): text only, at least 48 dp, the `Pressable` press, in the app's pixel font on the panel colour. A divider line sits between groups. DELETE CHARACTER keeps its current danger colour.
- LANGUAGE: shows `EN | RO` in the row, the active one marked; a tap switches the app language at once; the Menu stays open and its own texts change.
- SOUND: reuses `sound.on` / `sound.off` and the current sound switch (it saves on the phone, not in the backup). The Menu stays open.
- SAVE BACKUP, LOAD BACKUP, DELETE CHARACTER: reuse the current handlers in the app state (the ones `DataButtons` calls now: save, load, delete). The handlers now return done or cancelled; the Menu closes itself with its own context before the app goes to setup or Home (D592). Result lines (saved, no file, not a backup) show under the row in the Menu, not as a Home snack (D591). Reuse the current file picker on the `pumplex/files` channel, and the current confirms (the load-backup question, DELETE EVERYTHING? with KEEP / DELETE). Place only: no change to the confirms, the wipe rule or the backup file. After LOAD BACKUP the Menu is closed and Home shows the data. After DELETE CHARACTER the Menu is closed and setup opens. A cancelled confirm keeps the Menu open.
- CONTACT: opens the email app with the contact address. PRIVACY POLICY: opens the policy URL in the browser. If no app can open it, one line under the row shows the address as selectable text. Back from the other app, the Menu is still open.
- Version line: `PUMPLEX` and the app version from the build, not translated, not a button.
- New text keys (en / ro): `menu.language` LANGUAGE / LIMBA, `menu.contact` CONTACT / CONTACT, `menu.privacy` PRIVACY POLICY / CONFIDENȚIALITATE, `menu.open` MENU / MENIU. Reused: `sound.on`, `sound.off`, `backup.save`, `backup.load`, `profile.deleteCharacter`. No joke, tagline or flavour lines.
- TIPS group (D590): the tutorial build adds TIPS ON / TIPS OFF (`menu.tipsOn`, `menu.tipsOff`, switches in place, Menu stays open) and REPLAY TUTORIAL (`menu.replay`, closes the Menu, D612) as group 2. The Menu widget takes its groups as a list, so the tutorial build adds one group and changes no other row.

**Profile after the move (D539, changes D396, D401, D404, D139).**
- BODY loses EN / RO and SOUND. WORKOUTS loses `DataButtons`; it keeps only PAST WORKOUTS. No link to the Menu and no replacement control in the profile.
- The handlers and confirms move. `DataButtons` (three boxed buttons) is deleted, not moved: the Menu row widget replaces it (D594). The EN / RO and SOUND controls go from BODY; the Menu rows call the same language and sound state. No look-alikes.

**Links and version (D596).**
- The app has no way to open a browser or email app, and no version reader. No new packages: the existing `pumplex/files` Kotlin channel gets `openLink` (starts the `ACTION_VIEW` / `ACTION_SENDTO` intent, catches no-app, returns true or false) and `appVersion` (the version name). A start with a catch needs no `<queries>` in the manifest. Mind the channel's busy guard.
- The Dart side sits beside `openTextFile`. Tests fake it in the flow support.
- The policy URL and the contact email are build-time constants in one place.

**Open inputs (Mno gives them before build ticket 03 ends).**
- The privacy-policy URL (a public page).
- The contact email address.

**Build order and tickets (cross-map order, D595, D598).**
- The burger build starts after day-rail and swipe-log merge into main.
- (01) The handlers report done or cancelled. (02) The link and version seam on the channel. (03) The burger on Home, the level title removal, the Menu with LANGUAGE, SOUND, CONTACT, PRIVACY POLICY and the version line, and BODY loses EN / RO and SOUND. (04) The backup and delete rows, and `DataButtons` is deleted. Each Menu ticket has the real burger as its entry point (D598).
- 03 does not wait for progression ticket 05 (owner, D597).
- The tutorial build (last) adds the TIPS group.

## Testing Decisions

- A good test drives the app like a player: pump the app, tap the burger, tap a row, and check what the player sees (texts, the sheet, the scene, saved state). It does not test private widgets or layout numbers that can change.
- Seam: the app-level widget flows in `test/flows/` (with `test/flows/support.dart`), the same seam the profile, backup and setup flows use. Prior art: `test/flows/profile_test.dart`, `test/flows/backup_test.dart`, `test/delete_character_test.dart`, `test/backup_safety_test.dart`, `test/sound_test.dart`, `test/flows/title_row_test.dart`, `test/semantics_labels_test.dart`, `test/a11y_text_test.dart`.
- Covered: the burger shows on Home only (not setup, profile, sheets); open and close (back, tap outside); each row's effect; the Menu stays open or closes as D584 says; LOAD BACKUP and DELETE CHARACTER during an open workout; the profile no longer shows the moved items; both languages have every new key; a11y labels; big font (text scale 2) scrolls with no overflow.
- The link rows are tested through a fake link opener (success and no-app cases), not a real browser.
- Existing tests that find EN / RO, SOUND or the backup buttons in the profile move to the Menu flow.
- While working, run only the touched test files and `flutter analyze lib test` (repo CLAUDE.md).
- **Every build ticket that changes the screen (03 and 04) ends with a device check** (phone or emulator) with `tools/phone/check.ps1` plus adb taps on the real burger. Read the screenshots: the sheet is inside the screen, nothing is clipped or overlaps. Check in EN and RO, and both flows where a screen exists in both: a new character (setup, then the Menu) and an existing character. "Menu still open after the browser" is checked on the device only. Only `com.alex.pumplex`. Tickets 01 and 02 have no UI: tests only. Only one session uses a device at a time: the session that merges the ticket runs the check (D598).

## Out of Scope

- HELP row and what help opens: the tutorial map (D600–D619). Only the TIPS group's place (D590) is in this spec.
- The TIPS rows' behaviour (D611–D615): the tutorial build.
- The new place of the level title and the level button: progression ticket 05.
- RATE on Play, kg / lb, reduced-motion row (D580).
- A second way into the profile (D279, D394 kept).
- Any change to the backup file, the confirms, the wipe rule or setup.
- Writing the privacy policy page itself.

## Further Notes

- D611 and D612 live on `wayfinder/tutorial` (538dfae1), not yet on this branch.
- Decisions in this spec: D539–D543, D580–D596. D591–D596 came from one Fable review (15 Dec 2026). D597 = owner answer on the title gap. D598 = four build tickets with device checks. Next free in the block: D599 (block D580–D599).
- Next steps: the owner's OK, then `/to-tickets`, one session per ticket.
