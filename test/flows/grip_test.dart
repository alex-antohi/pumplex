// The grip (owner, 24 Dec 2026): six dots on an exercise title and on the day
// name show that the card and the day can be moved. A drag on the grip lifts
// at once, with no hold. The hold on the title stays (lift_exercise_test,
// day_drag_test).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/views/lift.dart' show LiftGrip;

import 'support.dart';

Finder gripOf(String id) => inSection(id, 'exercise-grip');

/// A thumb goes down on [f] and moves at once, with no hold, to [to].
Future<TestGesture> dragAtOnce(WidgetTester t, Finder f, Offset to) async {
  final from = t.getCenter(f);
  final thumb = await t.startGesture(from);
  await t.pump(const Duration(milliseconds: 16));
  await dragTo(t, thumb, to, from: from);
  return thumb;
}

void main() {
  flowSetUp();

  for (final ro in [false, true]) {
    final where = ro ? 'RO at 1.6' : 'EN';

    testWidgets('$where: each card title and the day name start with a grip that covers no text', (t) async {
      if (ro) bigRomanian(t);
      final p = await phone(t, plan: threeDays());
      await p.open();
      for (final id in p.store.todayIds) {
        final grip = t.getRect(gripOf(id)), name = t.getRect(inSection(id, 'exercise-title-area'));
        expect(grip.width, LiftGrip.width);
        expect(grip.height, greaterThanOrEqualTo(44), reason: 'a thumb finds it');
        expect(grip.right, lessThanOrEqualTo(name.left), reason: 'grip $grip, name $name');
        expect(find.descendant(of: gripOf(id), matching: find.byWidgetPredicate((w) => w is Image)), findsOneWidget);
      }
      final box = t.getRect(k('day-title-box')), grip = t.getRect(k('day-grip'));
      expect(box.contains(grip.center), isTrue);
      expect(grip.width, LiftGrip.width);
      final name = find.descendant(of: k('day-title-box'), matching: find.byType(Text)).first;
      expect(grip.right, lessThanOrEqualTo(t.getRect(name).left + 0.5), reason: 'grip $grip, name ${t.getRect(name)}');
      expect(t.takeException(), isNull);
    });

    testWidgets('$where: a drag on a card grip lifts the card at once and the drop writes the plan day', (t) async {
      if (ro) bigRomanian(t);
      final p = await phone(t, plan: threeDays());
      await p.open();
      expect(p.store.todayIds, [squat, bench]);
      final to = t.getCenter(inSection(bench, 'exercise-title-area')) + const Offset(0, 30);
      final thumb = await dragAtOnce(t, gripOf(squat), to);
      expect(k('lift-float'), findsOneWidget, reason: 'held with no hold time');
      expect(k('lift-trash-place'), findsOneWidget);
      await release(t, thumb);
      expect(p.store.todayIds, [bench, squat]);
      expect(p.store.plan!.dayById('d1')!.exercises, [bench, squat]);
      expect(k('lift-float'), findsNothing);
    });
  }

  testWidgets('a tap on a grip lifts nothing and moves nothing', (t) async {
    final p = await phone(t, plan: threeDays());
    await p.open();
    await t.tap(gripOf(bench));
    await frames(t);
    expect(k('lift-float'), findsNothing);
    expect(p.store.todayIds, [squat, bench]);
    expect(t.takeException(), isNull);
  });

  testWidgets('a thumb that stays still on a grip lifts after the hold time, as on the title', (t) async {
    final p = await phone(t, plan: threeDays());
    await p.open();
    final thumb = await longPress(t, gripOf(squat));
    expect(k('lift-float'), findsOneWidget);
    await release(t, thumb);
    expect(p.store.todayIds, [squat, bench]);
    final day = await longPress(t, k('day-grip'));
    expect(k('day-rows'), findsOneWidget);
    await release(t, day);
  });

  testWidgets('a drag on the day grip holds the day at once: the day rows show', (t) async {
    final p = await phone(t, plan: threeDays());
    await p.open();
    final from = t.getCenter(k('day-grip'));
    final thumb = await dragAtOnce(t, k('day-grip'), from + const Offset(0, 40));
    expect(k('day-rows'), findsOneWidget, reason: 'the day is held');
    await release(t, thumb);
    expect(k('day-rows'), findsNothing);
    expect([for (final d in p.store.plan!.days) d.id], ['d1', 'd2', 'd3']);
  });

  testWidgets('a tap on the day name beside the grip still opens the name edit', (t) async {
    final p = await phone(t, plan: threeDays());
    await p.open();
    final box = t.getRect(k('day-title-box'));
    await t.tapAt(Offset(box.right - 20, box.center.dy));
    await frames(t);
    expect(k('day-name-field'), findsOneWidget);
  });

  testWidgets('with no plan there is no day to move: no day grip', (t) async {
    final p = await phone(t);
    await p.open();
    expect(k('day-grip'), findsNothing, reason: 'no plan: no day to move');
  });
}
