# Home cards: emulator test (14 Dec 2026)

## Set-up

- Emulator `Medium_Phone_API_36.1`, set to 1080 x 2340, density 480 (360 x 780 dp). No real phone.
- Debug APK, x64. Impeller is off for the emulator run only (`--ez enable-impeller false`).
- Builds: `8e85b57d` (tickets 01–03), then `6ad3f3f7` (ticket 04 included).
- Screenshots: `docs/moodboard/home-cards/emu/`. Names with `t04` are from the second build.
- Recording of a logged set and the bubble (first build): `docs/moodboard/home-cards/emu/en-log-set-bubble.mp4`.
- Some test data was written into the app's preferences (old workouts, an old off-plan set, the area).

## Bugs

### B1. The HISTORY text is too small to read (ticket 02, high)

- **Steps:** Log an exercise in some past workouts with many sets. Open its card. Log one set. Tap the Buddy until HISTORY shows.
- **Expected:** The lifter can read the three lines.
- **Actual:** A line with 8 or more sets shrinks to about one third of the normal size. It looks like dots. The three lines have different sizes. In Romanian at 1.6 all lines are very small: the large font setting has no effect.
- **Screenshots:** `en-24-history-long.png`, `ro-03-history-long.png`.
- **Language and font:** EN 1.0 and RO 1.6.
- **Note:** D494 lets a wide HISTORY line shrink. It does not give a smallest size. The owner must decide.

### B2. The bubble hides the arcade counter (ticket 02, medium)

- **Steps:** Use the Arcade area. Open the Home. Log a set.
- **Expected:** The counter stays in view (ticket 02: the counter is not cut).
- **Actual:** The bubble and the day sign cover the PUNCH-O-TRON title all the time, and most of its counter. Only the top of the digits shows. The bubble is always there, so the lifter never sees the count. The "SWOLE GAINZ" sign shows only "OLE".
- **Screenshots:** `en-04-logged-1.png`. Full scene for comparison: the AREA tab of the profile.
- **Language and font:** all.
- **Note:** The counter is covered, not cut. The 02 hand-over already names this. Ticket 05 removes the sign, but the bubble stays.

### B3. After DISCARD the title of the open card is out of view (ticket 05, or older code; low)

- **Steps:** Log one set on a day. Scroll to the bottom. Tap FINISH, then DISCARD.
- **Expected:** The open card shows with its title, or the list starts at the top.
- **Actual:** The list keeps a middle position. The open set row is at the top and its exercise title is above the view. The lifter does not see which exercise the set is for.
- **Screenshots:** `en-45-after-discard.png` (RO: `en-30-t04-after-discard.png`, at font 1.0).
- **Language and font:** EN 1.0, RO 1.0.
- **Note:** I did not check if `main` does the same.

### B4. The tail of a tall bubble does not point at the Buddy's head (ticket 02, low)

- **Steps:** Romanian, font 1.6. Log sets and tap SALVEAZĂ.
- **Expected:** The bubble reads as the Buddy's speech.
- **Actual:** The result bubble goes down to the floor. Its tail points down, at the floor near the Buddy's feet.
- **Screenshot:** `ro-10-after-save.png`.
- **Language and font:** RO 1.6.

## Questions (not counted as bugs)

- The result bubble ("DAY 1: 2 sets ... Next up: DAY 2") stays on other day pages, for example DAY 3 (`ro-14-day3-empty.png`). Is this wanted?
- A banner at the top edge of Gainsgard is cut (`en-41-area-gainsgard.png`). D473 lets the top be cut.
- Until ticket 05 the TODAY tag covers part of OPEN 24/7, and the sign and dots are over the scene. Known.

## Checked and fine

**First setup (EN 1.0):** two steps, class swipe, LET'S GO, Home opens on DAY 1.

**Scene window (ticket 02)**
- The header, the scene and a 44 dp row end near 47 percent of the screen.
- The Buddy and the floor are in view in all five areas. The bubble is right of the Buddy, never over them.
- The scene keeps its height with 1 to 13 sets.
- Tips, last time and best fit in the bubble (EN 1.0 and RO 1.6).

**Logging (EN 1.0 and RO 1.6)**
- LOG SET, + ONE MORE SET, weight ± buttons, reps ± buttons.
- Keypad: reps stop at 99; weight takes a decimal; RO shows the comma.
- A tap on a grey row copies its numbers to the open set.
- FINISH dialog: SAVE, DISCARD, KEEP GOING. The result line counts sets and exercises correctly.
- CHALK adds an exercise. The DAY sheet opens from the day sign.
- + NEW WORKOUT page and day swipe (the old swipe; ticket 06 changes it).
- Existing character: profile BODY screen opens; EN / RO switch works.
- No Flutter error or overflow line in logcat.

**Ticket 04**
- SWAP, variant chips, the pencil and the EDIT sheet are gone from the cards.
- D489, D493: an old open workout with an off-plan curl (2 sets) showed NOT IN THE PLAN before the update. After the update it is card 4/4 of the day with its sets.
- D490: DUMBBELL SQUAT and SQUAT are two cards in one day. CHALK shows IN THE DAY / ÎN ZI for the variant in the day.
- D491: 13 sets on one card, all lime, no grey cap sign, and the XP went to the next level.
- D483: CHALK closed with no pick makes no day. The first pick makes DAY 4. (The first build left an empty DAY 3; the second build does not.)

## Not checked

- TalkBack actions, including REMOVE (the only remove path until ticket 07).
- The FORGE pencil in CHALK.
- + NEW WORKOUT with no plan at all.
- 360 x 791 dp.
- The app with Impeller on. The emulator draws the lifter wrong with it (known from ticket 01).

## Note on the emulator storage

The emulator has little free space. The update of the debug APK failed with "not enough space". I uninstalled `com.alex.pumplex` (my own install from this run; it was not on the emulator before) and installed the new build. I did not touch other apps.
