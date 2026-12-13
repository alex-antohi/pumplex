# 07 TIP cues per pattern

Status: done (12 Dec 2026, branch lifting-buddy-07); the owner reviews the cue texts. Needs owner: answered (draft and build; the owner reviews the texts after). Spec rule 5. D234.

## What

- About 20 short cues: 1–3 per movement pattern of D69 (horizontal push, vertical push, horizontal pull, vertical pull, squat, hinge, curl, …). Plain coach cues, no jokes.
- i18n keys `buddy.tip.<pattern>.<n>` in en and ro.
- TIP shows the next cue of the card's pattern in the bubble; it cycles.
- Draft the list in this ticket for the owner first; build after approval.

## Done when

- Unit test: every pattern used by a card has at least one cue.
- Widget test: TIP puts a cue in the bubble; a second TIP shows the next one.

## Cues for review (en, ro)

Keys: `buddy.tip.<pattern>.<n>`. TIP steps through the cues of the card's pattern, then the `any` cue, then starts again. A card with no pattern gets the `any` cue only.

| Pattern | # | English | Romanian |
|---|---|---|---|
| hpush | 1 | Shoulder blades back and down. Keep them there. | Omoplații trași înapoi și în jos. Ține-i acolo. |
| hpush | 2 | Lower with control. Elbows about 45 degrees from your sides. | Coboară controlat. Coatele la cam 45 de grade de corp. |
| vpush | 1 | Brace and squeeze your glutes. Do not lean back. | Abdomenul strâns, fesierii strânși. Nu te lăsa pe spate. |
| vpush | 2 | Press straight up. Head through at the top. | Împinge drept în sus. Capul trece printre brațe sus. |
| hpull | 1 | Pull with your elbows. Squeeze your shoulder blades. | Trage din coate. Strânge omoplații. |
| hpull | 2 | Keep your back flat. No jerking. | Spatele drept. Fără smucituri. |
| vpull | 1 | Start from a full hang. Pull your elbows down. | Pornește din brațe întinse. Trage coatele în jos. |
| vpull | 2 | Chest up. Lower all the way, slowly. | Pieptul sus. Coboară până jos, încet. |
| squat | 1 | Brace first. Knees follow your toes. | Strânge abdomenul întâi. Genunchii merg pe direcția vârfurilor. |
| squat | 2 | Whole foot on the floor. Go as deep as good form allows. | Toată talpa pe sol. Coboară cât îți permite forma bună. |
| hinge | 1 | Push your hips back. Keep your back flat. | Împinge șoldurile înapoi. Spatele drept. |
| hinge | 2 | Keep the weight close to your legs. | Ține greutatea aproape de picioare. |
| single | 1 | Front knee over the foot. Hips square. | Genunchiul din față deasupra labei. Șoldurile drepte. |
| calves | 1 | Full stretch at the bottom. Pause at the top. | Întindere completă jos. Pauză sus. |
| biceps | 1 | Elbows still at your sides. No swing. | Coatele nemișcate lângă corp. Fără balans. |
| triceps | 1 | Keep your elbows still. Straighten your arms with control. | Coatele nemișcate. Întinde brațele controlat. |
| rear | 1 | Lead with your elbows. Light weight, slow reps. | Conduce cu coatele. Greutate mică, repetări lente. |
| flex | 1 | Curl your ribs toward your hips. Breathe out at the top. | Adu coastele spre șolduri. Expiră sus. |
| antiext | 1 | Ribs down, glutes tight. Do not let your back sag. | Coastele jos, fesierii strânși. Nu lăsa spatele să cadă. |
| forearms | 1 | Full range at the wrist. Slow on the way down. | Mișcare completă din încheietură. Încet la coborâre. |
| abductor | 1 | Move slowly. Do not rock your body. | Mișcă-te încet. Nu balansa corpul. |
| adductor | 1 | Control the squeeze. Slow on the way out. | Strânge controlat. Încet la revenire. |
| fly | 1 | Soft bend in the elbows. Stop at a deep stretch, not at pain. | Coatele ușor îndoite. Oprește-te la întindere, nu la durere. |
| raise | 1 | Lift to shoulder height. Lead with your elbows. | Ridică până la umeri. Conduce cu coatele. |
| shrug | 1 | Straight up, straight down. No rolling. | Drept în sus, drept în jos. Fără rotiri. |
| hamcurl | 1 | Hips stay down. Lower slowly. | Șoldurile rămân jos. Coboară încet. |
| rotation | 1 | Turn from your trunk. Hips stay steady. | Rotește din trunchi. Șoldurile stau fixe. |
| plyo | 1 | Land soft and quiet. Knees over your toes. | Aterizează moale și fără zgomot. Genunchii peste vârfuri. |
| power | 1 | Drive with your legs first. Bar close to your body. | Împinge întâi din picioare. Bara aproape de corp. |
| carry | 1 | Stand tall. Short, steady steps. | Stai drept. Pași scurți și siguri. |
| cardio | 1 | A steady pace you can keep. Breathe. | Un ritm constant, pe care îl poți ține. Respiră. |
| any | 1 | Brace before each rep. Move with control. | Strânge abdomenul înainte de fiecare repetare. Mișcă-te controlat. |

## Notes (done)

- `lib/game/buddy.dart`: `BuddyEvent.tip`, `buddyTips` (cue count per pattern), `buddyTipKeys(pattern)`; `buddyLine(..., pattern, tipStep)` picks the cue.
- `lib/views/coach_bubble.dart`: `coachLineFor` passes the card's pattern (`e.exercise.pattern ?? e.card.pattern`) and the step.
- `lib/views/workout.dart`: `_tipStep` (the next cue per card, in memory for this screen) and `onTip` calls `_tell(e, BuddyEvent.tip)`. TIP logs nothing.
- Tests: `test/buddy_test.dart` (every pattern a card uses has cues in en and ro; no extra keys; the cycle), `test/dialogue_bar_test.dart` (TIP twice gives two cues; no set logged).
- Phone (OPPO LRV4L7TSW8T4BECU, test data): `docs/moodboard/lifting-buddy/app_t07_tip_phone.png`, from left: start; Dumbbell Shoulder Press (vpush) TIP 1 and TIP 2; Dumbbell Bicep Curl (biceps) TIP 1 and TIP 2 (the `any` cue). Each cue showed in full; nothing clipped.

## Choices (overnight; the owner may change them)

- 25 patterns are in the exercise list (`pattern` in exercises.json), more than the 13 slot patterns of D69. Each one gets a cue, so 32 cues in all, not about 20: 2 each for the six main patterns (hpush, vpush, hpull, vpull, squat, hinge), 1 for each other pattern, and 1 general cue (`any`).
- The `any` cue follows each pattern's cues, so a second TIP always shows a new line, also for a pattern with one cue.
- Cues are standard, safe form cues only (bracing, range, control). No numbers of load, no medical words, no jokes, no praise.
- The step is per card and lasts while the workout screen is open; it is not saved.

## Merge note

- `workout.dart`: three small hunks: the `_tipStep` field, two lines at the top of `_tell`, and `onTip` in the `DialogueBar(...)` call. Ticket 04 may also touch the `DialogueBar(...)` call (`onMore`): keep both.
- i18n: 32 `buddy.tip.*` lines in en.json and ro.json, just before `workout.firstTip`.
- Built on ticket 02 (`claude/compassionate-mendeleev-7f6c2b`); merge 02 first.

