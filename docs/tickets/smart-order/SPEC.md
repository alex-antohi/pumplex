# Smart order in ADD EXERCISE: spec

**Labels:** ready-for-agent
**Status:** written 26 Dec 2026. The owner asked for the spec; the details below are Claude's proposal, not yet read by the owner.
**Mockup:** docs/moodboard/smart-rows/smart-rows.html shows this order together with the smart rows.
**Not built yet.**

## Problem Statement

The auto-built plan is gone (owner, 26 Dec 2026). A new lifter starts on an empty DAY 1 and picks every
exercise. ADD EXERCISE always gives the same list: the class gear first, then the most common exercises.
It does not look at what the day has. The lifter gets no help with the question "what do I add next?"

## Solution

ADD EXERCISE puts up to 5 exercises at the top of the list: one for each movement that the day does not
have yet. They are the **lead cards**. All the other cards follow in the order of today. The lifter still
picks every exercise. There is no new screen, button, question, label or text.

| Class | The day has | Lead cards |
|---|---|---|
| Bruiser | Bench Press | Shoulder Press, Dip, Lateral Raise, Fly, Plank |
| Bruiser | Squat | Romanian Deadlift, Lunge, Calf Raise, Leg Curl, Crunch |
| Bruiser | Bench Press, Squat | Bent-Over Row, Romanian Deadlift, Shoulder Press, Pull-Up, Lunge |
| Scrapper | Bench Press card (push-up) | Dip, Plank, Crunch, Mountain Climber |
| Bruiser | nothing; another day has push, shoulder press, triceps and raise | Bent-Over Row, Pull-Up, Squat, Romanian Deadlift, Lunge |

These are results of a trial of the rule on the real exercise list, 26 Dec 2026.

## User Stories

1. As a new lifter, I want the empty DAY 1 to show the list of today, so that I start with the common exercises.
2. As a lifter with one push exercise in the day, I want other push movements at the top, so that I can finish a push day.
3. As a lifter with one leg exercise in the day, I want other leg movements at the top, so that I can finish a leg day.
4. As a lifter with push and legs in one day, I want pulls at the top, so that my full-body day is complete.
5. As a lifter who starts a new day, I want movements that my other days do not have at the top, so that my week is balanced.
6. As a lifter, I want one lead card for each movement, so that I do not see five shoulder presses first.
7. As a lifter, I want lead cards for my class gear only, so that I can do them.
8. As a lifter, I want common exercises as lead cards, so that I know them.
9. As a lifter with a filter chip lit, I want the lead cards to obey the filter, so that ARMS shows only arms.
10. As a lifter with ARMS lit on a push day, I want triceps first, so that the filter and the day work together.
11. As a lifter who adds an exercise, I want the list to stay still, so that I do not tap the wrong card.
12. As a lifter who opens the list again, I want the order made again, so that it knows my last picks.
13. As a lifter in a workout, I want the same order, so that the list has one behaviour.
14. As a lifter with a complete day, I want the list of today, so that the app does not push more work on me.
15. As a lifter, I want every exercise to stay in the list, so that nothing is hidden or locked.
16. As a lifter, I want the app to add nothing by itself, so that the plan is mine.
17. As a screen reader user, I want the reading order to be the order on the screen, so that I get the same help.
18. As a lifter with forged exercises, I want them to stay in the list as today, so that nothing is lost.

## Implementation Decisions

**1. The missing movements.** Each exercise has a movement pattern in the data. Read the patterns of the
cards on the open page when the sheet opens.

- **The page has exercises:** find the day kind with the existing day-kind rule. Take the pattern list of
  that kind, in its order, each pattern once. Remove the patterns that the page has.
- **The page is empty and another plan day has exercises:** take the core pattern list. Remove the
  patterns that any other plan day has.
- **The page is empty and no other plan day has exercises:** there are none.

**2. The lead cards.** For each missing pattern, in order, take the most common card (lowest rank) that:

- matches the lit chips;
- has a default variation that uses the lit gear (with a tool chip lit, the chip is enough: the lifter asked
  for that tool);
- has rank 60 or better. The plan code already uses 60 as the limit for a niche move. Without this limit
  the trial put Kneeling Arm Drill and Isometric Chest Squeeze at the top.

A pattern with no such card gives no lead card. Stop at 5 cards.

**3. The list.** The lead cards come first. Then all the other cards come in the order of today. No card
shows two times, and no card is lost.

**4. When the order changes.** The missing patterns are fixed when the sheet opens. An add does not change
them. A chip makes the lead cards again from the same missing patterns.

**5. HARD exercises** can be lead cards. The picker hides and locks nothing (D89), and without Pull-Up the
trial gave worse picks.

**6. Where it goes.** One pure function beside the CHALK search gives the missing patterns, and one gives
the ordered cards. The store passes the page, the plan and the gear. The sheet keeps the missing patterns
while it is open. Reuse the day-kind rule and the pattern lists; make no second copy.

**7. Data.** Nothing is saved. The save file, the backup and the exercise data do not change.

## Testing Decisions

- Test what the lifter sees: the order of the cards. Do not test the helper steps.
- **One main seam:** open ADD EXERCISE on a given day and read the card order. The chip row tests and the
  CHALK tests already do this.
- A small set of pure tests uses the real exercise list: each row of the table above, each class.
- Cases to hold: the empty DAY 1 has the order of today; a complete day has the order of today; an add
  moves no card; close and open makes the order again; a chip keeps only matching lead cards; no card is
  lost or doubled; the order in a workout.
- An existing test that expects the first card after a pick can fail. Move that test with this spec.

## Out of Scope

- The smart rows for focus and equipment (in discussion, 26 Dec 2026). This rule works inside any filter,
  so the rows can change later with no change here.
- A label such as SUGGESTED on the lead cards.
- Sets, reps, weights and rest days.
- Any day or exercise that the app adds by itself.
- FORGE.

## Further Notes

- One bench press makes the day a push day. A lifter who wants a full-body day sees push movements first
  until the day has a second body area. The rest of the list is the same as today.
- The phone check: open ADD EXERCISE on an empty DAY 1, after one pick, and on a new day.
