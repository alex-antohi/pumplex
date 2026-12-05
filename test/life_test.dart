// The life animations: lifter breathing, the flex on a set, the area-swap
// jump and the ambient critters. They are off in every other test
// (flutter_test_config.dart); here they are on, with explicit pumps.

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/area_art.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/pumplex.dart';
import 'package:gym_app/views/area_life.dart';
import 'package:gym_app/views/area_scene.dart';
import 'package:gym_app/views/sprite.dart';

const _char = Character(sex: 'male', height: 50, muscle: 50, fat: 25);

Matrix4 _body(WidgetTester t) => t.widget<Transform>(find.byKey(const ValueKey('lifter-body'))).transform;

/// How far the body is lifted (dp, negative = up).
double _top(WidgetTester t) => _body(t).storage[13];

/// A scene and the lifter, as the shell draws them.
Widget _scene({
  required String area,
  VoidCallback? onHit,
  int hitRun = 0,
  bool still = false,
  bool lifter = true,
}) =>
    MaterialApp(
      theme: pumplexTheme(Brightness.dark),
      home: MediaQuery(
        data: MediaQueryData(size: const Size(400, 800), disableAnimations: still),
        child: Column(children: [
          AreaScene(art: areaArt[area]!, scale: 2, onHit: onHit, hitRun: hitRun, count: hitRun),
          if (lifter) const SizedBox(width: 200, height: 300, child: CharacterSprite(character: _char, classId: 'paladin')),
        ]),
      ),
    );

void main() {
  setUp(() {
    LifeFx.enabled = true;
    LifeFx.gapMs = (100, 100);
    LifeFx.firstMs = (100, 100);
    LifeFx.random = () => Random(7);
    LifeFx.force = null;
  });
  tearDown(() {
    LifeFx.enabled = false;
    LifeFx.force = null;
  });

  testWidgets('breathing: the body rises 1 px in a 3 s loop, and stays still with animations off', (t) async {
    await t.pumpWidget(_scene(area: 'riptide', lifter: true));
    final heights = <double>{};
    for (var i = 0; i < 8; i++) {
      heights.add(_body(t).entry(1, 1));
      await t.pump(const Duration(milliseconds: 750));
    }
    expect(heights.length, 2, reason: 'rest and breathed-in, nothing else');
    expect(heights.reduce(max), greaterThan(1));
    await t.pumpWidget(const SizedBox());

    await t.pumpWidget(_scene(area: 'riptide', still: true));
    for (var i = 0; i < 8; i++) {
      expect(_body(t).entry(1, 1), 1.0);
      await t.pump(const Duration(milliseconds: 750));
    }
    await t.pumpWidget(const SizedBox());
  });

  test('the press dip (D207): half an art pixel shorter with the feet fixed; the breath is still 1 px without a press', () {
    ({double sx, double sy, double dy}) pose({int breath = 0, bool dip = false}) =>
        lifterPose(bounce: 0, flex: 0, jump: 0, breath: breath, rows: 64, px: 4, drop: 10, dip: dip);
    expect(pose().sy, 1.0);
    expect(pose(dip: true).sy, closeTo(1 - 0.5 / 64, 1e-9));
    expect(pose(dip: true).dy, 0, reason: 'the feet stay');
    expect(pose(breath: 2).sy, closeTo(1 + 1 / 64, 1e-9));
    expect(pose(breath: 3).sy, closeTo(1 + 1 / 64, 1e-9));
  });

  testWidgets('flex starts when hitRun goes up, and a fast second tap restarts it', (t) async {
    await t.pumpWidget(_scene(area: 'riptide', onHit: () {}));
    await t.pump(const Duration(milliseconds: 20));
    expect(_body(t).entry(0, 0), 1.0);
    await t.pumpWidget(_scene(area: 'riptide', onHit: () {}, hitRun: 1));
    await t.pump(); // post-frame: the flex starts
    await t.pump(const Duration(milliseconds: 100));
    expect(_body(t).entry(0, 0), greaterThan(1.0), reason: 'the chest is out');
    await t.pump(const Duration(milliseconds: 150)); // 250 ms in: settling
    final mid = _body(t).entry(0, 0);
    // A second set at once: starts over, so it is bigger again.
    await t.pumpWidget(_scene(area: 'riptide', onHit: () {}, hitRun: 2));
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    expect(_body(t).entry(0, 0), greaterThan(mid));
    await t.pump(const Duration(milliseconds: 400));
    expect(_body(t).entry(0, 0), closeTo(1.0, 0.001), reason: 'back to rest');
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('no flex with animations off', (t) async {
    await t.pumpWidget(_scene(area: 'riptide', onHit: () {}, still: true));
    await t.pumpWidget(_scene(area: 'riptide', onHit: () {}, hitRun: 1, still: true));
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    expect(_body(t).entry(0, 0), 1.0);
  });

  testWidgets('area swap: the lifter makes a short hop and lands in the new area', (t) async {
    var area = 'riptide';
    late StateSetter set;
    await t.pumpWidget(StatefulBuilder(builder: (c, s) {
      set = s;
      return _scene(area: area);
    }));
    await t.pump(const Duration(milliseconds: 10));
    final rest = _top(t);
    final bodyH = t.getSize(find.byKey(const ValueKey('lifter-body'))).height;
    set(() => area = 'arcade');
    LifterFx.jump.value++;
    await t.pump();
    var maxUp = 0.0;
    for (var i = 0; i < 12; i++) {
      await t.pump(const Duration(milliseconds: 50)); // 600 ms in all
      maxUp = max(maxUp, rest - _top(t));
    }
    expect(maxUp, greaterThan(bodyH * 0.2));
    expect(maxUp, lessThanOrEqualTo(bodyH * 0.4), reason: 'a short hop, inside the scene');
    expect(_top(t), closeTo(rest, 1));
    expect(_body(t).entry(1, 1), 1.0);
    expect(t.widget<AreaScene>(find.byType(AreaScene)).art.id, 'arcade');
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('no jump with animations off: the swap is instant', (t) async {
    await t.pumpWidget(_scene(area: 'riptide', still: true));
    final rest = _top(t);
    LifterFx.jump.value++;
    await t.pump();
    await t.pump(const Duration(milliseconds: 250));
    expect(_top(t), rest);
  });

  group('ambient critters', () {
    for (final area in lifeEvents.keys) {
      for (final e in lifeEvents[area]!) {
        testWidgets('$area ${e.name}: shows, a tap reacts and logs no set', (t) async {
          LifeFx.force = e.name;
          var hits = 0;
          await t.pumpWidget(_scene(area: area, onHit: () => hits++, lifter: false));
          final box = find.byKey(ValueKey('life-$area-${e.name}'));
          expect(box, findsNothing, reason: 'not before its time');
          await t.pump(const Duration(milliseconds: 100)); // the timer fires
          // Run until the critter has a tap box.
          for (var i = 0; i < 80 && box.evaluate().isEmpty; i++) {
            await t.pump(const Duration(milliseconds: 50));
          }
          expect(box, findsOneWidget);
          await t.tap(box, warnIfMissed: false);
          await t.pump(const Duration(milliseconds: 50));
          expect(hits, 0, reason: 'a critter tap is not a set');
          // The critter ends, and the next wait starts.
          await t.pump(const Duration(seconds: 12));
          expect(box, findsNothing);
          await t.pumpWidget(const SizedBox());
        });
      }
    }

    testWidgets('never two at once, and the big object still counts a set', (t) async {
      var hits = 0;
      LifeFx.gapMs = (0, 0);
      await t.pumpWidget(_scene(area: 'gainsgard', onHit: () => hits++, lifter: false));
      final live = find.byWidgetPredicate(
          (w) => w.key is ValueKey && '${(w.key as ValueKey).value}'.startsWith('life-gainsgard-'));
      for (var i = 0; i < 400; i++) {
        await t.pump(const Duration(milliseconds: 50));
        expect(live.evaluate().length, lessThanOrEqualTo(1));
      }
      await t.tap(find.byKey(const ValueKey('world-object')));
      expect(hits, 1);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('a still picture and animations off: no critters at all', (t) async {
      await t.pumpWidget(_scene(area: 'riptide', lifter: false));
      await t.pump(const Duration(seconds: 30));
      expect(find.byType(AmbientLayer), findsNothing);
      LifeFx.force = 'crab';
      await t.pumpWidget(_scene(area: 'riptide', onHit: () {}, still: true, lifter: false));
      await t.pump(const Duration(seconds: 30));
      expect(find.byKey(const ValueKey('life-riptide-crab')), findsNothing);
      await t.pumpWidget(const SizedBox());
    });
  });
}
