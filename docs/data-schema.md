# PUMPLEX data schema

Date: 22 November 2026. **Only §0 matches the code** (checked on 23 December 2026). §1 to §7 are history.
The code is in `lib/game/model.dart` and `lib/store.dart`.

All data stays on the phone (`shared_preferences`, JSON values). One user, one character.

## 0. Now (13 Dec 2026, D416–D424; checked 23 Dec 2026): this section wins over the text below

The sections below are the history of the schema. The migrations in them are gone: no old save and no old
backup file loads (D417, D421).

| Key | Holds | In the backup |
|---|---|---|
| `profile_v1` | character, class, area, ink, highest level, kept area; `difficultyId` is still written and does nothing | yes |
| `body_history_v1` | body changes | yes |
| `sessions_v4` | finished workouts: `id`, `day`, `startedAt`, `endedAt`, `from`, `exercises` (`exerciseId`, `sets`, `log`) | yes |
| `open_session_v1` | the open workout: the same, plus `lastMarkAt`, `moves`, `setOrder` | yes |
| `favorites_v1`, `my_gear_v1` | favorites (no screen uses them now), GEAR | yes |
| `custom_exercises_v1`, `made_variants_v1` | forged and made exercises | yes |
| `plan_v1` | the plan | yes |
| `workout_variants_v1` | the chosen variants | yes |
| `plan_today_pin_v1` | today's plan day after a move of the days | no |
| `new_area_v1`, `workout_card_v1`, `chalk_folds_v1`, `chalk_hidden_moves_v1`, `plan_focus_v1`, `plan_asked_v1`, `language_v1`, `sound_on_v1` | screen state and settings | no |

- XP is not saved. It is counted from the sets (10 a set with no cap (D491), FIRST SET! +50, CRITICAL! ×3 by workout id).
- The backup file is `app: pumplex`, `version: 9`, with the same key names (`lib/backup.dart`).
  A file of any other version does not load.
- LOAD BACKUP checks the whole file, then replaces all the data. A bad file changes nothing.
  `restore_pending_v1` holds a checked file until it is all written; the next start finishes it.

## 1. Decisions behind this schema (owner, 21 Nov 2026)

| Topic | Decision |
|---|---|
| Session | **One session per calendar day.** All set marks on one day are one session. |
| Body | The user can open the sliders again any time. Keep the history of changes. |
| Class, difficulty, area | All can change later. Each session saves the ones it used. |
| Workouts | No daily list (D50): the user picks from every exercise the filters (class, difficulty, body part, favorites) show. The exercises come from free-exercise-db. |
| Set target | **Removed** (D52). No targets. Only the first 10 sets of one exercise a day give XP. |
| Favorites | The user can star exercises (D53). |
| XP sources | Working sets, training on a day. Old saved XP (legacy, streak, achievement, old workout) stays. |
| Level | The level gives a level title. The body stays as the sliders set it. |
| Gear | **Removed** (D38, 22 Nov 2026). The class outfit stays. |
| Streak | **Removed** (D34, 22 Nov 2026). The streak XP that old sessions earned is saved once as XP events (§5.4). |
| Achievements | **Removed** (D35, 22 Nov 2026). Saved `achievement` XP events stay. |
| Old data | Delete the old kg/reps sets and swaps. Keep the old sessions, and turn them into XP. |
| Progress | How to measure progress is **open**. |

Changes with D150: see section 7. (The rows Session and Set target: a session is no longer a calendar day; the 10-set cap counts by the session, D160.)

## 2. Diagram

```mermaid
erDiagram
    PROFILE ||--|| CHARACTER : has
    CHARACTER ||--o{ BODY_CHANGE : "slider history"
    PROFILE ||--o{ SESSION : plays
    SESSION ||--|{ SESSION_EXERCISE : contains
    SESSION_EXERCISE }o--|| EXERCISE : "is one of"
    CLASS ||--|{ EXERCISE : "filter: equipment, category"
    PROFILE ||--o{ FAVORITE : stars
    FAVORITE }o--|| EXERCISE : "is"
    SESSION }o--|| CLASS : "used"
    SESSION }o--|| DIFFICULTY : "used"
    SESSION }o--|| AREA : "used"
    PROFILE ||--o{ XP_EVENT : earns

    PROFILE {
        int schemaVersion
        string classId "current"
        string difficultyId "current"
        string areaId "current"
        string ink "default natural; natural | sky | orange | violet | pink (D110)"
        string createdAt
    }
    CHARACTER {
        string sex "male | female"
        int height "0-100"
        int muscle "0-100"
        int fat "0-100, shown as weight 50-200 kg"
        string skin "light | deep"
        string hair "brown | blonde"
        string facialHair "none | beard"
        string name "optional"
    }
    BODY_CHANGE {
        string at "ISO time"
        string sex
        int height
        int muscle
        int fat
        string skin
        string hair
        string facialHair
    }
    SESSION {
        string date PK "yyyy-MM-dd, one per day"
        string classId
        string difficultyId
        string areaId
        string firstMarkAt
        string lastMarkAt
        bool legacy "true = from the old app"
    }
    SESSION_EXERCISE {
        string exerciseId "free-exercise-db id"
        int sets "working sets done"
        bool loaded "optional, true when the move was a loaded move at its first set (D93)"
        list log "SET_LOG per set, weighted moves only (D84)"
    }
    EXERCISE {
        string id PK
        string name
        string category
        string equipment
        string level "beginner | intermediate | expert"
        string force "push | pull | static | null"
        string mechanic "compound | isolation | null"
        string primaryMuscles
    }
    FAVORITE {
        string exerciseId
    }
    XP_EVENT {
        string at
        string source "sets | day | legacy | streak (old) | achievement (old) | workout (old)"
        int amount
        string ref "session date (old achievement: its id)"
    }
```

Changes with D150: see section 7. (SESSION gets an `id`; `date` is only the start day; XP_EVENT `ref` is the session id.)

Fixed game data (in code and assets, not in storage): `CLASS`, `DIFFICULTY`, `AREA`, `EXERCISE`.

A session lists only the exercises with sets that day, in the order of the first set. Entries from
before D50 also had `position`, `originalExerciseId`, `targetSets`, `added` and `removed`; the app
ignores them, and §5.6 drops those old lists.

## 3. Fixed game data (in code)

| Table | Fields | Notes |
|---|---|---|
| Class | `id`, `name`, `equipment` (none / home / free weights / machines); the filter equipment and categories in `lib/game/exercises.dart` (D50) | One class per equipment type. Ids (D31): `scrapper`, `bruiser`, `paladin`, `cablemancer`. Names are working names (D9). |
| Difficulty | `id`, `name`, `order`, `xpMultiplier`; the hardest exercise level it shows (D51); which cards it shows is in the exercise list (`unlock`, D67) | 6 levels (D28). Ids: `sofa`, `warmup`, `sweat`, `pain`, `brutal`, `nightmare`. Names are design proposals. No `streakN` (D34). |
| Area | `id`, `name`, `palette`, `markStyle` (shells, wall marks…) | From the mood board. Ids (D36): `riptide`, `gainsgard`, `rustbelt`, `arcade`, `frostbite`. The id is also the design folder name for the art. |
| Exercise | `id`, `name`, `category`, `equipment`, `level`, `force`, `mechanic`, `primaryMuscles`; `base` (the move name; every exercise has one since the D69 clean-up) and `mods` (axis → value, D55); `rank` (commonness of the card, 1 = most common), `pattern` (movement pattern of the card, D69) and `unlock` (class id → first difficulty mode 0-5 that shows the card, D67) | From free-exercise-db (Unlicense), in `assets/exercises/exercises.json` (D50): the 479 common exercises in 164 moves (D67, D69). `tools/exercise_select.mjs` writes it from the full list `tools/exercise_db.json` (758: 692 from the database, 66 added, D57 and D69). `level` is the app level (D69). Id = the database id, for example `Barbell_Squat`. Null equipment = `body only`. |

Rule: never reuse or rename an `id`. Saved data points to it.
The two exceptions are the class id change in D31 and the area id change in D36 (owner decisions).
The app migrates each one once (§5.2, §5.3).

## 4. Saved data (in storage)

| Key | Content |
|---|---|
| `profile_v1` | PROFILE + CHARACTER (current values). |
| `body_history_v1` | List of BODY_CHANGE. |
| `sessions_v3` | Map date → SESSION with its SESSION_EXERCISE list. A SESSION_EXERCISE of a weighted move has `log`: one `{kg?, reps?, kgTyped?, repsTyped?}` per set, in order (D84); written only when a set has a value. Sets from before D84 have none. Log only: not in XP. Since D91 also `score`: the exercise's difficulty score at its first set that day, the XP tier of those sets (none before D91: the mode's rate). |
| `xp_events_v1` | List of the saved XP_EVENTs: `legacy`, and the old `streak`, `achievement` and `workout` XP. |
| `favorites_v1` | List of favorite exercises (D53, D72): exercise ids, the exact variant starred. An old favorite card (`move:<move name>`, D55) is changed to the exercise last picked on that card, else its simplest exercise. |
| `my_gear_v1` | "My gear" (D89): `{added: [tool ids], removed: [tool ids]}`, the lifter's changes to the class gear (TOOL word ids, `lib/game/chalk.dart`). A save without it means the class gear only. |
| `custom_exercises_v1` | List of forged moves (D72, `lib/game/forge.dart`): `{id: "custom_<n>", words: ["<row>.<id>", ...], muscle, nickname?}`. They join the exercise list at start. UI data: not in the backup file yet. |
| `workout_filter_v1`, `workout_variants_v1`, `workout_card_v1` | UI state of the workout (D75, D76): the last filter, the exercises picked per card, the card picked. Not in the backup. |
| `recap_seen_v1` | The date of the last recap card shown (D97). Not in the backup. |
| `old_exercises_v0_backup` | Written once by §5.6: the old `sessions_v3` text. |
| `gear_v1`, `chaos`, `cel`, `sound` | **Removed** (D38–D41). The app deletes these keys on every start. |
| `class_ids_v0_backup` | Written once by the class id migration (§5.2): the old `profile_v1` and `sessions_v3` text. |
| `area_ids_v0_backup` | Written once by the area id migration (§5.3): the old `profile_v1` and `sessions_v3` text. |
| `streak_xp_frozen_v1` | `true` once the old streak XP is saved as XP events (§5.4). |

Changes with D150: see section 7. (`sessions_v3` becomes `sessions_v4`; this table also misses keys the code has, see 7.1.)

Removed key: `achievements_v1` (map achievement id → unlock time). The app deletes it on start (D35, §5.4).

**Calculated, never saved:** total XP (sum of XP_EVENT), level (from the level curve), set totals.
The `sets` and `day` XP events are calculated from the sessions. Only `legacy`, `streak` and `achievement` events are saved.
This keeps the numbers consistent: change a rule, and the values update.

### Example session

```json
"2026-11-21": {
  "classId": "paladin", "difficultyId": "pain", "areaId": "gainsgard",
  "firstMarkAt": "2026-11-21T18:02:11", "lastMarkAt": "2026-11-21T19:01:40",
  "legacy": false,
  "exercises": [
    {"exerciseId": "Barbell_Squat", "sets": 5},
    {"exerciseId": "Dips_-_Triceps_Version", "sets": 3}
  ]
}
```

Changes with D150: see section 7.

## 5. Migrations

### 5.1 From the old app

On the first launch of the new version, one time:

1. **Save a backup file first** (the old format, all keys). If that fails, stop and keep the old data.
2. Turn each old session in `sessions_v2` into a SESSION with `legacy: true`, keyed by its date. Two old sessions on one date become one. Old rest-day sessions are dropped.
3. Add one XP_EVENT per legacy session (`source: legacy`; the amount comes from the rules table).
4. Delete the old keys: `sessions_v2`, `logs_v2`, `swaps_v2`, `snooze2_*`, `session_started_ms`.
5. Set `profile_v1.schemaVersion = 1`. Then run the initial setup (character, class, difficulty, area).

### 5.2 Class ids (D31, 22 Nov 2026)

The first app build used the class ids `speedy`, `rogue`, `warrior` and `mage`. D31 replaces them with the design ids.

| Old id | New id |
|---|---|
| `speedy` | `scrapper` |
| `rogue` | `bruiser` |
| `warrior` | `paladin` |
| `mage` | `cablemancer` |

1. On load, the app maps old ids in `profile_v1` and `sessions_v3` to the new ids. Exercise ids change too: `warrior.squat` becomes `paladin.squat`.
2. If the saved text still has an old id, the app first copies the old text to `class_ids_v0_backup` (only if that key does not exist yet).
3. Then it saves `profile_v1` and `sessions_v3` again with the new ids. This runs one time: after it, no old id is left.
4. A restored backup file goes through the same steps.

### 5.3 Area ids (D36, 22 Nov 2026)

The first app build used the area ids `beach`, `castle` and `summit`. D36 replaces them with the design ids.
`rustbelt` and `arcade` do not change.

| Old id | New id |
|---|---|
| `beach` | `riptide` |
| `castle` | `gainsgard` |
| `summit` | `frostbite` |

1. On load, the app maps old `areaId` values in `profile_v1` and `sessions_v3` to the new ids.
2. If the saved text still has an old area id, the app first copies the old text to `area_ids_v0_backup` (only if that key does not exist yet).
3. Then it saves `profile_v1` and `sessions_v3` again with the new ids. This runs one time.
4. The class id migration (§5.2) runs in the same step. Each one writes its own backup key.
5. A restored backup file goes through the same steps.
6. The area id is now also the art id (folder in `assets/areas/`). There is no separate art id.

### 5.4 Streak XP and achievements (D34, D35, 22 Nov 2026)

D34 removes the streak and D35 removes the achievements. No one loses XP. On start:

1. **Streak freeze.** If `streak_xp_frozen_v1` is not `true`, the app works out the streak bonus of each session by the old rules.
   - A week (Monday to Sunday) with N training days is a streak week. N by difficulty: 2, 2, 2, 3, 3, 4.
   - A session gets +5% set XP per streak week in a row before its week, at most +25%, rounded set by set.
   - Legacy sessions and days with no sets get no bonus.
2. For each session with a bonus, the app saves one XP_EVENT: `source: streak`, `ref` = the session date, `at` = its last mark.
   It skips a date that already has a `streak` event.
3. Then it sets `streak_xp_frozen_v1` to `true`. New sessions get no streak XP.
4. **Achievements.** The app deletes the key `achievements_v1` on every start. The saved `achievement` XP events in `xp_events_v1` stay.

### 5.5 Backup files

> History. The app writes and reads only version 9 now: see §0. SAVE BACKUP and LOAD BACKUP are in the Menu.

SAVE BACKUP and LOAD BACKUP sit in the free tile space right of the last-session tile on the lifter profile
(placeholder look; design may restyle). LOAD asks first: the file replaces the data on the phone.

The backup file (version 7) holds the keys `profile_v1`, `body_history_v1`, `sessions_v3`, `xp_events_v1`, `favorites_v1`, `my_gear_v1` and `custom_exercises_v1` (the forged moves, D78; a file with none keeps the ones on the phone) (D89; version 6 has no `my_gear_v1`).
The one-time flag and backup keys are not in it. Forged moves (`forgedKey`) are not in it yet (D78, D83: open).

A file of version 3-7 with **no** `profile_v1` replaces only `sessions_v3` and `xp_events_v1`; the profile, body,
favorites and my gear on the phone stay. Its sessions with an empty class, mode or area take the current profile's.
`tools/import_original.mjs` writes such a file from an original-app backup (one time, for the owner;
`tools/original_import_map.md`).

| Version | What the app does on import |
|---|---|
| 7, 6 | Restores the keys. |
| 5 | Restores the keys. There are no favorites. Old exercise lists are dropped (§5.6). |
| 4 | Restores the keys and ignores `gear_v1` (D38). The old streak XP is already in `xp_events_v1`, so the app does not work it out again. |
| 3 | Restores the keys and ignores `achievements_v1` (its XP events stay) and `gear_v1`. The file has no saved streak XP, so the app works it out again (§5.4). |
| 2 (old app) | Runs the §5.1 migration: old workout days become legacy sessions with legacy XP. There is no profile, so the setup runs again. Legacy sessions get no streak XP. |

After each import, the class and area id migrations (§5.2, §5.3) and §5.6 run too.

Changes with D150: see section 7. (A new backup version 8. The code already writes more keys than this section says, see 7.1.)

### 5.6 Old exercise lists (D54, 22 Nov 2026)

Sessions from before D50 use the old class-pool ids (`paladin.squat`: they have a dot; the database
ids never do). On start, for each such session that is not legacy:

1. The app keeps a copy of the `sessions_v3` text in `old_exercises_v0_backup` (once).
2. It works out the session's XP by the old rules (target sets, ×1.5 over the target up to 2× the
   target, criticals) plus the first-set bonus, and saves one XP_EVENT: `source: workout`,
   `ref` = the date. It skips a date that already has one.
3. It saves the session as `legacy: true` with no exercises. It keeps the class, difficulty, area
   and times. A session with no sets is deleted.

History shows these days in the main list as OLD EXERCISE LIST. The streak freeze (§5.4) runs first.

## 6. Open items

1. ~~Streak unit~~: the streak is removed (D34).
2. **Progress:** how to measure it. The schema keeps the sets per exercise per day, so many rules are possible later.
3. **Rules table:** draft in [rules.md](rules.md). Add to this schema: weekly bounties, bounty board, rebirth count. (Embers went with the streak, D34.)
4. **Lists from the design team:** final class names, items (D27). Exercises: free-exercise-db (D50). No achievements list (D35). Areas and the 6 difficulty modes are in the app (D28, D36).

## 7. Workout sessions that are not tied to the day (the design of 1 Dec 2026)

> History. A workout is a session in the app now, in a smaller form: see §0. Where this section says "not built", it means on 1 Dec 2026.

Status: a design for the build of work items 5, 8, 12, 14, 15, 21, 22 and 23 (`screenmap/flowchart.md`, "The workout state model").
It follows D150 to D162 (old decision log: `git show 35f1695a:docs/decisions.md`). Nothing here is in the code yet.
The section is in two kinds of text:

- **Verified:** read in the code on 1 Dec 2026 (branch `flow-handoff`). Each line has its file and line number.
- **Proposed:** the new design, not built yet. What the user sees in it comes from the owner's decisions D143 to D162. How the data is stored is the builder's work; the tests of 7.8 prove it.

Words used here:

- **Session:** one workout. It starts with START WORKOUT and ends with FINISH or CANCEL (D150).
- **Open session:** the session that is running now. There is at most one.
- **Picked moves:** moves the user chose on HOME before START WORKOUT (D152). No session is open.
- **Computed:** worked out from the saved sets every time; not saved.

### 7.1 As it is now (verified)

**Storage keys that hold the workout.** All are JSON text in `shared_preferences`.

| Key | Shape | Where in the code |
|---|---|---|
| `sessions_v3` | Map: date `yyyy-MM-dd` → session. One entry per calendar day. | `lib/store.dart:32`; read in `_load` (`store.dart:237-243`); written by `_saveSessions` (`store.dart:298-301`) |
| `today_v2` | `{"date": "yyyy-MM-dd", "exercises": [ids]}`: the cards of Today. Another date means "empty". | `store.dart:737`; read `_loadToday` (`store.dart:744-758`); written `_saveToday` (`store.dart:861-867`) |
| `today_v1` | The older Today (card keys). Read once, then deleted. | `store.dart:740`, `_migrateToday` (`store.dart:763-794`) |
| `ended_today_v1` | `{"date", "ids": [ids]}`: the moves of workouts finished today (D140). | `store.dart:813-831`; written by `endWorkout` (`store.dart:836-846`) |
| `quest_days_v1` | Map: date → plan day id. Which plan day was started on which date. | `store.dart:1071`; written by `acceptQuest` (`store.dart:1233`) and `saveTodayAsDay` (`store.dart:1303`) |
| `quest_done_v1` | List of dates whose workout was marked done (FINISH). | `store.dart:1310-1342` |
| `xp_events_v1` | List of saved XP events (`legacy`, `streak`, `achievement`, `workout`). | `store.dart:33`, `_saveEvents` (`store.dart:302`) |
| `workout_card_v1` | The card the carousel shows (an exercise id). | `store.dart:531-539` |
| `recap_seen_v1` | The date of the last recap card shown (D97). | `store.dart:1802-1804` |
| `plan_v1`, `plan_asked_v1` | The plan and "the plan question was answered". | `store.dart:1065-1068` |

**The session record** (`lib/game/model.dart:273-360`): `classId`, `difficultyId`, `areaId`, `firstMarkAt`, `lastMarkAt`, `legacy`, `exercises`.
The date is not inside the record; it is the map key (`Session.fromJson(date, j)`, `model.dart:347`).
Each exercise (`model.dart:221-271`) has `exerciseId`, `sets` (a count), `log` (weight and reps per set), `score`, `loaded`.
A set has no time and no XP of its own. A session only holds exercises with sets.

**How the app decides "the workout is started".** Today with at least one card = started.

- `workout.dart:375`: `empty = todayIds.isEmpty`. Empty shows HOME (the day cards, `workout.dart:380-387`); not empty shows the workout.
- `todayIds` (`store.dart:801-809`) = the saved Today list when its date is today, plus every exercise with sets today that FINISH did not end.
- FINISH shows only when today's session has a set (`workout.dart:522`). There is no CANCEL.
- FINISH (`main.dart:498-528`) marks the date in `quest_done_v1` (`completeQuest`, `store.dart:1338-1342`), then `endWorkout` (`store.dart:836-846`) empties Today and writes the ended moves to `ended_today_v1`. The sets stay in the date's session.
- The WORKOUT DONE tag is `QuestDoneButton(done: questDoneToday)` (`workout.dart:573`, `quest_done.dart:59-62`).
- After LET'S GO!!!, `_finishSetup` (`main.dart:392-413`) calls `seedStarterToday` (`store.dart:956-966`). It puts the first plan day in Today with `acceptQuest`, so the workout is started at once. This is the cause of item 5 (verified).
- CHALK and ADD TO TODAY call `addToToday` / `_addToToday` (`store.dart:853-910`). A card in Today = started. This is the cause of item 12 (verified).

**How XP and the level are stored.**

- Set XP and the +50 bonus are **computed, not saved**. `xpEvents` (`store.dart:1589-1602`) makes one `sets` event and one `day` event (+50) per session with sets, with `ref` = the date.
- `_setsXp` (`store.dart:1572-1584`) counts set numbers per move (the card, D55) inside one session. Set 11 and later of a move give 0 (`rules.dart:40`, `rules.dart:76`).
- The critical roll is seeded by the date, the move key and the set number: `isCritical(s.date, g, k)` (`store.dart:1580`, `rules.dart:54-61`).
- Only `legacy`, `streak`, `achievement` and `workout` events are saved (`xp_events_v1`). Their `ref` is the session date (`model.dart:372`).
- `totalXp` is the sum (`store.dart:1604`). The level is `levelFor(totalXp)` (`rules.dart:106-114`). **The level is never saved.** So a deleted set already takes its XP and can lower the level (as `removeFromToday` does now, `store.dart:887-889`).
- The LEVEL UP card shows when the level after a set is higher than before (`main.dart:430-437`). Nothing shows when it goes down.
- A saved mark colour (ink) stays when the level drops (`store.dart:422-430`).

**Every place where the calendar date keys or splits data:**

1. `sessions_v3` is keyed by the date (`store.dart:298-299`).
2. `_edit` writes every set into the session of `_today` and makes it when missing (`store.dart:1387-1399`). This is "one session per day".
3. `todaySession`, `setsToday`, `groupSetsToday`, `setLogs`, `_logPadded` read `_sessions[_today]` (`store.dart:1373-1385`, `1458-1463`).
4. `today_v2` and `ended_today_v1` are only valid on their own date (`store.dart:802`, `818`). A new day empties Today, so a workout over midnight ends by itself. The resume hook re-builds for "a new day" (`main.dart:104`).
5. `quest_days_v1` and `quest_done_v1` are keyed by the date. `nextPlanDay` reads them with the sessions of the same date (`store.dart:1166-1187`). `questToday` reads `_questDays[_today]` (`store.dart:1202-1205`).
6. `pastDays` (days before today) and `dayMoves(date)` feed COPY A PAST DAY and LAST TIME AGAIN (`store.dart:1033-1059`, `1270-1277`).
7. `lastSetLog`, `lastDaySets`, `lastDaysSets` read days before today only (`store.dart:1467-1519`; the filter is `d.compareTo(_today) < 0`, `store.dart:1470`, `1502`). A workout finished earlier today is not "last time".
8. The critical seed uses the date (`store.dart:1580`, `1642`, `1662`, `main.dart:485`).
9. `xpOfSession` and the D54 check match saved events by `ref == s.date` (`store.dart:1592-1617`, `1665`).
10. `setProfile` changes or removes today's session when the class, mode or area changes (`store.dart:406-418`).
11. `sideQuest` compares session dates (`store.dart:1241-1256`).
12. `recapSession` and `recap_seen_v1` work by the date (`store.dart:1808-1815`, `main.dart:477`).
13. PAST SESSIONS: `history` sorts by date (`store.dart:1369-1370`). The row key is `session-row-<date>` (`profile.dart:83`). The row and the tile print the date (`profile.dart:61-62`, `230`; `play.dart:63`). Today's session is shown live with "TODAY ·".
14. `meltForged` and `allSets` walk all date sessions (`store.dart:650-677`). They do not depend on the date as such.

**Why the move card shows no history (item 14, verified).** The store still has `lastDaysSets` (`store.dart:1501-1519`) and a test (`test/today_card_test.dart:76`). No view calls it. Commit `0a275b3` ("Today card: no past days on the card") took the lines off the card. Commit `da36b64` had added them.

**Why old cards stay after LOAD BACKUP (item 21, verified).** `importBackup` (`store.dart:1715-1789`) writes only the backup's keys (`store.dart:1767-1780`). It never clears `today_v2`, `ended_today_v1` or `workout_card_v1`. Then `_load` reads the old Today again (`store.dart:290`, `744`).

**Where the code and this file disagree (verified):**

- §4 and §5.5 say forged moves are "not in the backup file yet". The code writes them, and also `made_variants_v1`, `plan_v1`, `quest_days_v1`, `quest_done_v1` and `plan_asked_v1` (`store.dart:1683-1701`). The version is still 7 (`store.dart:1675`).
- §4 misses these keys: `today_v2`, `ended_today_v1`, `plan_v1`, `plan_asked_v1`, `quest_days_v1`, `quest_done_v1`, `made_variants_v1`, `chalk_folds_v1`, `chalk_hidden_moves_v1`.
- §4 says only `legacy`, `streak` and `achievement` events are saved. `workout` events (D54) are saved too (`store.dart:166-171`).
- §1 says "the first 10 sets of one exercise a day". The code counts per move (all variations of a move share the cap, D55; `store.dart:1577-1580`). `rules.dart:53` says the critical seed uses the exercise id; the code passes the move key (`store.dart:1580`).
- "One session per calendar day" is already bent by D140: after FINISH, a second workout on the same day adds its sets to the same date record (`store.dart:1395`). The two workouts share one +50 and one 10-set cap.

### 7.2 The new model (proposed)

**Since simplify ticket 02 (D422, 13 Dec 2026):** there is no START WORKOUT. The card on HOME is a draft workout in memory, and nothing is saved. The first LOG SET writes `open_session_v1` (`startedAt` = that set). UNDO of the only set deletes the key and the draft stays. The rows below that name START WORKOUT describe the state before that change.

**The one rule that says "started":** the key `open_session_v1` exists. STARTED = there is an open session. NOT STARTED = there is none.
Nothing else decides it: not Today, not the date, not the sets.

**New and changed keys:**

| Key | Shape | Why |
|---|---|---|
| `sessions_v4` | List of finished SESSION records, oldest start first | Replaces `sessions_v3`. A list, so a day can have many sessions. |
| `open_session_v1` | One SESSION record with `endedAt` missing, plus `moves`. Missing key = no open session. | The open workout. It is its own key, so CANCEL deletes one key and the past sessions never hold a half workout. Each set rewrites only this small value. |
| `picked_moves_v1` | `{"exercises": [ids]}`, no date | The picked moves on HOME (D152). They wait with no session and no date. |
| `sessions_by_day_v0_backup` | Written once by the migration (7.5) | The old text, as for the older migrations. |

Keys that go away after the migration: `sessions_v3`, `today_v2`, `ended_today_v1`, `quest_days_v1`, `quest_done_v1`.
Their meaning moves into the session record (see the fields). `recap_seen_v1` stays; it now holds a session id (7.4).

**A SESSION record** (finished or open):

| Field | Type | Why |
|---|---|---|
| `id` | string | Names the session for ever. XP events, the recap and the backup point to it. A new session: its start time, local, to the second (`2026-12-01T18:02:11`); if taken, add `#2`, `#3`. A migrated session: its old date (`2026-11-21`). The two forms never clash. |
| `day` | string `yyyy-MM-dd` | The start day. PAST SESSIONS lists the session under it (D150, Q38). Old sessions without times still have it. |
| `startedAt` | ISO time, or missing | When START WORKOUT was tapped. Migrated sessions: their `firstMarkAt`, or missing. |
| `endedAt` | ISO time, or missing | When FINISH was confirmed. Missing only on the open session. |
| `from` | object, or missing | What the session was started from: `{"kind": "plan", "planDayId": "d3"}`, `{"kind": "last", "sessionId": "..."}` or `{"kind": "picked"}`. CANCEL uses it to show the same card again (D151). NEXT UP, KEEP and SAVE AS use `planDayId` (it replaces `quest_days_v1`). Missing for old sessions with no plan day. |
| `classId`, `difficultyId`, `areaId` | string | As now. The XP rate uses the mode of the session. |
| `firstMarkAt`, `lastMarkAt` | ISO time, or missing | As now: first and last set. The duration and the old events use them. |
| `legacy` | bool | As now (old-app days). |
| `exercises` | list of SESSION_EXERCISE | As now: `exerciseId`, `sets`, `log`, `score`, `loaded`. Only moves with sets, in the order of the first set. |
| `moves` | list of exercise ids | **Open session only.** The cards of the workout, in order, also those with 0 sets. It replaces `today_v2` while STARTED. FINISH drops it: a past session keeps only `exercises`. |
| `setOrder` | list of exercise ids | **Open session only.** One id per set, in the order the sets were logged. UNDO (D155) removes the newest set, of any move: today the data does not know which move had the newest set. A set or UNDO adds or removes the last id. FINISH drops it. |

A set has no XP field. **XP stays computed from the sets** (7.3). This is why CANCEL can take back exactly the right XP: it deletes the sets, and the XP is gone with them.

Example of a finished session in `sessions_v4`:

```json
{"id": "2026-12-01T18:02:11", "day": "2026-12-01",
 "startedAt": "2026-12-01T18:02:11", "endedAt": "2026-12-01T19:01:40",
 "from": {"kind": "plan", "planDayId": "d2"},
 "classId": "paladin", "difficultyId": "pain", "areaId": "gainsgard",
 "firstMarkAt": "2026-12-01T18:03:02", "lastMarkAt": "2026-12-01T19:01:12",
 "legacy": false,
 "exercises": [{"exerciseId": "Barbell_Squat", "sets": 5, "score": 4, "loaded": true}]}
```

**What each action writes:**

| Action | State | What is written |
|---|---|---|
| LET'S GO!!! | → NOT STARTED | The plan only. No Today, no picked moves, no session (D147). `seedStarterToday` goes (item 5). |
| ADD EXERCISE, CHALK, ADD TO TODAY, DONE | NOT STARTED | The move joins `picked_moves_v1`. No session (D152). FORGE IT from HOME does the same. |
| START WORKOUT on a plan day | NOT STARTED → STARTED | A new `open_session_v1`: new `id`, `day` = today, `startedAt` = now, `from` = the plan day, `moves` = the day's template, no exercises, class, mode and area from the profile. Also after a workout finished today (D150). |
| START WORKOUT on the picked card | → STARTED | The same, with `moves` = the picked moves, `from.kind` = `picked`. `picked_moves_v1` stays (CANCEL shows it again). |
| START WORKOUT on LAST TIME AGAIN | → STARTED | The same, with `moves` = the moves with sets of that session, `from.kind` = `last`. |
| ADD EXERCISE in a workout | STARTED | The move joins `moves` of the open session. |
| Log a set, UNDO | STARTED | The open session's `exercises` and `setOrder` change (as `_edit` does now, but on the open session). `firstMarkAt` and `lastMarkAt` update. Nothing else is written. A tap with no open session does nothing. |
| Trash a move | STARTED | The move leaves `moves`, and its sets leave `exercises`. When `moves` is empty, the session ends like CANCEL with no confirm. |
| FINISH, yes, with sets | STARTED → NOT STARTED | `endedAt` = now. `moves` is dropped. The record is added to `sessions_v4`, **then** `open_session_v1` is deleted. `picked_moves_v1` is deleted (nothing is picked, D151). WORKOUT COMPLETE! and KEEP / SAVE run before the record is closed: they read `moves` and `from.planDayId`. |
| FINISH, yes, with 0 sets | STARTED → NOT STARTED | `open_session_v1` is deleted. Nothing is saved. As CANCEL (Q35). |
| CANCEL, yes | STARTED → NOT STARTED | `open_session_v1` is deleted. Its sets and their XP go with it. HOME shows the card of `from` (and the picked moves, still in `picked_moves_v1`). |
| Close the app, open it again (also on a later day) | STARTED | `open_session_v1` is read; the workout shows with its sets. The date ends nothing (Q37). |
| A session over midnight | STARTED | Nothing special. `day` stays the start day. Its sets keep counting in it. |
| PROFILE and back | both | Nothing is written (D161). |

Order of writes on FINISH: first `sessions_v4`, then delete `open_session_v1`. If the app dies between the two, the start finds an open session whose `id` is already in `sessions_v4`. It then deletes the open key. No set is lost and none counts twice.

`setProfile` (`store.dart:406-418`) changes the open session, not "today's": with 0 sets it takes the new class, mode and area; with sets only the new area (D64). It never deletes the open session. With no open session it writes nothing.

`todayIds` (the cards) becomes: the open session's `moves` when STARTED; nothing when NOT STARTED. The picked card reads `picked_moves_v1`.

### 7.3 XP and the level (proposed)

**XP stays computed** (as now, 7.1). No set XP is ever saved. So CANCEL needs no XP bookkeeping: the sets are deleted and the XP they gave is gone at the next sum.

- `xpEvents` walks the finished sessions **and** the open session. Each session with sets gives one `sets` event and one +50 event, with `ref` = the session `id`. The +50 is per session now (D160). Rename the source `day` to `session` (it is never saved, so the rename is free).
- `_setsXp` already counts per session object (`store.dart:1574`). With one record per workout, "0 XP from set 11 of one move inside one session" (D160) follows with no new code. The count stays per move (D55).
- The critical seed becomes the session `id`: `isCritical(s.id, g, k)`. A migrated session has `id` = its old date, so its rolls and its XP do not change. Two sessions on one day get different rolls.
- Saved events (`legacy`, `streak`, `achievement`, `workout`) keep their `ref` = date. That date is the `id` of the migrated session, so `xpOfSession` still finds them by `ref == s.id`. The D54 "already has its first-set bonus" check also matches by `id`.
- The burst helpers (`xpToday`, `groupXpToday`, `lastSetCritical`, `lastSetReward`, `store.dart:1620-1667`) read the open session instead of `todaySession`. `firstOfDay` becomes "the first set of this session".

**The level going down.** The level is `levelFor(totalXp)` and is never saved (verified). After CANCEL the sum is lower, and every place that shows the level shows the lower one at the next build. Nothing to store. A saved ink stays (`store.dart:422-430`, verified). There is no LEVEL DOWN card (see 7.9).

**Changes in `lib/game/rules.dart`:**

- `xpFirstSetOfDay` (line 43) → `xpFirstSetOfSession`, still 50.
- `isCritical(String date, ...)` (line 54): rename the first parameter to `seed`. The formula stays.
- The comments at lines 38, 73 and the block "THE SESSION RULE" (lines 118-125) say "a day". Rewrite them to D150: a session is a workout, it ends only with FINISH or CANCEL, the date does not end it.
- `docs/rules.md` §1 changes the same way (another agent, D160).

**XP that old sessions earned under the old rules.** A migrated session is one old date, with all its sets. Its sets, its cap, its +50 and its crit seed stay the same. So **the total XP right after the migration is the same as right before**. This must be tested (7.8). Two workouts done on one day before the upgrade (D140) stay one session, with one +50.

### 7.4 What the history reads (proposed)

**The move card (item 14, D159).** It reads the finished sessions in `sessions_v4`, newest `endedAt` (else `day`) first. Not the open session. Not legacy sessions (they have no exercises).
For a move it takes the newest session that has sets of it (the variation first; with none, another variation of the move, as `lastDaysSets(sameMove: true)` does now).
It shows that session's `day` as the date, and from its exercise entry the sets and each set's `log` (kg × reps).
A workout finished earlier today counts (today the filter `d < today` hides it, `store.dart:1470`, `1502`). The carried values of a new set (`_defaultLog`, `lastSetLog`, D84) use the same source.
The view to build: put the lines back on the card (they were removed in commit `0a275b3`). No second history view.

**PAST SESSIONS (D150).** One row per finished session, plus the legacy sessions. Sorted newest first by `day`, then by `startedAt`.
Each row shows its `day` (and "TODAY ·" when `day` is today), its moves and sets, and its XP (`xpOfSession`).
The row key becomes `session-row-<id>`. SESSION DETAIL opens a session by `id`, not by date. The tile (`SessionTile`) shows the newest one.
The open session is not a past session; it does not show in the list (see 7.9).

**Other readers:**

- NEXT UP (`nextPlanDay`): the plan day after the `from.planDayId` of the newest finished session with sets. The open session does not count. `quest_days_v1` and `quest_done_v1` are no longer needed.
- KEEP / SAVE AS after FINISH: compare the open session's `moves` with the template of `from.planDayId`. SAVE AS sets `from.planDayId` of that session to the new day.
- LAST TIME AGAIN: the newest finished session with moves.
- The recap card (D97): the newest finished session with sets whose `day` is before today and whose `id` is not `recap_seen_v1`. Old values of `recap_seen_v1` are dates, which are the ids of migrated sessions, so they still match.
- `sideQuest`, the first-workout tip, `meltForged`, `allSets`: walk `sessions_v4` (and the open session for `meltForged`).

### 7.5 Migration from `sessions_v3` (proposed)

It runs on start, in the `LogStore` constructor, **after** `_migrateIds`, `_freezeStreakXp` and `_freezeOldWorkouts` (`store.dart:23-27`). Those three work on the date map and stay as they are.
It also runs at the end of `importBackup` for an old backup (7.6).

The run is guarded by "`sessions_v3` exists". `sessions_v4` is the marker that it is done.

1. **Backup first.** If `sessions_by_day_v0_backup` does not exist, write to it, as one JSON text: `{"sessions_v3": <text>, "today_v2": <text>, "ended_today_v1": <text>, "quest_days_v1": <text>, "quest_done_v1": <text>}` (the raw texts; a missing key is `null`). This is the same pattern as `class_ids_v0_backup` (§5.2). It is never written twice.
2. **Read** the date map as `_load` does now (the ids already mapped by §5.2, §5.3 and D90).
3. **Find the open workout of today.** Today's list = what `todayIds` gives now (`store.dart:801-809`): `today_v2` if its date is today, plus today's moves with sets that are not in `ended_today_v1`.
   The user is in a workout when that list is not empty (the old rule).
4. **One session per date entry.** For each date: `id` = the date, `day` = the date, `startedAt` = `firstMarkAt`, `endedAt` = `lastMarkAt` (else `firstMarkAt`, else `<date>T23:59:59`), `from` = `{"kind": "plan", "planDayId": quest_days_v1[date]}` when there is one. The other fields are copied.
   A non-legacy entry with 0 sets is dropped, unless a saved XP event has its date as `ref` (then it is kept, so no XP is lost).
5. **Today at the moment of the upgrade:**
   - Today's list is not empty and today's entry has at least one set: today's entry becomes the **open session**. `id` = the date (so its XP and crits stay the same), no `endedAt`, `setOrder` = each move's ids in the order of `exercises` (the true order is not known). The user sees the same workout, with its sets.
     - No workout was finished earlier today (`ended_today_v1` holds nothing for today): `moves` = today's list.
     - A workout was finished earlier today and another one runs (the owner, Q43, 1 Dec 2026): the second workout stays open and holds **all** the sets of that day. `moves` = the moves of `ended_today_v1` that have sets, then today's list, with no move twice. Old sets cannot be split by workout, because a set has no time. The day keeps one +50 and one count to set 10, as before the upgrade, so the total XP does not change.
   - Today's list is not empty, but today has no set: no session is open. Today's list becomes `picked_moves_v1`, unless it is exactly the template of `quest_days_v1[today]` (then nothing is picked; HOME shows that plan day as NEXT UP).
   - Today's list is empty and a workout was finished earlier today: today's entry stays a finished session.
   - Today's list is empty: no open session, nothing picked.
6. **Write** `open_session_v1` and `picked_moves_v1` (when step 5 made them), **then** `sessions_v4`.
7. **Delete** `sessions_v3`, `today_v2`, `ended_today_v1`, `quest_days_v1`, `quest_done_v1`.

**Safe to run twice.** Every step depends only on the old keys and today's date, so a second run writes the same values.
If the app dies before step 6 ends, `sessions_v3` is still there, and the next start does it all again with the same result.
If it dies in step 7, `sessions_v4` exists: the next start skips steps 2 to 6 and only deletes the old keys that are left. It never writes over a `sessions_v4` that exists.

**Old sessions keep their XP**: same sets, same seed (the date), same saved events (7.3).

### 7.6 The backup file (verified now, proposed new)

**Now (verified).** `backupJson` (`store.dart:1683-1701`) writes `{"app": "pumplex", "version": 7, ...}` with `profile_v1` (when set), `body_history_v1`, `sessions_v3` (the date map), `xp_events_v1`, `favorites_v1`, `my_gear_v1`, `custom_exercises_v1`, `made_variants_v1`, `plan_v1` (when set), `quest_days_v1`, `quest_done_v1`, and `plan_asked_v1` (when true).
`importBackup` (`store.dart:1715-1789`) and `_loadBackup` (`main.dart:201`) accept versions 2 to 7. There is no Today in the file.

**New: version 8.** The same keys, except:

- `sessions_v4` (the list) in place of `sessions_v3`.
- `open_session_v1` when a session is open. `picked_moves_v1` when moves are picked.
- No `quest_days_v1` and no `quest_done_v1` (their meaning is in the sessions).

**LOAD BACKUP reads both:**

- First, for every version: delete the workout state on the phone: `today_v2`, `ended_today_v1`, `open_session_v1`, `picked_moves_v1`, `workout_card_v1`. Clear the CHALK preview, the swap target and the coming-set values in memory. This is D157 (item 21): no card from before the load stays.
- Version 8: write `sessions_v4`, and `open_session_v1` / `picked_moves_v1` when the file has them. The app is STARTED only when the file holds an open session.
- Versions 2 to 7: write `sessions_v3` (and `quest_days_v1`, `quest_done_v1` when present) as now, and delete `sessions_v4`. Then the old steps run (§5.2 to §5.6), then the migration of 7.5. The file has no Today, so no session is open and nothing is picked. The key `sessions_by_day_v0_backup` is not written again (the user still has the file).
- A file with no profile (version 3 to 7, `backupKeepsProfile`) replaces the sessions and XP as now; it also clears the workout state as above.
- Add 8 to both version lists (`store.dart:1717`, `main.dart:201`) and set `backupVersion = 8` (`store.dart:1675`).

An older app cannot read a version 8 file (it says "not a backup"). That is acceptable: the app only moves forward.

### 7.7 Work item → what it needs from this design

| Item | What it needs |
|---|---|
| 5 (no workout after LET'S GO!!!) | 7.2: "started" = `open_session_v1` exists. Remove the `seedStarterToday` call in `_finishSetup` (`main.dart:403`). |
| 8 (CANCEL and FINISH, always, with a confirm) | 7.2: the FINISH and CANCEL rows, the write order, `from`. 7.3: XP and the level follow by themselves. |
| 12 (moves from HOME do not start) | 7.2: `picked_moves_v1`; CHALK in NOT STARTED adds there; START WORKOUT on the picked card. |
| 14 (the move card shows the last date) | 7.4: the finished sessions, newest first, `day` + `log`; put the removed lines back. |
| 15 (a workout is a session) | All of 7.2, 7.3, 7.5 and 7.6: `sessions_v4`, ids, the migration, the backup version 8. |
| 21 (LOAD BACKUP leaves no old cards) | 7.6: clear the workout state on every load. |
| 22 (the UNDO chip stays) | 7.2: `setOrder` of the open session. UNDO removes the set of its last id. It survives a restart. |
| 23 (no WORKOUT DONE tag) | 7.2: after FINISH there is no open session, so HOME shows. `quest_done_v1` and `questDoneToday` go. |

Build 5, 8, 12, 15, 21 and 23 together: they share one state.

### 7.8 Risks and things to test

1. **Data loss in the migration.** Test: an install with legacy days, D54 days, normal days, days with logs, a day with 0 sets. After the upgrade: the same number of past sessions with sets, the same sets and logs, and `sessions_by_day_v0_backup` holds the old text.
2. **The total XP and the level do not change at the upgrade.** Test: `totalXp` before = after, on the same data. Include crits, a D54 day, a legacy day and a day with two workouts (D140).
3. **An open workout during the upgrade.** Test the cases of step 5: in a workout with sets (it stays open with its sets), a workout finished earlier today plus a running one (one open session with all the sets of the day, Q43), a workout finished earlier today and nothing running (a finished session), and a Today with cards and no sets (picked, or nothing when it is the plan day).
4. **The migration runs twice.** Test: run it, run it again: the same keys and values. Test a stop after step 6 and in step 7.
5. **The level goes down.** Test: log sets to a level up, CANCEL: the level is back where it was; no card shows; the ink stays. Log again: the LEVEL UP card shows again (7.9).
6. **CANCEL removes exactly its sets.** Test: finish a workout, start a new one the same day, log sets, CANCEL: the first workout and its XP stay.
7. **The 10-set cap and the +50 per session (D160).** Test: two sessions on one day each get +50 and each count to set 10 per move.
8. **A session over midnight.** Test with a fake clock: start at 23:50, log after 00:10, restart the app on the next day: still open; after FINISH it shows under the start day.
9. **The app dies between "add to `sessions_v4`" and "delete the open key".** Test: the next start drops the open key; the sets count once.
10. **A backup made by an old version (2 to 7).** Test: it loads; its sessions become `sessions_v4`; no session is open; no old card stays.
11. **A version 8 backup with an open session.** Test: it loads STARTED with its sets.
12. **Keys and tests that use the date.** Widget tests find rows by `session-row-<date>`. Migrated ids are dates, so old tests keep working; new sessions need the new key.
13. **Old helpers left behind.** `todaySession`, `_today` reads, `pastDays`, `copyDay`, `questDays`: each one must move to the open session or the finished sessions. A left-over one brings the date rule back.

### 7.9 Points the owner settled (1 Dec 2026)

The design had four open points. The owner answered them in the answer page (Q40 to Q43, `screenmap/check-results.md` section 16). No point is open.

1. **The open session in PAST SESSIONS** (Q40): it is not listed. PAST SESSIONS shows only finished workouts; the running one shows after FINISH. Now today's session shows there live, with "TODAY ·".
2. **LEVEL UP again after CANCEL** (Q41): yes. A level lost by CANCEL and earned again shows the LEVEL UP card again. There is no LEVEL DOWN card.
3. **The recap card (D97) with several sessions a day** (Q42): one card, for the newest finished session started before today.
4. **Upgrade while a workout was finished earlier today and another one runs** (Q43): the second workout stays open, with all the sets of that day in it (7.5, step 5). This is not the default the design had first.
