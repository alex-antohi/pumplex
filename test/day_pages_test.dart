// Day pages (ticket H3; D448, D450, D455, D457): before the first set a
// sideways swipe on the list changes the day: the plan days from today's, then
// + NEW WORKOUT; dots under the sign show the pages. With no plan and past
// workouts the first page is LAST TIME. The swipe is locked from the first set
// until SAVE, DISCARD or the auto-save.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/plan.dart';
import 'package:gym_app/store.dart';
import 'package:gym_app/views/chalk.dart' show ChalkSheet;

import 'flows/support.dart';

/// A sideways drag on [on] (default: the list): left is the next day.
Future<void> swipeDay(WidgetTester t, {bool back = false, Finder? on}) async {
  await t.drag(on ?? k('day-swipe'), Offset(back ? 220 : -220, 0));
  await frames(t);
}

/// The ids of the dots, left to right.
List<String> dots(WidgetTester t) {
  final found = kPrefix('day-dot-').evaluate().toList()
    ..sort((a, b) {
      double x(Element e) => (e.renderObject! as RenderBox).localToGlobal(Offset.zero).dx;
      return x(a).compareTo(x(b));
    });
  return [for (final e in found) (e.widget.key! as ValueKey<String>).value.substring('day-dot-'.length)];
}

/// A phone with insets as a real one: 36 dp on top and 24 dp at the bottom.
void insets(WidgetTester t, {double height = 780}) {
  t.view.physicalSize = Size(1080, height * 3);
  t.view.padding = const FakeViewPadding(top: 108, bottom: 72);
  t.view.viewPadding = const FakeViewPadding(top: 108, bottom: 72);
}

void main() {
  flowSetUp();

  group('the pages of a plan (D448)', () {
    testWidgets('dots for every plan day and + NEW WORKOUT; no PageView, no day rows, no LAST TIME', (t) async {
      final p = await phone(t, plan: threeDays());
      pastWorkout(p, {squat: 1}, day: 'd3');
      await p.open();
      expect(dots(t), ['d1', 'd2', 'd3', 'new']);
      expect(find.byType(PageView), findsNothing);
      expect(kPrefix('day-row-'), findsNothing);
      expect(find.text('LAST TIME'), findsNothing);
      expect(find.text('JUST TODAY'), findsNothing);
    });

    testWidgets('a swipe goes through the days from today\'s, to + NEW WORKOUT, and round', (t) async {
      final p = await phone(t, plan: threeDays());
      pastWorkout(p, {squat: 1}, day: 'd1');
      await p.open();
      expect(dayTitle(t), dayName(p, 'd2'));
      expect(dots(t), ['d2', 'd3', 'd1', 'new']);
      await swipeDay(t);
      expect(dayTitle(t), dayName(p, 'd3'));
      expect(cardName(t), nameOf(deadlift));
      await swipeDay(t);
      expect(dayTitle(t), dayName(p, 'd1'));
      await swipeDay(t);
      expect(dayTitle(t), 'NEW WORKOUT');
      expect(k('day-new'), findsOneWidget);
      expect(k('today-open-chalk'), findsNothing);
      expect(bubble(t), 'A new plan day.');
      await swipeDay(t);
      expect(dayTitle(t), dayName(p, 'd2'), reason: 'round, as every carousel');
      await swipeDay(t, back: true);
      expect(dayTitle(t), 'NEW WORKOUT');
      expect(p.savedWorkoutOpen, isFalse, reason: 'looking saves nothing');
    });

    testWidgets('a dot tap opens its day', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await tapKey(t, 'day-dot-d3');
      expect(dayTitle(t), dayName(p, 'd3'));
      expect(k('day-today'), findsNothing);
      await tapKey(t, 'day-dot-d1');
      expect(k('day-today'), findsOneWidget);
    });

    testWidgets('the swipe works on a title, on a thin row, on the end block and on the open row\'s buttons', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await swipeDay(t, on: inSection(squat, 'exercise-title'));
      expect(dayTitle(t), dayName(p, 'd2'));
      await swipeDay(t, back: true, on: inSection(row, 'set-row-1'));
      expect(dayTitle(t), dayName(p, 'd1'));
      await t.ensureVisible(k('today-open-chalk'));
      await frames(t, 2);
      await swipeDay(t, on: k('today-open-chalk'));
      expect(dayTitle(t), dayName(p, 'd2'));
      expect(find.byType(ChalkSheet), findsNothing);
      // H5: the open row takes no drag of its own any more.
      final kg = p.store.nextSetLog(squat).kg;
      await swipeDay(t, back: true, on: k('kg-up'));
      expect(dayTitle(t), dayName(p, 'd1'));
      await swipeDay(t, on: k('kg-up'));
      await swipeDay(t, back: true);
      expect(p.store.nextSetLog(squat).kg, kg, reason: 'a swipe is no step');
    });

    testWidgets('the new day\'s list starts at the top', (t) async {
      final p = await phone(t,
          plan: Plan([
            const PlanDay(id: 'd1', kind: 'push', exercises: [squat, bench, row, curl]),
            const PlanDay(id: 'd2', kind: 'pull', exercises: [deadlift, squat, bench, row]),
          ]));
      await p.open();
      await t.drag(k('day-swipe'), const Offset(0, -400));
      await frames(t);
      await swipeDay(t);
      expect(dayTitle(t), dayName(p, 'd2'));
      expect(t.getTopLeft(section(deadlift)).dy, closeTo(t.getTopLeft(k('exercise-list')).dy, 4));
    });
  });

  group('the swipe locks from the first set (D448, D457)', () {
    testWidgets('no swipe and no dots in a workout; the trash of the only set unlocks', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await logSet(t);
      expect(dots(t), isEmpty);
      await swipeDay(t);
      await swipeDay(t, back: true);
      expect(dayTitle(t), dayName(p, 'd1'));
      expect(p.store.openSession!.totalSets, 1);
      await trashSet(t, 0, id: squat);
      expect(dots(t), ['d1', 'd2', 'd3', 'new']);
      await swipeDay(t);
      expect(dayTitle(t), dayName(p, 'd2'));
    });

    for (final discard in [false, true]) {
      testWidgets('${discard ? 'DISCARD' : 'SAVE'} unlocks', (t) async {
        final p = await phone(t, plan: threeDays());
        await p.open();
        await logSet(t);
        await (discard ? finishAndDiscard(t) : finishAndSave(t));
        expect(dots(t), isNotEmpty);
        final first = dayTitle(t);
        await swipeDay(t);
        expect(dayTitle(t), isNot(first));
      });
    }

    testWidgets('the workout\'s day was removed: the trash of the only set opens today\'s page', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await logSet(t);
      await tapKey(t, 'day-edit');
      await tapText(t, 'REMOVE DAY');
      await tapText(t, 'REMOVE');
      await trashSet(t, 0, id: squat);
      expect(dayTitle(t), dayName(p, 'd2'));
      expect(dots(t), ['d2', 'd3', 'new']);
    });

    testWidgets('the auto-save unlocks', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await logSet(t);
      p.now = p.now.add(const Duration(hours: 5));
      await p.open();
      expect(p.store.started, isFalse);
      expect(dots(t), ['d2', 'd3', 'd1', 'new']);
    });
  });

  group('with no plan (D450)', () {
    testWidgets('past workouts: LAST TIME, then + NEW WORKOUT; LOG SET repeats in one tap', (t) async {
      final p = await phone(t);
      pastWorkout(p, {curl: 2, row: 1});
      await p.open();
      expect(dots(t), ['last', 'new']);
      expect(dayTitle(t), 'LAST TIME');
      expect(find.descendant(of: section(curl), matching: k('set-row-1')), findsOneWidget);
      expect(find.text('BUILD A PLAN'), findsOneWidget);
      await swipeDay(t);
      expect(dayTitle(t), 'NEW WORKOUT');
      expect(find.text('BUILD A PLAN'), findsOneWidget);
      await swipeDay(t);
      await tapKey(t, 'dialogue-done'); // one tap: history gives the reps
      expect(p.store.openSession!.from!.kind, 'last');
      expect(p.store.plan, isNull);
    });

    testWidgets('+ NEW WORKOUT opens CHALK; the first pick makes DAY 1 (D483)', (t) async {
      final p = await phone(t);
      pastWorkout(p, {curl: 1});
      await p.open();
      await swipeDay(t);
      await tapKey(t, 'day-new');
      expect(find.byType(ChalkSheet), findsOneWidget);
      expect(p.store.plan, isNull);
      p.store.addToToday(squat);
      expect(p.store.plan!.days.single.exercises, [squat]);
    });

    testWidgets('no history: one page, no dots, the empty card with + ADD EXERCISE and BUILD A PLAN', (t) async {
      final p = await phone(t);
      await p.open();
      expect(dots(t), isEmpty);
      await swipeDay(t);
      expect(k('today-empty-card'), findsOneWidget);
      expect(find.text('+ ADD EXERCISE'), findsOneWidget);
      expect(find.text('BUILD A PLAN'), findsOneWidget);
      expect(k('day-new'), findsNothing);
    });

    testWidgets('+ ADD EXERCISE on the empty card makes DAY 1 of a plan (D455)', (t) async {
      final p = await phone(t);
      await p.open();
      await tapKey(t, 'today-open-chalk');
      p.store.addToToday(squat);
      p.store.addToToday(bench);
      await phoneBack(t);
      expect(p.store.plan!.days.single.exercises, [squat, bench]);
      expect(dayTitle(t), 'DAY 1');
      expect(openExercise(t), bench, reason: 'the newest pick is open, as on a plan day (D460)');
      await p.open();
      expect(p.store.todayIds, [squat, bench]);
    });

    testWidgets('CHALK closed with no pick makes no plan', (t) async {
      final p = await phone(t);
      await p.open();
      await tapKey(t, 'today-open-chalk');
      await phoneBack(t);
      expect(p.store.plan, isNull);
      expect(find.text('BUILD A PLAN'), findsOneWidget);
    });
  });

  group('+ NEW WORKOUT on a plan (D455)', () {
    testWidgets('CHALK first; the first pick makes a new plan day at the end (D483)', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await tapKey(t, 'day-dot-new');
      await tapKey(t, 'day-new');
      expect(find.byType(ChalkSheet), findsOneWidget);
      expect(p.store.plan!.days.length, 3);
      p.store.addToToday(squat);
      await phoneBack(t);
      expect(p.store.plan!.days.length, 4);
      expect(dayTitle(t), 'DAY 4');
      expect(dots(t), ['d1', 'd2', 'd3', p.store.plan!.days.last.id, 'new']);
    });

    testWidgets('a full plan: the button does nothing and the Buddy says so', (t) async {
      final p = await phone(t,
          plan: Plan([for (var i = 1; i <= maxPlanDays; i++) PlanDay(id: 'd$i', kind: 'push', exercises: const [squat])]));
      await p.open();
      await tapKey(t, 'day-dot-new');
      expect(bubble(t), 'PLAN IS FULL.');
      await tapKey(t, 'day-new');
      expect(find.byType(ChalkSheet), findsNothing);
      expect(p.store.plan!.days.length, maxPlanDays);
    });
  });

  group('the dots on a real phone', () {
    for (final height in [780.0, 791.0]) {
      for (final ro in [false, true]) {
        testWidgets('360 x ${height.round()} dp, ${ro ? 'Romanian 1.6' : 'English'}: under the sign, clear of the bubble',
            (t) async {
          if (ro) bigRomanian(t);
          final p = await phone(t,
              plan: Plan([for (var i = 1; i <= maxPlanDays; i++) PlanDay(id: 'd$i', kind: 'push', exercises: const [squat, bench])]));
          insets(t, height: height);
          await p.open();
          expect(t.takeException(), isNull);
          final screen = Offset.zero & Size(360, height);
          final sign = t.getRect(k('day-edit'));
          final said = t.getRect(k('coach-bubble'));
          for (final id in dots(t)) {
            final dot = t.getRect(find.descendant(of: k('day-dot-$id'), matching: find.byType(AnimatedContainer)).last);
            expect(screen.contains(dot.topLeft) && screen.contains(dot.bottomRight), isTrue, reason: id);
            expect(dot.top, greaterThanOrEqualTo(sign.bottom - 0.5), reason: '$id under the sign');
            expect(dot.bottom, lessThanOrEqualTo(said.top + 0.5), reason: '$id over the bubble');
          }
          await tapKey(t, 'day-dot-new');
          expect(t.takeException(), isNull);
          await t.ensureVisible(k('day-new'));
          await frames(t, 2);
          expect(screen.contains(t.getRect(k('day-new')).center), isTrue);
        });
      }
    }
  });

  test('the free card\'s picks are not phone state any more (D455)', () {
    expect(LogStore.newKey, 'new');
  });
}
