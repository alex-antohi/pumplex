// D437: before the first set the scene gets shorter when the card needs the
// room. The title, every set row and ONE MORE SET show with no scroll in the
// card. The lifter stays whole, and the scene keeps its pixel steps.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/plan.dart';
import 'package:gym_app/views/area_scene.dart';
import 'package:gym_app/views/coach_bubble.dart';
import 'package:gym_app/views/sprite.dart';

import 'flows/support.dart';

Plan fiveDays() => Plan([
      for (var i = 1; i <= 5; i++) PlanDay(id: 'd$i', kind: 'full', exercises: const [squat, bench]),
    ]);

/// DAY 1 on a phone [height] dp high, the squat card with [sets] set rows.
Future<Phone> open(WidgetTester t, {required double height, required int sets}) async {
  final p = await phone(t, plan: fiveDays());
  t.view.physicalSize = Size(1080, height * 3);
  t.view.devicePixelRatio = 3;
  // 1 set: the squat had one set last time. 5: ONE MORE SET twice.
  if (sets == 1) pastWorkout(p, {squat: 1}, day: 'd5');
  await p.open();
  for (var i = 3; i < sets; i++) {
    p.store.addPlannedSet(squat);
  }
  await frames(t);
  return p;
}

Rect ladderView(WidgetTester t) => t.getRect(find.descendant(of: k('set-rows'), matching: find.byType(SingleChildScrollView)).first);

void expectCardWhole(WidgetTester t, int sets) {
  expect(cardName(t), nameOf(squat));
  final view = ladderView(t);
  expect(k('set-row-${sets - 1}'), findsOneWidget);
  expect(k('set-row-$sets'), findsNothing);
  expect(t.getRect(k('set-more')).bottom, lessThanOrEqualTo(view.bottom + 0.5), reason: 'ONE MORE SET shows');
  final scroll = t.state<ScrollableState>(find.descendant(of: k('set-rows'), matching: find.byType(Scrollable)).first);
  expect(scroll.position.maxScrollExtent, 0, reason: 'the card does not scroll');
  expect(t.getRect(k('exercise-title')).top, greaterThanOrEqualTo(t.getRect(k('exercise-part')).top));
  expect(k('day-row-new'), findsOneWidget);
}

/// The scene: whole-number scale, moved by whole art pixels, and the lifter
/// whole in the world, above the card, with the bubble.
void expectSceneReadable(WidgetTester t) {
  final art = find.byType(AreaScene);
  final scale = t.widget<AreaScene>(art).scale;
  expect(scale, 2);
  final scene = t.getRect(art), part = t.getRect(k('exercise-part'));
  expect(scene.size, const Size(350, 300), reason: 'cropped, not scaled');
  // The sprite stands on the scene's floor line (art y 137).
  final lifter = t.getRect(find.byType(CharacterSprite));
  expect(lifter.bottom, closeTo(scene.top + 137 * scale, 0.5), reason: 'the lifter moves with the scene');
  expect(lifter.bottom, lessThanOrEqualTo(part.top - 8), reason: 'the feet are above the card');
  // Its sprite (64 art px at 3x) is under the top of the view, and the day
  // name does not cover its head (the sprite's top 64 dp, the middle third).
  final viewTop = t.getRect(find.ancestor(of: k('exercise-part'), matching: find.byType(Stack)).first).top;
  expect(lifter.bottom - 192 - viewTop, greaterThanOrEqualTo(12));
  final head = Rect.fromLTRB(lifter.left + lifter.width / 3, lifter.bottom - 185, lifter.right - lifter.width / 3, lifter.bottom - 121);
  if (find.byKey(const ValueKey('day-title')).evaluate().isNotEmpty) {
    expect(t.getRect(k('day-title')).overlaps(head), isFalse, reason: 'the day name ${t.getRect(k('day-title'))} covers the head $head');
  }
  expect(scene.bottom, closeTo(part.top, 0.5), reason: 'the floor is not cut');
  if (find.byType(CoachBubble).evaluate().isNotEmpty) {
    expect(t.getRect(find.byType(CoachBubble)).bottom, lessThanOrEqualTo(part.top), reason: 'the bubble is above the card');
  }
}

void main() {
  flowSetUp();

  for (final ro in [false, true]) {
    for (final height in [780.0, 791.0]) {
      for (final sets in [1, 3, 5]) {
        testWidgets('${ro ? 'RO at 1.6' : 'EN'}, 360 x ${height.round()}, $sets sets: the whole card, no scroll', (t) async {
          if (ro) bigRomanian(t);
          await open(t, height: height, sets: sets);
          expectCardWhole(t, sets);
          expectSceneReadable(t);
          final part = t.getRect(k('exercise-part'));
          debugPrint('HEIGHTS ${ro ? 'ro' : 'en'} $height $sets: card area ${part.height.round()}, scene above the card ${(part.top).round()}, lift ${402 + (ro ? 82 : 74) - part.top.round()}');
          expect(t.takeException(), isNull);
        });
      }
    }
  }

  testWidgets('a tall phone needs no shorter scene', (t) async {
    await open(t, height: 1000, sets: 3);
    final part = t.getRect(k('exercise-part')), scene = t.getRect(find.byType(AreaScene));
    expect(scene.bottom, closeTo(part.top, 0.5));
    expectCardWhole(t, 3);
  });

  testWidgets('a logged set does not move the scene, past the plan too', (t) async {
    await open(t, height: 791, sets: 1);
    final before = t.getRect(find.byType(AreaScene));
    for (var i = 0; i < 4; i++) {
      await logSet(t);
      expect(t.getRect(find.byType(AreaScene)), before);
    }
  });
}
