// Index-colour atlases (docs/moodboard/pixel-art-production.md, solution 1).
// The lifter ships as paper-doll layers in index colours plus one small colour
// table (assets/body/lifter/, made by tools/art/lifter_looks.mjs): a bald body,
// one layer per hair style (and a back layer where a style has one) and one per
// facial hair. Each pixel of an index atlas says which colour it is: red = group
// (0 fixed, 1 skin, 2 hair, 3 beard, 4 top, 5 bottom, 6 shoes, 7 trim of the outfit), green = column of palette.png, blue = opacity
// (0 = opaque). A look (skin + hair colour) is a row of palette.png per group.
// shaders/palette.frag colours an atlas for a look once; the image cache keeps
// it, so it is drawn like any other image.
// The clothes (D203) are layers of the same kind: outfit_<class>_top, _bottom and
// _shoes, made by tools/art/lifter_outfits.mjs, coloured by the outfit's rows.
// A new skin, hair colour or outfit colour is one more row of palette.png: no new atlas.

import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';

import '../game/rules.dart';

const lifterDir = 'assets/body/lifter';
const paletteAsset = '$lifterDir/palette.png';
const paletteShader = 'shaders/palette.frag';

/// Palette rows (tools/art/lifter_looks.mjs): 0 fixed colours, then one row per
/// skin and one per hair colour, in the order of [paletteSkinIds] and [paletteHairIds].
/// Facial hair uses the hair rows. After them come the clothes rows (D203): the top
/// rows (one per outfit, in the order of [outfitIds]), then the bottom, shoes and trim rows.
int skinRow(String skin) => 1 + paletteSkinIds.indexOf(skin);
int hairRow(String hair) => 1 + paletteSkinIds.length + paletteHairIds.indexOf(hair);

/// The clothes groups of an index pixel (its red value).
const groupTop = 4, groupBottom = 5, groupShoes = 6, groupTrim = 7;

/// The palette row of [group] (4 top .. 7 trim) in [outfit].
int outfitRow(int group, String outfit) =>
    1 + paletteSkinIds.length + paletteHairIds.length + (group - groupTop) * outfitIds.length + max(0, outfitIds.indexOf(outfit));

/// The palette lookup on the CPU, the same as shaders/palette.frag: [index] and
/// [palette] are straight RGBA bytes; [palWidth] is the palette's width in px.
Uint8List recolour(Uint8List index, Uint8List palette, int palWidth, {required String skin, required String hair, String outfit = defaultOutfit}) {
  final out = Uint8List(index.length);
  final rows = [0, skinRow(skin), hairRow(hair), hairRow(hair), for (var g = groupTop; g <= groupTrim; g++) outfitRow(g, outfit)];
  for (var i = 0; i < index.length; i += 4) {
    if (index[i + 3] < 128) continue;
    final q = (rows[index[i]] * palWidth + index[i + 1]) * 4;
    out[i] = palette[q];
    out[i + 1] = palette[q + 1];
    out[i + 2] = palette[q + 2];
    out[i + 3] = index[i + 2] > 0 ? index[i + 2] : 255;
  }
  return out;
}

/// One index atlas ([asset]) coloured for a look. Equal looks are one
/// image-cache entry: build them with [PaletteAtlas.body], [PaletteAtlas.hair] and
/// [PaletteAtlas.outfit], which leave out the colours a layer does not use.
///
/// Memory (D193): with a [cell] (column, row of the 5 × 10 grid) only that one
/// body is cut out and coloured: 104 × 144 px instead of the whole 520 × 1440
/// sheet, about 48 times less. Without one, the whole sheet (tests, tools).
@immutable
class PaletteAtlas extends ImageProvider<PaletteAtlas> {
  const PaletteAtlas(this.asset, {this.skin = defaultSkin, this.hair = defaultHair, this.outfit = defaultOutfit, this.cell, this.delta});

  /// The bald body: skin colours only.
  const PaletteAtlas.body(String skin, {(int, int)? cell, String? delta}) : this('$lifterDir/body.png', skin: skin, cell: cell, delta: delta);

  /// A hair or facial-hair layer: hair colours only.
  const PaletteAtlas.hair(String asset, String hair, {(int, int)? cell}) : this(asset, hair: hair, cell: cell);

  /// A piece ([outfitPieces]) of the [outfit] (a class id): top, bottom or shoes, with its trim.
  const PaletteAtlas.outfit(String outfit, String piece, {(int, int)? cell}) : this('$lifterDir/outfit_${outfit}_$piece.png', outfit: outfit, cell: cell);

  final String asset;
  final String skin, hair, outfit;

  /// The one cell to colour (null: the whole sheet).
  final (int, int)? cell;

  /// A same-grid index sheet laid over the cut cell before colouring (only with a [cell]): alpha 255 puts its
  /// index colour on the pixel, alpha 1 clears the pixel, anything else leaves it. The curl's arms_off.png (D209)
  /// takes the rest arms off the body this way, so the still body is always the app's own body.png.
  final String? delta;

  /// Cells of every lifter atlas (rules.dart): 5 fat steps × 10 rows.
  static const gridColumns = 5, gridRows = 10;

  /// False: colour on the CPU (same result). The GPU path is the default; the
  /// CPU path also runs when the shader cannot load.
  static bool useShader = true;

  static Future<ui.FragmentProgram>? _program;

  // Memory (D193). A whole index sheet (520 × 1440 px, 2.9 MB on the GPU) is
  // never kept: it is decoded from its small file (a few KB, a few ms), the
  // one cell is cut out and the sheet is freed at once. Only the cut cells are
  // kept (104 × 144 px, 60 KB each), the last [_keepCells] used, and a cell
  // that drops out is freed at once too (not left for the garbage collector:
  // it does not see GPU memory). The palette is tiny and stays.
  static const _keepCells = 64;
  static final _cells = <String, Future<ui.Image>>{};
  static Future<ui.Image>? _palette;

  static Future<ui.Image> _decode(String asset) async {
    final data = await rootBundle.load(asset);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
    final frame = await codec.getNextFrame();
    codec.dispose();
    return frame.image;
  }

  /// The index cell [at] of [asset], cut out once and kept (most recent last).
  /// The caller gets its own handle ([ui.Image.clone]) and frees it.
  static Future<ui.Image> _cell(String asset, (int, int) at) async {
    final key = '$asset|${at.$1},${at.$2}';
    final f = _cells.remove(key) ??
        _decode(asset).then((sheet) {
          final cut = _cut(sheet, at);
          sheet.dispose();
          return cut;
        });
    _cells[key] = f;
    while (_cells.length > _keepCells) {
      final old = _cells.remove(_cells.keys.first)!;
      unawaited(old.then((i) => i.dispose()));
    }
    return (await f).clone();
  }

  /// The uncoloured cell [at] of [asset] (an index atlas, or any 5 × 10 sheet such
  /// as an outfit) as straight RGBA bytes, and its width in px. The head editor
  /// reads which part each pixel is (D194). Uses the same kept cells.
  static Future<(Uint8List, int)> cellPixels(String asset, (int, int) at) async {
    final image = await _cell(asset, at);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
    final width = image.width;
    image.dispose();
    return (bytes!.buffer.asUint8List(), width);
  }

  /// Forgets the kept cells (tests).
  @visibleForTesting
  static void clearCells() {
    for (final f in _cells.values) {
      unawaited(f.then((i) => i.dispose()));
    }
    _cells.clear();
    _palette = null; // a palette load a test left half done under its fake clock would never finish in the next
  }

  /// How many index cells are kept now (tests).
  @visibleForTesting
  static int get keptCells => _cells.length;

  @override
  Future<PaletteAtlas> obtainKey(ImageConfiguration configuration) => SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(PaletteAtlas key, ImageDecoderCallback decode) =>
      OneFrameImageStreamCompleter(key._render(), informationCollector: () => [DiagnosticsProperty('PaletteAtlas', key)]);

  Future<ImageInfo> _render() async {
    // Our own handles: freed below, whatever the caches do meanwhile.
    var index = cell == null ? await _decode(asset) : await _cell(asset, cell!);
    if (delta != null && cell != null) index = await _withDelta(index, delta!, cell!);
    final palette = (await (_palette ??= _decode(paletteAsset))).clone();
    ui.FragmentProgram? program;
    if (useShader) {
      try {
        program = await (_program ??= ui.FragmentProgram.fromAsset(paletteShader));
      } catch (_) {
        program = null;
      }
    }
    final image = program != null ? _onGpu(program, index, palette) : await _onCpu(index, palette);
    index.dispose();
    palette.dispose();
    return ImageInfo(image: image, debugLabel: toString());
  }

  /// [index] with the cell [at] of the [delta] sheet laid over it. Frees [index], returns a new image.
  static Future<ui.Image> _withDelta(ui.Image index, String delta, (int, int) at) async {
    final d = await _cell(delta, at);
    final base = Uint8List.fromList((await index.toByteData(format: ui.ImageByteFormat.rawStraightRgba))!.buffer.asUint8List());
    final over = (await d.toByteData(format: ui.ImageByteFormat.rawStraightRgba))!.buffer.asUint8List();
    final w = index.width, h = index.height;
    index.dispose();
    d.dispose();
    for (var i = 0; i < base.length && i < over.length; i += 4) {
      if (over[i + 3] == 255) {
        base[i] = over[i];
        base[i + 1] = over[i + 1];
        base[i + 2] = over[i + 2];
        base[i + 3] = 255;
      } else if (over[i + 3] == 1) {
        base[i] = base[i + 1] = base[i + 2] = base[i + 3] = 0;
      }
    }
    final done = Completer<ui.Image>();
    ui.decodeImageFromPixels(base, w, h, ui.PixelFormat.rgba8888, done.complete);
    return done.future;
  }

  /// The one cell [at] of a 5 × 10 [sheet], as its own image (pixel for pixel).
  static ui.Image _cut(ui.Image sheet, (int, int) at) {
    final w = sheet.width ~/ gridColumns, h = sheet.height ~/ gridRows;
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawImageRect(
      sheet,
      ui.Rect.fromLTWH((at.$1 * w).toDouble(), (at.$2 * h).toDouble(), w.toDouble(), h.toDouble()),
      ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
      ui.Paint()
        ..filterQuality = ui.FilterQuality.none
        ..blendMode = ui.BlendMode.src,
    );
    final picture = recorder.endRecording();
    final image = picture.toImageSync(w, h);
    picture.dispose();
    return image;
  }

  ui.Image _onGpu(ui.FragmentProgram program, ui.Image index, ui.Image palette) {
    final w = index.width, h = index.height;
    final shader = program.fragmentShader()
      ..setFloat(0, w.toDouble())
      ..setFloat(1, h.toDouble())
      ..setFloat(2, palette.width.toDouble())
      ..setFloat(3, palette.height.toDouble())
      ..setFloat(4, skinRow(skin).toDouble())
      ..setFloat(5, hairRow(hair).toDouble())
      ..setFloat(6, hairRow(hair).toDouble())
      ..setFloat(7, outfitRow(groupTop, outfit).toDouble())
      ..setFloat(8, outfitRow(groupBottom, outfit).toDouble())
      ..setFloat(9, outfitRow(groupShoes, outfit).toDouble())
      ..setFloat(10, outfitRow(groupTrim, outfit).toDouble())
      ..setImageSampler(0, index)
      ..setImageSampler(1, palette);
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawRect(ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()), ui.Paint()..shader = shader);
    final picture = recorder.endRecording();
    final image = picture.toImageSync(w, h);
    picture.dispose();
    shader.dispose();
    return image;
  }

  Future<ui.Image> _onCpu(ui.Image index, ui.Image palette) async {
    final ib = await index.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
    final pb = await palette.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
    final px = recolour(ib!.buffer.asUint8List(), pb!.buffer.asUint8List(), palette.width, skin: skin, hair: hair, outfit: outfit);
    final done = Completer<ui.Image>();
    ui.decodeImageFromPixels(px, index.width, index.height, ui.PixelFormat.rgba8888, done.complete);
    return done.future;
  }

  @override
  bool operator ==(Object other) =>
      other is PaletteAtlas && other.asset == asset && other.skin == skin && other.hair == hair && other.outfit == outfit && other.cell == cell && other.delta == delta;

  @override
  int get hashCode => Object.hash(asset, skin, hair, outfit, cell, delta);

  @override
  String toString() => 'PaletteAtlas(${asset.split('/').last}, $skin, $hair, $outfit${cell == null ? '' : ', cell $cell'}${delta == null ? '' : ', delta ${delta!.split('/').last}'})';
}
