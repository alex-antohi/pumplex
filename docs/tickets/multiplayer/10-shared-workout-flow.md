---
title: Shared workout flow
labels: [wayfinder:prototype]
status: closed
assignee: wb-10
parent: MAP.md
blocked_by: []
---

# Shared workout flow

## Question

How does a shared workout go, screen by screen (D250): invite (code or link), join, both buddies on screen (split, or the partner in a small window), the partner's live number, the fixed reactions and their list, what happens when one player is in the pocket or loses the network, and how it ends? No chat, no jokes.

## Resolution

Mockup: `docs/moodboard/workout-buddy/10-shared-flow/index.html`. Owner decisions D284–D291. They replace parts of D250: the anonymous id, "no email login", "no friends list" and "invite code or link". The rest of D250 stands.

Flow: SHARED WORKOUT on HOME -> account (first time) -> friends -> INVITE -> the friend gets a notification -> JOIN -> the partner's buddy and sport scene are in your world, their number is on the board -> tap their buddy to react or LEAVE -> FINISH -> HOME shows the partner until they finish or you leave.

Reused: `BrutalButton`, `showBrutalSheet` (`lib/pumplex.dart`), `ArcadeKeyboard` (`lib/views/forge.dart`), `AreaScene`, `CharacterSprite`, `CoachBubble`, `DialogueBar`, `IntroCard` and the normal finish screens.

For the build:
- `LifterFx` triggers are global: the player's own set must not move the partner's buddy.
- The app has no text field. The email needs one.
- The invite notification needs the Android 13 notification permission; ask at the first invite, not at install.
- A shared workout sends the buddy look, area, sport, one number and reactions.

For ticket 11: it now covers email accounts, stored usernames and friend lists, account deletion, and push. D250's "data is throwaway" no longer holds for accounts, so the privacy policy and the Play Data safety form change. The research recommendation assumed anonymous auth.

Not decided, moved to [Accounts, friends and invites](10a-accounts-friends-and-invites.md).

New ticket: 10a.
