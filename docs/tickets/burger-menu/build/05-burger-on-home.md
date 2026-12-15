# 05: Burger on Home; the profile and the top bar lose the old items

**What to build:** the player sees the burger at the top left of the Home top bar, before the PUMPLEX logo (D585). A bare `PxIcon('menu')` in ink, about 24 dp, 44 dp tap area, `Pressable` press, a11y `menu.open` (D587). It shows on Home only, before and during a workout; a sheet on Home covers it; it takes taps during the Buddy's lift and a burst (D541). A tap opens the Menu of tickets 03 and 04. Back, tap outside, a swipe down or the burger close it; one back closes the Menu only (D542). In the same ticket: the profile loses EN / RO and SOUND (BODY) and `DataButtons` (WORKOUTS; deleted, not moved, D594); the top bar loses the level title (D586). The part right of the camera hole stays free (D589).

**Blocked by:** 03 (Menu sheet: settings and links), 04 (Menu sheet: backup and delete rows), and progression ticket 05's level button (the level title must have its new place). Open for Mno: may this ship before progression 05, with no level title for a while (D595)?

**Status:** ready-for-agent

- [ ] The burger shows on Home before and during a workout, and not in setup, the profile, CHALK, the DAY sheet, the head editor or a past workout.
- [ ] One phone back with the Menu open closes the Menu only; a second back does what Home does.
- [ ] The profile shows only the character: BODY has sex, head, HEIGHT, MUSCLE, WEIGHT; WORKOUTS has only PAST WORKOUTS. No link to the Menu. Only the level bar opens the profile.
- [ ] The level title is gone from the top bar, and progression's level button shows it (or Mno OKs the gap).
- [ ] Old tests that find EN / RO, SOUND or the backup buttons in the profile move to the Menu flow.
- [ ] Only the touched test files and `flutter analyze lib test` pass.
- [ ] Phone or emulator check with `tools/phone/check.ps1`, plus adb taps for the burger and every Menu row (the script opens the head editor, not the Menu). Screenshots: Home with the burger, the open Menu, big fonts, the address line, LOAD BACKUP and DELETE CHARACTER confirms. Both flows: a new character (setup, then the Menu) and an existing character. "Menu still open after the browser" is checked here. Only `com.alex.pumplex`.
- [ ] The real privacy-policy URL and contact email from Mno are in the constants before this ticket ends.

Brief notes: reuse `PxIcon('menu')`, `Pressable`, `showBrutalSheet`. No look-alikes. No joke, tagline or flavour lines.
