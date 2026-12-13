---
title: Coach lines and tips for time sports
labels: [wayfinder:grilling]
status: closed
assignee: wb-06a
parent: MAP.md
blocked_by: []
---

# Coach lines and tips for time sports

## Question

What does the buddy say in running, walking, cycling and home cardio: at START WORKOUT, on PAUSE and RESUME, on ROUND DONE, for TIP and HISTORY, in the distance step, and when the player opens the app during a workout (D249, D264–D270)? Coach talk only (D231): short, about the workout, no jokes. Claude drafts the lines in en and ro, the owner approves them (as D234).

## Resolution (13 Dec 2026)

Owner accepted all 8 design points, then all the lines. Decisions D314–D320. The advisor (Fable) checked both rounds.

`{min}` and `{lastMin}` show as "25 min". `{rounds}` uses the one / few / other forms ("1 rundă", "2 runde", "20 de runde"). `{km}` uses the language's decimal mark. Button names in lines are placeholders.

### Button labels

| en | ro |
|---|---|
| PAUSE | PAUZĂ |
| RESUME | CONTINUĂ |
| ROUND DONE | +1 RUNDĂ |
| SKIP | SARI |

FINISH (GATA!), UNDO, TIP and HISTORY are the existing labels.

### Lines during the workout

| Moment | en | ro |
|---|---|---|
| START: run, walk | Clock is on. Hold PAUSE to stop it. | Cronometrul a pornit. Ține apăsat PAUZĂ ca să pui pauză. |
| START: cycling | Clock is on. Phone away, eyes on the road. | Cronometrul a pornit. Pune telefonul deoparte. Ochii la drum. |
| START: home cardio | Clock is on. Tap ROUND DONE after each round. | Cronometrul a pornit. Apasă +1 RUNDĂ după fiecare rundă. |
| Return | Clock is on. | Cronometrul merge. |
| Return, past last time | Past last time's {lastMin}. | Ai trecut de cele {lastMin} de data trecută. |
| PAUSE, or return while paused | Paused at {min}. Tap RESUME to go on. | Pauză la {min}. Apasă CONTINUĂ ca să continui. |
| PAUSE under 1 minute | Paused. Tap RESUME to go on. | Pauză. Apasă CONTINUĂ ca să continui. |
| RESUME | Clock is on again. | Cronometrul merge din nou. |
| 4-hour auto-pause | 4 hours. Clock paused. Tap RESUME or FINISH. | 4 ore. Cronometrul e pe pauză. Apasă GATA! sau CONTINUĂ. |
| ROUND DONE | Round {n} is done. | Runda {n}, făcută. |
| First round above last time | Round {n}. One more than last time. | Runda {n}. Una în plus față de data trecută. |
| UNDO | Round {n} taken back. | Runda {n} a fost anulată. |

### After FINISH, and HISTORY

| Moment | en | ro |
|---|---|---|
| End step: run, walk, cycling | How far? Check the minutes too. | Cât ai parcurs? Verifică și minutele. |
| End step: home cardio | Check the minutes. You can only take some off. | Verifică minutele. Poți doar să scazi din ele. |
| FINISH under 1 minute (confirm box) | UNDER 1 MINUTE. NOTHING IS SAVED. | SUB 1 MINUT. NU SE SALVEAZĂ NIMIC. |
| HISTORY: with distance | Last time: {min}, {km} km. | Data trecută: {min}, {km} km. |
| HISTORY: with rounds | Last time: {min}, {rounds}. | Data trecută: {min}, {rounds}. |
| HISTORY: distance skipped or 0 rounds | Last time: {min}. | Data trecută: {min}. |

EXIT uses the lifting confirm box (its title and buttons, no sets line). With no last time, HISTORY is hidden (D267).

### TIP cues

| Sport | en | ro |
|---|---|---|
| Run | Easy pace: you can still speak in full sentences. | Ritm ușor: încă poți vorbi în propoziții întregi. |
| Run | Short, light steps. Feet land under your hips. | Pași scurți și ușori. Talpa aterizează sub șolduri. |
| Run | Shoulders down, hands loose. | Umerii jos, mâinile relaxate. |
| Walk | Stand tall. Look ahead. | Stai drept. Privește înainte. |
| Walk | Swing your arms from the shoulders. | Balansează brațele din umeri. |
| Walk | Brisk pace: you can talk, but not sing. | Ritm alert: poți vorbi, dar nu și cânta. |
| Cycling | Elbows slightly bent, shoulders loose. | Coatele ușor îndoite, umerii relaxați. |
| Cycling | Shift to an easier gear before a hill. | Treci într-o viteză mai ușoară înainte de urcare. |
| Cycling | Easy gear, smooth pedalling. | Viteză ușoară, pedalare lină. |
| Home cardio | A steady pace you can keep. Breathe. (`buddy.tip.cardio.1`) | Un ritm constant, pe care îl poți ține. Respiră. |
| Home cardio | When you jump, land soft and quiet. | Când sari, aterizează moale și fără zgomot. |
| Home cardio | Slow down when your form breaks. | Încetinește când mișcarea nu mai e corectă. |

### For the build

- The lines are longer than most lifting lines. Check the bubble on the phone: the auto-pause line and the cycling and home cardio START lines in ro are the longest.
- No new ticket. Climbing coach lines stay under "Not yet specified".
