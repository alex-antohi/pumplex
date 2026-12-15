---
title: "Progression: Reward ladder, area unlocks and the Level menu"
labels: [ready-for-agent]
status: open
created: 2026-12-15
---

# Progression: spec

**Status:** draft, Fable review next, then the owner's OK, then `/to-tickets`.
**Branch:** `wayfinder/progression` (from main afe09ce8).
**Map:** [MAP.md](MAP.md), tickets 01–06, all closed.
**Decisions:** D551–D570 in `docs/decisions.md`. This map owns D551–D579.
**Mockups:** `docs/moodboard/progression/level-button.html` (D560–D565), `docs/moodboard/progression/unlock-moment.html` (D566–D570).
**Inputs from other maps:** burger-menu D585–D589 (the burger top left, the free space right of the camera hole).
**Build order:** no code until day-rail and swipe-log are merged into main (orchestrator, 15 Dec 2026).

## Problem Statement

The lifter levels up, but a level gives little. A title and, up to level 20, a mark colour. After level 20, only a title opens every 5 or 10 levels.

All 5 areas are open from the start. The class picks a home area. So there is nothing to work toward in the world.

The level and XP at the top right look like a label, not a button. A tap opens the profile, which is not what a lifter expects from a level. The XP numbers show, but they do not say what comes next.

## Solution

Every lifter starts in Riptide Shore. The other 4 areas open by level on one fixed **Reward ladder** that every player sees: Gainsgard 8, Rustbelt 13, Arcade 18, Frostbite 28. Titles and mark colours stay on their levels. 4 item slots wait for the 3D art.

The app stores one number, the **Highest level**. It only goes up. What it opened stays open, even when removed sets lower the level.

The level and XP become one clear **level button**. A tap opens the **Level menu**: the level, the XP, what opens next, and the whole ladder. The profile now opens from a PROFILE button in that menu.

When a set opens an area, the LEVEL burst says NEW AREA. One coach line tells the lifter how to go there. The scene stays where the lifter put it. The AREA tab shows the locked areas with a lock and their level.

## User Stories

### Start

1. As a new lifter, I want to start in Riptide Shore, so that every lifter begins in the same place.
2. As a new lifter, I want setup to have no area step and no home area, so that the class only means my gear.
3. As a new lifter, I want the class to pick no area, so that a swap of class never moves my scene.

### The Reward ladder

4. As a lifter, I want one fixed ladder for every player, so that I know the rules are fair and the same for all.
5. As a lifter, I want Gainsgard to open at level 8, so that I get a new area in my first weeks.
6. As a lifter, I want Rustbelt at 13, Arcade at 18 and Frostbite at 28, so that new areas fill the time after the mark colours run out.
7. As a lifter, I want titles at 1, 3, 6, 10, 15, 20, 25, 30, 40 and 50, as before, so that my title stays known.
8. As a lifter, I want the mark colours at 6, 10, 15 and 20, as before, so that nothing I know moves.
9. As a lifter, I never want to see an empty locked item, so that the ladder shows only real rewards.
10. As a lifter, I want an item slot to show only when its art exists, so that items join the ladder with the 3D remodel.
11. As a lifter, I want XP sources to stay (10 a set, +50 first set, critical ×3), so that my XP still means the same.

### Highest level

12. As a lifter, I want what I opened to stay open when I remove sets, so that a fix to my log never takes a reward away.
13. As a lifter, I want my picked area to stay picked when my level falls, so that my scene never jumps.
14. As a lifter, I want my picked mark colour to stay picked when my level falls, so that my marks never change by surprise.
15. As a lifter, I want no unlock moment when I reach a level again, so that the app never cheers for the same thing twice.
16. As a lifter, I want the Highest level in my backup, so that my unlocks move to a new phone.
17. As a lifter, I want LOAD BACKUP to replace the Highest level with the file's, so that nothing of the old phone stays.
18. As a lifter with a backup file from before this build, I want LOAD to count my level from the file's sets, so that an old file still opens what I earned.
19. As a lifter, I want DELETE CHARACTER to wipe the Highest level, so that a new character starts in Riptide Shore.
20. As a lifter with a character from before this build, I want the first start to open everything up to my level quietly, so that I get no flood of unlock moments.
21. As a lifter who uses an older app build, I want a new backup file to still load there, so that the backup version stays 9.

### Level button

22. As a lifter, I want the level and XP at the top right to look like a button, so that I know I can tap it.
23. As a lifter, I want the button to show LVL n and my title on line 1, so that my title has a place again (it left the bar, D586).
24. As a lifter, I want the XP bar at full width on line 2, so that I see how far I am at a glance.
25. As a lifter with a long title, I want the title to get smaller to fit, so that it is never cut.
26. As a lifter, I want the button to press in when I tap it, so that it feels like the other buttons.
27. As a lifter, I want a tap area of at least 44 dp, so that I hit it in the gym.
28. As a lifter on a phone with a centre camera hole, I want the button right of the hole, so that it uses the free space (D589).
29. As a lifter on a phone with no centre hole, I want the button on the level row at full width, so that it has the same look.
30. As a lifter, I want the small arrow at the right edge to stay, so that the button points somewhere.
31. As a lifter who uses a screen reader, I want the button to read my level, title and XP, and to say it opens the level menu.

### Level menu

32. As a lifter, I want a tap on the level button to open the Level menu as a bottom sheet, so that it looks like the Menu and the DAY sheet.
33. As a lifter, I want the menu to show my level, title, XP bar and "into / need XP", so that I see the numbers that left the button.
34. As a lifter, I want a NEXT box with the next ladder level and what it opens, so that I have a goal.
35. As a lifter at the top of the ladder, I want the NEXT box to go, so that the menu never shows an empty goal.
36. As a lifter, I want the whole ladder as a list, with a check on open rows, lime on the next row and a lock on locked rows, so that I see the path.
37. As a lifter, I want the head of the menu to show my level now, and the rows to follow my Highest level, so that the numbers are true and the rewards stay.
38. As a lifter, I want a tap outside, the phone back or a swipe down to close the menu.
39. As a lifter, I want the ladder list to scroll, so that it fits on a small phone.
40. As a lifter, I want a PROFILE button in the menu that opens the profile on BODY, so that I can still reach my profile.
41. As a lifter, I want each open area row to have an AREA button that opens the profile on the AREA tab on that area, so that I can go to a new area in two taps.
42. As a lifter, I want locked area rows to take no tap, so that nothing pretends to open.

### Unlock moment

43. As a lifter, I want the LEVEL burst to show NEW AREA: {area} when a set opens an area, so that I feel the reward right away.
44. As a lifter, I want the burst to take no tap, so that my workout does not stop.
45. As a lifter who opens several levels with one set, I want one burst with all the lines, so that I see one moment.
46. As a lifter, I want one coach line after the burst and the Buddy's lift, "{area} is open. Tap your level to go there.", so that I know how to go there.
47. As a lifter with TIPS OFF, I still want this line, so that I never miss a new area.
48. As a lifter in a Tutorial step, I want the line to wait until the step ends, so that the tutorial is not broken.
49. As a lifter, I want a lime dot on the level button until I open the Level menu, so that I see something is new even after I close the app.
50. As a lifter, I want the scene to stay in my picked area after a new area opens, so that the app never moves me without asking.
51. As a lifter, I want no unlock moment after LOAD BACKUP or the first start of an old character, so that only a real level-up cheers.

### AREA tab

52. As a lifter, I want the AREA tab to show all 5 areas, so that I see what is ahead.
53. As a lifter, I want a locked area to show the grey scene, a big lock and LEVEL n, so that I know when it opens.
54. As a lifter, I want a swipe onto a locked area not to pick it, so that I keep my last open area.
55. As a lifter, I want BACK to keep my last open area, so that I never end up in a locked place.
56. As a lifter, I want the dot of a locked area to show a small lock, so that the carousel dots match.
57. As a lifter who uses a screen reader, I want a locked area to read its name and "locked, level n".
58. As a lifter, I want no home area marker, so that no class owns an area.

### Text

59. As the owner, I want new text to be only labels (LVL, PROFILE, NEXT, AREA, NEW AREA, the ladder names) plus the one coach line, with no joke, tagline or flavour line.
60. As the owner, I want every new text in English and Romanian, so that both languages stay full.

## Implementation Decisions

- **Reward ladder module (new, deep, pure game code).** One data list of rungs: level and what it opens (area id, title, mark colour, item slot). Functions: what is open for a Highest level, what newly opened between two Highest levels, the next rung above a Highest level, and whether an item rung shows (art exists). No UI code in it. Titles and mark colours move behind it, so `isTitleLevel`, `inkAtLevel` and the mark colour locks all ask the ladder. (D551, D553, D554, D565)
- **Highest level is a profile field.** The profile gets an optional `highestLevel` number. A profile without it means "old character". XP stays not stored. (D555)
- **One update rule.** Each time the app counts the level (app start, after a set, after LOAD), Highest = max(Highest, level). Nothing else writes it. UNDO, REMOVE, DISCARD, MELT and a rule change never lower it. (D556)
- **Old characters and old files.** No field on start: Highest = the level counted now, with no unlock moment. LOAD with no field: Highest = the level counted from the file's sets. LOAD with the field: max(field, counted). The old phone's number never stays. DELETE CHARACTER wipes it with the profile. (D557, D558)
- **Backup.** Version 9 stays. The field rides inside the profile, so there is no new save key. Old builds ignore the field. (D555, D557)
- **Unlock moments come only from a set.** The level-up path after a set compares the Highest level before and after. Only rungs passed there make burst lines (NEW TITLE, NEW MARK COLOUR, NEW AREA). The start count and LOAD update the Highest level quietly. (D559, D566)
- **The LEVEL burst** gets one more line type, NEW AREA: {area}. It keeps D411 and D431: no tap, after the set burst. Several levels: one burst, all lines. Items get no line until their art exists. (D566)
- **Coach line after a new area.** One line in the Coach bubble after the LEVEL burst and the Buddy's lift. It is not a Tip: no Tip cap, TIPS OFF does not stop it. A Tip at the same time waits for its next trigger. A Tutorial step goes first. (D567)
- **New-area dot.** A stored flag (on the phone, kept after the app closes) puts a lime dot on the level button. Opening the Level menu clears it. (D567)
- **Area pick.** The profile's area stays as picked. The app never changes it on an unlock. Setup sets Riptide Shore. `Area.defaultFor`, `defaultAreaFor`, the class-to-area code in setup and the home marker go. (D400 changed, D568, D570)
- **Level button.** It replaces the level bar in the top bar. A `Brutal` box with `Pressable`; line 1 LVL n + title (scales down, never cut); line 2 the XP bar; the `PxIcon('next')` arrow stays. Place: right of a centre camera hole (D589), or the level row at full width on other phones (D563). New screen-reader label. (D560, D563, D564)
- **Level menu.** A `showBrutalSheet` with no title row (same as the Menu, D588). Head: LVL + title (level now), XP bar with into / need, a PROFILE button (sky, `PxIcon('user')`). Then the NEXT box (first rung above Highest; none at the top). Then the ladder list: check, lime next, `PxIcon('lock')`. Open area rows have a sky AREA button with `PxIcon('next')`, 44 dp. (D561, D562, D565, D569)
- **Profile doors.** PROFILE opens the profile on BODY, full height. AREA opens it on the AREA tab, on that area. The level button no longer opens the profile. (D562, D569)
- **AREA tab.** `AreaView` and `CarouselDots` keep all 5 areas. A locked card: grey scene, big lock, LEVEL n, "LOCKED · LEVEL n" under the name, no colour row, no pick on swipe, a lock on its dot. Areas and mark colours open by the Highest level. (D570, D556)
- **New text keys:** `level.newArea`, `coach.newArea`, and labels for LVL, NEXT, PROFILE, AREA, LOCKED · LEVEL n and the ladder names, EN and RO. `a11y.levelBar` changes. `area.home` goes. The owner reviews the coach line text. (D565, D566, D567)
- **Reuse, no look-alikes:** `showBrutalSheet`, `Brutal`, `Pressable`, `PxIcon('lock' | 'next' | 'user')`, `LevelBurst`, `CoachBubble`, `AreaView`, `CarouselDots`.

## Testing Decisions

- A good test checks what the lifter sees or what the save holds, never how the code gets there.
- **Seam 1: the Reward ladder module (unit tests).** Open rungs for a Highest level, new rungs between two Highest levels, the next rung, the top of the ladder, item slots hidden with no art. Prior art: the XP and level tests (`levels_recap_test.dart`, `ink_test.dart`).
- **Seam 2: the app flows (widget flow tests in `test/flows`).** One flow per story group: a new character starts in Riptide with 4 locked areas; a set that reaches level 8 shows NEW AREA, the coach line and the dot; REMOVE that set keeps Gainsgard open; a second rise to 8 shows no NEW AREA; the Level menu shows NEXT and the ladder; PROFILE opens BODY, AREA opens the AREA tab on that area; a swipe onto a locked area does not pick it. Prior art: `profile_test.dart`, `home_test.dart`, `backup_test.dart` in `test/flows`.
- **Backup cases** in the backup flow: a version 9 file with no field (counted level), with a field (max), and DELETE CHARACTER (Riptide only again). Prior art: `backup_test.dart`, `backup_safety_test.dart`.
- **Old character start:** a saved profile with no field opens up to its level, with no burst. Prior art: the store tests (`home_cards_store_test.dart`).
- **Screen reader labels:** the level button and a locked area. Prior art: `a11y_text_test.dart`.
- **Text:** every new key in EN and RO. Prior art: the EN / RO key check in `app_test.dart`.
- **Phone check (after the build):** on the OPPO, the old test character opens its areas quietly on the first start; on the Samsung, a new character starts in Riptide only, and the level button sits right of the camera hole. Screens: Home, the Level menu, the AREA tab with a locked area, the LEVEL burst with NEW AREA.

## Out of Scope

- The 3D Buddy items and their art. The 4 item slots exist, but show only when art exists (D553).
- New XP sources, such as XP for a new best weight. The pace table found no gap that the current sources cannot fill.
- A visible pacing rule ("the next unlock is never more than N workouts away"). It stays a later option (D554).
- Hidden or per-player tuning of unlocks (D554).
- Level 50 "new game+" from the `docs/rules.md` draft.
- Gameplay differences between areas: sounds, stamps and looks stay as they are.
- The burger and the Menu itself: burger-menu map (D585–D589).

## Further Notes

- **Pace (Sweat, 3 workouts a week):** Gainsgard week 2, Rustbelt week 4, Arcade week 7, Frostbite week 16. The range over all modes is in `pace-table.md`. The pace table assumes 3 sets per exercise.
- **Changed decisions:** D13, D38 (replaced by D552), D49, D96 (title place), D110, D115 (level side), D157, D208, D279 and D394 (door only), D400, D416, D419, D421, D424. `docs/product-rules.md` holds the rules in force.
- **Research:** `research-adaptive-pacing.md` (why a fixed, visible ladder).
- **Glossary terms:** Area, Reward ladder, Highest level, Level menu, Unlock moment.
