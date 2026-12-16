// The day swipe (home cards, D482, D485, D486): the pages follow the finger and
// snap by position and speed, there is no wrap-around, the pages go in plan
// order and the Home opens on today's; the title row's name slides with its
// page; a day opens only when the swipe settles.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/store.dart';

import 'support.dart';

/// The app on a 360 x [height] dp phone with real insets. d1 was trained, so
/// today is d2.
Future<Phone> open(WidgetTester t, {double height = 780, bool ro = false}) async {
  if (ro) bigRomanian(t);
  final p = await phone(t, plan: threeDays());
  pastWorkout(p, {squat: 1}, day: 'd1');
  t.view.physicalSize = Size(1080, height * 3);
  t.view.padding = const FakeViewPadding(top: 108, bottom: 72);
  t.view.viewPadding = const FakeViewPadding(top: 108, bottom: 72);
  await p.open();
  return p;
}

/// A thumb down in the middle of the day list.
Future<TestGesture> touch(WidgetTester t) => t.startGesture(dayPoint(t));

/// [g] moves by [dx] in small steps, and stays.
Future<void> slide(WidgetTester t, TestGesture g, double dx) async {
  for (var i = 0; i < 10; i++) {
    await g.moveBy(Offset(dx / 10, 0));
    await t.pump(const Duration(milliseconds: 16));
  }
}

double listLeft(WidgetTester t) => t.getTopLeft(k('exercise-list')).dx;

/// The left of the day name.
double nameLeft(WidgetTester t, String text) => t.getTopLeft(find.text(text).first).dx;

List<String> squares(WidgetTester t) {
  final found = kPrefix('day-sq-').evaluate().toList()
    ..sort((a, b) {
      double x(Element e) => (e.renderObject! as RenderBox).localToGlobal(Offset.zero).dx;
      return x(a).compareTo(x(b));
    });
  return [for (final e in found) (e.widget.key! as ValueKey<String>).value.substring('day-sq-'.length)];
}

void main() {
  flowSetUp();

  for (final height in [780.0, 791.0]) {
    for (final ro in [false, true]) {
      final where = '${ro ? 'RO at 1.6' : 'EN'}, 360 x ${height.round()}';

      group(where, () {
        testWidgets('the pages follow the finger, the name slides, the squares stay; nothing opens before the swipe settles', (t) async {
          final p = await open(t, height: height, ro: ro);
          expect(dayTitle(t), dayName(p, 'd2'));
          expect(listLeft(t), 0);
          final restName = nameLeft(t, dayName(p, 'd2'));
          final squaresAt = {for (final id in squares(t)) id: t.getTopLeft(k('day-sq-$id'))};
          var opened = 0;
          p.store.addListener(() => opened++);

          final g = await touch(t);
          await slide(t, g, -150);
          // The next page is in view beside this one, and the finger moves both.
          expect(listLeft(t), inInclusiveRange(-160, -100));
          expect(section(deadlift), findsOneWidget, reason: 'the next page peeks in');
          expect(t.getTopLeft(section(deadlift)).dx, inInclusiveRange(200, 260));
          expect(t.getTopLeft(section(row)).dx, lessThan(0), reason: 'the open page moved');
          // The name slides with its page; the incoming name comes behind it.
          expect(nameLeft(t, dayName(p, 'd2')), lessThan(restName - 20));
          expect(find.text(dayName(p, 'd3')), findsWidgets, reason: 'the next name slides in');
          // The squares stay, and the open day is still the old one.
          for (final id in squares(t)) {
            expect(t.getTopLeft(k('day-sq-$id')), squaresAt[id]);
          }
          expect(p.store.cardKey, 'd2');
          expect(opened, 0, reason: 'a half swipe opens nothing');

          // Less than half in view and slow: it falls back.
          await g.up();
          await frames(t);
          expect(p.store.cardKey, 'd2');
          expect(opened, 0, reason: 'the draft is kept');
          expect(dayTitle(t), dayName(p, 'd2'));
          expect(listLeft(t), 0);
          expect(section(deadlift), findsNothing);
        });

        testWidgets('a release with the next page more than half in view snaps to it, and opens it when it rests', (t) async {
          final p = await open(t, height: height, ro: ro);
          final g = await touch(t);
          await slide(t, g, -240);
          expect(p.store.cardKey, 'd2');
          await g.up();
          expect(p.store.cardKey, 'd2', reason: 'a day opens only when the swipe settles');
          await frames(t);
          expect(p.store.cardKey, 'd3');
          expect(dayTitle(t), dayName(p, 'd3'));
          expect(listLeft(t), 0);
          expect(section(deadlift), findsOneWidget);
          expect(find.byKey(const ValueKey('square-on')), findsOneWidget);
          expect(t.getTopLeft(find.descendant(of: k('day-sq-d3'), matching: k('square-on'))).dx, greaterThan(200));
          expect(nameLeft(t, dayName(p, 'd3')), lessThan(60), reason: 'the name stands at the left again');
        });
      });
    }
  }

  testWidgets('a short fast flick goes one page on, a slow short drag does not; back too', (t) async {
    final p = await open(t);
    await t.flingFrom(dayPoint(t), const Offset(-60, 0), 1500);
    await frames(t);
    expect(dayTitle(t), dayName(p, 'd3'));
    await t.flingFrom(dayPoint(t), const Offset(60, 0), 1500);
    await frames(t);
    expect(dayTitle(t), dayName(p, 'd2'));
    final g = await touch(t);
    await slide(t, g, -60);
    await g.up();
    await frames(t);
    expect(dayTitle(t), dayName(p, 'd2'), reason: 'slow and short: it stays');
    final back = await touch(t);
    await slide(t, back, 100);
    await back.up();
    await frames(t);
    expect(dayTitle(t), dayName(p, 'd2'));
  });

  testWidgets('a slow drag of more than half back to the page before goes back', (t) async {
    final p = await open(t);
    await t.dragFrom(dayPoint(t), const Offset(220, 0));
    await frames(t);
    expect(dayTitle(t), dayName(p, 'd1'));
  });

  group('no wrap-around, the ends bounce (D482)', () {
    testWidgets('a pull past the first day bounces back and stays', (t) async {
      final p = await open(t);
      await tapKey(t, 'day-sq-d1');
      expect(dayTitle(t), dayName(p, 'd1'));
      final g = await touch(t);
      await slide(t, g, 120);
      expect(listLeft(t), greaterThan(0), reason: 'it gives way past the end');
      expect(listLeft(t), lessThan(120), reason: 'but pulls back');
      expect(find.text('NEW WORKOUT'), findsNothing, reason: 'nothing wraps in from the other end');
      await g.up();
      await frames(t);
      expect(listLeft(t), 0);
      expect(dayTitle(t), dayName(p, 'd1'));
      await t.dragFrom(dayPoint(t), const Offset(220, 0));
      await frames(t);
      expect(dayTitle(t), dayName(p, 'd1'));
    });

    testWidgets('a pull past + NEW WORKOUT bounces back and stays', (t) async {
      final p = await open(t);
      await tapKey(t, 'day-sq-new');
      expect(dayTitle(t), 'NEW WORKOUT');
      final g = await touch(t);
      await slide(t, g, -120);
      expect(listLeft(t), lessThan(0));
      await g.up();
      await frames(t);
      expect(listLeft(t), 0);
      expect(dayTitle(t), 'NEW WORKOUT');
      await t.flingFrom(dayPoint(t), const Offset(-60, 0), 1500);
      await frames(t);
      expect(dayTitle(t), 'NEW WORKOUT');
      expect(p.store.dayPages.last, 'new');
    });
  });

  group('the order of the pages (D485)', () {
    testWidgets('plan order, then + NEW WORKOUT, opening on today\'s page', (t) async {
      final p = await open(t);
      expect(p.store.dayPages, ['d1', 'd2', 'd3', 'new']);
      expect(squares(t), ['d1', 'd2', 'd3', 'new']);
      expect(dayTitle(t), dayName(p, 'd2'), reason: 'today is the day after the last trained one');
      expect(find.descendant(of: k('day-sq-d2'), matching: k('square-today')), findsOneWidget);
      await t.dragFrom(dayPoint(t), const Offset(220, 0));
      await frames(t);
      expect(dayTitle(t), dayName(p, 'd1'), reason: 'the day before today is on the left');
    });

    testWidgets('a day move keeps today on its place and renames unnamed days; the Home opens on the new today', (t) async {
      final p = await open(t);
      expect(dayName(p, 'd2'), 'DAY 2');
      p.store.moveDayTo('d2', 0);
      await frames(t);
      expect(p.store.dayPages, ['d2', 'd1', 'd3', 'new']);
      expect(p.store.nextPlanDay!.id, 'd1', reason: 'D620: today is place 2; the day that lands there is today');
      expect(squares(t), ['d2', 'd1', 'd3', 'new']);
      expect(dayTitle(t), 'DAY 1', reason: 'an unnamed day is named by its place');
      expect(dayName(p, 'd2'), 'DAY 1');
      await p.open();
      expect(dayTitle(t), dayName(p, 'd1'));
      expect(dayTitle(t), 'DAY 2');
    });

    testWidgets('a day removed changes today\'s page', (t) async {
      final p = await open(t);
      p.store.removePlanDay('d2');
      await frames(t);
      expect(p.store.dayPages, ['d1', 'd3', 'new']);
      await p.open();
      expect(p.store.nextPlanDay!.id, 'd3');
      expect(dayTitle(t), dayName(p, 'd3'));
    });
  });

  testWidgets('a one-off card with a plan comes first; a swipe goes on to the plan days', (t) async {
    final p = await open(t);
    p.store.openCard(LogStore.freeKey);
    await p.show();
    expect(find.byKey(const ValueKey('exercise-list')), findsOneWidget);
    await t.dragFrom(dayPoint(t), const Offset(-220, 0));
    await frames(t);
    expect(p.store.cardKey, 'd1');
    expect(dayTitle(t), dayName(p, 'd1'));
  });

  group('neighbour pages and the lock', () {
    testWidgets('a neighbour page takes no tap', (t) async {
      final p = await open(t);
      final g = await touch(t);
      await slide(t, g, -240);
      final title = find.descendant(of: section(deadlift), matching: k('exercise-title-area'));
      expect(title, findsOneWidget);
      final at = t.getCenter(title);
      expect(at.dx, inInclusiveRange(0, 360));
      expect(title.hitTestable(), findsNothing);
      expect(k('today-open-chalk').hitTestable(), findsNothing, reason: 'no end block of the neighbour takes a tap');
      await g.up();
      await frames(t);
      expect(p.store.cardKey, 'd3');
    });

    testWidgets('from the first set the pages do not follow the finger', (t) async {
      final p = await open(t);
      await logSet(t);
      final g = await touch(t);
      await slide(t, g, -200);
      expect(listLeft(t), 0);
      expect(section(deadlift), findsNothing);
      await g.up();
      await frames(t);
      expect(p.store.cardKey, 'd2');
      expect(p.store.started, isTrue);
    });

    testWidgets('from the first set a left swipe on a closed logged row removes it and keeps the day (D509)', (t) async {
      final p = await open(t);
      await logSet(t);
      final day = p.store.cardKey;
      final id = p.store.todayIds.firstWhere((x) => p.store.setsToday(x) > 0);
      await deleteSet(t, 0, id: id);
      expect(p.store.openSession?.totalSets ?? 0, 0);
      expect(p.store.started, isFalse);
      expect(p.store.cardKey, day);
    });

    testWidgets('a sideways slip on a held +/- button does not drag the page', (t) async {
      final p = await open(t);
      final before = p.store.nextSetLog(row).kg;
      final g = await t.startGesture(t.getCenter(k('kg-up')));
      await frames(t, 14); // 700 ms: the hold repeats
      await slide(t, g, -250);
      expect(listLeft(t), 0, reason: 'the page stays');
      expect(section(deadlift), findsNothing);
      await g.up();
      await frames(t);
      expect(p.store.cardKey, 'd2');
      expect(dayTitle(t), dayName(p, 'd2'));
      expect(p.store.nextSetLog(row).kg, isNot(before), reason: 'the hold stepped');
      // The page follows the finger again after the hold.
      await t.dragFrom(dayPoint(t), const Offset(-220, 0));
      await frames(t);
      expect(dayTitle(t), dayName(p, 'd3'));
    });
  });

  testWidgets('reduced motion (D486): the page follows the finger and settles at once', (t) async {
    final p = await open(t);
    t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await t.pump();
    final g = await touch(t);
    await slide(t, g, -240);
    expect(listLeft(t), lessThan(-100), reason: 'it still follows the finger');
    await g.up();
    await t.pump();
    debugPrint("DBG left=${listLeft(t)} key=${p.store.cardKey}");
    await t.pump(const Duration(milliseconds: 16));
    await t.pump(const Duration(milliseconds: 16));
    expect(p.store.cardKey, 'd3');
    expect(listLeft(t), 0);
    await tapKey(t, 'day-sq-d1');
    await t.pump();
    expect(dayTitle(t), dayName(p, 'd1'), reason: 'a square tap does not slide');
  });
}

