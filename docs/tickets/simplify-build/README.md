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

## Emulator check (owner, 13 Dec 2026)

Use the Android Studio emulator, not the phones. One check at a time: take the lock first.

```powershell
$adb="$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
# lock: only one session uses the emulator at a time
New-Item -ItemType Directory "$env:TEMP\pumplex-emulator.lock" -ErrorAction Stop   # fails if taken: wait and retry
# start it if it is not running (background)
& "$env:LOCALAPPDATA\Android\Sdk\emulator\emulator.exe" -avd Medium_Phone_API_36.1 -no-snapshot-save
& $adb -s emulator-5554 wait-for-device
& $adb -s emulator-5554 shell wm size 1080x2340      # 360 x 780 dp, like the Samsung
& $adb -s emulator-5554 shell wm density 480
powershell -File tools/phone/check.ps1 -Build -Device emulator-5554 -Out docs/moodboard/simplify-build/<NN> -Name <name>
Remove-Item "$env:TEMP\pumplex-emulator.lock"       # always release the lock
```

`check.ps1` drives the head editor; for other screens, drive the app with adb taps and screenshots
(`adb -s emulator-5554 shell input tap x y`, `exec-out screencap -p`). Reach a screen with the app's own features.

The emulator has little free space: if the debug APK does not install, build
`flutter build apk --release --target-platform android-x64`. With Impeller it draws the lifter upside down (not an app
bug): start the app with `am start -n com.alex.pumplex/.MainActivity --ez enable-impeller false`.

