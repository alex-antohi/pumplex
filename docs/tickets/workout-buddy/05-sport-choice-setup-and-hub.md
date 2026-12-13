---
title: Sport choice in setup, hub and profile
labels: [wayfinder:prototype]
status: closed
assignee: wb-05
parent: MAP.md
blocked_by: []
---

# Sport choice in setup, hub and profile

## Question

How does the player choose the main sport in first setup (order: main sport, character, area, sport branch; D245), start a guest sport from the buddy hub (D244), and change the main sport in the profile (D243)? Reuse the existing setup screens and hub controls (project rule: no look-alikes). Lifting must stay one tap from the hub.

## Resolution

13 Dec 2026. Owner decisions D254–D263 in `docs/decisions.md`. Mockup:
`docs/moodboard/workout-buddy/05-sport-choice/index.html` (`mockup.png`).

- **First setup:** main sport (carousel like the class step), character, area, class (lifting only),
  READY?. A basic sport picks the difficulty on the area step.
- **Guest sport:** the last HOME card, OTHER SPORT, opens a sheet with the six sports. The picked
  sport's cards then show, with START WORKOUT. Lifting stays one tap.
- **Shared workout (phase 2):** SHARED WORKOUT is the second button of the OTHER SPORT card (D263).
  HOME has no cards in a running workout, so the player cannot invite from there mid-workout;
  a friend can still join (D289). Ticket 10's mockup draws the button under the card: D263 wins.
- **Profile:** a new SPORT tab before BODY. A basic main sport has a CLASS tab only when a class is saved.

For the spec:

- Reused: `SwipeCarousel`, `CarouselDots`, the class card, `_SideToggle`, `DifficultyCard`,
  `_QuestCard`, `showBrutalSheet`, `Tag`, `EditorTabs`, `ClassView`.
- `EditorTabs` and `lifterProps` are fixed to three tabs today; `lifterProps` also drives the
  READY? row indexes.
- `summary.tag` ("Step 4 of 4") needs the step count as a parameter.
- The class step cannot open in a sheet (the shell draws the buddy), so D261 uses the class scene
  and returns to HOME.
- The profile AREA tab of a basic sport holds the `DifficultyCard` and the mark colour row:
  `areaLayout` needs a top offset, and the scene shrinks. Check it on the 780 dp screen.
- `Area.defaultFor` and `_AreaText.isDefault` take a class id; D258 changes both.
- Sport art does not exist yet (ticket 12); until then the buddy stands on the pedestal.
