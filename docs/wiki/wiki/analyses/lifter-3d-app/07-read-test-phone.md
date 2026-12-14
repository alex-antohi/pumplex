---
title: Read the test phone's GPU and Vulkan
type: wayfinder:task
status: closed
claimed:
blocked_by: []
---

## Question

Ticket 02 ran with the phone unplugged, so the model, Android version, GPU, Vulkan and GLES of the test phone (serial RZCW713YH4L) are unknown. HITL: the owner plugs in the phone; the agent runs the 4 read-only commands listed in [research-02](research-02-test-phone-speed.md) and adds the facts there. No installs, never `com.alex.gym_app.anca`.

## Resolution

Read on 2026-12-14: Galaxy A54 5G (SM-A546B), Android 16, Exynos 1380, Mali-G68, GLES 3.2, Vulkan 1.4 reported, 8 GB RAM. Impeller uses Vulkan here. Facts added to [research-02](research-02-test-phone-speed.md).
