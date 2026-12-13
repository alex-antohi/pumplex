---
title: Phone check
aliases: [OPPO tester]
type: concept
created: 2026-12-13
updated: 2026-12-13
tags: [testing, phone, adb]
sources: [simplify-lessons]
---

# Phone check

A separate tester session checks each merge on a real phone. It changes no app code.

## How

1. Build the integration branch as an arm64 release in a checkout that has android/key.properties.
   Copy that file; never read it.
2. Install with adb install -r on the OPPO (LRV4L7TSW8T4BECU). Never uninstall, never clear data.
3. Drive every flow with adb taps, the back key and screenshots. Reach screens with the app's own features.
4. Take screenshots from Bash: adb exec-out screencap -p > file. PowerShell redirection corrupts the PNG.
5. Write bugs to a BUGS-phone.md with step, expected D-number, seen, screenshot. Push to its own branch.

## Rules

- Check at font 1.0 in English and at font 1.6 in Romanian.
- Do not change system settings (clock, rotation) without the owner. Ask the owner to turn the phone.
- If the phone is locked, stop and tell the owner.

## Why no emulator

The emulator was slow, shared behind a lock, needed a release x64 build and drew the lifter upside
down with Impeller. It also shut down by itself. A real phone found more. Build sessions use widget
tests, then merge; the phone check follows.

## Related

- [[flow-tests]]
- [[simplify-lessons]]
