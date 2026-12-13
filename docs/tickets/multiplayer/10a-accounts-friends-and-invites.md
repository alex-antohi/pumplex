---
title: Accounts, friends and invites: the screens
labels: [wayfinder:prototype]
status: closed
assignee: mp-10a
parent: MAP.md
blocked_by:
  - 11-backend-and-identity-choice.md
---

# Accounts, friends and invites: the screens

## Question

What are the screens for the account, the friends list and the invites (D287–D289)? A mockup page in `docs/moodboard/workout-buddy/` first. Reuse the app's controls. No chat, no jokes.

To decide:
- Account: the email and username fields, username rules (letters, length, rude names, report), a lost account, one account on two phones, an age statement.
- Account deletion in the app and on a web page (Play requires both).
- Friend requests: how the other player sees one, pending and declined states, a request limit, a notification for a request or not.
- Invites: what the host sees after NOT NOW, cancel, a tap on an ended invite.
- States with no partner buddy in the world (before JOIN, no network): where LEAVE or cancel is, and what tells the player that the network is lost.
- While the coach bubble is off (D285): where HISTORY answers and the climbing row fix (D347) speak.
- HOME after your FINISH (D290): the layout, and how long it waits for a silent partner.

## Resolution

Mockup: `docs/moodboard/multiplayer/10a-accounts/index.html` (the ticket text names `workout-buddy/`; this map's folder is used). Owner decisions D353-D362. The owner accepted the mockup, with the screens not asked about one by one: REPORT and BLOCK, DELETE ACCOUNT, notifications off, forced new name, account closed. D362 changes D339.

Flow of a new account: SHARED WORKOUT -> birth year -> rules, privacy link, Sign in with Google -> username -> FRIENDS. The mockup of ticket 10 had an email field; D335 removed it.

Reused: `showBrutalSheet`, `BrutalButton`, `confirmRemove`, `ArcadeKeyboard` (new digit row, no SPACE), `ArcadeKeypad` (no decimal point), `DialogueBar`, the reaction sheet of D286. New: the orange tag in the world, the request mark on SHARED WORKOUT, the list row.

### For the spec writer (13m): proposals, not owner decisions

- A sign-in on a second phone takes the push address. A running shared workout on the first phone ends.
- A player is in one shared workout at a time. The first JOIN ends the player's other invites.
- An invite to a friend who is in a shared workout shows BUSY on the row.
- Only BLOCK stops repeated invites. Consider a daily invite limit per friend (D289 says one notification).
- Open requests do not count to the 100 friends. A full list refuses OK with a message.
- A forced name does not use up the 30-day change. PLAYERnnnn names are reserved.
- BLOCK or REMOVE during a shared workout ends it.
- SIGN OUT and DELETE ACCOUNT end a shared workout. SIGN OUT deletes the push address.
- With no network on the own phone, the same 60 minutes apply. XP stays as in D291.
- Reports are bound to account ids, not names. Limit reports per player per day.
- Search shows NOT FOUND for a missing name and for a block in either direction.
- The Google button must follow Google's brand rules (not checked).

New tickets: none.

