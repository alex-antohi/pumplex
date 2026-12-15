# 03: Menu sheet: settings and links

**What to build:** the Menu as a bottom sheet with `showBrutalSheet` (as the DAY sheet), no title row (D588). One new Menu row widget for all rows: text only, at least 48 dp, the `Pressable` press, dividers between groups, no group titles (D594, D582, D590). This ticket has the rows LANGUAGE (EN | RO in the row), SOUND, CONTACT, PRIVACY POLICY and the version line `PUMPLEX 1.0.x` (not a button, not translated). The groups are a list, so the tutorial build adds the TIPS group as group 2 and the backup group (ticket 04) goes in as group 3. No burger yet: tests open the sheet directly.

**Blocked by:** 02 (Open a link and read the version).

**Status:** ready-for-agent

- [ ] LANGUAGE switches EN / RO at once. SOUND switches with `sound.on` / `sound.off` and the current sound state. The Menu stays open after both (D581, D584).
- [ ] The open Menu listens to the language and sound state: a test taps LANGUAGE twice and checks the row texts (D593).
- [ ] CONTACT opens the email app; PRIVACY POLICY opens the browser. With no app, one line under the row shows the address as selectable text (D584).
- [ ] The version line shows the version from ticket 02.
- [ ] New keys in en and ro: `menu.language` LANGUAGE / LIMBA, `menu.contact` CONTACT / CONTACT, `menu.privacy` PRIVACY POLICY / CONFIDENȚIALITATE, `menu.open` MENU / MENIU (D583). No joke, tagline or flavour lines.
- [ ] Screen-reader labels say the row text and state.
- [ ] Text scale 2: rows wrap, the list scrolls, no overflow.
- [ ] Only the touched test files and `flutter analyze lib test` pass.
- [ ] No phone check: no entry point yet. Ticket 05 checks every row on the phone (option A, owner 15 Dec 2026).

Brief notes: reuse `showBrutalSheet` and `PxIcon` where an icon is needed (none in rows). No look-alikes of the profile buttons. No joke, tagline or flavour lines.
