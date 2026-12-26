# Lessons: the auto-built plan removed (26 Dec 2026)

Owner request: "Remove it" (the auto-built plan).

- Gone: NEED A PLAN? on the setup screen, BUILD A PLAN FOR ME and REPLACE YOUR PLAN? in the Menu, and the gear rack sheet that the builder opened.
- LET'S GO!!! is always on. It opens the empty DAY 1. The first pick in CHALK makes the plan day.
- Plan days stay: REORDER DAYS, names, order and history. A plan the builder made earlier stays as it is.
- The gear rack opened only when no tool was lit, and only the rack could put a tool out. So in practice nobody could reach it. The saved gear stays in the store and the backup, but no screen changes it.
- Tests still need ready plans. `test/fixtures/plan_days.dart` holds `starterCycle` and `buildDay` for tests only.
- Test trap: `store.addToToday` alone makes no plan day when there is no plan. The Home screen makes DAY 1 when CHALK closes. A test must open CHALK, pick, then go back.
