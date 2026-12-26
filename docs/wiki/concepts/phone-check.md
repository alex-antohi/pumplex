---
title: Phone check
aliases: [OPPO tester]
type: concept
created: 2026-12-13
updated: 2026-12-23
tags: [testing, phone, adb]
sources: [simplify-lessons, home-list-lessons, rows-setup-sheets-lessons]
---

# Phone check

A build is checked on a real phone before it ships. The check changes no app code.

> ⚠️ Conflict: the owner must decide (open on 23 Dec 2026).
> - Who: this page says a separate tester session. [[build-pipeline]] says that only the orchestrator uses
>   the phone. docs/pipeline/STATUS.md (16 Dec 2026) says that the owner checks by finger.
> - Which phone: this page says the OPPO, because the Samsung had the Play install on 15 Dec 2026. CLAUDE.md
>   and tools/phone/check.ps1 use the Samsung by default.

> ⚠️ tools/phone/check.ps1 does not reach the profile (23 Dec 2026). The level bar opens the Level menu now,
> and the profile is a sheet. The script needs a tap on PROFILE and new tap positions, found on a phone.

## How

1. Build the integration branch as an arm64 release in a checkout that has android/key.properties.
   Copy that file; never read it.
2. Install with adb install -r on the OPPO (LRV4L7TSW8T4BECU). Never uninstall, never clear data.
3. Drive every flow with adb taps, the back key and screenshots. Reach screens with the app's own features.
4. Take screenshots from Bash: adb exec-out screencap -p > file. PowerShell redirection corrupts the PNG.
5. Write bugs to a BUGS-phone.md with step, expected result, seen, screenshot. Push to its own branch.

## Rules

- Check at font 1.0 in English and at font 1.6 in Romanian.
- Do not change system settings (clock, rotation) without the owner. Ask the owner to turn the phone.
- If the phone is locked, stop and tell the owner.
- Use no screenrecord: the OPPO blocks it, and the process stays until a restart. Check end states with screenshots.
- Leave the phone in English at font 1.0 with no open workout after each round.
- Put owner questions in the report (for example a wording or a number rule). The answer goes into a test.

## One tester per effort

Keep one tester session for the whole effort. After each merge, send it the new commit and a list of
what to test, and say which bugs are being fixed so it does not report them again. In the home list
effort, each of five rounds found 2 to 6 real bugs.

## Open after the cloud effort (20 Dec 2026)

The [[rows-setup-sheets]] effort was built in a [[cloud-session]] with no phone. Its agent choices
wait for a phone check; the list is on the effort page.

## Why no emulator

The emulator was slow, shared behind a lock, needed a release x64 build and drew the lifter upside
down with Impeller. It also shut down by itself. A real phone found more. Build sessions use widget
tests, then merge; the phone check follows.

## Related

- [[flow-tests]]
- [[simplify-lessons]]
- [[home-list-lessons]]
- [[parallel-build-sessions]]
- [[build-pipeline]]
- [[cross-map-order]]
- [[play-release]]
- [[set-feedback]]
- [[rows-setup-sheets]]
- [[rows-setup-sheets-lessons]]
- [[cloud-session]]
- [[launch-cut]]
