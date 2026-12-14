---
title: Research 01, Flutter 3D packages for a skinned lifter
type: wayfinder:research
date: 2026-12-14
---

# Flutter 3D options for a skinned, animated lifter (Dec 2026)

Target: about 15k triangles, 17 joints, glTF animations, offline, Android now, iOS later.
Method: pub.dev pages, GitHub pages, flutter.dev docs, fetched 2026-12-14. Pages show only relative dates ("19 days ago"), so exact dates are missing. Items I could not confirm are marked **unverified**.

## The app's SDK today

`pubspec.yaml` has `environment: sdk: ^3.9.2`. That is Dart 3.9, which matches Flutter 3.35. Any option that needs Flutter 3.47 or newer means upgrading the app's Flutter first. Flutter 3.50 also exists (flutter.dev release notes).

## Ranked table

| Rank | Option | Skinned anim now | Maturity | Licence | Renderer | Min Flutter | Shader / pixels | Size |
|---|---|---|---|---|---|---|---|---|
| 1 | flutter_scene 0.24.6 (on Flutter GPU) | Yes. README lists skinned meshes and blended clips. Changelog has skinning fixes in 0.23 and 0.24.4. | Pre-1.0, "minor releases can include breaking changes". Active (0.24.6 about 19 days old). | MIT | Impeller (Vulkan, falls back to GLES on Android). Flutter GPU must be switched on. | 3.47 stable | Yes. Frame capture as `ui.Image` and render-target control are listed. A `ui.Image` can feed `palette.frag` as a sampler. Own `.fmat` GLSL materials too. | Dart only, no extra native engine. **Unverified**: exact size. Models convert to `.fsceneb` at build time. |
| 2 | WebView plus model-viewer (model_viewer_plus 1.10.0, flutter_3d_controller 2.4.0) | Yes. Animated models, autoplay, named clips. | model_viewer_plus about 12 months old. flutter_3d_controller looks fresher. | Apache-2.0 (model_viewer_plus), MIT (flutter_3d_controller) | Android system WebView (WebGL) | minSdk 24 | No. Output is inside a WebView, so no fragment shader and no easy pixel read. Recolour must be done in JS or in the glTF materials. | Small package. Needs a recent WebView. Loads a local server on localhost. |
| 3 | Thermion (thermion_dart 0.8.0, Filament) | Yes. Features list skinning, morph, glTF clip and bone animation. | Active (0.8.0 about 13 days old). Native assets, first build downloads binaries. | Apache-2.0 (Filament is also Apache-2.0, from general knowledge) | Filament native (Android arm64 only listed) | Not stated. Stable channel with native assets. | No documented render-to-texture or pixel readback. | Adds a native Filament library. Page says runtime materials add about 8 to 45 MB. |
| 4 | three_js 0.3.0 (Dart port) | Probably. GLTFLoader and AnimationMixer ports exist (three_js_advanced_loaders, three_js_animations). I found no end-to-end skinned example. **Unverified**. | Slowing (0.3.0 about 7 months old). Says ANGLE will go away as it moves to Impeller. Known Android issues (morph targets, some crashes). | MIT | ANGLE over GLES or Vulkan, WebGL2 on web | Dart 3.3, no Flutter version | Unclear. Not documented. | Dart plus ANGLE. **Unverified**. |
| 5 | flutter_godot 0.0.3 | Godot can, but the plugin is **discontinued** (15 months old, 72 downloads, unverified uploader). | Dead | BSD-3-Clause plugin. Godot engine is MIT (general knowledge). | Godot Android library | 3.35 | No. A separate engine view. | Adds the Godot engine (about tens of MB, **unverified**). |
| 6 | flutter_unity_widget 2022.2.1 | Unity can, but the plugin is **discontinued** (about 2 years old). Needs OpenGL ES3 on Android or it freezes. | Dead | BSD-3-Clause plugin. Unity Personal is allowed only under $200K revenue or funding. Pro is needed above that. Editor terms say no runtime fee for Unity 6 and older. | Unity player | 3.0+ | No | Large. **Unverified** but Unity players are tens of MB. |

Not worth a row: libgodot 0.0.1 (macOS only, MIT, docs are a placeholder). A direct Filament platform view built by hand is possible (Apache-2.0) but that is native code work, and no pixel path into Dart.

## Facts per option

### flutter_scene (best fit)
- pub.dev: "A complete 3D game engine for Flutter, built on Flutter GPU." MIT. Platforms: Android, iOS, Linux, macOS, web, Windows.
- Needs Flutter 3.47 stable or newer. Pre-1.0.
- Android setup: add `io.flutter.embedding.android.EnableFlutterGPU` = `"true"` as `<meta-data>` in `<application>`. For debug runs, `flutter run --enable-flutter-gpu`.
- Risk: Flutter's engine-flags doc says some flags are ignored in release builds. I could not confirm that this flag is on the allow list. **Test a release build on the phone first.**
- Skinning evidence: README skinned meshes and blended animation. Changelog 0.23.0 normalises joint weights. 0.24.4 fixes cull of skinned meshes and crossfade bind-pose bug. 0.24.3 cuts Vulkan joint-matrix uploads (Galaxy A16 stall 230 ms to 40 ms p95).
- Mobile perf notes in the changelog: Mali-G57 and Galaxy A16 numbers, so low-end phones are tested by the author. A Galaxy A16 test gave 10.8 fps for one heavy scene, so check our own scene.
- Flutter GPU itself (flutter repo doc `Flutter-GPU.md`) still says "early preview", API not guaranteed stable, wants master channel. flutter_scene now says stable 3.47 is enough. The two texts differ, so the doc may be stale.
- Output: README lists `ui.Image` frame capture, render-target control, `ExternalTexture`. Changelog 0.24.4 adds `ExternalRenderTarget`, `renderViewsToTargets`. I did not find the exact call names in the docs. **Check at spike time.**
- Impeller on Android: Vulkan on API 29+, falls back to the legacy OpenGL renderer below that (docs.flutter.dev/perf/impeller). flutter_scene site says Metal, Vulkan or OpenGL ES.

### WebView with model-viewer
- Works offline from bundled assets. Android needs cleartext to `http://localhost`, minSdk 24, and a recent Chrome WebView (old ones show a blank screen).
- No access to Dart pixels. Fragment shader recolour is not possible without extra work.

### Thermion
- Apache-2.0. Skinning and glTF animation are listed. Android arm64 only listed.
- No documented readback. Extra native size is large. Would suit a later "bigger 3D" need, not a small lifter.

### three_js
- Android listed with OpenGL and Vulkan. Known problems: morph targets on some devices, RGBE loader crashes. Moves to Impeller later, so the render path will change.

### Embedded engines
- Both Flutter plugins are discontinued. Unity needs OpenGL ES3 on Android. Neither gives pixels to Dart. Big size and a second runtime. Not suitable.

## Recolouring with `palette.frag`
Only flutter_scene gives a clean path: capture the frame as `ui.Image`, then draw it with a `FragmentShader` that takes the image as a sampler. Antialiasing and lighting blur index colours, so render flat index colours (unlit, no AA, nearest sampling) or render a separate index pass. This is a design risk for the spike, not a package limit. All other options keep pixels outside Flutter's shader chain.

## Recommendation
1. Spike flutter_scene first: load one skinned lifter glb with 17 joints, play a clip, capture a `ui.Image`, run it through `palette.frag`, on the Android phone in a release build (this also tests the Flutter GPU flag).
2. This needs the app to move from Flutter 3.35 (Dart 3.9) to 3.47 or newer. Do the upgrade on its own and run the app's own checks.
3. Fallback if the spike fails: WebView model-viewer (no palette shader, colours baked into the glb) or Thermion. Skip Unity, Godot, three_js.

## Sources
- https://pub.dev/packages/flutter_scene and /changelog and https://pub.dev/documentation/flutter_scene/latest/
- https://github.com/bdero/flutter_scene
- https://fscene.dev
- https://github.com/flutter/flutter/blob/master/docs/engine/impeller/Flutter-GPU.md
- https://docs.flutter.dev/perf/impeller
- https://flutter.googlesource.com/mirrors/flutter/+/HEAD/docs/engine/Flutter-Android-Engine-Flags.md
- https://pub.dev/packages/three_js and /versions, https://pub.dev/packages/three_js_advanced_loaders/example
- https://pub.dev/packages/thermion_dart and https://github.com/nmfisher/thermion
- https://pub.dev/packages/model_viewer_plus, https://pub.dev/packages/flutter_3d_controller
- https://pub.dev/packages/flutter_unity_widget, https://pub.dev/packages/flutter_godot, https://pub.dev/packages/libgodot
- https://unity.com/pages/license-compliance and Unity Editor terms (search result)
- App: `pubspec.yaml` (`sdk: ^3.9.2`)
