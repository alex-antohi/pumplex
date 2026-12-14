---
title: "Research 02: test phone, Impeller and 3D speed"
type: analysis
---

# Test phone: GPU, Impeller and 3D speed

## Measured

- Phone read: NOT possible. `adb devices` listed no device, and `adb -s RZCW713YH4L` said "device not found" (read on 2026-12-14). So model, Android version, SoC, GPU, Vulkan and GLES versions are UNKNOWN.
- Repo facts: Flutter 3.35.4 stable, Dart 3.9.2, engine from 2025-09-15 (`flutter --version`). `pubspec.yaml` has `sdk: ^3.9.2`.
- `android/app/src/main/AndroidManifest.xml` has no Impeller meta-data, so Impeller is not switched off. `minSdk` and `targetSdk` follow Flutter's defaults.
- No file in the repo names the phone model or GPU. Only known: Samsung, 1080 x 2340, 360 x 780 dp, density 3 (from CLAUDE.md and the ticket).

## From docs (primary)

- flutter.dev, Impeller page: Impeller is "available and enabled by default on Android API 29+". Without Vulkan or below API 29 it falls back to the legacy OpenGL renderer. Opt out with the `io.flutter.embedding.android.EnableImpeller` manifest flag set to false. Source: https://docs.flutter.dev/perf/impeller
- So the answer is conditional: if the phone runs Android 10 or newer and has Vulkan (any Samsung with 1080 x 2340 and a modern SoC does), Flutter 3.35.4 runs Impeller on Vulkan. Not verified on the device.
- Flutter GPU and flutter_scene need Impeller (see ticket 01).

## How to close the gap (owner, 4 read-only commands)

```
adb -s RZCW713YH4L shell getprop ro.product.model
adb -s RZCW713YH4L shell getprop ro.build.version.release
adb -s RZCW713YH4L shell getprop ro.board.platform
adb -s RZCW713YH4L shell dumpsys SurfaceFlinger   (look for the GLES line)
```
Plug the phone in and rerun, and the numbers below can be tightened.

## Estimated (not measured, no phone, no benchmark run)

Assumption: a mid-range Samsung from the last 4 years (Mali or Adreno, roughly 0.5 to 1.5 TFLOPS), 60 Hz or 120 Hz display. This is a guess from the screen size, not from the phone.

- Work per frame: 15k triangles, 17 joints. Skinning is 15k to 8k vertices times 4 bone matrices, trivial for any phone GPU (well under 0.5 ms). The target is only 150 x 180 = 27k pixels, so fragment cost is tiny, even with one custom shader.
- GPU estimate: about 0.3 to 1.5 ms per frame on a mid-range GPU. Fixed overhead (render pass, readback or texture hand-off to Flutter) is likely the bigger part.
- Risk: Flutter GPU and flutter_scene are preview and unoptimised. Skinning may run on the CPU in Dart. That could cost 1 to 4 ms per frame. This is a guess and the main uncertainty.
- Reading pixels back to the CPU (to feed `palette.frag` as an image) adds a stall. Expect 2 to 8 ms on Vulkan phones if done every frame. Avoid it: draw straight to a texture instead.
- Budget: 16.7 ms at 60 fps. The estimate leaves room, so one lifter at 150 x 180 should hold 60 fps. Confidence: medium. Confirm with a profile run on the phone.
- Battery: a ~1 ms GPU load at 60 fps is a duty cycle under 10 percent of one small GPU. Rough power draw is 0.2 to 0.5 W above the idle UI. A 5 minute set screen costs about 0.02 to 0.04 Wh, which is under 0.2 percent of a 5000 mAh (about 19 Wh) battery. Estimate only. Render only while the lifter moves, and cap at 30 fps if needed, to cut it further.

## Sources

- https://docs.flutter.dev/perf/impeller (read 2026-12-14)
- Local: `flutter --version`, `pubspec.yaml`, `android/app/src/main/AndroidManifest.xml`.
- No published benchmark was cited for the frame time. The numbers are reasoning from GPU class, not from a measured source.

## Phone read (2026-12-14, ticket 07, read-only adb)

- Model: SM-A546B (Samsung Galaxy A54 5G). Android 16 (API 36). arm64-v8a.
- SoC: s5e8835 (Exynos 1380), board erd8835. RAM: 7.6 GB visible (8 GB phone).
- GPU: ARM Mali-G68 (driver r38p1). OpenGL ES 3.2. Vulkan driver: mali; `cmd gpu vkjson` reports apiVersion 1.4.0 (4210688).
- So Impeller runs on its Vulkan backend here (API 29+ and a Vulkan driver). This is a mid-range 2023 phone, so the GPU estimate above (0.3 to 1.5 ms) applies to it, still an estimate, not a measurement.
