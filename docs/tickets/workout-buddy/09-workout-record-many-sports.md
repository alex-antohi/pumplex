---
title: The workout record for many sports
labels: [wayfinder:grilling]
status: closed
assignee: wb-09
parent: MAP.md
blocked_by:
  - 06-time-sport-active-workout.md
  - 07-climbing-active-workout.md
---

# The workout record for many sports

## Question

What does one saved workout hold now that it can be any sport: the sport, a guest-sport flag, and each sport's measures? How does the history show mixed sports? Base it on `docs/data-schema.md`; no migration of old players is needed (there are none). Include a `source` field (`manual` / `health_connect`) and distance in metres, so a later Health Connect import fits (see the Health Connect ticket).

## Resolution (13 Dec 2026)

Owner answers, two grilling rounds, all recommendations accepted. Decisions D304–D313.

- Record: one list, one record per workout, one sport each (D304). Time sport fields (D305), climb rows (D306), no guest mark (D307).
- Save and XP: climbing with no send is saved and gets +50 (D308). Daily limits count by the start day and are frozen at FINISH (D310).
- History: one mixed list (D309), detail per sport (D311), "last time" per sport (D312), profile tile (D313).

Notes for the spec (not owner questions):

- `docs/data-schema.md` is stale: its section 7 (`sessions_v4`, `open_session_v1`) is built. Update it with the fields here.
- A record with no `sport` reads as lifting. `classId` is written only for lifting. The backup version goes from 8 to 9.
- New records also keep the UTC offset of their local times, and a nullable `externalId` beside `source`, for a later import.
- A climb row also keeps the rank, the time and the critical roll (ticket 07). The roll is seeded by workout id, kind and row position, then saved, so UNDO and log again cannot reroll it.
- The counted minutes or climbs of D310 are saved on the record; XP stays computed from the record. The 90 minutes are one limit for all time sports, in start order. D310 replaces the "by each row's time" note of ticket 07.
- The open workout also keeps the timer state (the 4-hour pause of D264 is applied on restore), the rounds, the open climb of each kind and the last kind (D276). Only one workout is open at a time.
- `trained`, XP and FINISH today skip a record with 0 sets (`lib/game/model.dart`, `lib/store.dart`): each sport needs its own "has something" rule. The 1-minute rule reads the corrected time, so the correction stops at 1 minute.
- Readers that are for lifting only (next plan day, LAST TIME AGAIN, KEEP / SAVE, set history) filter on the sport.
- Note for the multiplayer spec (phase 2, `docs/tickets/multiplayer/` on `wayfinder/multiplayer`): the record saves only `shared: true`, set when the phone saw the partner join and the player logged something (D291). The history shows no partner name. The once-a-day +25 freezes like D310.
