# 02: Scene window

**What to build:** The scene shows a window of about half the screen (D473).

**Blocked by:** 01

**Status:** done

**Spec:** [SPEC.md](SPEC.md)

- [x] The scene keeps its whole-number scale; its shown height is cut from the top to about 230 dp on 360 x 780 and 360 x 791.
- [x] The full character and the floor are in view; the Buddy bubble, the scene marks (D461), the counter and the set badge are not cut.
- [x] Header + scene end near the middle so the day title row (ticket 05) fits under it; a test checks they end between 45% and 55% of the screen with the 44 dp title row reserved.
- [x] The scene keeps one height with any number of sets (D440).

**Common to every ticket**
- [x] Tests first (tdd). Flow tests in `test/flows/` by widget key and visible text, at 360 x 780 and 360 x 791 with real insets (top about 36 dp plus a bottom inset), EN 1.0 and RO 1.6.
- [x] Old tests are moved to the new behaviour, never weakened. Run touched test files and each flow file one at a time; `flutter analyze lib test` is clean.
- [x] New texts in en and ro. No joke, tagline or flavour lines. On-screen word REMOVE (D414).
- [x] Reuse: `showChalkSheet`, the DAY sheet, `PxIcon('trash')`, the shared confirm dialog. No new package (D26).
- [x] `docs/product-rules.md` stays true; any new decision goes into `docs/decisions.md` and `product-rules.md` in the same commit (ask the main session for the D-number).
- [x] Tick the boxes, write a short "Built" section, merge into `home-cards` (fetch first, keep both sides' intent), rerun touched tests, push `home-cards`. Never `main`.

## Built

**Scene** (`lib/views/workout_layout.dart`)
- The scene keeps its scale. The view shows `sceneWindowHeight` (250 dp at scale 2) of it. The top
  is cut off above the view. At a bigger scale the window shows the same art rows.
- D494: 250, not 230: the Frostbite summit flag is at art row 25.5, and 230 cuts it.
- Header + scene + 44 dp row end at 49-50% of 780 and 791.
- `workoutHasStrip`, `workoutStripMinHeight` and `thinSkyHeight` are gone.

**Bubble** (D494, owner)
- It is always right of the Buddy, never over them (`coachBubbleRect`). Result lines wrap.
- A too wide HISTORY line shrinks. Very long lines get small (0.3 to 0.6 of the normal size).
- `coachSideMin`, `coachTextWidth`, `wide` and `need` are gone.

**Tests:** new `test/flows/scene_window_test.dart`. `buddy_history`, `phone_r1`, `world_buttons` and
`dialogue_bar` moved to the new rules.

**Open**
- The bubble covers some scene marks (Gainsgard, Frostbite, Rustbelt) and the Arcade counter.
  Nothing is cut. Check it on the phone.
- The sign, dots and TODAY tag sit over the scene until ticket 05. With the sign gone, the bubble
  can go up.
