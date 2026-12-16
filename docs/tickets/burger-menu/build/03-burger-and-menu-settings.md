# 03: Burger on Home and the Menu settings and links

**What to build:** the player sees the burger at the top left of the Home top bar, before the PUMPLEX logo (D585): a bare `PxIcon('menu')` in ink, about 24 dp, 44 dp tap area, `Pressable` press, a11y `menu.open` (D587). It shows on Home only, before and during a workout; a sheet on Home covers it; it takes taps during the Buddy's lift and a burst (D541). The level title leaves the top bar and shows nowhere until progression's level button ships (D586, D597). The part right of the camera hole stays free (D589).

A tap opens the Menu as a bottom sheet with `showBrutalSheet` (as the DAY sheet), no title row (D588). One new Menu row widget for all rows: text only, at least 48 dp, the `Pressable` press, dividers between groups, no group titles (D594, D582, D590). This ticket has LANGUAGE (EN | RO in the row), SOUND, CONTACT, PRIVACY POLICY and the version line `PUMPLEX 1.0.x` (not a button, not translated). The groups are a list: ticket 04 adds the backup group and DELETE CHARACTER, the tutorial build adds the TIPS group as group 2. Back, tap outside, a swipe down or the burger close the Menu; one back closes the Menu only (D542).

The profile BODY tab loses EN / RO and SOUND (one place only, D539). The Menu rows use the same language and sound state.

**Blocked by:** 02 (Open a link and read the version).

**Status:** done on branch claude/burger-03-05ece9 (15 Dec 2026); waits for the owner to merge into main

- [x] The burger shows on Home before and during a workout, and not in setup, the profile, CHALK, the DAY sheet, the head editor or a past workout.
- [x] One phone back with the Menu open closes the Menu only; a second back does what Home does. Only the level bar opens the profile (D279, D394).
- [x] The level title is gone from the top bar; the level and XP stay on the level bar (D597).
- [x] LANGUAGE switches EN / RO at once. SOUND switches with `sound.on` / `sound.off`. The Menu stays open after both (D581, D584).
- [x] The open Menu listens to the language and sound state: a test taps LANGUAGE twice and checks the row texts (D593).
- [x] CONTACT opens the email app; PRIVACY POLICY opens the browser. With no app, one line under the row shows the address as selectable text (D584).
- [x] The version line shows the version from ticket 02.
- [x] The real privacy-policy URL and contact email from Mno are in the constants before this ticket ends. The policy URL is real. The email is a placeholder (`placeholder@mail.co.uk`): the owner gives the real email later.
- [x] BODY keeps sex, head, HEIGHT, MUSCLE, WEIGHT and has no EN / RO or SOUND. Old tests that find them in the profile move to the Menu flow.
- [x] New keys in en and ro: `menu.language` LANGUAGE / LIMBA, `menu.contact` CONTACT / CONTACT, `menu.privacy` PRIVACY POLICY / CONFIDENȚIALITATE, `menu.open` MENU / MENIU (D583). No joke, tagline or flavour lines.
- [x] Screen-reader labels say the row text and state. Text scale 2: rows wrap, the list scrolls, no overflow.
- [x] Only the touched test files and `flutter analyze lib test` pass.
- [x] **Device check** (phone or emulator) with `tools/phone/check.ps1` plus adb taps on the real burger to open the Menu. Read the screenshots: the sheet is inside the screen, nothing is clipped or overlaps, the burger and logo sit left of the camera hole. Check in EN and in RO. Both flows: a new character (setup, then the burger) and an existing character. Check that the Menu is still open after the browser (when Android keeps the app alive). Only `com.alex.pumplex`. Only one session uses a device at a time: the session that merges this ticket runs the check. Done on the OPPO (upload-key arm64 release, build 4018) with adb taps, not check.ps1: the Samsung has the Play-signed app, so no build of ours can replace it. Shots in docs/moodboard/burger-menu/oppo/. The new character came from DELETE CHARACTER after a SAVE BACKUP; LOAD BACKUP brought the test data back.

Brief notes: reuse `PxIcon('menu')`, `Pressable`, `showBrutalSheet`. No look-alikes of the profile controls. No joke, tagline or flavour lines.
