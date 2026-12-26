# Backend options for a shared workout (ticket 03, D250)

> Audited 26 Dec 2026, when the report came to main. The limits and prices that were checked still match the first-party docs. The package versions are old. The ticket file is `docs/tickets/multiplayer/03-multiplayer-backend-options.md` on the branch `wayfinder/multiplayer`, not on main.

Date: 13 Dec 2026. Scope: two phones, live presence, small events, invite code or link, anonymous id, no email login, Android now, 4 players and iOS later. Singleplayer stays offline.
Facts below come from first-party docs read on this date. "Not verified" marks what I could not confirm.

## What the app needs

- Presence: who is in the session, and when a phone drops.
- Small events: set done, elapsed time, send, one-tap reaction. About 1 event every few seconds per player.
- A session is short (about 1 hour) and holds 2 players (later 4).
- Data is throwaway. Delete a session after the workout.
- One anonymous id per phone. No friends list.

## Comparison

| | Firebase RTDB + anon auth | Supabase Realtime + anon sign-in | PocketBase (self-host) | Nakama (self-host) |
|---|---|---|---|---|
| Flutter package | `firebase_database` 13.1.0, `firebase_auth`; Google publisher | `supabase_flutter` 2.18.5; about 1.47M downloads; MIT | `pocketbase` 0.26.0; pocketbase.io publisher | `nakama` 1.4.0; Heroic Labs publisher; 2.6k downloads |
| Maturity | High. Most used. | High. Active (release 2 days old). | Server is pre-1.0. Docs say not for production-critical apps. | Server is mature. Dart client is small and less used. |
| Presence | Native (`.info/connected`, `onDisconnect`) | Native Presence API | None built in. Build it with a heartbeat. | Native (status, match presence) |
| Latency | Docs: about 10 ms typical for RTDB | Not verified. Broadcast uses a websocket. | One SSE stream. Depends on your VPS location. | One websocket. Depends on your VPS location. |
| Anonymous id | Anonymous auth, built in | `signInAnonymously()`, built in | No anonymous mode in docs. Make a user with a random password stored on the phone. | `authenticateDevice` with a device id, built in |
| Free tier | Spark: 100 simultaneous connections, 1 GB, 10 GB/month download | Free: 200 connections, 2M messages/month, but a project pauses after 1 week of no use | Software is free. You pay for the server. | Software is free (Apache 2.0). You pay for the server. |
| Cost, 100 players/month | $0 | $0 (a paused project is a risk) | About a small VPS, 4 to 6 USD/month (my estimate) | Same VPS cost; heavier to run |
| Cost, 10k players/month | $0 to low, if few play at the same time. Blaze needed above 100 connections. | Likely Pro, from $25/month | Same VPS, maybe a bigger one | Same VPS, maybe a bigger one |
| Play data safety | Declare user id, IP, device data from SDK | Declare user id, IP, device data | Declare what you store. You own the server. | Same as PocketBase |
| 4 players | Same data model. Add a child node. | Same channel. Raise nothing. | Same collection model | Same match. Raise the player cap. |
| iOS later | Official SDK, same code | Official SDK, same code | Dart SDK, same code | Dart SDK, same code (iOS listed) |
| Invite links | Need your own domain link. No Dynamic Links. | Same | Same | Same |
| Ops effort | None | None | You run, patch and back up a server | You run a server plus a database |

## Firebase

- Realtime Database fits best. The docs say it has the lowest latency and built-in presence. Firestore has no native presence. [rtdb-vs-firestore](https://firebase.google.com/docs/database/rtdb-vs-firestore)
- Free plan (Spark): 100 simultaneous connections, 1 GB stored, 10 GB/month download. Auth: 50K monthly active users free. [pricing](https://firebase.google.com/pricing)
- One connection is one phone in an open session. 100 connections means 100 phones online at the same second. For this app that is a large crowd.
- Blaze (pay as you go) raises the connection cap to 200K per database. Storage is $5/GB and download $1/GB after the free amounts.
- Events are tiny. At 10k players the download cost should stay small. I did not model it exactly.
- Firestore is billed per read and write. 50K reads and 20K writes per day are free. A live session with updates every few seconds uses many writes, so it is the worse fit.
- Anonymous auth: no separate price. The pricing page does not say if anonymous users count as monthly active users. Not verified.
- Firebase Dynamic Links is closing. The FAQ says shutdown on 11 Jan 2027. It points to Android App Links, or to third parties (Adjust, Branch, AppsFlyer). [FAQ](https://firebase.google.com/support/dynamic-links-faq)
- Privacy: Firebase Auth collects IP address, a Firebase user agent with device model and OS, the Firebase app id and the user id. RTDB collects IP and user agent for its profiler, plus the user id when signed in. [Play data disclosure](https://firebase.google.com/docs/android/play-data-disclosure)
- Risk: Google owns the data path, and vendor lock-in is real. Rules (security rules) must be written with care, or anyone can read all sessions.

## Supabase Realtime

- Broadcast and Presence fit the use well. Anonymous sign-in gives a session with no email. The user can link an email later. [anonymous auth](https://supabase.com/docs/guides/auth/auth-anonymous)
- Free limits: 200 concurrent connections, 100 messages/second, 20 presence messages/second, 2M messages/month. [limits](https://supabase.com/docs/guides/realtime/limits), [pricing](https://supabase.com/pricing)
- Pro costs from $25/month: 500 connections included, 5M messages. Overage is $10 per 1,000 connections and $2.50 per million messages.
- Free projects pause after 1 week of no activity. A paused backend would break an invite on the day a friend tries it. Plan for a keep-alive, or pay for Pro at launch.
- Anonymous users are never deleted by Supabase. Run a cleanup query. The IP limit is 30 anonymous sign-ins per hour (it can be changed in the dashboard). Docs advise a CAPTCHA to stop abuse. CAPTCHA adds friction in a no-account app.
- Anonymous users lose access if the app data is cleared or the user changes phone. That is acceptable here, because the data is throwaway.
- Privacy: you pick the region. The user id and IP address go to Supabase. Disclose them in Data safety. Exact SDK data items: not verified.
- Risk: the 30 per hour per IP cap can hit shared networks (a gym Wi-Fi) at launch.

## PocketBase (self-hosted)

- One small binary with SQLite, realtime subscriptions and auth. The Dart SDK supports subscribe with filters and reconnects by itself. [docs](https://pocketbase.io/docs/), [pub.dev](https://pub.dev/packages/pocketbase)
- The docs say it is pre-1.0 and "NOT recommended for production critical applications yet". Upgrades may need manual steps.
- No anonymous auth in the docs I read. Workaround: the app makes a user with a random id and password, and keeps them in local storage.
- No presence. Add a heartbeat field and a timeout.
- One server is one point of failure. Add TLS, a domain, backups and rate limits yourself.
- Privacy: the cleanest story. Data stays on your server. Still list user id and IP in Data safety, because the data leaves the phone.
- Cost: a VPS only. One SQLite node handles 10k monthly players if few play at once. Not benchmarked.

## Nakama (self-hosted)

- Built for games. It has device auth, a websocket, matches, presence and status. The Dart client is first party. [Dart client](https://heroiclabs.com/docs/nakama/client-libraries/dart/), [pub.dev](https://pub.dev/packages/nakama)
- Best technical fit for 4 players, matches and later features. Overkill for two phones and small events.
- You run Nakama and a CockroachDB or Postgres database. This is the most ops work of the four.
- The Dart client has few users (2.6k downloads). Expect to read its source when something breaks.
- Heroic Cloud (managed) exists. Prices were not on the page I read. Not verified.

## Invite links on Android

- Use an Android App Link on your own https domain. Put the invite code in the path, for example `https://pumplex.example/j/ABCD`.
- Add `android:autoVerify="true"` to the intent filter. Host `/.well-known/assetlinks.json` on that domain. Android verifies it at install time. [App Links](https://developer.android.com/training/app-links/verify-android-applinks)
- If the app is installed, the link opens it. If not, it opens your web page. That page shows the code and a Play Store button.
- Android 15 and newer re-verify in the background. A file change can take up to 7 days to reach phones.
- A user can also turn on the domain in "Open by default" settings.
- The Play Install Referrer API can carry a code through a Play install, so a new user can land in the session. [Install Referrer](https://developer.android.com/google/play/installreferrer) It needs a native plugin in Flutter. Not verified which plugin is best.
- Firebase Dynamic Links is not a choice. Every backend above works with the same App Link.
- Always keep a short code (4 to 6 characters) the user can type. It works when links fail.
- A static page needs a domain and cheap hosting. This cost applies to every option.

## Play Store and privacy impact

- Every published app needs the Data safety form and a privacy policy. SDK data sent off the phone counts as collected. [Play Console help](https://support.google.com/googleplay/android-developer/answer/10787469)
- Today PUMPLEX is offline and probably declares nothing. Any option changes that. Expect to declare a user id and device or app info. IP address is also handled by the server.
- Update `docs/privacy.html` for multiplayer. Say that it is optional, that singleplayer sends nothing, and when session data is deleted.
- Do not send names, photos, health data or exact location. Send only the buddy look, an event type and a number.
- Firebase adds a Google SDK to the app, even for people who never play multiplayer. Supabase and PocketBase add a smaller client library. Keep all of them behind a lazy path where you can.

## Recommendation

Use **Firebase Realtime Database with anonymous auth**, and an App Link on your own domain for invites.

- Fit: native presence, about 10 ms typical latency, anonymous auth, and the most mature Flutter packages.
- Cost: $0 at about 100 players. At 10k monthly players it stays near $0 unless more than 100 phones are online together. Then move to Blaze, which is pay as you go.
- Work: no server to run. Adding 4 players and iOS means the same code and the same SDK.
- Second choice: Supabase Realtime. It has a clearer price on Pro ($25/month) and open source code. Pick it if you want to avoid Google lock-in. The free project pause is its weak point.
- Not now: PocketBase (pre-1.0, no presence, no anonymous mode) and Nakama (heavy ops for a small need).

## Main risk

Security rules and abuse. With no email and no friends list, an invite code is the only gate. A guessable code lets strangers join a session. Use random codes of 6 or more characters. Make the rules allow only the two joined ids to write. Expire sessions fast. Test the rules before launch.

Second risk: Blaze needs a billing account. A bug or abuse could create cost. Set a budget alert.

## Open questions for the owner

- Is a Google SDK in a privacy-first fitness app acceptable? If not, choose Supabase.
- Who owns the invite domain, and where is the web fallback page hosted?
- How long is session data kept? Suggest delete at session end plus 24 hours.
