// The lifter curls on a curl card (D227, assets/body/anim/curl/, tools/art/lifter_curl.mjs): which cards
// count, the files, and the sprite that plays the rep with a bar or two dumbbells.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/chalk.dart';
import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/pumplex.dart';
import 'package:gym_app/views/area_life.dart';
import 'package:gym_app/views/lifter_anim.dart';
import 'package:gym_app/views/palette_atlas.dart';
import 'package:gym_app/views/sprite.dart';

const _char = Character(sex: 'male', height: 50, muscle: 50, fat: 25);

Map<String, dynamic> _json() => jsonDecode(File('$curlDir/curl.json').readAsStringSync()) as Map<String, dynamic>;

Future<(int, int, Uint8List)> _png(String path) async {
  final im = (await (await ui.instantiateImageCodec(File(path).readAsBytesSync())).getNextFrame()).image;
  final px = (await im.toByteData(format: ui.ImageByteFormat.rawStraightRgba))!.buffer.asUint8List();
  return (im.width, im.height, px);
}

Widget _lifter(ValueNotifier<String?> move) => MaterialApp(
      theme: pumplexTheme(Brightness.dark),
      home: MediaQuery(
        data: const MediaQueryData(size: Size(400, 800)),
        child: Center(child: SizedBox(width: 300, height: 400, child: CharacterSprite(character: _char, classId: 'paladin', move: move))),
      ),
    );

Future<void> _until(WidgetTester t, bool Function() done) async {
  for (var i = 0; i < 400 && !done(); i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync());
  });
  setUp(() {
    PaletteAtlas.useShader = false;
    PaletteAtlas.clearCells();
    CurlAnim.forget();
    imageCache.clear();
    imageCache.clearLiveImages();
  });
  tearDown(() {
    LifeFx.enabled = false;
    LifterFx.move.value = null;
    PaletteAtlas.useShader = true;
  });

  test('lifterMoveOf: the Barbell Curl plays curl, the Dumbbell Bicep Curl plays curl-db', () {
    expect(lifterMoveOf(exerciseCatalog.byId['Barbell_Curl']!), 'curl');
    expect(lifterMoveOf(exerciseCatalog.byId['Dumbbell_Bicep_Curl']!), 'curl-db');
    expect(exerciseCatalog.all.where((e) => lifterMoveOf(e) != null).length, 2);
  });

  testWidgets('the files: 22 ticks, 50 bodies, 8 arm sheets, the delta, only ink and skin in the arms', (t) async {
    final j = _json();
    expect((j['ticks'] as List).length, 22);
    expect((j['bodies'] as List).length, 50);
    expect(j['fps'], 10);
    for (final b in j['bodies'] as List) {
      expect((b['hx'] as List).length, 8);
      expect((b['hy'] as List).length, 8);
    }
    await t.runAsync(() async {
      for (var f = 0; f < 8; f++) {
        final (w, h, px) = await _png('$curlDir/arms_$f.png');
        expect((w, h), (840, 1440), reason: 'arms_$f');
        var n = 0;
        for (var i = 0; i < px.length; i += 4) {
          if (px[i + 3] == 0) continue;
          n++;
          expect(px[i], lessThanOrEqualTo(1), reason: 'arms_$f: group 0 (ink) or 1 (skin)');
        }
        expect(n, greaterThan(1000), reason: 'arms_$f has arms');
      }
      final (w, h, d) = await _png('$curlDir/arms_off.png');
      expect((w, h), (520, 1280));
      var set = 0;
      for (var i = 0; i < d.length; i += 4) {
        if (d[i + 3] == 255) set++;
      }
      expect(set, greaterThan(100), reason: 'the delta puts back the torso under the rest arms');
    });
  });

  testWidgets('a curl card, then a dumbbell curl card: DONE plays the rep once with the gear, then the lifter idles (D232)', (t) async {
    LifeFx.enabled = true;
    final move = ValueNotifier<String?>(null);
    await t.pumpWidget(_lifter(move));
    for (final m in ['curl', 'curl-db']) {
      move.value = m;
      await t.pump();
      expect(find.byKey(const ValueKey('lifter-press-arms')), findsNothing, reason: '$m: no rep before DONE');
      LifterFx.lift.value++;
      await _until(t, () => find.byKey(const ValueKey('lifter-curl-gear')).evaluate().isNotEmpty);
      expect(find.byKey(const ValueKey('lifter-curl-gear')), findsOneWidget, reason: m);
      final seen = <int>[];
      for (var i = 0; i < 30 && find.byKey(const ValueKey('lifter-press-arms')).evaluate().isNotEmpty; i++) {
        final a = (t.widget<AtlasSprite>(find.byKey(const ValueKey('lifter-press-arms'))).image as PaletteAtlas).asset;
        seen.add(int.parse(a.split('/').last.replaceAll(RegExp(r'[^0-9]'), '')));
        await t.pump(const Duration(milliseconds: 100));
      }
      expect(seen.length, 22, reason: '$m: one rep of 22 ticks, no loop');
      expect(seen.toSet().length, 8, reason: 'all 8 arm poses show');
      expect(find.byKey(const ValueKey('lifter-curl-gear')), findsNothing, reason: '$m: idle after the rep');
    }
    // A new DONE in the middle of the rep starts it again.
    LifterFx.lift.value++;
    await _until(t, () => find.byKey(const ValueKey('lifter-press-arms')).evaluate().isNotEmpty);
    await t.pump(const Duration(milliseconds: 1500));
    LifterFx.lift.value++;
    await t.pump();
    await t.pump(const Duration(milliseconds: 1500));
    expect(find.byKey(const ValueKey('lifter-press-arms')), findsOneWidget, reason: 'restarted: 1.5 s into the new rep');
    move.value = null;
    await t.pump();
    expect(find.byKey(const ValueKey('lifter-press-arms')), findsNothing, reason: 'another card stops the curl');
    await t.pumpWidget(const SizedBox());
  });
}
