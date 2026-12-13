---
title: Active workout for running, walking, cycling and home cardio
labels: [wayfinder:prototype]
status: closed
assignee: wb-06
parent: MAP.md
blocked_by: []
---

# Active workout for running, walking, cycling and home cardio

## Question

What does the active workout show and do for the time sports (D246, D249): the timer, pause, rounds for home cardio, the distance typed at the end, the dialogue bar's buttons for these sports, the live screen for a quick look, and the summary after FINISH? The phone is in the pocket most of the time. No jokes or flavour lines (owner rule).

## Resolution (13 Dec 2026)

Mockup: `docs/moodboard/workout-buddy/06-time-sports/index.html`. Owner answers, all recommendations accepted. Decisions D264–D270.

- Screen: the lifting screen. Reused: `AreaScene`, `CoachBubble` (`lib/views/coach_bubble.dart`), `DialogueBar` (`lib/views/dialogue_bar.dart`, needs its labels and buttons as parameters), `WeightDials` (`lib/views/weight_dials.dart`, needs km steps), `IntroCard` (`lib/views/intro.dart`), the EXIT and FINISH signs.
- The card shows the clock. Start at START WORKOUT, pause by hold, resume by tap; after 4 hours it pauses itself.
- Home cardio: ROUND DONE, UNDO, small hold PAUSE.
- Bar: TIP, HISTORY. Each hides when it has nothing to say.
- Quick look: open the app. No notification.
- After FINISH: distance on the dials (SKIP allowed), minutes can only go down. Summary: time, km or rounds, XP. Under 1 minute: not saved.
- The buddy does the sport's move loop while the clock runs and the idle loop while paused (D247).
- For the build: a time workout has no sets, so the "0 sets is not saved" rule (`lib/store.dart`, `finishWorkout`) needs a time rule.

New ticket: [Coach lines and tips for time sports](06a-time-sport-coach-lines.md).
