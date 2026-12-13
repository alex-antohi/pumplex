---
title: Backend and identity for shared workouts
labels: [wayfinder:grilling]
status: closed
assignee: wb-11
parent: MAP.md
blocked_by:
  - 03-multiplayer-backend-options.md
  - 10-shared-workout-flow.md
---

# Backend and identity for shared workouts

## Question

Which backend and which identity model do we use for shared workouts, given the research and the flow? This includes what data leaves the phone, how long it is kept, and what the privacy policy (`docs/privacy.html`) must now say.

Scope grew with ticket 10 (D284–D291 replace parts of D250): no anonymous id; an email account only for shared workouts; friends by exact username with requests, remove and block; invites as push notifications (JOIN / NOT NOW, 15 minutes), no code or link. So the choice must also cover email sign-in, the friend list, account deletion (Play requires it), and push notifications. The backend research (ticket 03) assumed anonymous auth and invite links: check its pick still holds.

## Resolution

Owner decisions D334–D343. Facts: `docs/research/backend-accounts-and-push.md`.

The Firebase pick of ticket 03 still holds. Anonymous ids and invite links are gone, so the app now needs a server of its own for push: a Cloudflare Worker.

### Data that leaves the phone

Only after the first tap on SHARED WORKOUT.

| Data | Why | Kept |
|---|---|---|
| Account id, Google email | sign-in | until account deletion, at most 24 months with no sign-in |
| Username, friends, blocks | find and invite friends; block | same |
| Push address (token) | deliver invites | same |
| Friend request | become friends | 30 days |
| Invite | join | 15 minutes |
| Buddy look, area, sport, one number, reactions | show the partner | until the shared workout ends, at most 24 hours |
| Report (two account ids, the name, the time) | act on rude names | 12 months |
| Username of a deleted account | stop copies | 30 days |
| IP address and device or app details | Google and Cloudflare handle them to deliver the service | by the provider's terms (not verified) |

### What the privacy policy must say (D342)

- Solo play: nothing leaves the phone.
- Shared workout: the table above, Google and Cloudflare as processors, emails stored in the US and the transfer tool for that, ages 16 and up, how to delete (in the app, or by email), how long backups and logs keep data.
- The user's rights, and the right to complain to a data protection authority.
- Proposed lawful basis: contract for the account, friends and invites; legitimate interest for blocks, reports and abuse limits. Not legal advice.
- The Play Data safety form declares: email, user ids, device ids; collected, optional, encrypted in transit, deletable. A web deletion link is required.

### Build notes (proposals, not owner decisions)

- Database rules refuse client writes to friends, requests, blocks, usernames and invites; only the Worker writes them.
- The Worker rate-limits requests and invites, checks names against the word list, and deletes the sign-in user itself after checking a fresh sign-in.
- Give the Worker's service account a narrow role. Keep its key in a Worker secret.
- Turn off FCM auto-init. Prove with a network capture that a solo player sends nothing.
- Use App Check and a budget alert. The paid Firebase plan has no hard cap on database traffic.
- The open app shows invites from the database, not from FCM.
- The web deletion path is a section on `docs/privacy.html`. Do an email request within 30 days.
- The word list also holds reserved names.
- The owner creates the Firebase and Cloudflare accounts and accepts their data terms, in the push test ticket (D343).

### For ticket 10a

Screens now needed: Google sign-in button (no email field); birth year and rules tap; username (rules, word list); REPORT in search, requests and friends; DELETE ACCOUNT; the request mark on SHARED WORKOUT; the permission question and the denied state; lost Google account; two phones.

### For the spec writer (13m)

The push and Worker parts are not proved until the push test (D343). No new ticket blocks 13m.
