// The always-running scene loops (area_loops.dart) and the area-swap jump of
// the lifter editor. Loops are off in every other test (flutter_test_config
// dart); here they are switched on with explicit pumps.

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/area_art.dart';
import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/pumplex.dart';
import 'package:gym_app/store.dart';
import 'package:gym_app/views/area_life.dart';
import 'package:gym_app/views/area_loops.dart';
import 'package:gym_app/views/area_scene.dart';

Widget _scene(String area, {bool live = false, bool still = false, bool loops = false}) => MaterialApp(
      theme: pumplexTheme(),
      home: MediaQuery(
        data: MediaQueryData(size: const Size(400, 800), disableAnimations: still),
        child: AreaScene(art: areaArt[area]!, scale: 2, live: live, loops: loops),
      ),
    );

class _Rec extends BoxPix {
  _Rec(super.canvas, super.s, super.box, this.rects);

  final List<Rect> rects;

  @override
  void drawn(Rect r) => rects.add(r);
}

void main() {
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  setUpAll(() {
    exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync());
  });
  setUp(() {
    I18n.instance.useJson(langFiles);
    LifeFx.enabled = true;
    LifeFx.gapMs = (100000, 100000); // no critters in these tests
    LifeFx.firstMs = (100000, 100000);
  });
  tearDown(() => LifeFx.enabled = false);

  test('every area has at least 2 loop layers', () {
    for (final id in areaArt.keys) {
      expect(sceneLoops[id]?.length ?? 0, greaterThanOrEqualTo(2), reason: id);
    }
  });

  test('every layer draws inside its bounds, in the scene, and moves', () {
    for (final id in areaArt.keys) {
      for (final l in sceneLoops[id]!) {
        final seen = <int, Set<Rect>>{};
        for (var f = 0; f < 120; f++) {
          final rects = <Rect>[];
          final rec = ui.PictureRecorder();
          l.paint(_Rec(Canvas(rec), 2, l.bounds, rects), f);
          rec.endRecording();
          for (final r in rects) {
            expect(l.bounds.contains(r.topLeft) && r.right <= l.bounds.right && r.bottom <= l.bounds.bottom, isTrue,
                reason: '$id/${l.name} frame $f $r');
          }
          seen[f] = rects.toSet();
        }
        expect(seen.values.any((s) => s.isNotEmpty), isTrue, reason: '$id/${l.name} never draws');
        expect(seen.values.map((s) => s.hashCode).toSet().length, greaterThan(3), reason: '$id/${l.name} does not move');
        expect(l.bounds.left, greaterThanOrEqualTo(0));
        expect(l.bounds.bottom, lessThanOrEqualTo(sceneSize.height));
        expect(l.bounds.right, lessThanOrEqualTo(sceneSize.width));
      }
    }
  });

  for (final id in areaArt.keys) {
    testWidgets('$id: loops run with LifeFx on and stop with animations off', (t) async {
      await t.pumpWidget(_scene(id, live: true));
      SceneLoopPainter painter() => t.widget<CustomPaint>(find.byKey(ValueKey('scene-loops-$id'))).painter! as SceneLoopPainter;
      final f0 = painter().frame.value;
      await t.pump(const Duration(milliseconds: 1000));
      expect(painter().frame.value, f0 + loopFps, reason: '8 steps in a second');
      await t.pump(const Duration(milliseconds: 500));
      expect(painter().frame.value, f0 + loopFps + loopFps ~/ 2);
      await t.pumpWidget(const SizedBox());

      await t.pumpWidget(_scene(id, live: true, still: true));
      expect(find.byKey(ValueKey('scene-loops-$id')), findsNothing);
      await t.pump(const Duration(seconds: 2));
      expect(find.byKey(ValueKey('scene-loops-$id')), findsNothing);
      await t.pumpWidget(const SizedBox());
    });
  }

  testWidgets('area selection card (loops: true) paints loops with LifeFx on, none off, stays unhittable', (t) async {
    await t.pumpWidget(_scene('riptide', loops: true));
    final f = find.byKey(const ValueKey('scene-loops-riptide'));
    expect(f, findsOneWidget);
    final p = t.widget<CustomPaint>(f).painter! as SceneLoopPainter;
    final f0 = p.frame.value;
    await t.pump(const Duration(milliseconds: 1000));
    expect(p.frame.value, f0 + loopFps);
    expect(find.byKey(const ValueKey('life-layer-riptide')), findsNothing, reason: 'no critters');
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1)); // timer stopped on dispose
    await t.pumpWidget(_scene('riptide', loops: true, still: true));
    expect(f, findsNothing);
    await t.pumpWidget(const SizedBox());
    LifeFx.enabled = false;
    await t.pumpWidget(_scene('riptide', loops: true));
    expect(f, findsNothing);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('a still card (not live) has no loops, and LifeFx off has none', (t) async {
    await t.pumpWidget(_scene('riptide'));
    expect(find.byKey(const ValueKey('scene-loops-riptide')), findsNothing);
    await t.pumpWidget(const SizedBox());
    LifeFx.enabled = false;
    await t.pumpWidget(_scene('riptide', live: true));
    expect(find.byKey(const ValueKey('scene-loops-riptide')), findsNothing);
    await t.pumpAndSettle(); // nothing endless is running
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('the lifter editor: an area change bumps the jump', (t) async {
    LifeFx.enabled = false;
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 2.75;
    t.view.padding = const FakeViewPadding(top: 110, bottom: 146);
    addTearDown(t.view.reset);
    const profile = Profile(
      character: Character(sex: 'female', height: 80, muscle: 100, fat: 0),
      classId: 'paladin',
      difficultyId: 'sweat',
      areaId: 'gainsgard',
      highestLevel: 20, // Arcade (18) is open: a locked card picks nothing (D575)
    );
    SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(profile.toJson())});
    final prefs = await SharedPreferences.getInstance();
    final store = LogStore(prefs, clock: () => DateTime(2026, 11, 21, 10));
    await t.pumpWidget(GymApp(store: store));
    for (var i = 0; i < 20; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
    await t.tap(find.byKey(const ValueKey('top-level')));
    for (var i = 0; i < 20; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
    await t.tap(find.byKey(const ValueKey('editor-tab-2')));
    for (var i = 0; i < 20; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
    final before = LifterFx.jump.value;
    await t.tap(find.byKey(const ValueKey('area-dot-arcade')));
    await t.pump();
    expect(LifterFx.jump.value, before + 1);
    // The same area again: no jump.
    for (var i = 0; i < 20; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
    await t.tap(find.byKey(const ValueKey('area-dot-arcade')));
    await t.pump();
    expect(LifterFx.jump.value, before + 1);
    expect(t.takeException(), isNull);
  });
}

