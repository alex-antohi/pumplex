---
title: What other apps put in the menu
labels: [wayfinder:research]
parent: MAP.md
status: closed
assignee: claude (session of Mno)
blocked_by: []
---

# What other apps put in the menu

## Question

What do strong fitness loggers (for example Strong, Hevy, JEFIT) and pixel or RPG habit apps (for example Habitica) put in their burger or settings menu, and where does it open from? What does Google Play need in the app itself (privacy policy link, account and data delete, contact)? Give a short list of candidate items, each with its source, and mark which ones Play requires.

## Resolution

Findings: branch `research/burger-menu-items` (ae754a87), file `docs/research/burger-menu-items.md`. Never merged.

- Google Play requires a privacy policy link inside the app, also for apps that collect no data. This is the only item Play requires.
- Account deletion does not apply: PUMPLEX has no accounts.
- Common in loggers: settings, contact / support, export or backup, about with version, report a bug, terms.
- No source for rate-on-Play or delete-all-data in a menu.
- Place: 3 of 4 loggers use a gear icon on the profile screen; a drawer is rare in loggers. Habitica uses a three-bar drawer.
- Suggested minimum: privacy policy, contact, settings, backup, about with version.
- Weak sources: Strong and Habitica (fan or community pages only).
