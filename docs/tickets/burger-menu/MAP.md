---
title: Burger menu
labels: [wayfinder:map]
status: open
created: 2026-12-15
---

# Burger menu

## Destination

A `SPEC.md` and an HTML mockup in `docs/moodboard/burger-menu/` for the **Menu**: where the burger icon sits, how the menu opens, and what it holds. The owner gives an OK, then the spec goes to `/to-tickets`.

## Notes

- Branch: `wayfinder/burger-menu`, cut from `main` (afe09ce8). Worktree `../pumplex-burger-menu`.
- Terms: `GLOSSARY.md` (**Menu**, Profile, Home, Dialogue bar). "Menu" never means the Dialogue bar. Grilling tickets also use the grilling and domain-modeling skills.
- Aim: the Menu holds app things (settings, backup, help); the profile keeps only the character. A second way into the profile is risky: D279 and D394 say only the level bar opens it.
- Items may move out of the profile. Each moved item changes a D-number (D396, D401, D404, D139): name it under "Owner calls" in the ticket.
- Look: the app's own look (pixel font, panel colour, 5 px ink border, `PxIcon`). The icon `PxIcon('menu')` exists (`assets/icons/menu.png`). Rows are at least 48 dp.
- Reuse the app's screens and controls: the sheet style of CHALK (`showChalkSheet`) and the DAY sheet, `PxIcon('trash')`, `PxIcon('edit')`. No look-alikes.
- No joke, tagline or flavour lines in new UI text (owner, 29 Nov 2026). Say so in every brief that adds text.
- Prototype tickets show 2 or 3 options side by side; the owner picks.
- D numbers: this map owns the block D580–D599 for tickets 04 and 05 (blocks per map, 15 Dec 2026). D539–D543 (tickets 02, 03) stay.
- Rules in force: `docs/product-rules.md`. New decisions go in `docs/decisions.md` (next free D number) and in product-rules.md in the same commit.

## Decisions so far

<!-- one line per closed ticket -->

- [What other apps put in the menu](01-menu-items-research.md): Play needs only an in-app privacy policy link; common items are settings, contact, backup, about + version; loggers use a gear on the profile, a drawer is rare.
- [Items that move from the profile](02-items-that-move.md): all five (EN / RO, SOUND, SAVE BACKUP, LOAD BACKUP, DELETE CHARACTER) move to the Menu, one place only, nothing replaces them in the profile; place only, confirms unchanged; new phone loads the backup from the Menu after setup (D539, D540; changes D396, D401, D404, D139).
- [Where and when the Menu shows](03-where-the-menu-shows.md): burger on Home only (before and during a workout; not setup, profile, sheets); takes taps during a lift or burst; one phone back closes the Menu only; LOAD BACKUP and DELETE CHARACTER allowed in a workout with the same confirms (D541, D542, D543).
- [The menu list](04-menu-list.md): five moved rows + CONTACT, PRIVACY POLICY and a version line; no HELP yet; 4 groups (LANGUAGE, SOUND / SAVE, LOAD BACKUP / CONTACT, PRIVACY POLICY / DELETE CHARACTER), dividers, no titles, text-only rows; LANGUAGE and SOUND switch in place; Menu stays open after light rows; address line when no browser or email app (D580–D584).
- [Burger place and how the Menu opens](05-burger-place-and-open.md): bare `PxIcon('menu')` at the top left before the logo (44 dp tap); the level title leaves the top bar (progression 05 places it); the Menu is a `showBrutalSheet` bottom sheet with no title; right of the camera hole is free for the level button (D585–D589; changes D96, D115).

## Not yet specified

- Nothing left. All 5 tickets are closed. [SPEC.md](SPEC.md) is written (D539–D543, D580–D596; D590 places the TIPS group, D591–D596 from the Fable review). Owner OK 15 Dec 2026. Build tickets 01–05 in `build/` (option A: tickets 03 and 04 use widget tests only; ticket 05 checks every row on the phone). 01 and 02 can start after day-rail and swipe-log merge. Ticket 05 does not wait for progression 05 (D597).

## Out of scope

- Help / tutorial: no HELP row (D580). What help opens belongs to the tutorial map (D600–D619), not this effort.
