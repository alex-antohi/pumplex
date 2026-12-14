---
title: "Test phone: GPU, Impeller and 3D speed"
type: wayfinder:research
status: closed
claimed:
blocked_by: []
---

## Question

What is the owner's test phone (Samsung, 1080 x 2340, serial RZCW713YH4L): model, Android version, GPU, Vulkan and OpenGL ES versions, and does the app's Flutter version run Impeller on it? What frame time can it expect for a small skinned mesh (about 15k triangles, 17 joints) rendered to a small target (about 150 x 180 px) with one custom shader? Read-only checks only (`getprop`, `dumpsys`); no installs, and never touch `com.alex.gym_app.anca`.

## Resolution

- Phone was not connected, so model, GPU, Vulkan and GLES are unknown. Flutter 3.35.4 with no Impeller opt-out, so Impeller (Vulkan) is on if the phone is Android 10+ with Vulkan.
- Estimate: about 0.3 to 1.5 ms GPU for 15k triangles at 150 x 180, well inside 16.7 ms. Main risk is CPU skinning and pixel readback in preview packages. Battery under 0.2 percent per few minutes.
- Findings: [research-02-test-phone-speed.md](research-02-test-phone-speed.md)
