// Day pages (ticket H3; D448, D450, D455, D457): before the first set a
// sideways swipe on the list changes the day: the plan days from today's, then
// + NEW WORKOUT; the squares of the title row show the pages (D475). With no plan and past
// workouts the first page is LAST TIME. The swipe is locked from the first set
// until SAVE, DISCARD or the auto-save.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/plan.dart';
import 'package:gym_app/store.dart';
import 'package:gym_app/views/chalk.dart' show ChalkSheet;

import 'flows/support.dart';
import 'swipe_log.dart';

/// A sideways drag on [on] (default: the list, off the open set, D506):
/// left is the next day.
Future<void> swipeDay(WidgetTester t, {bool back = false, Finder? on}) async {
  final by = Offset(back ? 220 : -220, 0);
  on == null ? await t.dragFrom(dayPoint(t), by) : await t.drag(on, by);
  await frames(t);
}

/// The ids of the day squares, left to right.
List<String> dots(WidgetTester t) {
  final found = kPrefix('day-sq-').evaluate().toList()
    ..sort((a, b) {
      double x(Element e) => (e.renderObject! as RenderBox).localToGlobal(Offset.zero).dx;
      return x(a).compareTo(x(b));
    });
  return [for (final e in found) (e.widget.key! as ValueKey<String>).value.substring('day-sq-'.length)];
}

void main() {
  flowSetUp();

  group('the pages of a plan (D448)', () {
    testWidgets('squares for every plan day and + NEW WORKOUT; one page view, no day rows, no LAST TIME', (t) async {
      final p = await phone(t, plan: threeDays());
      pastWorkout(p, {squat: 1}, day: 'd3');
      await p.open();
      expect(dots(t), ['d1', 'd2', 'd3', 'new']);
      expect(find.byType(PageView), findsOneWidget);
      expect(kPrefix('day-row-'), findsNothing);
      expect(find.text('LAST TIME'), findsNothing);
      expect(find.text('JUST TODAY'), findsNothing);
    });

    testWidgets('a swipe goes through the days in plan order, from today\'s, to + NEW WORKOUT; no wrap-around (D482, D485)', (t) async {
      final p = await phone(t, plan: threeDays());
      pastWorkout(p, {squat: 1}, day: 'd1');
      await p.open();
      expect(dayTitle(t), dayName(p, 'd2'));
      expect(dots(t), ['d1', 'd2', 'd3', 'new']);
      await swipeDay(t);
      expect(dayTitle(t), dayName(p, 'd3'));
      await tapOn(t, inSection(deadlift, 'set-row-0')); // not today: a tap opens the row (D501)
      expect(cardName(t), nameOf(deadlift));
      await swipeDay(t);
      expect(dayTitle(t), 'REORDER DAYS');
      expect(k('day-reorder-list'), findsOneWidget, reason: 'the + page is REORDER DAYS: its days (owner, 17 Dec 2026)');
      expect(k('today-open-chalk'), findsNothing);
      expect(bubble(t), 'A new plan day.');
      await swipeDay(t);
      expect(dayTitle(t), 'REORDER DAYS', reason: 'the end: no wrap-around');
      // REORDER DAYS shows on this page and takes no swipe (owner, 17 Dec
      // 2026): a day square leaves it.
      await tapKey(t, 'day-sq-d3');
      await frames(t, 12);
      expect(dayTitle(t), dayName(p, 'd3'));
      await swipeDay(t, back: true);
      await swipeDay(t, back: true);
      expect(dayTitle(t), dayName(p, 'd1'));
      await swipeDay(t, back: true);
      expect(dayTitle(t), dayName(p, 'd1'), reason: 'the first day is the other end');
      expect(p.savedWorkoutOpen, isFalse, reason: 'looking saves nothing');
    });

    testWidgets('a square tap opens its day', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await tapKey(t, 'day-sq-d3');
      expect(dayTitle(t), dayName(p, 'd3'));
      expect(todayShown, findsNothing);
      await tapKey(t, 'day-sq-d1');
      expect(todayShown, findsOneWidget);
    });

    testWidgets('the swipe works on a title, on a thin row, on the end block and on the open set', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await swipeDay(t, on: inSection(squat, 'exercise-title'));
      expect(dayTitle(t), dayName(p, 'd2'));
      await swipeDay(t, back: true, on: inSection(row, 'set-row-0'));
      expect(dayTitle(t), dayName(p, 'd1'));
      await t.ensureVisible(k('today-open-chalk'));
      await frames(t, 2);
      await swipeDay(t, on: k('today-open-chalk'));
      expect(dayTitle(t), dayName(p, 'd2'));
      expect(find.byType(ChalkSheet), findsNothing);
      // No set row swipes now (owner, 16 Dec 2026): a sideways swipe on the open
      // set's buttons changes the day and logs nothing.
      final kg = p.store.nextSetLog(row).kg;
      await swipeDay(t, on: inSection(row, 'set-kg-0'));
      expect(dayTitle(t), dayName(p, 'd3'));
      expect(p.store.nextSetLog(row).kg, kg, reason: 'a swipe is no step');
      expect(p.store.openSession?.totalSets ?? 0, 0, reason: 'a swipe logs nothing');
      await swipeDay(t, back: true);
      expect(dayTitle(t), dayName(p, 'd2'));
    });

    testWidgets('the new day\'s list starts at the top', (t) async {
      final p = await phone(t,
          plan: Plan([
            const PlanDay(id: 'd1', kind: 'push', exercises: [squat, bench, row, curl]),
            const PlanDay(id: 'd2', kind: 'pull', exercises: [deadlift, squat, bench, row]),
          ]));
      await p.open();
      await t.dragFrom(dayPoint(t), const Offset(0, -400));
      await frames(t);
      await swipeDay(t);
      expect(dayTitle(t), dayName(p, 'd2'));
      // 8 dp of room over the first card.
      expect(t.getTopLeft(section(deadlift)).dy, closeTo(t.getTopLeft(k('exercise-list')).dy + 8, 4));
    });
  });

  group('the swipe locks from the first set (D448, D457)', () {
    testWidgets('no swipe and no square tap in a workout; the trash of the only set unlocks', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await logSet(t);
      await tapKey(t, 'day-sq-d3');
      expect(dayTitle(t), dayName(p, 'd1'));
      await swipeDay(t);
      await swipeDay(t, back: true);
      expect(dayTitle(t), dayName(p, 'd1'));
      expect(p.store.openSession!.totalSets, 1);
      await deleteSet(t, 0, id: squat);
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
      p.store.removePlanDay('d1'); // the lift is off in a workout; the store rule stays
      await frames(t);
      await deleteSet(t, 0, id: squat);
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
      expect(dots(t), ['d1', 'd2', 'd3', 'new']);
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
      // BUILD A PLAN FOR ME is in the Menu, not at the end of the list (ticket 11).
      expect(k('today-build-plan'), findsNothing);
      await swipeDay(t);
      expect(dayTitle(t), 'NEW WORKOUT');
      expect(k('today-build-plan'), findsNothing);
      await swipeDay(t, back: true);
      expect(dayTitle(t), 'LAST TIME');
      await swipeLog(t); // one swipe: history gives the reps
      expect(p.store.openSession!.from!.kind, 'last');
      expect(p.store.plan, isNull);
    });

    testWidgets('+ NEW WORKOUT opens CHALK; the first pick makes DAY 1 (D483)', (t) async {
      final p = await phone(t);
      pastWorkout(p, {curl: 1});
      await p.open();
      await swipeDay(t);
      await openNewDay(t);
      expect(find.byType(ChalkSheet), findsOneWidget);
      expect(p.store.plan, isNull);
      p.store.addToToday(squat);
      expect(p.store.plan!.days.single.exercises, [squat]);
    });

    testWidgets('no history: one page, no dots, the empty card with + ADD EXERCISE; BUILD A PLAN is in the Menu (ticket 11)', (t) async {
      final p = await phone(t);
      await p.open();
      expect(dots(t), isEmpty);
      await swipeDay(t);
      expect(k('today-empty-card'), findsOneWidget);
      expect(find.text('TAP FOR NEW EXERCISE'), findsOneWidget);
      expect(k('today-build-plan'), findsNothing);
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
      expect(openExercise(t), squat, reason: 'the open set stays on the first card before the first set (D500)');
      await p.open();
      expect(p.store.todayIds, [squat, bench]);
    });

    testWidgets('CHALK closed with no pick makes no plan', (t) async {
      final p = await phone(t);
      await p.open();
      await tapKey(t, 'today-open-chalk');
      await phoneBack(t);
      expect(p.store.plan, isNull);
      // The way to a plan is BUILD A PLAN FOR ME in the Menu (ticket 11).
      await tapKey(t, 'menu-open');
      expect(k('menu-build-plan'), findsOneWidget);
    });
  });

  group('+ NEW WORKOUT on a plan (D455)', () {
    testWidgets('CHALK first; the first pick makes a new plan day at the end (D483)', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await tapKey(t, 'day-sq-new');
      await openNewDay(t);
      expect(find.byType(ChalkSheet), findsOneWidget);
      expect(p.store.plan!.days.length, 3);
      p.store.addToToday(squat);
      await phoneBack(t);
      expect(p.store.plan!.days.length, 4);
      expect(dayTitle(t), 'DAY 4');
      expect(dots(t), ['d1', 'd2', 'd3', p.store.plan!.days.last.id, 'new']);
    });

    testWidgets('8 plan days: the + square shows and the button works (D531)', (t) async {
      final p = await phone(t,
          plan: Plan([for (var i = 1; i <= 8; i++) PlanDay(id: 'd$i', kind: 'push', exercises: const [squat])]));
      await p.open();
      for (var i = 0; i < 8; i++) {
        await swipeDay(t);
      }
      expect(dayTitle(t), 'REORDER DAYS', reason: 'past the last day');
      // The squares show 7 at a time (D532): at the end the + square is in the window.
      expect(k('day-sq-new'), findsOneWidget, reason: 'a day can always be added');
      expect(bubble(t), isNot('PLAN IS FULL.'));
      await openNewDay(t);
      expect(find.byType(ChalkSheet), findsOneWidget);
    });
  });

  test('the free card\'s picks are not phone state any more (D455)', () {
    expect(LogStore.newKey, 'new');
  });
}
