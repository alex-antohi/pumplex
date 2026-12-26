// Exercises and the plan: REMOVE, CHALK, the DAY sheet, + NEW WORKOUT, one-off
// cards, the 7-day limit (user stories 20, 23, 24, 27-38; D384, D386-D391,
// D423, D426, D429, D432). Tickets 04 and 05 build most of it.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/plan.dart';
import 'package:gym_app/store.dart';

import 'support.dart';

/// The exercises of plan day [id] now.
List<String> dayIds(Phone p, String id) => p.store.plan!.dayById(id)!.exercises!;

/// REMOVE of the open exercise (the screen-reader action of its title), and yes
/// when the app asks (D479).
Future<void> removeExercise(WidgetTester t) async {
  expect(await titleAction(t, openExercise(t)!, 'REMOVE'), isTrue);
  if (k('today-remove-confirm').evaluate().isNotEmpty) await tapKey(t, 'today-remove-confirm');
}

/// The first ADD TO TODAY / ADD TO DAY in the open CHALK sheet.
Future<String> addFromChalk(WidgetTester t) async {
  final add = kPrefix('chalk-result-add-').first;
  final id = (t.widget(add).key! as ValueKey<String>).value.substring('chalk-result-add-'.length);
  await tapOn(t, add);
  return id;
}

/// Closes CHALK (or any sheet) with the phone back.
Future<void> closeSheet(WidgetTester t) => phoneBack(t);

/// The DAY sheet: the pencil on the day line (D390).
Future<void> openDaySheet(WidgetTester t) => tapKey(t, 'day-edit');

/// The + NEW WORKOUT page (D455).
/// A full plan has no "+" square (D475): swipe on past the last day (no wrap-around, D482).
Future<void> newWorkout(WidgetTester t) async {
  if (k('day-sq-new').evaluate().isNotEmpty) return tapKey(t, 'day-sq-new');
  for (var i = 0; i < 8 && dayTitle(t) != 'REORDER DAYS'; i++) {
    await t.drag(k('day-swipe'), const Offset(-220, 0));
    await frames(t);
  }
}

/// The day squares overflow past 7 days until ticket 06: the tests here ignore
/// that and swipe to + NEW WORKOUT instead of tapping its square.
void allowSquareOverflow(WidgetTester t) {
  final old = FlutterError.onError;
  FlutterError.onError = (d) {
    if (!d.toString().contains('overflowed')) old?.call(d);
  };
  addTearDown(() => FlutterError.onError = old);
}

Future<void> swipeToNew(WidgetTester t) async {
  for (var i = 0; i < 12 && dayTitle(t) != 'REORDER DAYS'; i++) {
    await t.drag(k('day-swipe'), const Offset(-220, 0));
    await frames(t);
  }
}

Plan eightDays() => Plan([
      for (var i = 1; i <= 8; i++) PlanDay(id: 'd$i', kind: 'full', exercises: const [squat]),
    ]);

void main() {
  flowSetUp();

  group('the exercises of a plan day (D384, D487, D488)', () {
    testWidgets('the exercise card has no trash icon and no pencil, and CHALK has no REMOVE', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      expect(k('today-trash'), findsNothing);
      expect(k('today-edit'), findsNothing);
      await tapKey(t, 'today-open-chalk');
      expect(kPrefix('chalk-result-remove-'), findsNothing);
      expect(find.text('REMOVE'), findsNothing);
    });

    testWidgets('a move changes the plan day at once, before the first set (D386, D387)', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      p.store.moveInTodayTo(squat, 1); // the lift of a card comes with ticket 07
      await frames(t);
      expect(dayIds(p, 'd1'), [bench, squat]);
      await p.open();
      expect(p.store.todayIds, [bench, squat], reason: 'the plan day is saved');
    });

    testWidgets('REMOVE changes the plan day at once, before the first set', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await removeExercise(t);
      expect(dayIds(p, 'd1'), [bench]);
      expect(p.savedWorkoutOpen, isFalse);
    });

    testWidgets('REMOVE during a workout changes the plan day too (D387)', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await logSet(t);
      await tapOn(t, inSection(bench, 'set-row-0'));
      await removeExercise(t);
      expect(dayIds(p, 'd1'), [squat]);
      expect(p.store.openSession!.totalSets, 1);
    });

    testWidgets('REMOVE of an exercise with sets asks, and takes its sets (D479, D489)', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      p.store.addPlannedSet(squat); // a new exercise plans one row (D505)
      await frames(t);
      await logSet(t);
      await logSet(t);
      expect(await titleAction(t, squat, 'REMOVE'), isTrue);
      expect(find.textContaining('2 SETS'), findsWidgets, reason: 'the question counts the sets');
      await tapKey(t, 'today-remove-confirm');
      expect(dayIds(p, 'd1'), [bench]);
      expect(p.store.setsToday(squat), 0);
      expect(section(squat), findsNothing);
      expect(find.text('NOT IN THE PLAN'), findsNothing);
    });

    testWidgets('ADD EXERCISE on a plan day card adds to the plan day, also in a workout', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await logSet(t);
      await tapKey(t, 'today-open-chalk');
      final id = await addFromChalk(t);
      await closeSheet(t);
      expect(dayIds(p, 'd1'), [squat, bench, id]);
    });

    testWidgets('no YOUR PLAN sheet and no EDIT PLAN or MAKE A PLAN door (D386)', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await newWorkout(t);
      await openNewDay(t);
      expect(k('plan-sheet'), findsNothing);
    });
  });

  group('the DAY sheet (D390)', () {
    testWidgets('on a plan day: a tap on the name opens the app keyboard; no MOVE EARLIER / LATER and no REMOVE DAY (D481)', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await openDaySheet(t);
      expect(k('arcade-keyboard'), findsOneWidget, reason: 'the day-name field');
      expect(find.text('MOVE EARLIER'), findsNothing);
      expect(find.text('MOVE LATER'), findsNothing);
      expect(find.text('REMOVE DAY'), findsNothing);
      expect(find.text('SAVE AS PLAN DAY'), findsNothing);
    });

    testWidgets('a drop on the trash asks first (D480, D663)', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await dropDayOnTrash(t);
      expect(p.store.plan!.days.length, 3, reason: 'not before the yes');
      await tapText(t, 'REMOVE');
      expect(p.store.plan!.days.map((d) => d.id), ['d2', 'd3']);
    });

    testWidgets('the sign edits the name of a plan day, also during a workout (D449)', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await logSet(t);
      await openDaySheet(t);
      expect(k('arcade-keyboard'), findsOneWidget);
      expect(p.store.openSession!.totalSets, 1);
    });

    testWidgets('a one-off card offers only SAVE AS PLAN DAY, also during a workout', (t) async {
      final p = await phone(t, plan: threeDays());
      p.store.openCard(LogStore.freeKey);
      p.store.addToToday(curl);
      await p.show();
      await logSet(t);
      await openDaySheet(t);
      expect(find.text('SAVE AS PLAN DAY'), findsOneWidget);
      expect(find.text('REMOVE DAY'), findsNothing);
      await tapText(t, 'SAVE AS PLAN DAY');
      expect(p.store.plan!.days.length, 4);
      expect(p.store.plan!.days.last.exercises, [curl]);
      expect(p.store.openSession!.totalSets, 1);
    });
  });

  group('+ NEW WORKOUT (D455, D391)', () {
    testWidgets('+ NEW WORKOUT opens CHALK; the first pick makes the plan day (D483)', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await newWorkout(t);
      await openNewDay(t);
      expect(p.store.plan!.days.length, 3);
      expect(k('chalk-sheet'), findsOneWidget);
      final id = await addFromChalk(t);
      expect(p.store.plan!.days.length, 4);
      await closeSheet(t);
      expect(p.store.plan!.days.last.exercises, [id]);
    });

    testWidgets('a REMOVE on a LAST TIME card makes DAY 1, and the workout is of that day (D470)', (t) async {
      final p = await phone(t);
      pastWorkout(p, {squat: 1, curl: 1});
      await p.open();
      await removeExercise(t);
      await logSet(t);
      await finishAndSave(t);
      final day = p.store.plan!.days.single;
      expect(day.exercises, [curl]);
      expect(p.store.history.first.from!.planDayId, day.id);
      expect(p.store.history.first.exercises.single.exerciseId, curl);
    });
  });

  group('no plan: BUILD A PLAN FOR ME in the Menu (D389, D432, ticket 11)', () {
    testWidgets('BUILD A PLAN FOR ME makes days with exercises and opens the first', (t) async {
      final p = await phone(t, extra: {LogStore.myGearKey: '{}'});
      await p.open();
      await tapKey(t, 'menu-open');
      await tapKey(t, 'menu-build-plan');
      expect(p.store.plan, isNotNull);
      expect(dayTitle(t), dayName(p, p.store.plan!.days.first.id));
      expect(inOpen('set-row-0'), findsOneWidget);
      expect(find.textContaining('REPLACE YOUR PLAN'), findsNothing);
    });

    testWidgets('with no gear set the GEAR rack opens first', (t) async {
      final p = await phone(t,
          profile: paladin, extra: {LogStore.myGearKey: '{"added":[],"removed":["barbell","ezbar","dumbbell","kettlebell","bodyweight"]}'});
      await p.open();
      await tapKey(t, 'menu-open');
      await tapKey(t, 'menu-build-plan');
      expect(k('chalk-gear-rack'), findsOneWidget);
    });

    testWidgets('after removing every day, BUILD A PLAN FOR ME asks no replace question', (t) async {
      final p = await phone(t, plan: Plan([threeDays().days.first]));
      await p.open();
      await dropDayOnTrash(t);
      await tapText(t, 'REMOVE');
      expect(p.store.plan, isNull);
      expect(k('day-sheet'), findsNothing);
      expect(k('today-build-plan'), findsNothing);
      await tapKey(t, 'menu-open');
      await tapKey(t, 'menu-build-plan');
      expect(find.textContaining('REPLACE YOUR PLAN'), findsNothing);
      expect(p.store.plan != null || k('chalk-gear-rack').evaluate().isNotEmpty, isTrue);
    });
  });

  group('8 and more plan days (D531)', () {
    testWidgets('+ NEW WORKOUT works at 8 days; no PLAN IS FULL', (t) async {
      allowSquareOverflow(t);
      final p = await phone(t, plan: eightDays());
      await p.open();
      await swipeToNew(t);
      expect(dayTitle(t), 'REORDER DAYS');
      expect(bubble(t), isNot(contains('PLAN IS FULL')));
      await openNewDay(t);
      expect(k('chalk-sheet'), findsOneWidget);
      p.store.addToToday(squat);
      await phoneBack(t);
      expect(p.store.plan!.days.length, 9);
    });

    testWidgets('empty days count for nothing', (t) async {
      allowSquareOverflow(t);
      final p = await phone(t,
          plan: Plan([
            ...eightDays().days.take(7),
            const PlanDay(id: 'd8', kind: 'full', exercises: []),
          ]));
      await p.open();
      await swipeToNew(t);
      expect(bubble(t), isNot(contains('PLAN IS FULL')));
    });

    // At 8+ days the squares overflow the row and cover the DAY button until
    // ticket 06; 12 saves in a row are in test/plan_test.dart.
    testWidgets('SAVE AS PLAN DAY adds a day; no PLAN IS FULL', (t) async {
      final p = await phone(t, plan: Plan(eightDays().days.take(4).toList()));
      p.store.openCard(LogStore.freeKey);
      p.store.addToToday(curl);
      await p.show();
      await openDaySheet(t);
      await tapText(t, 'SAVE AS PLAN DAY');
      expect(p.store.plan!.days.length, 5);
      expect(find.textContaining('PLAN IS FULL'), findsNothing);
    });
  });

}
