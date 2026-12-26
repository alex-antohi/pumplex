# Health Connect import for time sports

> Audited 26 Dec 2026, when the report came to main. Corrected: the Play declaration, the `health` 13.x pin and the privacy policy page. The ticket file is on the branch `wayfinder/more-sports`, not on main.

Ticket: `docs/tickets/workout-buddy/01-health-connect-import.md`. Date: 13 Dec 2026.
Context: D246 (v1 has an in-app timer and hand-typed distance, no own GPS).

## Answer in short

- Yes. After a run, walk or ride ends, the app can read the session (start, end,
  type), the distance and, with one extra consent, the GPS route.
- Yes. The app can also write a PUMPLEX workout back as an exercise session.
- The data only exists if another app wrote it (a watch app, Strava, Google Fit
  successor, Samsung Health). Health Connect does not record GPS by itself.
- Cost: one package, about 6 manifest permissions, a Play Console health
  declaration, a privacy policy page, and a build toolchain check.
- Recommendation: **later than v1** (see the end).

## What the app can read

Source: Android docs, data types and exercise routes.
- `ExerciseSessionRecord`: type (RUNNING, WALKING, BIKING, HIKING, ROCK_CLIMBING,
  STRENGTH_TRAINING and more), start, end, title, optional route.
  https://developer.android.com/health-and-fitness/guides/health-connect/plan/data-types
- `DistanceRecord` (meters) and `SpeedRecord` (series) over the session time range.
  The docs example reads the distance for each session by its start and end time.
  https://developer.android.com/health-and-fitness/guides/health-connect/develop/exercise-routes
- Route (lat, lon, altitude points): read through the session. For data from
  another app, Health Connect asks the user for a one-time consent each time.
  The same page says the route cannot be read in the background; ask during a
  screen the user has open.
- Two sources can both write the same run (watch and phone). The docs advise
  `aggregate()` for cumulative types to avoid double counting. For distance of one
  session, filter by the session's data origin.
  https://developer.android.com/health-and-fitness/guides/health-connect/develop/read-data

## Limits on reading

- Default: the app reads data from up to 30 days before the first permission
  grant. Older data needs `READ_HEALTH_DATA_HISTORY`. (read-data page above)
- Background read needs `READ_HEALTH_DATA_IN_BACKGROUND`. Not needed for a
  "tap Import" button in the foreground.
- Rate limits exist; page through results with `pageToken`. (read-data page)
- Health Connect needs Android 9 (API 28) or later. The SDK itself supports API 26.
  Android 14+ has Health Connect built in. Android 13 and lower need the user to
  install the Health Connect app from Play.
  https://developer.android.com/health-and-fitness/health-connect/get-started

## Can PUMPLEX write back?

Yes. `insertRecords` with an `ExerciseSessionRecord` (type STRENGTH_TRAINING or
WEIGHTLIFTING, start, end, title). Write permission `WRITE_EXERCISE`. A route
needs `WRITE_EXERCISE_ROUTE`. The types list also has laps and segments with
repetitions (for example BENCH_PRESS).
https://developer.android.com/health-and-fitness/guides/health-connect/develop/exercise-routes
Use `Metadata.manualEntry()` or `activelyRecorded` as the docs examples do.
Note: the Flutter package `health` writes workouts through `writeWorkoutData`
(per its pub.dev page).
Write-back gives the player their lifting in other apps. It is not needed for XP.

## Flutter package

| Package | Version | Last publish | Verdict |
|---|---|---|---|
| `health` (carp.dk) | 14.0.0 | about 3 weeks before this note | Maintained. 682 likes. Android and iOS. Use this one. |
| `flutter_health_connect` (duynp.dev) | 1.2.3 | about 3 years ago | Stale. compileSdk 33. Do not use. |

Source: https://pub.dev/packages/health and https://pub.dev/packages/flutter_health_connect

Facts for `health` (pub.dev page and changelog):
- Supports workouts, `DISTANCE_DELTA` on Android, and `WORKOUT_ROUTE` (added in 13.3.0).
- Known bugs: a workout-route paging bug and duplicate records on some Android 14
  and 15 versions. `rateLimitExceeded` errors. Errors throw `HealthPlatformException`.
- Changelog says "Workout totals now count only records written by the same app"
  in 14.0.0. Test that this does not hide runs written by a watch app.
- https://pub.dev/packages/health/changelog

**Toolchain clash (checked in this repo).** `health` 14.0.0 needs Dart >= 3.12,
Flutter >= 3.44, compileSdk 37 and AGP 9.1.0. The repo has Dart ^3.9.2, AGP 8.9.1,
and the local Flutter is 3.35.7. So 14.0.0 does not build here today.
Version 13.2.0 moved to compileSdk 36, Gradle 8.9.1 and connect-client 1.1.0-rc03,
which fits AGP 8.9.1. A pin to `health: ^13.x` is the likely path. Not tested.
It resolves to 13.3.x, needs minSdk 26 (the app uses the Flutter default, 24) and
`FlutterFragmentActivity` (the app uses `FlutterActivity`).
The Health Connect SDK 1.1.0+ needs compileSdk 36 and AGP 8.9.1 or higher
(Android get-started page).

## Permissions (manifest)

Minimum for import of run, walk, ride:
- `android.permission.health.READ_EXERCISE`
- `android.permission.health.READ_DISTANCE`
- `android.permission.health.READ_EXERCISE_ROUTES` (only if the route is shown)
- `android.permission.health.READ_SPEED` (optional)

For write-back: `WRITE_EXERCISE`, and `WRITE_EXERCISE_ROUTE` (only with a route).
Also needed: an activity that shows the privacy policy
(`ACTION_SHOW_PERMISSIONS_RATIONALE`, plus the Android 14 alias), and a
`<queries>` entry for `com.google.android.apps.healthdata`.
The `health` package page also lists `ACTIVITY_RECOGNITION` and location only for
its own recording of routes. Import does not need them.
Source: https://developer.android.com/health-and-fitness/guides/health-connect/get-started

## Google Play rules

- Fill out the Health apps declaration form (Play Console, App content). Pick the
  health feature ("Activity and fitness") and explain each data type in detail.
  It is needed for every release that uses Health Connect types.
  https://developer.android.com/health-and-fitness/guides/health-connect/publish/declare-access
- Fill in the Data safety section. Publish a privacy policy on the Play page. The
  same policy must show in the app's rationale activity.
- Without the declaration, users see a "cannot access Health Connect" dialog.
- Approved use cases include "fitness, wellness and coaching" and "health-integrated
  games, where gaming must remain the primary purpose". PUMPLEX is a workout game
  with real workouts. It fits the first case. Say so in the form.
  https://support.google.com/googleplay/android-developer/answer/12991134
- Do not sell or share the data, or use it for ads. Request only types you need.
  Reviews can deny weak justifications. A denial can be revised and resubmitted.
- Review time is not stated in the sources I read. Unknown.

## Fit with PUMPLEX (offline, no account)

- Health Connect data stays on the phone. No account or server. This fits the
  offline rule. The privacy policy must still say what is read and that it stays local.
- The app has a privacy policy page (`docs/privacy.html`, linked in the Menu) but
  no rationale activity. The policy needs new text for Health Connect.
- Health data inside a game raises sensitivity: the owner must accept a declaration
  and policy for a feature many players may not use.

## Cost estimate

Not measured. These are estimates, not facts.
- Setup: package pin, manifest and rationale activity, permission flow, a screen
  "Import from Health Connect" with a session list, dedupe and mapping to sport
  types. About 2 to 4 days with phone testing on two phones.
- Play: declaration text and privacy policy. Under a day, plus unknown review wait.
- App size: the Android `connect-client` library is small; I found no figure.
  Measure with `flutter build apk --analyze-size` before and after.
- Test cost: the test phones need a source app that writes runs (or a test app
  that writes sessions), because the emulator has no real data.

## Recommendation

**Import later, not in v1.**
1. D246 already lets v1 work with a timer and typed distance. Import is not needed
   to log a run.
2. The toolchain clash (health 14 vs the repo's Dart, AGP) is a hidden cost, and
   Play already asks every app for the Health apps declaration; an import adds the
   Health Connect data types to it ([Play help](https://support.google.com/googleplay/android-developer/answer/14738291)).
3. Import only helps players who already own a tracking app or watch.
4. Keep the v1 data model ready: store sport type, start, duration, distance in
   meters and a `source` field (`manual` or `health_connect`). Then import is one
   screen later.
5. Revisit after v1 ships, with the `health` package pinned to a version that fits
   the toolchain, and one "import last 30 days" button (foreground, no background
   permission). Route import is a separate, later step (one-time consent each).
