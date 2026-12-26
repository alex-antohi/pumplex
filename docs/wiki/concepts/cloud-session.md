---
title: Cloud session
aliases: [Claude Code on the web]
type: concept
created: 2026-12-20
updated: 2026-12-23
tags: [process, cloud, build]
sources: [rows-setup-sheets-lessons]
---

# Cloud session

A Claude Code session in a cloud container, not on the owner's PC. First used for a whole effort on
20 Dec 2026 ([[rows-setup-sheets]]). State facts are dated and can change.

## What it can do

- Edit code, run `flutter analyze` and `flutter test`, merge and push.
- Run Sonnet subagents in their own worktrees ([[parallel-build-sessions]]).
- Build a release APK and send it to the owner as a file.

## Set-up

- Flutter 3.35.7 (the CI version) was in /opt/flutter-sdk/flutter on 23 Dec 2026, but not on the PATH:
  `export PATH=/opt/flutter-sdk/flutter/bin:$PATH`. With no such folder, get it from storage.googleapis.com.
- The Android SDK needs dl.google.com. The default network blocks it. A personal cloud environment
  "pumplex" allows it and has a setup script that installs Flutter. The script was not proven until
  a fresh session started on it (20 Dec 2026).
- 4 CPUs: with up to 5 agents, run tests with `-j 2`.

## What it cannot do

- No phone and no adb: no [[phone-check]]. The owner checks the build.
- No graphify (it is a Windows exe).
- It can still show screens: `SHOTS_DIR=<folder> flutter test test/shots_test.dart` writes screenshots of the app.
- It cannot replace an app on the phones. The phone apps are signed with keys on the PC, and an
  uninstall is forbidden (it wipes data). See [[play-release]].

## Preview APK

- To let the owner try a build, change the applicationId to com.alex.pumplex.preview and the name to
  PUMPLEX PREVIEW in a detached worktree. Build an arm64 release there. Do not commit the change.
- It installs next to com.alex.pumplex and has its own data.
- The first build took about 8.5 minutes, a second one about 1 minute.

## Related

- [[rows-setup-sheets-lessons]] — source
- [[rows-setup-sheets]] — the first effort built here
- [[parallel-build-sessions]]
- [[phone-check]]
- [[play-release]]
- [[launch-cut]]
- [[launch-cut-lessons]]
