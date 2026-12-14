---
title: Flutter 3D packages for a skinned, animated lifter
type: wayfinder:research
status: closed
claimed:
blocked_by: []
---

## Question

Which ways can a Flutter app today draw a skinned 3D character playing glTF animations, small and offline, on Android (and iOS later)? For each: package or engine (flutter_scene, flutter_gpu, three_js for Dart, Filament through a platform view, a WebView with model-viewer, an embedded engine, others), whether skinned animation works now, maturity (stable, preview, experimental), licence (must be OK for a paid closed app), Impeller or other renderer needs, minimum Flutter version, how its output can be fed to a custom shader (the app's `shaders/palette.frag`) or read back as pixels, and the extra app size.

## Resolution

- flutter_scene 0.24.6 (MIT, on Flutter GPU) is the only option with skinned glTF animation and a `ui.Image` frame capture that can feed `palette.frag`. It needs Flutter 3.47 or newer, and the app is on Dart 3.9 (about Flutter 3.35).
- Fallbacks are WebView model-viewer (no shader path) and Thermion (Filament, large native size). Unity, Godot plugins are discontinued, three_js is shaky on Android.
- First spike: one skinned glb, release build on the phone, Flutter GPU manifest flag, capture to `ui.Image`, run through `palette.frag`.

Findings: [research-01-flutter-3d-packages.md](research-01-flutter-3d-packages.md)
