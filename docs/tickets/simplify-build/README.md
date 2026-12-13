# Simplify build tickets

Spec: [../simplify/SPEC.md](../simplify/SPEC.md) (D374–D435). Map: [../simplify/MAP.md](../simplify/MAP.md).
Prototype: `docs/moodboard/simplify/new-screen-map.html`.

| # | Ticket | Blocked by |
|---|---|---|
| 01 | [Rules and bursts](01-rules-and-bursts.md) | – |
| 02 | [Home A, the first set starts the workout](02-home-a-first-set-starts.md) | 01 |
| 03 | [Home B, FINISH, auto-save and result lines](03-home-b-finish-and-results.md) | 02 |
| 04 | [The card is the plan day](04-card-is-the-plan-day.md) | 03 |
| 05 | [DAY sheet and + NEW WORKOUT](05-day-sheet-and-new-workout.md) | 04 |
| 06 | [Setup in 2 steps](06-setup-in-two-steps.md) | 02 |
| 07 | [Profile](07-profile.md) | 03 |
| 08 | [FORGE in CHALK](08-forge-in-chalk.md) | 04 |
| 09 | [Save and backup](09-save-and-backup.md) | 05 |

Order: 01 → 02 → 03 → 04 → 05 → 09. 06 runs after 02, in parallel with 03–05. 07 runs after 03, in parallel
with 04, 05 and 08. 08 runs after 04, in parallel with 05 and 07.

## How to build a ticket

- Each ticket is built in its own worktree, on a branch from the integration branch `simplify-build`
  (cut from `main` at `c1f3251` plus the spec). A finished ticket merges into `simplify-build`; the owner merges
  `simplify-build` into `main`.
- Data in `com.alex.pumplex` can be lost. Never touch `com.alex.gym_app` or `com.alex.gym_app.anca`.
- Hard tickets (02, 04, 09) get one Fable advisor check of the plan before the code (global rule).

## Device checks (owner, 13 Dec 2026)

No emulator (stopped by the owner's call: slow, shared and quirky). A build session finishes with widget tests
(360 x 780 dp, text scale 1.6 where layout changes) and `flutter analyze lib test`, then merges.
After each merge, the phone-test session builds `simplify-build`, installs it on the OPPO (`LRV4L7TSW8T4BECU`,
release arm64, `adb install -r`) and drives every flow. Its bugs go to `BUGS-phone.md`; the flow-test session's
bugs go to `BUGS-tests.md`. A build session fixes the bugs of its own ticket. Build sessions use no phone.
