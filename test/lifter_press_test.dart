// The lifter does the overhead press on a press card (D225, assets/body/anim/press/,
// tools/art/lifter_press.mjs): which cards count, the files, the sprite that plays the rep, and the
// workout that tells the sprite which card is in front.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/chalk.dart';
import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/pumplex.dart';
import 'package:gym_app/store.dart';
import 'package:gym_app/views/area_life.dart';
import 'package:gym_app/views/lifter_anim.dart';
import 'package:gym_app/views/palette_atlas.dart';
import 'package:gym_app/views/sprite.dart';
import 'fixtures/started.dart';

const _press = 'Standing_Military_Press';
const _pressOff = true; // the press is off (D226) until step N2 rebuilds it from the NEW bodies
const _squat = 'Barbell_Squat';
const _char = Character(sex: 'male', height: 50, muscle: 50, fat: 25);

Map<String, dynamic> _json() => jsonDecode(File('$pressDir/press.json').readAsStringSync()) as Map<String, dynamic>;

Future<(int, int, Uint8List)> _png(String path) async {
  final im = (await (await ui.instantiateImageCodec(File(path).readAsBytesSync())).getNextFrame()).image;
  final px = (await im.toByteData(format: ui.ImageByteFormat.rawStraightRgba))!.buffer.asUint8List();
  return (im.width, im.height, px);
}

String _asset(WidgetTester t, String key) => (t.widget<AtlasSprite>(find.byKey(ValueKey(key))).image as PaletteAtlas).asset.split('/').last;

/// The sprite under a notifier of its own, as the shell draws it.
Widget _lifter(ValueNotifier<String?> move) => MaterialApp(
      theme: pumplexTheme(Brightness.dark),
      home: MediaQuery(
        data: const MediaQueryData(size: Size(400, 800)),
        child: Center(child: SizedBox(width: 300, height: 400, child: CharacterSprite(character: _char, classId: 'paladin', move: move))),
      ),
    );

/// Lets the files load (real async work) until [done].
Future<void> _until(WidgetTester t, bool Function() done) async {
  for (var i = 0; i < 100 && !done(); i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};

  setUpAll(() {
    exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync());
  });

  setUp(() {
    PaletteAtlas.useShader = false; // the CPU path gives the same pixels and runs in a test
    PaletteAtlas.clearCells();
    PressAnim.forget();
  });
  tearDown(() {
    LifeFx.enabled = false;
    LifterFx.move.value = null;
    PaletteAtlas.useShader = true;
  });

  test('lifterMoveOf: only the Barbell Shoulder Press plays the press', () {
    String? move(String id) => lifterMoveOf(exerciseCatalog.byId[id]!);
    expect(move(_press), 'press');
    for (final id in ['Seated_Dumbbell_Press', 'Seated_Barbell_Military_Press', 'Barbell_Push_Press', 'Arnold_Dumbbell_Press', 'Landmine_Linear_Jammer', 'Barbell_Bench_Press_-_Medium_Grip', 'Leg_Press', _squat, 'Alternate_Hammer_Curl']) {
      expect(move(id), isNull, reason: id);
    }
    expect(exerciseCatalog.all.where((e) => lifterMoveOf(e) == 'press').map((e) => e.id), [_press]);
  }, skip: _pressOff);

  testWidgets('the files: 22 ticks, 50 bodies, sheet sizes, only skin and fixed colours in the arms', (t) async {
    final j = _json();
    expect((j['ticks'] as List).length, 22);
    expect((j['bodies'] as List).length, 50);
    expect(j['fps'], 10);
    for (final b in j['bodies'] as List) {
      expect((b['bar'] as List).length, 8);
      expect((b['behind'] as List).length, 8);
    }
    await t.runAsync(() async {
      final (w, h, still) = await _png('$pressDir/still.png');
      expect((w, h), (520, 1280));
      for (var i = 0; i < still.length; i += 4) {
        if (still[i + 3] > 0) expect(still[i], lessThanOrEqualTo(1), reason: 'the body is bald: skin and fixed colours');
      }
      for (var f = 0; f < 8; f++) {
        final (aw, ah, px) = await _png('$pressDir/arms_$f.png');
        expect((aw, ah), (800, 1440), reason: 'arms_$f');
        var n = 0;
        for (var i = 0; i < px.length; i += 4) {
          if (px[i + 3] == 0) continue;
          n++;
          expect(px[i], lessThanOrEqualTo(1), reason: 'arms_$f: group 0 (ink) or 1 (skin)');
        }
        expect(n, greaterThan(5000), reason: 'arms_$f has arms');
      }
    });
  });

  testWidgets('a press card: the arms play the rep and loop, the body stands on still.png; null or another word: standing', (t) async {
    LifeFx.enabled = true;
    final move = ValueNotifier<String?>(null);
    await t.pumpWidget(_lifter(move));
    expect(find.byKey(const ValueKey('lifter-press-arms')), findsNothing);
    expect(_asset(t, 'character-sprite'), 'body.png');

    // An unknown move changes nothing.
    move.value = 'curl';
    await t.pump();
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await t.pump();
    expect(find.byKey(const ValueKey('lifter-press-arms')), findsNothing);
    expect(_asset(t, 'character-sprite'), 'body.png');

    move.value = 'press';
    await _until(t, () => find.byKey(const ValueKey('lifter-press-arms')).evaluate().isNotEmpty);
    expect(find.byKey(const ValueKey('lifter-press-arms')), findsOneWidget);
    expect(_asset(t, 'character-sprite'), 'still.png');
    // The body steps right, a whole number of art px.
    final step = (t.widget<Transform>(find.byKey(const ValueKey('lifter-body'))).transform.storage[12]);
    expect(step, greaterThan(0));
    // The rep: the frames of press.json, tick by tick, and the same again after 22 ticks.
    final ticks = [for (final e in _json()['ticks'] as List) e['f'] as int];
    final seen = <int>[];
    for (var i = 0; i < 44; i++) {
      seen.add(int.parse(_asset(t, 'lifter-press-arms').replaceAll(RegExp(r'[^0-9]'), '')));
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(seen.toSet().length, 8, reason: 'all 8 arm poses show');
    expect(seen.sublist(0, 22), seen.sublist(22), reason: 'it loops');
    final start = ticks.indexOf(seen.first);
    expect([for (var i = 0; i < 22; i++) ticks[(start + i) % 22]], seen.sublist(0, 22), reason: 'in the order of press.json');
    // The breath is paused: the body is never a pixel taller.
    expect(t.widget<Transform>(find.byKey(const ValueKey('lifter-body'))).transform.entry(1, 1), lessThanOrEqualTo(1.0));

    // Another card: the standing lifter again.
    move.value = null;
    await t.pump();
    expect(find.byKey(const ValueKey('lifter-press-arms')), findsNothing);
    expect(_asset(t, 'character-sprite'), 'body.png');
    expect(t.widget<Transform>(find.byKey(const ValueKey('lifter-body'))).transform.storage[12], 0);
    await t.pumpWidget(const SizedBox());
  }, skip: _pressOff);

  testWidgets('animations off: no press', (t) async {
    LifeFx.enabled = false;
    final move = ValueNotifier<String?>('press');
    await t.pumpWidget(_lifter(move));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('lifter-press-arms')), findsNothing);
    expect(_asset(t, 'character-sprite'), 'body.png');
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('the workout tells the lifter the move of the card in front', (t) async {
    I18n.instance.useJson(langFiles, lang: 'en');
    t.view.physicalSize = const Size(1080, 2372);
    t.view.devicePixelRatio = 3;
    t.view.padding = const FakeViewPadding(top: 100);
    addTearDown(t.view.reset);
    const profile = Profile(character: Character(sex: 'female', height: 80, muscle: 100, fat: 0), classId: 'paladin', difficultyId: 'sweat', areaId: 'riptide');
    SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(profile.toJson())});
    final store = LogStore(await SharedPreferences.getInstance(), clock: () => DateTime(2026, 11, 21, 10));
    addCard(store, _press);
    addCard(store, _squat);
    store.selectExercise(_press);
    await t.pumpWidget(GymApp(store: store));
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
    expect(LifterFx.move.value, 'press');
    store.selectExercise(_squat);
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
    expect(LifterFx.move.value, isNull);
    store.selectExercise(_press);
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
    expect(LifterFx.move.value, 'press');
    await t.pumpWidget(const SizedBox()); // leave the workout
    await t.pump();
    expect(LifterFx.move.value, isNull);
  }, skip: _pressOff);
}
