# ADD EXERCISE: fixed focus row, tool on the card, smart order: spec

**Labels:** ready-for-agent
**Status:** written 26 Dec 2026. The owner chose the direction from the mockup. The details are Claude's proposal.
**Mockup:** docs/moodboard/smart-rows/tool-on-card.html ("Button on the card", "Two lines").
**Replaces:** the smart order spec of 26 Dec 2026, which used the class gear.
**Not built yet.**

## Problem Statement

- The body part chips are one long row. The lifter must swipe, and can filter by ARMS but not by BICEPS.
- A row that opens smaller parts in place of the other parts is not good: LOWER goes away, and CHEST takes
  its place under the thumb (owner, 26 Dec 2026).
- The class guesses the lifter's gear. No class has the gear of a normal gym, and no screen corrects the guess.
  The owner does not want classes and gear filters that work like this.
- The auto-built plan is gone. A new lifter picks each exercise and gets no help with "what do I add next?"

## Solution

1. **Focus:** row 1 always shows UPPER, LOWER, CORE and FULL BODY. The lit part shows its muscles below it.
   No chip takes the place of another chip.
2. **Tool:** each card with more than one tool has a tool button. The app shows the tool that the lifter used
   last for that exercise. The app never asks which gear the lifter has.
3. **Smart order:** up to 5 cards for movements that the day does not have come first.
4. **Class:** only an outfit.

## User Stories

1. As a lifter, I want four parts that fit on the screen, so that I do not swipe to find one.
2. As a lifter, I want LOWER to stay in its place after I tap UPPER, so that I do not tap the wrong chip.
3. As a lifter, I want to go from UPPER to LOWER with one tap, so that a change is quick.
4. As a lifter, I want to filter by BICEPS, so that I see only biceps exercises.
5. As a lifter, I want to see all muscles of a part at the same time, so that I know what I can choose.
6. As a lifter, I want a second tap on a lit chip to put it out, so that I can go back.
7. As a new lifter, I want no question about gear, so that I start quickly.
8. As a new lifter, I want the usual tool on each card, so that I can add an exercise with one tap.
9. As a lifter, I want to change the tool on the card, so that I log what I really do.
10. As a lifter, I want to see only the tools that the exercise has, so that each choice works.
11. As a lifter whose machine is taken, I want to pick another tool for the same exercise, so that I can continue.
12. As a regular, I want each card to show my last tool, so that I do not pick it again.
13. As a home lifter without a barbell, I want the other cards to leave the barbell after I change one, so that I do not correct each card.
14. As a gym regular who likes cables, I want Bench Press to stay on the barbell, so that one habit does not change each card.
15. As a lifter who does one exercise with two tools on one day, I want to add both, so that I can log both.
16. As a lifter with one push exercise in the day, I want other push movements first, so that I can finish a push day.
17. As a lifter with push and legs in one day, I want pulls first, so that my full-body day is complete.
18. As a lifter who starts a new day, I want movements that my other days do not have first, so that my week is balanced.
19. As a lifter with BICEPS lit, I want only biceps cards, so that the smart order obeys the filter.
20. As a lifter who adds an exercise, I want the list to stay still, so that I do not tap the wrong card.
21. As a lifter with a complete day, I want the usual list, so that the app does not push more work on me.
22. As a lifter, I want each exercise to stay in the list, so that nothing is hidden or locked.
23. As a lifter with an old save, I want to keep my class outfit and my log, so that I lose nothing.
24. As a lifter, I want the class choice to say nothing about gear, so that I choose the look that I like.
25. As a screen reader user, I want to hear the tool, and that I can change it, so that I can use the card.
26. As a lifter with large text, I want the chips and the card to grow and not cut the text, so that I can read them.

## Implementation Decisions

### 1. The focus chips

- **Row 1:** four equal chips: UPPER, LOWER, CORE, FULL BODY. None is lit when the sheet opens, and all
  exercises show. There is no ALL chip: a tap on the lit chip puts it out.
- **Row 2:** the muscles of the lit part, at most three in a line. With no part lit, or CORE, there is no row 2.

| Part | Row 2 (number of exercises) |
|---|---|
| UPPER (78) | CHEST 11, BACK 24, SHOULDERS 25, BICEPS 10, TRICEPS 12, FOREARMS 2 |
| LOWER (32) | QUADS 14, HAMSTRINGS 8, GLUTES 6, CALVES 2, INNER THIGH 2, OUTER THIGH 1 |
| CORE (23) | none |
| FULL BODY (13) | JUMP 10, CARRY 1, CARDIO 2 |

- An exercise with a jump, carry or cardio pattern is in FULL BODY only. A card can be in two parts when its
  variations train different muscles. Each card is in at least one part.
- A tap on another part puts out the muscle. A tap on the lit muscle shows the whole part.
- A tap on a muscle moves no chip. A tap on a part opens or closes row 2, so the list below moves.
- The chips are an OR: a card matches when one of its variations trains the lit part or muscle. The search words of
  today are an AND, and have no BICEPS or QUADS. Add one word for each part and each muscle above, and give the
  words of a part only by this table.
- With large text a line can have two chips. Text is never cut.
- The tool chip row goes away.

### 2. The tool on the card

- A card with two or more tools has the add button and, beside it, a tool button: icon, name and a small arrow.
- A tap opens the tools of this exercise inside the card, the usual tool first. A tap on a tool picks it and
  closes the list. One card is open at a time.
- With a focus lit, the card shows only the tools of the variations that match the focus.
- A card with one tool has no tool button. A made-up variant gives no tool.
- **What is added:** the normal variation of the shown tool that matches the focus. The lifter picks a tool,
  not a grip or an angle (the one-variation rule of 20 Dec stays for these). If no normal variation matches, add
  the first real variation of that tool that matches, in card order.
- **IN TODAY** is for one variation. The tool button stays, so a second tool can be added.
- A full day shows its text as now, with no tool button.
- A picked tool that is not added is forgotten when the sheet closes.

### 3. Which tool a card shows

The **usual tool** is the first ranked tool of the card. Use the first line that gives a tool:

1. The tool that the lifter picked on this card since the sheet opened.
2. The last tool of this exercise: on the open page, else in the last logged set, else on another plan day.
3. The usual tool, if the lifter did not leave it. Else the tool of this card that the lifter logged most; else
   its first ranked tool that the lifter did not leave; else the usual tool.

Each line looks only at the tools that the card shows with the lit focus. The usual tool is then the first ranked
of these. "Left" always looks at the whole card, without the focus. Old exercise ids in the log are resolved first.

**A tool that the lifter left:** on at least one exercise it was the usual tool, the lifter used another tool
there, and the lifter never used it. "Used" means: in the log with at least one set, on the open page, or on a
plan day. "Logged most" counts logged workouts only.

Two results to hold:

- First day: Bench Press changes to dumbbell and is added. Squat, Shoulder Press, Deadlift and Romanian
  Deadlift now show dumbbell. Bicep Curl still shows EZ bar.
- A lifter who logged a barbell bench press and a cable curl still sees a barbell on Squat.

### 4. The smart order

- **The missing movements** are fixed when the sheet opens:
  - The page has exercises: find the day kind with the existing rule. Take the first 8 patterns of that
    kind, each pattern once, without the patterns that the page has. The later patterns are fallbacks: with them,
    a complete day would still get lead cards.
  - The page is empty and another plan day has exercises: take the core patterns, without the patterns of the
    other plan days.
  - Else there are none.
- **The lead cards:** for each missing pattern, in order, take the most common card that matches the lit chips,
  has rank 60 or better, and does not show a tool that the lifter left. At most 5. HARD exercises are allowed.
- **The list:** the lead cards, then all other cards, the most common first, then by name. The class and the
  gear have no effect. No card is lost or doubled.
- **An add moves no card.** The lead cards use the log and the page from when the sheet opened. The tool name on
  other cards can change after an add. A chip makes the lead cards again from the same missing patterns.
  Open the sheet again: the order is new.

| The day has | Log | Lead cards (tool shown) |
|---|---|---|
| nothing, first day | none | none: the common list |
| Bench Press | barbell | Shoulder Press (barbell), Dip, Lateral Raise (dumbbell), Fly (dumbbell), Plank |
| Squat | barbell | Romanian Deadlift (barbell), Lunge (barbell), Calf Raise (machine), Leg Curl (machine), Crunch |
| Bench Press, Squat | barbell | Bent-Over Row (barbell), Romanian Deadlift (barbell), Shoulder Press (barbell), Pull-Up, Lunge (barbell) |
| Squat | dumbbells at home | Romanian Deadlift (dumbbell), Lunge (dumbbell), Calf Raise (machine), Leg Curl (machine), Crunch |
| nothing; other days have push, shoulder press, triceps, raise | barbell | Bent-Over Row (barbell), Pull-Up, Squat (barbell), Romanian Deadlift (barbell), Lunge (barbell) |

These are results of the rule on the real exercise list, 26 Dec 2026.

### 5. The class

- The class is the outfit and its colour. It has no effect on exercises.
- The gear line under the class name goes away in the setup and in the LIFTER tab, in both languages.
  The class names stay.
- The saved class id does not change, so each lifter keeps the outfit.

### 6. What goes away

- The gear of each class, the first five moves of each class, and the class order of the tools.
- "My gear": no screen changes it now. An old save or backup that has it still loads. The value is ignored.
- The hidden "my gear" value on a card for screen readers.
- The saved picks per card: no screen writes them now. An old save or backup that has them still loads.
- The code that fills a saved day when old exercises are gone used the class gear. It now takes the
  usual tool, and never reads the log: this code runs at each read, so the day must not change after a set.
  The SIDE QUEST code, which no screen shows, does the same.

### 7. Where it goes

- One pure module answers two questions from the log, the plan and the page: "which tool does this card show?"
  and "in which order are the cards?" The picker only draws the answer.
- Reuse the day kind rule, the pattern lists, the usual-tool rule, the chip and the tool icons. Make no copy.
- The sheet holds the card order in its own state, because it draws again at each change of the store.
- Read the log one time when the sheet opens and one time after an add, not for each card.
- **Nothing new is saved.** The tool memory comes from the log and the plan.

## Testing Decisions

- Test what the lifter sees: chips, tool names and card order. Do not test helper steps.
- **Main seam:** open ADD EXERCISE with a given log and plan, tap, and read the cards. The chip row tests and the
  CHALK tests do this now.
- **Second seam:** the pure module with the real exercise list, for the table above and the two results in part 3.
- Cases to hold:
  - Row 1 has the same place before and after each tap. All 144 cards are in at least one part.
  - Each line of the tool rule. A removed exercise that was never logged leaves no memory.
  - A second tool of the same exercise can be added.
  - A complete leg day (Squat, Romanian Deadlift, Lunge, Calf Raise, Leg Curl, Crunch) has no lead cards.
  - An add moves no card. No card is lost or doubled.
  - An old save and an old backup with "my gear" and saved picks load, and the outfit stays.
  - 360 dp, both languages, text size 1.6: nothing is cut. Tap areas stay as now: 48 dp for a chip, at least
    44 dp on a card. The tool button says its tool,
    its exercise, and if it is open.
- These tests describe the old behaviour and move with this spec: the two chip rows, the default of "my gear",
  the class order of the tools, the class table of default tools, and the class gear texts.

## Out of Scope

- A list of all exercises for one tool.
- A place for each gym, a gear list, or a question about gear.
- A change of the tool on the day card.
- A label on the lead cards.
- New classes, outfits or class names.
- FORGE (hidden). Sets, reps, weights and rest days.

## Further Notes

- **Known weak point:** on the first day at home, 12 of the 60 most common cards start with a barbell, an EZ bar
  or a kettlebell. They have a dumbbell or bodyweight version. One change corrects the barbell cards. The EZ bar
  needs a second change.
- **Known weak point:** the app does not know that a home lifter has no machines. Calf Raise and Leg Curl can lead.
- **Known weak point:** "left" changes many cards at once. A regular who only logged a dumbbell bench press sees a
  dumbbell on Squat, until one barbell exercise is used. One barbell exercise brings the barbell back on all cards
  without a last tool. Removing an exercise that was never logged does the same.
- **Known weak point:** FULL BODY has only jump, carry and cardio cards. A lifter can expect Deadlift there.
- **Review:** one Fable review on 26 Dec 2026. Its corrections are in this text. Not taken: no row 2 for FULL BODY,
  and one chip for both thigh muscles. The owner saw these chips in the mockup.
- The phone check: a new character on an empty DAY 1; UPPER then BICEPS; one tool change and an add; open the
  sheet again; the LIFTER tab without the gear line.
