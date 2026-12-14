---
title: Read today's app size on the phone
type: wayfinder:task
status: closed
claimed:
blocked_by: []
---

## Question

Research 03 could not find today's app size (no built apk). Owner (2026-12-14): wait for the newest app version on the phone before ticket 05. HITL: when the owner says the newest `com.alex.pumplex` is installed, read its size read-only (`pm path com.alex.pumplex`, `stat` / `du` on the apk, `dumpsys package com.alex.pumplex` for version, `dumpsys diskstats` for app and data size). Never install, uninstall or clear data; never touch `com.alex.gym_app.anca`. Add the numbers to [research-03](research-03-picture-count-and-size.md) and say what each route (a-d) adds on top.

## Resolution

Debug APK 146.6 MB, but only about 2.3 MB is app art, sound and fonts (lifter art 0.6 MB); the rest is engines for 3 CPU types and debug files. A release download is estimated at 15 to 25 MB (not measured). Numbers and what each route adds: [research-03](research-03-picture-count-and-size.md).
