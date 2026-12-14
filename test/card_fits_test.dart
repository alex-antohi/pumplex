// The list under the fixed scene (D440, D441): the title and the open row of
// an exercise show at once, every set row and ONE MORE SET scroll into view
// whole, and the next exercise follows directly. The lifter stays whole, and
// the scene keeps its pixel steps.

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

/// The part of the list that shows.
Rect listView(WidgetTester t) => t.getRect(k('exercise-list'));

/// [f] lies whole in the list, with no scroll.
void expectInView(WidgetTester t, Finder f, String what) {
  final r = t.getRect(f), view = listView(t);
  expect(r.top, greaterThanOrEqualTo(view.top - 0.5), reason: '$what is cut at the top: $r in $view');
  expect(r.bottom, lessThanOrEqualTo(view.bottom + 0.5), reason: '$what is cut at the bottom: $r in $view');
}

/// [f] lies whole in the list after a scroll to it.
Future<void> expectWhole(WidgetTester t, Finder f, String what) async {
  await t.ensureVisible(f);
  await frames(t, 2);
  expectInView(t, f, what);
}

/// The whole squat card: the title and the open row at once, then every row,
/// then (its rows logged: D447) ONE MORE SET.
Future<void> expectCardWhole(WidgetTester t, Phone p, int sets) async {
  expect(cardName(t), nameOf(squat));
  expectInView(t, inSection(squat, 'exercise-title'), 'the title');
  expectInView(t, k('open-set'), 'the open row');
  expect(inSection(squat, 'set-row-${sets - 1}'), findsOneWidget);
  expect(inSection(squat, 'set-row-$sets'), findsNothing);
  // The next exercise is directly below.
  expect(t.getRect(section(bench)).top, closeTo(t.getRect(section(squat)).bottom, 0.5));
  final scene = t.getRect(find.byType(AreaScene));
  for (var i = 0; i < sets; i++) {
    await expectWhole(t, inSection(squat, 'set-row-$i'), 'set row $i');
  }
  // With no workout on: the rows of HOME follow the section (D374).
  if (!p.store.started) await expectWhole(t, k('day-row-new'), '+ NEW WORKOUT');
  while (p.store.setsToday(squat) < sets) {
    await logSet(t);
  }
  await expectWhole(t, inSection(squat, 'set-more'), 'ONE MORE SET');
  expect(t.getRect(find.byType(AreaScene)), scene, reason: 'a scroll of the list never moves the scene');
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
        testWidgets('${ro ? 'RO at 1.6' : 'EN'}, 360 x ${height.round()}, $sets sets: every row shows whole, the scene stays', (t) async {
          if (ro) bigRomanian(t);
          final p = await open(t, height: height, sets: sets);
          expectSceneReadable(t);
          await expectCardWhole(t, p, sets);
          expect(t.takeException(), isNull);
        });
      }
    }
  }

  testWidgets('a tall phone: the whole squat section shows with no scroll', (t) async {
    final p = await open(t, height: 1000, sets: 3);
    // The open row on the last planned set: ONE MORE SET shows too (D447),
    // the section at its longest.
    p.store.addSet(squat);
    p.store.addSet(squat);
    await frames(t);
    final part = t.getRect(k('exercise-part')), scene = t.getRect(find.byType(AreaScene));
    expect(scene.bottom, closeTo(part.top, 0.5));
    expectInView(t, inSection(squat, 'set-more'), 'ONE MORE SET');
    await expectCardWhole(t, p, 3);
  });

  testWidgets('a logged set does not move the scene, past the plan too', (t) async {
    final p = await open(t, height: 791, sets: 1);
    final before = t.getRect(find.byType(AreaScene));
    for (var i = 0; i < 4; i++) {
      if (i > 0) await tapOn(t, inSection(squat, 'set-more')); // past the plan (D447)
      await logSet(t);
      expect(t.getRect(find.byType(AreaScene)), before);
    }
    expect(p.store.setsToday(squat), 4);
  });
}
