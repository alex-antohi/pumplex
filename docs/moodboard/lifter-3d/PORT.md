# Live 3D lifter: how it ports to Flutter

Source: `lifter3d.mjs` (about 250 lines, no libraries). Every function is plain arithmetic on typed arrays, so it ports line by line.

| JS piece | what it does | Dart / Flutter |
|---|---|---|
| `cellTex`, `buildBoxes`, `makeBack` | parts.png + layers -> boxes with front and back code textures (`Int16Array` 168 x 144 each) | same code with `Int16List`. Run once per body or look change (about 30 ms in JS), in an isolate or at load. Could also be baked on the PC into one atlas per body. |
| `pose`, `anglesAt`, `MOVES` | joint angles -> a 3x3 + offset per box | plain doubles, or `Matrix4` from `vector_math`. The move table becomes a const list or a JSON asset. |
| `buildShade` | palette -> "one step darker / lighter" tables | `Uint8List`, once at start (or shipped as a tiny PNG beside palette.png). |
| `rasterize` | per box, per pixel: ray into the box, first texel, z-buffer -> codes | **Way A (recommended first): CPU**, the same loops into an `Int16List`; then write red = group, green = column into a 168 x 144 RGBA buffer -> `ui.decodeImageFromPixels` -> draw with the existing `palette.frag` (colouring stays as today). **Way B: fragment shader**, one pass per box with the box textures as samplers; faster, but codes in textures need nearest sampling and the z-buffer must be faked by draw order: more risk. `Canvas.drawVertices` does not fit: it cannot give exact codes on the side faces. |
| `outline` | ink round the silhouette, ink between boxes | the same loop on the code buffer (CPU), before upload. |
| `colour` | codes -> RGB | not ported: the app's palette shader already does this. |
| scale up | `image-rendering: pixelated` | `FilterQuality.none`, as the sprites today. |

## Expected cost per frame on the phone

- Pixels touched: about 6 000 body pixels of the 24 192 in the frame; each is one texel read for a front or back face, a short walk (up to about 40 steps) for side faces.
- JS after step 4 (measured 9 Dec, M04, node): 1.2 ms per frame warm (render + outline), 2 to 3 ms with colour; the first frame is cold, about 16 ms (JIT). In the browser the numbers box shows about 3 ms.
- Dart AOT on a mid phone: expect 3 to 8 ms for `rasterize` + `outline`, plus about 1 ms for `decodeImageFromPixels`. At 12 frames a second that is under 10 % of one core. A still lifter costs nothing (render only on change).
- Memory: about 20 textures x 48 KB x 2 (front, back) = 2 MB per body. Can be cut to the part's own rectangle (about 150 KB).
- These numbers are estimates until measured on the phone.

## What stays open before a port

- The side, top, bottom and back faces are generated placeholders. A real port needs drawn side and back art (at least head, hair styles, torso, shoes) for 50 bodies, or a rule the owner accepts.
- Gear (bar, dumbbells) is not in the model.
- The layer bias (`LAYER_BIAS`) is a trick to keep the front view equal to the drawn layer order; with drawn depths per part it could go.
