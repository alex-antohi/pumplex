// Exercises and the plan: EDIT, CHALK, the DAY sheet, + NEW WORKOUT, one-off
// cards, the 7-day limit (user stories 20, 23, 24, 27-38; D384, D386-D391,
// D423, D426, D429, D432). Tickets 04 and 05 build most of it.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/plan.dart';
import 'package:gym_app/store.dart';

import 'support.dart';

/// The exercises of plan day [id] now.
List<String> dayIds(Phone p, String id) => p.store.plan!.dayById(id)!.exercises!;

/// The pencil on the exercise card: the EDIT sheet.
Future<void> openEdit(WidgetTester t) => tapKey(t, 'today-edit');

/// EDIT, REMOVE, and yes.
Future<void> removeExercise(WidgetTester t) async {
  await openEdit(t);
  await tapKey(t, 'edit-remove');
  await tapKey(t, 'today-remove-confirm');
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

/// + NEW WORKOUT.
Future<void> newWorkout(WidgetTester t) async {
  await t.ensureVisible(k('day-row-new'));
  await tapKey(t, 'day-row-new');
}

Plan sevenDays() => Plan([
      for (var i = 1; i <= 7; i++) PlanDay(id: 'd$i', kind: 'full', exercises: const [squat]),
    ]);

void main() {
  flowSetUp();

  group('EDIT is the one menu of an exercise (D384)', () {
    testWidgets('the pencil opens EDIT with SWAP, MOVE EARLIER / LATER and REMOVE', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await openEdit(t);
      for (final key in ['edit-swap', 'edit-earlier', 'edit-later', 'edit-remove']) {
        expect(k(key), findsOneWidget, reason: key);
      }
    });

    skippedTest('the exercise card has no trash icon and CHALK has no REMOVE', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      expect(k('today-trash'), findsNothing);
      await openEdit(t);
      await tapKey(t, 'edit-swap');
      expect(kPrefix('chalk-result-remove-'), findsNothing);
      expect(find.text('REMOVE'), findsNothing);
    }, skip: 'until ticket 04');

    skippedTest('MOVE LATER changes the plan day at once, before the first set (D386, D387)', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await openEdit(t);
      await tapKey(t, 'edit-later');
      await closeSheet(t);
      expect(dayIds(p, 'd1'), [bench, squat]);
      await p.open();
      expect(cardName(t), nameOf(bench), reason: 'the plan day is saved');
    }, skip: 'until ticket 04');

    skippedTest('REMOVE changes the plan day at once, before the first set', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await removeExercise(t);
      expect(dayIds(p, 'd1'), [bench]);
      expect(p.savedWorkoutOpen, isFalse);
    }, skip: 'until ticket 04');

    skippedTest('REMOVE during a workout changes the plan day too (D387)', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await logSet(t);
      await tapKey(t, 'dialogue-next');
      await removeExercise(t);
      expect(dayIds(p, 'd1'), [squat]);
      expect(p.store.openSession!.totalSets, 1);
    }, skip: 'until ticket 04');

    skippedTest('REMOVE of an exercise with sets keeps its card, NOT IN THE PLAN, until FINISH (D423)', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await logSet(t);
      await logSet(t);
      await openEdit(t);
      await tapKey(t, 'edit-remove');
      expect(find.textContaining('2 SETS'), findsWidgets, reason: 'the question counts the sets');
      await tapKey(t, 'today-remove-confirm');
      expect(dayIds(p, 'd1'), [bench]);
      expect(p.store.setsToday(squat), 2, reason: 'the logged sets stay');
      expect(find.text('NOT IN THE PLAN'), findsOneWidget);
      expect(cardName(t), nameOf(squat));
      await finishAndSave(t);
      expect(p.store.history.single.totalSets, 2);
      expect(dayIds(p, 'd1'), [bench]);
    }, skip: 'until ticket 04');

    skippedTest('SWAP opens CHALK with the exercise\'s words and swaps the plan day (D384)', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await openEdit(t);
      await tapKey(t, 'edit-swap');
      expect(k('chalk-sheet'), findsOneWidget);
      expect(k('chalk-results-view'), findsOneWidget, reason: 'the results for its words');
      final id = await addFromChalk(t);
      await closeSheet(t);
      expect(dayIds(p, 'd1'), [id, bench]);
    }, skip: 'until ticket 04');

    skippedTest('SWAP of an exercise with sets keeps its card and sets; the new one joins the day', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await logSet(t);
      await openEdit(t);
      await tapKey(t, 'edit-swap');
      await tapKey(t, 'today-remove-confirm');
      final id = await addFromChalk(t);
      await closeSheet(t);
      expect(dayIds(p, 'd1'), [id, bench]);
      expect(p.store.setsToday(squat), 1);
      expect(p.store.todayIds, containsAll([id, bench, squat]));
      expect(p.store.openSession!.totalSets, 1);
    }, skip: 'until ticket 04');

    skippedTest('ADD EXERCISE on a plan day card adds to the plan day, also in a workout', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await logSet(t);
      await tapKey(t, 'dialogue-next');
      await tapKey(t, 'dialogue-next');
      await tapKey(t, 'today-open-chalk');
      final id = await addFromChalk(t);
      await closeSheet(t);
      expect(dayIds(p, 'd1'), [squat, bench, id]);
    }, skip: 'until ticket 04');

    skippedTest('no YOUR PLAN sheet and no EDIT PLAN or MAKE A PLAN door (D386)', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await newWorkout(t);
      await tapKey(t, 'dialogue-plan-day');
      expect(k('plan-sheet'), findsNothing);
    }, skip: 'until ticket 05');
  });

  group('the DAY sheet (D390)', () {
    skippedTest('on a plan day: the name, MOVE EARLIER / LATER and REMOVE DAY', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await openDaySheet(t);
      expect(find.byType(TextField), findsOneWidget);
      expect(find.text('MOVE EARLIER'), findsOneWidget);
      expect(find.text('MOVE LATER'), findsOneWidget);
      expect(find.text('REMOVE DAY'), findsOneWidget);
      expect(find.text('SAVE AS PLAN DAY'), findsNothing);
      await tapText(t, 'MOVE LATER');
      expect(p.store.plan!.days.map((d) => d.id), ['d2', 'd1', 'd3']);
    }, skip: 'until ticket 05');

    skippedTest('REMOVE DAY asks first', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await openDaySheet(t);
      await tapText(t, 'REMOVE DAY');
      expect(p.store.plan!.days.length, 3, reason: 'not before the yes');
      await tapText(t, 'REMOVE');
      expect(p.store.plan!.days.map((d) => d.id), ['d2', 'd3']);
    }, skip: 'until ticket 05');

    skippedTest('the pencil hides on a plan day during a workout', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      expect(k('day-edit'), findsOneWidget);
      await logSet(t);
      expect(k('day-edit'), findsNothing);
    }, skip: 'until ticket 05');

    skippedTest('a one-off card offers only SAVE AS PLAN DAY, also during a workout', (t) async {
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
    }, skip: 'until ticket 05');
  });

  group('+ NEW WORKOUT (D388, D391)', () {
    skippedTest('PLAN DAY adds an empty day, opens it and opens CHALK', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await newWorkout(t);
      await tapKey(t, 'dialogue-plan-day');
      expect(p.store.plan!.days.length, 4);
      expect(k('chalk-sheet'), findsOneWidget);
      final id = await addFromChalk(t);
      await closeSheet(t);
      expect(p.store.plan!.days.last.exercises, [id]);
    }, skip: 'until ticket 05');

    skippedTest('JUST TODAY opens an empty one-off card and CHALK, and never changes the plan', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      final plan = p.store.plan!.toJson();
      await newWorkout(t);
      await tapKey(t, 'dialogue-just-today');
      expect(k('chalk-sheet'), findsOneWidget);
      final id = await addFromChalk(t);
      await closeSheet(t);
      expect(p.store.todayIds, [id]);
      await logSet(t);
      await finishAndSave(t);
      expect(p.store.plan!.toJson(), plan);
    }, skip: 'until ticket 05');

    testWidgets('one-off picks before the first set stay after an app close (D429)', (t) async {
      final p = await phone(t, plan: threeDays());
      p.store.openCard(LogStore.freeKey);
      p.store.addToToday(curl);
      await p.open();
      expect(k('day-row-free'), findsOneWidget);
      await tapKey(t, 'day-row-free');
      expect(cardName(t), nameOf(curl));
      expect(p.savedWorkoutOpen, isFalse);
    });

    testWidgets('edits on a LAST TIME card change only that one-off workout (D391, D429)', (t) async {
      final p = await phone(t, plan: threeDays());
      pastWorkout(p, {squat: 1, curl: 1}, day: 'd1');
      await p.open();
      final plan = p.store.plan!.toJson();
      await t.ensureVisible(k('day-row-last'));
      await tapKey(t, 'day-row-last');
      await removeExercise(t);
      await logSet(t);
      await finishAndSave(t);
      expect(p.store.plan!.toJson(), plan);
    });
  });

  group('no plan: BUILD A PLAN (D389, D432)', () {
    skippedTest('BUILD A PLAN makes days with exercises and opens the first', (t) async {
      final p = await phone(t, extra: {LogStore.myGearKey: '{}'});
      await p.open();
      await tapText(t, 'BUILD A PLAN');
      expect(p.store.plan, isNotNull);
      expect(dayTitle(t), dayName(p, p.store.plan!.days.first.id));
      expect(k('set-row-0'), findsOneWidget);
      expect(find.textContaining('REPLACE YOUR PLAN'), findsNothing);
    }, skip: 'until ticket 05');

    skippedTest('with no gear set the GEAR rack opens first', (t) async {
      final p = await phone(t,
          profile: paladin, extra: {LogStore.myGearKey: '{"added":[],"removed":["barbell","dumbbell"]}'});
      await p.open();
      await tapText(t, 'BUILD A PLAN');
      expect(k('chalk-gear-rack'), findsOneWidget);
    }, skip: 'until ticket 05');

    skippedTest('removing every day brings BUILD A PLAN back; there is no replace question', (t) async {
      final p = await phone(t, plan: Plan([threeDays().days.first]));
      await p.open();
      await openDaySheet(t);
      await tapText(t, 'REMOVE DAY');
      await tapText(t, 'REMOVE');
      expect(p.store.plan, isNull);
      expect(find.text('BUILD A PLAN'), findsOneWidget);
    }, skip: 'until ticket 05');
  });

  group('7 plan days (D390, D426)', () {
    skippedTest('PLAN DAY is off and the bubble says PLAN IS FULL', (t) async {
      final p = await phone(t, plan: sevenDays());
      await p.open();
      await newWorkout(t);
      expect(bubble(t), contains('PLAN IS FULL'));
      await tapKey(t, 'dialogue-plan-day');
      expect(p.store.plan!.days.length, 7);
      expect(k('chalk-sheet'), findsNothing);
    }, skip: 'until ticket 05');

    skippedTest('empty days count for the limit', (t) async {
      final p = await phone(t,
          plan: Plan([
            ...sevenDays().days.take(6),
            const PlanDay(id: 'd7', kind: 'full', exercises: []),
          ]));
      await p.open();
      await newWorkout(t);
      expect(bubble(t), contains('PLAN IS FULL'));
    }, skip: 'until ticket 05');

    skippedTest('SAVE AS PLAN DAY is off with a full plan', (t) async {
      final p = await phone(t, plan: sevenDays());
      p.store.openCard(LogStore.freeKey);
      p.store.addToToday(curl);
      await p.show();
      await openDaySheet(t);
      await tapText(t, 'SAVE AS PLAN DAY');
      expect(p.store.plan!.days.length, 7);
      expect(find.textContaining('PLAN IS FULL'), findsWidgets);
    }, skip: 'until ticket 05');
  });

  testWidgets('EDIT fits 360 x 780 dp in Romanian at text scale 1.6', (t) async {
    bigRomanian(t);
    final p = await phone(t, plan: threeDays());
    await p.open();
    await openEdit(t);
    expect(t.takeException(), isNull);
    await t.ensureVisible(k('edit-remove'));
    await frames(t);
    expect((Offset.zero & const Size(360, 780)).contains(t.getRect(k('edit-remove')).center), isTrue);
  });
}
