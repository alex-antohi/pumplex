# Backend: accounts and push for shared workouts

Date: 13 Dec 2026. Follows `multiplayer-backend-options.md` (branch `research/multiplayer-backend-options`), which assumed anonymous ids and invite links. Now: email accounts, usernames, friends, block, push invites.
Facts come from first-party pages read on this date. "Not verified" = I could not confirm. "(est.)" = my estimate or design idea.

Outcome (ticket 11): the owner chose Firebase plus a Cloudflare Worker and Google sign-in only (D334, D335). The email + password advice below was not taken, and D343 gives the fallback for the push test.

## 1. Push invites (FCM)

- A client must not send FCM itself (est. from the docs). HTTP v1 needs an OAuth token made from a service account, on a [trusted server](https://firebase.google.com/docs/cloud-messaging/server-environment). A service account key inside an APK is not secret. [send v1](https://firebase.google.com/docs/cloud-messaging/send/v1-api)
- FCM itself is free on both plans. [pricing](https://firebase.google.com/pricing)
- **Cloud Functions needs Blaze.** [get started](https://firebase.google.com/docs/functions/get-started) Blaze needs a billing account with a payment method (card or other). [plans](https://firebase.google.com/docs/projects/billing/firebase-pricing-plans) Free in Blaze: 2M calls a month. [pricing](https://firebase.google.com/pricing)
- Option A: **Cloudflare Worker** (free) + Firebase Spark. Free: 100,000 requests a day, 10 ms CPU per request (network wait does not count). [limits](https://developers.cloudflare.com/workers/platform/limits/) The key is an [encrypted Worker secret](https://developers.cloudflare.com/workers/configuration/secrets/). The Worker must [verify the Firebase ID token](https://firebase.google.com/docs/auth/admin/verify-id-tokens) itself. Not verified: that token checks and signing fit in 10 ms; if Cloudflare needs a card.
- Option B: **Supabase Edge Function**, called by a database webhook on a new invite row. Supabase has an [FCM example](https://supabase.com/docs/guides/functions/examples/push-notifications). Free: 500,000 calls. [pricing](https://supabase.com/pricing) Put the key in [function secrets](https://supabase.com/docs/guides/functions/secrets). The example ships the JSON file with the code; do not commit it.
- The server must check: caller is signed in, is a friend, is not blocked, and is under a rate limit. The app never sends a free text or a raw device token.
- **Two buttons:** an FCM notification payload has [no action button field](https://firebase.google.com/docs/reference/fcm/rest/v1/projects.messages). So send a data message, and build the notification in the background handler with [`flutter_local_notifications`](https://pub.dev/packages/flutter_local_notifications) (actions JOIN / NOT NOW, one manifest receiver). Yes, it is needed (est.).
- `firebase_messaging` [17.1.0](https://pub.dev/packages/firebase_messaging) runs `onBackgroundMessage` in a separate isolate. After a force stop, the user must open the app before messages work again. [receive](https://firebase.google.com/docs/cloud-messaging/flutter/receive-messages)
- Set `android.priority: high`. High priority messages that show nothing can be downgraded. [priority](https://firebase.google.com/docs/cloud-messaging/android/message-priority) Test on real phones; some makers kill background apps (not verified).
- Expiry: `android.ttl: "900s"`. [lifespan](https://firebase.google.com/docs/cloud-messaging/customize-messages/setting-message-lifespan) TTL only limits delivery. Also set [`timeoutAfter`](https://pub.dev/documentation/flutter_local_notifications/latest/flutter_local_notifications/AndroidNotificationDetails/timeoutAfter.html) on the notification, and check the expiry time on JOIN.
- Android 13+: notifications are off until the user grants `POST_NOTIFICATIONS`. Ask in context, for example when the user adds a first friend. [permission](https://developer.android.com/develop/ui/views/notifications/notification-permission)
- The Flutter docs now mark `getToken()` as deprecated in favour of installation ids (`register()`). Check this at build time. You can turn FCM auto-init off, so solo players send nothing. [get started](https://firebase.google.com/docs/cloud-messaging/flutter/get-started)

## 2. Email sign-in

| Method | Firebase | Supabase |
|---|---|---|
| Email + password | Built in, with [verify and reset mails](https://firebase.google.com/docs/auth/flutter/manage-users) | Built in; needs custom SMTP |
| 6-digit email code | Not built in (not verified) | [Built in](https://supabase.com/docs/guides/auth/auth-email-passwordless) (1 per 60 s, 1 h expiry) |
| Email link | [Uses Firebase Hosting](https://firebase.google.com/docs/auth/flutter/email-link-auth) | Magic link, needs a deep link back to the app |
| Google sign-in | Yes | Yes |
| Free mail limit | [Spark per day](https://firebase.google.com/docs/auth/limits): verify 1,000, reset 150, **email link 5** | Built-in SMTP: [2 per hour, team addresses only](https://supabase.com/docs/guides/auth/auth-smtp) |

- Firebase Dynamic Links [shuts down on 11 Jan 2027](https://firebase.google.com/support/dynamic-links-faq). Email link, reset and verify still work with the latest Auth SDK. A custom `linkDomain` is optional; it must be a domain you own on Firebase Hosting. [email link](https://firebase.google.com/docs/auth/flutter/email-link-auth) Avoid email link on Spark (5 a day).
- Supabase needs custom SMTP for real users; it then starts at 30 mails an hour (you can raise it). [SMTP](https://supabase.com/docs/guides/auth/auth-smtp) Example: [Resend free](https://resend.com/pricing) is 100 a day, 3,000 a month. A sending domain is normally needed (not verified).
- Google sign-in: add the debug, release and Play signing SHA-1, and use the **Web** client id as `serverClientId`. [Firebase](https://firebase.google.com/docs/auth/android/google-signin), [Supabase](https://supabase.com/docs/guides/auth/social-login/auth-google?platform=flutter), [plugin](https://pub.dev/packages/google_sign_in_android) No password, no mail limit, no reset flow.
- iOS later: with Google sign-in you must also offer a login that limits data to name and email and can hide the email (in practice Sign in with Apple). Apple also requires in-app account deletion. [guidelines 4.8, 5.1.1](https://developer.apple.com/app-store/review/guidelines/)
- Suggestion (est.): Google sign-in first, email + password second.

## 3. Username, friends, block

**Firebase RTDB** (est. design):
- `usernames/{lowercaseName} = uid`. Allow `.read` only on the child, never on the parent. Then exact lookup works, and nobody can list all names. A parent read [grants all children](https://firebase.google.com/docs/database/security/rules-conditions).
- Claim a name only if `!data.exists()`. Validate that one user holds one name (rules can [check other paths](https://firebase.google.com/docs/database/security/rules-conditions)).
- `requests/{to}/{from}`: only `from` writes, and only if `blocks/{to}/{from}` does not exist. Friends: write both sides in one multi-path update, only against an open request.
- Firestore can do the same with [`exists()` and `getAfter()`](https://firebase.google.com/docs/firestore/security/rules-conditions), but keep RTDB (presence).

**Supabase Postgres** (est. design):
- `profiles.username` with a unique index on `lower(username)`. Tables `friendships` and `blocks`, all with [RLS](https://supabase.com/docs/guides/database/postgres/row-level-security).
- No open select on profiles. Exact lookup and "send request" are `security definer` functions, run only by signed-in users. Simpler and safer to test than RTDB rules.

**Abuse (both):**
- Rules have no real rate limit. Send friend requests and invites through the server function and count them there (for example 20 requests a day; 1 invite per friend per minute) (est.).
- Lookup by guessing is still possible. Require sign-in and a verified email. Firebase [App Check](https://firebase.google.com/docs/app-check) (Play Integrity, 10,000 calls a day) blocks most fake clients.
- Supabase limits sign-up and sign-in to [30 per 5 minutes per IP](https://supabase.com/docs/guides/auth/rate-limits). Firebase: [100 new accounts per hour per IP](https://firebase.google.com/docs/auth/limits).
- Turn on Firebase [email enumeration protection](https://docs.cloud.google.com/identity-platform/docs/admin/email-enumeration-protection) (default for new projects).

## 4. Google Play rules

**Account deletion** ([policy](https://support.google.com/googleplay/android-developer/answer/13327111)):
- An easy to find in-app path that deletes the account and its data.
- A web page where a user can ask for deletion without the app. It names the app or developer. Put its URL in Play Console.
- Delete data at service providers too. You may keep some data for security, fraud or law, if you say so in the privacy policy.
- Firebase: the app can call [`user.delete()`](https://firebase.google.com/docs/auth/flutter/manage-users) (needs a recent sign-in) after it removes its own data. Supabase: deletion needs a [secret key on a server](https://supabase.com/docs/reference/dart/admin-api), so an Edge Function.

**Data safety** ([form](https://support.google.com/googleplay/android-developer/answer/10787469)):
- Declare: email address, user IDs (account id, username), device or other IDs (push token, installation id). Also check the [Firebase SDK list](https://firebase.google.com/docs/android/play-data-disclosure) (IP address, device and SDK info).
- Mark as collected, not "shared" (a service provider acting for you is not sharing). Mark "optional" (solo play works without it). Answer the deletion questions. Add "encrypted in transit".

**User content** ([UGC policy](https://support.google.com/googleplay/android-developer/answer/9876937)):
- The page does not name usernames. A username that other users see can count (est.).
- To be safe: users accept terms that ban bad names; in-app **report** and **block** (block is required for one-to-one features); you act on reports. Add a blocked-word and reserved-name list.

## 5. Privacy and law (not legal advice)

- **Region:** RTDB has [europe-west1](https://firebase.google.com/docs/database/locations) (cannot change later). **Firebase Auth runs only in US data centres**; FCM is global. [Firebase privacy](https://firebase.google.com/support/privacy) Supabase lets you [pick an EU region](https://supabase.com/docs/guides/platform/regions) for database and backups (choose a specific one); logs may go elsewhere. [DPA](https://supabase.com/legal/dpa)
- **Processor terms:** Google acts as processor, you are controller. [Firebase privacy](https://firebase.google.com/support/privacy) Supabase has a [DPA](https://supabase.com/legal/dpa) tied to its terms. Not verified: that it covers the Free plan in the same way. FCM sends push in both designs, so Google is involved either way.
- **Age:** GDPR Art. 8: consent for online services is valid from 16; a country may lower it to 13. [GDPR](https://eur-lex.europa.eu/eli/reg/2016/679/oj) Easy choice (est.): accounts 16+, solo game 13+, with a neutral birth year question.
- **Play families:** declare the true target age. If children are in the audience, more rules apply. [families](https://support.google.com/googleplay/android-developer/answer/9893335)
- Update `docs/privacy.html` before launch: data list, providers, region, retention, deletion.

## 6. Costs and limits

| | Firebase Spark | Firebase Blaze | Supabase Free | Supabase Pro |
|---|---|---|---|---|
| Card needed | No | Yes | Not verified | Yes (not verified) |
| Live connections | 100 | 200K per database | 200 | 500, then $10 per 1,000 |
| Data / messages | 10 GB down a month | $1/GB after that | 2M messages | 5M, then $2.50 per 1M |
| Functions | none | 2M free | 500K | more |
| Pause | No (not verified) | No | [After 7 days of low use](https://supabase.com/docs/guides/platform/free-project-pausing) | No |
| Price | $0 | pay as you go | $0 | from $25 a month |

Sources: [Firebase](https://firebase.google.com/pricing), [Supabase](https://supabase.com/pricing), [Realtime price](https://supabase.com/docs/guides/realtime/pricing). Auth is free to 50K monthly users on both.

Usage estimate (est.): every player joins 8 shared sessions a month, 1 hour, 2 players, one event per 5 s each. This is a heavy case.
- 100 players: about 400 sessions. Firebase $0. Supabase: about 1.2M messages (a [broadcast to one friend counts 2](https://supabase.com/docs/guides/platform/manage-your-usage/realtime-messages); presence adds more), so $0, but the pause is a risk.
- 10k players: about 40,000 sessions. Average about 110 phones online, peak maybe 300 to 500. Spark's 100 is too small. Blaze: about 17 GB download, so under $20 a month. Supabase Pro: about 115M messages, so about $300 a month.
- Send only on change, not on a timer. This cuts both bills.
- Email, invites and function calls stay inside free limits at both sizes if most users use Google sign-in.

**Spending cap:** Blaze has no hard cap for the whole project. Budget alerts only send mail. [Spend cap budgets](https://firebase.google.com/docs/projects/billing/avoid-surprise-bills) can pause some products (Cloud Functions, App Hosting, AI Logic, Extensions), not Realtime Database. Supabase has a [spend cap on by default on Pro](https://supabase.com/pricing). Spark cannot bill you: it has no payment method.

## Does the Firebase pick still hold?

**Yes. Use Firebase: Auth (Google + email/password), Realtime Database in europe-west1, FCM, and one small Cloudflare Worker (or Cloud Functions on Blaze).**

- Why: FCM is Google's in both designs. Presence is native. No pause. Live traffic is far cheaper at 10k. Auth mail works with no SMTP setup. Start at $0 with no card.
- Main trade-off: friends, blocks and usernames are easier and safer in Postgres than in RTDB rules. Firebase Auth data also stays in the US.
- Pick Supabase if EU-only account data or SQL matters more than cost. Then budget custom SMTP, and Pro ($25 a month) to avoid the pause.
- With Worker: two vendors, and you own the token check. With Cloud Functions: one vendor, less code, but a card and no full spend cap. At about 100 online phones you need Blaze anyway.
- First spike: data push with two buttons on a closed app, on real phones.
