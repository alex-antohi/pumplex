---
title: Backend options for a shared workout
labels: [wayfinder:research]
status: closed
assignee: claude-research
parent: MAP.md
blocked_by: []
---

# Backend options for a shared workout

## Question

Which backend fits a shared workout (D250): two Android players, live presence and small events (set done, time, sends, one-tap reactions), an invite code or link, an anonymous id per phone, no email login, and a free or near-free tier at small scale? Compare at least Firebase (Realtime Database / Firestore + anonymous auth), Supabase Realtime, and one self-hosted option (for example PocketBase or Nakama). For each: Flutter support, latency, cost, privacy policy impact, and how hard 4 players and iOS later would be.

## Resolution (13 Dec 2026)

Findings: `docs/research/multiplayer-backend-options.md` on branch `research/multiplayer-backend-options` (not merged).

- Firebase Realtime Database: native presence, about 10 ms typical latency, free plan 100 simultaneous connections, Blaze raises it. Anonymous auth fits D250.
- Supabase Realtime: presence and anonymous sign-in; free 200 connections, but a free project pauses after 1 week unused; Pro from $25 a month.
- PocketBase: pre-1.0, no presence or anonymous mode found. Nakama: best fit for 4 players, most server work. Both need a VPS (cost not verified).
- Firebase Dynamic Links closes (FAQ: 11 Jan 2027). Invite = Android App Link on our own https domain (`assetlinks.json`, web fallback) plus a short typed code; works with any backend.
- Any backend changes the Play Data safety form and `docs/privacy.html`.
- Recommendation: Firebase Realtime Database + anonymous auth + App Links; Supabase second. Main risk: guessable codes and loose security rules (use 6+ random characters, only joined ids write, fast expiry, a budget alert).
- Not verified: Supabase latency, whether anonymous users count as Firebase MAU, Heroic Cloud and VPS prices.
