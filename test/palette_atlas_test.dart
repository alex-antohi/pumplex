// The lifter's paper-doll layers (D209, assets/body/lifter/, tools/art/lifter_looks.mjs):
// one file per look, every index pixel has a colour in every look, today's colours stay,
// the clothes are layers of the same kind (D221) and look as the outfit drawing, and the shader
// gives the same pixels as the CPU path.
// (The export tool itself proves the files rebuild the moodboard page's drawing.)
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/rules.dart';
import 'package:gym_app/views/palette_atlas.dart';
import 'package:gym_app/views/sprite.dart';

Future<ui.Image> _decode(Uint8List bytes) async => (await (await ui.instantiateImageCodec(bytes)).getNextFrame()).image;
Future<Uint8List> _rgba(ui.Image im) async => (await im.toByteData(format: ui.ImageByteFormat.rawStraightRgba))!.buffer.asUint8List();
Future<(ui.Image, Uint8List)> _file(String path) async {
  final im = await _decode(File(path).readAsBytesSync());
  return (im, await _rgba(im));
}

/// Pixels that differ by more than [tolerance] in a channel (stubble is see-through:
/// the GPU stores it premultiplied, so its colour may round by a step).
int _diff(Uint8List a, Uint8List b, {int tolerance = 0}) {
  var n = 0;
  for (var i = 0; i < a.length; i += 4) {
    if (a[i + 3] == 0 && b[i + 3] == 0) continue;
    for (var j = 0; j < 4; j++) {
      if ((a[i + j] - b[i + j]).abs() > tolerance) {
        n++;
        break;
      }
    }
  }
  return n;
}

String _asset(ImageProvider p) => (p as PaletteAtlas).asset;

/// Every index layer of the lifter, with its cell height in art rows.
List<(String, int)> get _layers => [
      ('$lifterDir/body.png', spriteHeight),
      for (final s in hairStyleIds) (_asset(hairImage(s, defaultHair)), spriteHeight + headroomRows),
      for (final s in hairStylesWithBack) (_asset(hairImage(s, defaultHair, back: true)), spriteHeight + headroomRows),
      for (final f in facialHairIds.skip(1)) (_asset(faceImage(f, defaultHair)), spriteHeight + headroomRows),
      for (final o in outfitIds) for (final p in outfitPieces) (_asset(outfitImage(o, p)), spriteHeight),
    ];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('palette rows follow paletteSkinIds and paletteHairIds', () {
    expect([skinRow('porcelain'), skinRow('ebony'), hairRow('black'), hairRow('lime')], [1, 8, 9, 20]);
    // The clothes rows follow the hair rows: top rows, bottom rows, shoes rows, trim rows (D221).
    expect([outfitRow(groupTop, 'scrapper'), outfitRow(groupTop, 'cablemancer'), outfitRow(groupBottom, 'scrapper'), outfitRow(groupTrim, 'cablemancer')], [21, 24, 25, 36]);
  });

  testWidgets('every layer: right size, every pixel has a colour in every look', (t) async {
    await t.runAsync(() async {
      final (pal, palPx) = await _file(paletteAsset);
      expect(pal.height, 1 + paletteSkinIds.length + paletteHairIds.length + 4 * outfitIds.length);
      // Only long hair has a part behind the body.
      expect(File(_asset(hairImage('pigtails', defaultHair, back: true))).existsSync(), isFalse);
      for (final (path, cellRows) in _layers) {
        final (im, idx) = await _file(path);
        expect((im.width, im.height), (spriteWidth * 5 * 2, cellRows * 10 * 2), reason: path); // 5 x 10 cells, drawn at 2x
        final groups = <int>{};
        for (var i = 0; i < idx.length; i += 4) {
          if (idx[i + 3] == 0) continue;
          final g = idx[i], c = idx[i + 1];
          groups.add(g);
          final rows = g == 0
              ? [0]
              : g == 1
                  ? [for (final s in paletteSkinIds) skinRow(s)]
                  : g == 2
                      ? [for (final h in paletteHairIds) hairRow(h)]
                      : [for (final o in outfitIds.where(path.contains)) outfitRow(g, o)]; // an outfit layer needs its own outfit's rows
          for (final r in rows) {
            expect(palPx[(r * pal.width + c) * 4 + 3], 255, reason: '$path: group $g column $c has no colour in row $r');
          }
        }
        final clothes = path.contains('/outfit_');
        expect(groups.difference(clothes ? {groupTop, groupBottom, groupShoes, groupTrim} : {0, 1, 2}), isEmpty, reason: path);
        if (clothes) {
          // A piece uses its own cloth group and the trim, nothing else.
          final own = path.endsWith('_top.png') ? groupTop : path.endsWith('_bottom.png') ? groupBottom : groupShoes;
          expect(groups.difference({own, groupTrim}), isEmpty, reason: path);
        }
        if (path.endsWith('/body.png')) expect(groups.contains(2), isFalse, reason: 'the body is bald');
      }
    });
  });

  testWidgets("today's skin and hair colours stay the same", (t) async {
    await t.runAsync(() async {
      final (pal, palPx) = await _file(paletteAsset);
      final (old, oldPx) = await _file('assets/body/index/palette.png');
      // Old rows: 1 light, 2 deep (skin); 3 brown, 4 blonde (hair).
      for (final (newRow, oldRow) in [(skinRow('light'), 1), (hairRow('brown'), 3), (hairRow('blonde'), 4)]) {
        for (var c = 0; c < old.width; c++) {
          final o = (oldRow * old.width + c) * 4, n = (newRow * pal.width + c) * 4;
          if (oldPx[o + 3] == 0) continue;
          expect([palPx[n], palPx[n + 1], palPx[n + 2]], [oldPx[o], oldPx[o + 1], oldPx[o + 2]], reason: 'row $newRow column $c');
        }
      }
    });
  });

  testWidgets('every outfit looks as its reference sheet (tools/art/lifter_outfits.mjs writes it): the three pieces, pixel for pixel (D221)', (t) async {
    await t.runAsync(() async {
      final (pal, palPx) = await _file(paletteAsset);
      for (final o in outfitIds) {
        final (ref, refPx) = await _file('assets/outfits/$o.png'); // the reference sheet of lifter_outfits.mjs, not shipped
        final drawn = Uint8List(refPx.length);
        for (final p in outfitPieces) {
          final (_, idx) = await _file(_asset(outfitImage(o, p)));
          final px = recolour(idx, palPx, pal.width, skin: defaultSkin, hair: defaultHair, outfit: o);
          for (var i = 0; i < px.length; i += 4) {
            if (px[i + 3] == 0) continue;
            expect(drawn[i + 3], 0, reason: '$o: a pixel is in two pieces');
            drawn.setRange(i, i + 4, px, i);
          }
        }
        expect(ref.width, spriteWidth * 5 * 2);
        expect(_diff(drawn, refPx), 0, reason: o);
        var covered = 0;
        for (var i = 3; i < refPx.length; i += 4) {
          if (refPx[i] != 0) covered++;
        }
        expect(covered, greaterThan(20000), reason: o);
      }
    });
  });

  testWidgets('a new outfit colour is a palette row: every outfit has its own colours in every piece', (t) async {
    await t.runAsync(() async {
      final (pal, palPx) = await _file(paletteAsset);
      int rgb(int row, int c) => (palPx[(row * pal.width + c) * 4] << 16) | (palPx[(row * pal.width + c) * 4 + 1] << 8) | palPx[(row * pal.width + c) * 4 + 2];
      for (final g in [groupTop, groupBottom, groupShoes]) {
        expect({for (final o in outfitIds) rgb(outfitRow(g, o), 2)}.length, outfitIds.length, reason: 'group $g');
      }
    });
  });

  testWidgets('the shader gives the same pixels as the CPU', (t) async {
    await t.runAsync(() async {
      ui.FragmentProgram? program;
      try {
        program = await ui.FragmentProgram.fromAsset(paletteShader);
      } catch (e) {
        markTestSkipped('this test engine cannot load shaders: $e');
        return;
      }
      expect(program, isNotNull);
      final (pal, palPx) = await _file(paletteAsset);
      for (final p in [
        bodyImage('ebony') as PaletteAtlas,
        hairImage('bun', 'pink') as PaletteAtlas,
        faceImage('stubble', 'auburn') as PaletteAtlas,
        outfitImage('paladin', 'top') as PaletteAtlas,
        outfitImage('cablemancer', 'bottom') as PaletteAtlas,
        outfitImage('bruiser', 'shoes') as PaletteAtlas,
      ]) {
        final (_, idx) = await _file(p.asset);
        final cpu = recolour(idx, palPx, pal.width, skin: p.skin, hair: p.hair, outfit: p.outfit);
        expect(_diff(await _rgba(await _load(p)), cpu, tolerance: 2), 0, reason: '$p');
      }
    });
  });

  testWidgets('a press arm cell (D225): coloured with a skin row, the CPU and the shader path give the same pixels', (t) async {
    await t.runAsync(() async {
      final (pal, palPx) = await _file(paletteAsset);
      const asset = 'assets/body/anim/press/arms_3.png';
      final (idxImage, idx) = await _file(asset);
      expect((idxImage.width, idxImage.height), (800, 1440), reason: 'a 5 x 10 sheet of 160 x 144 cells');
      final cpu = recolour(idx, palPx, pal.width, skin: 'tan', hair: defaultHair);
      expect(cpu.where((v) => v != 0).length, greaterThan(1000), reason: 'the arms have colour');
      // One cell, on the CPU path: the same pixels as that cell of the coloured sheet.
      PaletteAtlas.useShader = false;
      addTearDown(() => PaletteAtlas.useShader = true);
      final one = await _rgba(await _load(const PaletteAtlas(asset, skin: 'tan', cell: (2, 2))));
      expect(one.length, 160 * 144 * 4);
      var diff = 0;
      for (var y = 0; y < 144; y++) {
        for (var x = 0; x < 160; x++) {
          final i = ((2 * 144 + y) * 800 + 2 * 160 + x) * 4, j = (y * 160 + x) * 4;
          for (var k = 0; k < 4; k++) {
            if (cpu[i + k] != one[j + k]) diff++;
          }
        }
      }
      expect(diff, 0);
      // The shader path (not every test engine can load shaders).
      try {
        await ui.FragmentProgram.fromAsset(paletteShader);
      } catch (e) {
        markTestSkipped('this test engine cannot load shaders: $e');
        return;
      }
      PaletteAtlas.useShader = true;
      expect(_diff(await _rgba(await _load(const PaletteAtlas(asset, skin: 'tan'))), cpu, tolerance: 2), 0);
    });
  });

  testWidgets('one cell: the same pixels as that cell of the whole sheet, at a 50th of the size (D211)', (t) async {
    await t.runAsync(() async {
      PaletteAtlas.useShader = false; // the CPU path: the same colours as the shader (test above)
      addTearDown(() => PaletteAtlas.useShader = true);
      for (final (sheet, at) in [
        (hairImage('bun', 'pink') as PaletteAtlas, (3, 7)),
        (bodyImage('ebony') as PaletteAtlas, (1, 2)),
        (outfitImage('paladin', 'top') as PaletteAtlas, (4, 6)),
      ]) {
        final whole = await _load(sheet);
        final one = await _load(PaletteAtlas(sheet.asset, skin: sheet.skin, hair: sheet.hair, outfit: sheet.outfit, cell: at));
        final w = whole.width ~/ 5, h = whole.height ~/ 10;
        expect((one.width, one.height), (w, h));
        final a = await _rgba(whole), b = await _rgba(one);
        var diff = 0;
        for (var y = 0; y < h; y++) {
          for (var x = 0; x < w; x++) {
            final i = ((at.$2 * h + y) * whole.width + at.$1 * w + x) * 4, j = (y * w + x) * 4;
            for (var k = 0; k < 4; k++) {
              if (a[i + k] != b[j + k]) diff++;
            }
          }
        }
        expect(diff, 0, reason: '$sheet cell $at');
      }
    });
  });

  testWidgets('only cut cells are kept, at most 64, never whole sheets (D211)', (t) async {
    await t.runAsync(() async {
      PaletteAtlas.useShader = false;
      addTearDown(() => PaletteAtlas.useShader = true);
      PaletteAtlas.clearCells();
      // 3 colours of the same cell: one kept index cell.
      for (final h in ['pink', 'lime', 'sky']) {
        await _load(PaletteAtlas.hair('assets/body/lifter/hair_bun.png', h, cell: (2, 2)));
      }
      expect(PaletteAtlas.keptCells, 1);
      // Many cells: never more than 64 kept.
      for (var c = 0; c < 5; c++) {
        for (var r = 0; r < 10; r++) {
          for (final s in ['bun', 'crop']) {
            await _load(PaletteAtlas.hair('assets/body/lifter/hair_$s.png', 'pink', cell: (c, r)));
          }
        }
      }
      expect(PaletteAtlas.keptCells, 64);
      PaletteAtlas.clearCells();
    });
  });
}

Future<ui.Image> _load(ImageProvider provider) {
  final done = Completer<ui.Image>();
  final stream = provider.resolve(ImageConfiguration.empty);
  late final ImageStreamListener l;
  l = ImageStreamListener((info, _) {
    stream.removeListener(l);
    done.complete(info.image);
  }, onError: (e, s) {
    stream.removeListener(l);
    done.completeError(e, s);
  });
  stream.addListener(l);
  return done.future;
}
