---
title: The menu list
labels: [wayfinder:grilling]
parent: MAP.md
status: closed
assignee: claude (session local_cfc9b5dd child, ticket 04), 2026-12-15
blocked_by: [01-menu-items-research.md, 02-items-that-move.md]
---

# The menu list

## Question

Which rows does the Menu hold, in which order, and in which groups? Start from the moved items ([Items that move from the profile](02-items-that-move.md)) and the candidates from [What other apps put in the menu](01-menu-items-research.md): help, about and version, feedback, rate on Play, privacy policy, units kg / lb, reduced motion. Which rows open a sheet or a confirm, and which switch in place? No joke or tagline lines.

## Resolution

Owner OK, 15 Dec 2026 (5 grilling questions; Mno added CONTACT, the rest are the recommended answers). Mockup: `docs/moodboard/burger-menu/menu-list.html` (the place and the opening of the Menu are only a stand-in there: ticket 05 decides them).

- **Rows:** the five moved rows (D539), plus CONTACT, PRIVACY POLICY and a version line (PUMPLEX 1.0.3). No HELP (waits for the tutorial, D510), no RATE, no kg / lb (not built, D84), no reduced-motion row (the phone setting rules). (D580)
- **Actions:** LANGUAGE (EN | RO in the row) and SOUND switch in place. SAVE BACKUP, LOAD BACKUP, DELETE CHARACTER act as before, same picker and confirms. PRIVACY POLICY opens the browser; CONTACT opens the email app. The version line is not a button. URL and email are set at build time. (D581)
- **Order:** four groups, a divider between them, no group titles: LANGUAGE, SOUND / SAVE BACKUP, LOAD BACKUP / CONTACT, PRIVACY POLICY / DELETE CHARACTER; the version line last. (D582)
- **Texts:** reuse `sound.on`/`sound.off`, `backup.save`, `backup.load`, `profile.deleteCharacter`. New: `menu.language` LANGUAGE / LIMBA, `menu.contact` CONTACT / CONTACT, `menu.privacy` PRIVACY POLICY / CONFIDENȚIALITATE, a11y `menu.open` MENU / MENIU. Text only, no row icons; DELETE CHARACTER keeps its danger look. No joke or tagline lines. (D583)
- **After a tap:** LANGUAGE, SOUND, SAVE BACKUP and a cancelled confirm keep the Menu open; back from the browser or email app, it is still open. No browser or email app: one line shows the address to copy. Big fonts: rows wrap, the list scrolls; rows at least 48 dp. (D584)
- Left to ticket 05: the burger place, how the Menu opens, and whether the Menu has a title.
