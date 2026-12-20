# Set rows, one-screen setup, sheets: tickets

Spec: [SPEC.md](SPEC.md). Owner calls of 20 Dec 2026 (a grill of 20 questions). No mockup (owner). Reference photo: [set-rows-photo.jpg](set-rows-photo.jpg).

Four tracks. A track's tickets go in order; the tracks can run side by side. Many tickets touch `lib/main.dart` or `lib/views/workout.dart`: merge one at a time.

| Ticket | Part | Blocked by |
|---|---|---|
| [01 Set rows as in the photo, with the check](01-set-rows-check.md) | A | None |
| [02 The weight is always editable](02-weight-always.md) | A | 01 |
| [03 The old open-row code goes](03-old-row-code-goes.md) | A | 01, 02 |
| [04 NEED A PLAN? on the first setup screen](04-need-a-plan.md) | C | None |
| [05 DIFFICULTY goes](05-difficulty-goes.md) | C | 04 |
| [06 One setup screen, class by swipe, full screen](06-one-setup-screen.md) | C | 04, 05 |
| [07 EN \| RO toggle at the top right of setup](07-language-toggle.md) | C | None |
| [08 The arrow-down on every sheet](08-sheet-arrow.md) | G | None |
| [09 The profile as a sheet](09-profile-sheet.md) | F | 08 |
| [10 The LIFTER tab joins BODY and CLASS](10-lifter-tab.md) | F | 06, 09 |
| [11 BUILD A PLAN FOR ME in the Menu](11-build-plan-menu.md) | E | None |
| [12 CHALK without variation chips](12-chalk-no-chips.md) | B | None |
| [13 A dropped day or card stays gone until the answer](13-stay-gone.md) | D | None |
| [14 FOCUS without JUMP, CARRY and CARDIO](14-focus-no-whole-body.md) | H | None |

Tracks:
- Set rows: 01 → 02 → 03.
- Setup: 04 → 05 → 06; 07 any time.
- Sheets and profile: 08 → 09 → 10 (10 also waits for 06); 11 any time.
- Small ones: 12, 13, 14 any time.

## Owner calls (20 Dec 2026)

| Question | Answer |
|---|---|
| How to log a set | Tap the check (no hold, no fire) |
| How to delete a logged set | All rows always open; tap the lit check to uncheck |
| Look of a logged set | Lime check, white numbers |
| A typed value in row 1 | Each row keeps its own value |
| After an uncheck | The values stay (white); only the check goes dark |
| Weight always editable | Bodyweight moves get a live weight box ("—" until typed) |
| Setup screens | One screen |
| NEED A PLAN? at the start | Nothing lit; LET'S GO waits for YES or NO |
| Class swipe signs | Name, gear and dots under the lifter |
| Language selector | EN \| RO toggle |
| Plan day size without difficulty | 4 (Sweat) |
| Variation chips gone | The lifter does not get a variation (default only) |
| BUILD A PLAN in the Menu | Always there; asks to replace a plan; text BUILD A PLAN FOR ME |
| Profile sheet height | 82%, as CHALK |
| Profile tabs | LIFTER \| AREA \| WORKOUTS |
| Arrow-down tap | Closes the sheet |
| Which sheets get the arrow | Every sheet |
| Stay gone until the answer | Days and cards |
| Mockup first | No |
| FOCUS options | JUMP, CARRY, CARDIO go (body parts only) |

## Assumptions to check (not asked)

- Cardio set rows: the set number and the check only (no boxes).
- No unit and no header row over the set rows (the photo has none).
- BUILD A PLAN FOR ME after the first set: greyed and off.
- The arrow sits in a 40 dp top strip of each sheet (no overlap with the content).
- JUMP, CARRY and CARDIO stay as ADD EXERCISE rows when no focus is set (only the FOCUS option goes).
- One workout open in the profile: the tabs stay; WORKOUTS or the phone's back shows the list.
