# Lessons: LAST TIME, NO PLAN and SAVE AS PLAN DAY removed (26 Dec 2026)

Owner request: "i want removed all the clutter of LAST TIME, NO PLAN, SAVE AS PLAN DAY".

- With no plan, Home has one page: the empty first day. Its title is DAY 1. The first exercise picked in CHALK makes DAY 1 of a plan, so the title does not change.
- LAST TIME is gone, also for a lifter with past workouts and no plan. The workouts stay in the history. No data is moved.
- The DAY sheet is gone. A tap on a plan day's name opens the name keyboard, also for a screen reader. The name of the empty first day takes no tap.
- The + page exists only with a plan, and it is REORDER DAYS. The + NEW WORKOUT card is gone.
- `SessionFrom` kind `last` is still read: workouts saved by older versions have it. Do not remove it from the parser.
- `saveTodayAsDay` stays in the store: the first pick uses it. It has no button.
- Test trap: a one-off card (`openCard(LogStore.freeKey)`) is empty again after FINISH. A test that needs the same cards in the next workout must make a plan day first.
- The plan builder (NEED A PLAN? and BUILD A PLAN FOR ME) is not changed. The owner does not like the auto-built plan; its removal is an open decision.

## Found on the phone

- When the last day was removed on REORDER DAYS, the title stayed REORDER DAYS. The page key stayed
  `newKey` with no plan. `removePlanDay` now clears it, and `home_cards_store_test.dart` holds it.
- The OPPO has version code 2006 (2000 is Flutter's arm64 offset). Build the release with
  `--split-per-abi`. Without it the code is 6 and `adb install -r` fails with VERSION_DOWNGRADE.
