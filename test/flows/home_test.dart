// HOME and the workout: opening order, the draft, the first set, the day rows,
// NEXT | LOG SET, the Buddy (user stories 1-9, 16b-19; D374, D375, D379-D381,
// D422, D426, D434).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/plan.dart';
import 'package:gym_app/store.dart';

import 'support.dart';

void main() {
  flowSetUp();

  group('the 4 opening cases (D375)', () {
    testWidgets('an open workout wins over the next plan day', (t) async {
      final p = await phone(t, plan: threeDays());
      p.store.openCard('d3');
      p.store.addSet(deadlift);
      await p.open();
      expect(k('complete-quest'), findsOneWidget, reason: 'FINISH: a workout is open');
      expect(cardName(t), nameOf(deadlift));
      expect(k('set-row-0'), findsOneWidget);
    });

    testWidgets("with a plan and no open workout: today's plan day, with its set ladder", (t) async {
      final p = await phone(t, plan: threeDays());
      pastWorkout(p, {squat: 2}, day: 'd1');
      await p.open();
      expect(dayTitle(t), dayName(p, 'd2'));
      expect(k('day-today'), findsOneWidget);
      expect(cardName(t), nameOf(row));
      expect(k('set-row-0'), findsOneWidget);
      expect(k('dialogue-done'), findsOneWidget);
      expect(k('complete-quest'), findsNothing);
    });

    testWidgets('with no plan but a past workout: LAST TIME with its exercises and last values', (t) async {
      final p = await phone(t);
      pastWorkout(p, {bench: 1, curl: 1}, kg: 47.5);
      await p.open();
      expect(dayTitle(t), 'LAST TIME');
      expect(cardName(t), nameOf(bench));
      expect(find.textContaining('47.5'), findsWidgets);
      await logSet(t);
      expect(p.store.started, isTrue, reason: '1 tap (D375)');
      expect(p.store.openSession!.exercises.single.log.first.kg, 47.5);
    });

    testWidgets('with no plan and no history: an empty card with ADD EXERCISE', (t) async {
      final p = await phone(t);
      await p.open();
      expect(k('today-empty-card'), findsOneWidget);
      expect(find.text('ADD EXERCISE'), findsOneWidget);
      expect(k('complete-quest'), findsNothing);
      expect(p.savedWorkoutOpen, isFalse);
    });

    skippedTest('with no plan and no history the empty card also offers BUILD A PLAN (D389)', (t) async {
      final p = await phone(t);
      await p.open();
      expect(find.text('BUILD A PLAN'), findsOneWidget);
    }, skip: 'until ticket 05');
  });

  group('the first LOG SET starts the workout (D374)', () {
    testWidgets('a returning player logs a set in 1 tap from app open', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      expect(find.text('START WORKOUT'), findsNothing);
      await logSet(t);
      expect(p.store.started, isTrue);
      expect(p.store.openSession!.totalSets, 1);
      expect(k('complete-quest'), findsOneWidget);
    });

    testWidgets('looking around saves nothing: no workout after a day change and an app restart', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await tapKey(t, 'day-row-d3');
      await tapKey(t, 'dialogue-next');
      await tapKey(t, 'workout-character');
      expect(p.savedWorkoutOpen, isFalse);
      await p.open();
      expect(p.store.started, isFalse);
      expect(p.store.history, isEmpty);
      expect(dayTitle(t), dayName(p, 'd1'), reason: 'today again: looking moves no plan pointer');
    });
  });

  group('the day rows (D375, D426, D434)', () {
    testWidgets('the other plan days are thin rows; a tap opens one', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      expect(k('day-row-d1'), findsNothing, reason: 'd1 is the open card');
      expect(k('day-row-d2'), findsOneWidget);
      expect(k('day-row-d3'), findsOneWidget);
      await tapKey(t, 'day-row-d3');
      expect(dayTitle(t), dayName(p, 'd3'));
      expect(cardName(t), nameOf(deadlift));
      expect(k('day-row-d1'), findsOneWidget);
      await logSet(t);
      expect(p.store.openSession!.exercises.single.exerciseId, deadlift);
    });

    testWidgets('the rows fold away after the first set and come back after SAVE', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await logSet(t);
      expect(kPrefix('day-row-'), findsNothing);
      await finishAndSave(t);
      expect(k('day-row-d1'), findsOneWidget);
      expect(k('day-row-d3'), findsOneWidget);
    });

    testWidgets('an empty plan day is a row marked EMPTY that opens and can be filled', (t) async {
      final p = await phone(t, plan: Plan([...threeDays().days, const PlanDay(id: 'd4', kind: 'full', exercises: [])]));
      await p.open();
      final row4 = k('day-row-d4');
      await t.ensureVisible(row4);
      expect(find.descendant(of: row4, matching: find.text('EMPTY')), findsOneWidget);
      await tapOn(t, row4);
      expect(k('today-empty-card'), findsOneWidget);
      expect(find.text('ADD EXERCISE'), findsOneWidget);
    });

    testWidgets('the next plan day can be an empty one: it opens with ADD EXERCISE', (t) async {
      final p = await phone(t,
          plan: Plan([threeDays().days.first, const PlanDay(id: 'd2', kind: 'pull', exercises: [])]));
      pastWorkout(p, {squat: 1}, day: 'd1');
      await p.open();
      expect(dayTitle(t), dayName(p, 'd2'));
      expect(k('today-empty-card'), findsOneWidget);
    });

    testWidgets('with a plan the LAST TIME row stays, and it repeats the last workout', (t) async {
      final p = await phone(t, plan: threeDays());
      pastWorkout(p, {curl: 1}, day: 'd1');
      await p.open();
      expect(dayTitle(t), dayName(p, 'd2'));
      await t.ensureVisible(k('day-row-last'));
      await tapKey(t, 'day-row-last');
      expect(cardName(t), nameOf(curl));
      await logSet(t);
      expect(p.store.openSession!.from!.kind, 'last');
    });

    testWidgets('+ NEW WORKOUT ends the ladder and asks PLAN DAY, JUST TODAY or BACK in the bar', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await t.ensureVisible(k('day-row-new'));
      await tapKey(t, 'day-row-new');
      expect(find.text('PLAN DAY'), findsOneWidget);
      expect(find.text('JUST TODAY'), findsOneWidget);
      expect(find.text('BACK'), findsOneWidget);
      expect(k('dialogue-done'), findsNothing);
      await tapKey(t, 'dialogue-back');
      expect(k('dialogue-done'), findsOneWidget);
      expect(dayTitle(t), dayName(p, 'd1'));
      expect(p.savedWorkoutOpen, isFalse);
    });

    testWidgets('the + NEW WORKOUT row folds away during a workout (D388)', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await logSet(t);
      expect(k('day-row-new'), findsNothing);
    });
  });

  group('the bar is NEXT | LOG SET all the time (D379, D413)', () {
    testWidgets('before and during a workout, and NEXT goes to the next exercise', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      for (final when in ['before', 'during']) {
        expect(find.text('NEXT'), findsOneWidget, reason: when);
        expect(find.text('NEXT MOVE'), findsNothing, reason: when);
        expect(find.text('LOG SET'), findsOneWidget, reason: when);
        expect(find.text('HISTORY'), findsNothing, reason: when);
        expect(find.text('EDIT PLAN'), findsNothing, reason: when);
        if (when == 'before') await logSet(t);
      }
      expect(cardName(t), nameOf(squat));
      await tapKey(t, 'dialogue-next');
      expect(cardName(t), nameOf(bench));
    });
  });

  group('UNDO of the only set (D380, D422)', () {
    testWidgets('no workout is left, the XP goes back and the draft stays', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await tapKey(t, 'day-row-d2');
      await logSet(t);
      expect(p.store.started, isTrue);
      await tapKey(t, 'undo-plate');
      expect(p.store.started, isFalse);
      expect(p.savedWorkoutOpen, isFalse);
      expect(p.store.totalXp, 0);
      expect(shownXp(t), barFor(0));
      expect(k('complete-quest'), findsNothing);
      expect(dayTitle(t), dayName(p, 'd2'), reason: 'back on the same draft');
      expect(k('day-row-d1'), findsOneWidget, reason: 'the rows come back');
      await p.open();
      expect(p.store.history, isEmpty);
      expect(p.store.started, isFalse);
    });

    testWidgets('a hold-remove of the only set ends the workout too', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await logSet(t);
      await holdRemoveSet(t, 0);
      expect(p.store.started, isFalse);
      expect(p.savedWorkoutOpen, isFalse);
      expect(p.store.totalXp, 0);
      expect(k('complete-quest'), findsNothing);
    });

    testWidgets('UNDO of the only set of a one-off card keeps the picked exercises', (t) async {
      final p = await phone(t);
      p.store.openCard(LogStore.freeKey);
      p.store.addToToday(squat);
      p.store.addToToday(bench);
      await p.show();
      await logSet(t);
      await tapKey(t, 'undo-plate');
      expect(p.store.started, isFalse);
      expect(p.store.todayIds, [squat, bench]);
      await p.open();
      expect(p.store.todayIds, [squat, bench], reason: 'picks are phone state (D429)');
    });
  });

  group('the Buddy and the bursts (D379, D381, D408)', () {
    testWidgets('a tap on the Buddy cycles facts before the first set, HISTORY one of them', (t) async {
      final p = await phone(t, plan: threeDays());
      pastWorkout(p, {squat: 3}, day: 'd1');
      pastWorkout(p, {row: 1}, day: 'd2');
      pastWorkout(p, {deadlift: 1}, day: 'd3');
      await p.open();
      final said = <String>{};
      for (var i = 0; i < 8; i++) {
        await tapKey(t, 'workout-character');
        said.add(bubble(t));
      }
      expect(said.length, greaterThan(1));
      expect(said.where((s) => s.contains(': 1 workout.')), isNotEmpty, reason: 'the HISTORY fact of $said');
      expect(p.store.started, isFalse, reason: 'a Buddy tap logs nothing (D229)');
      expect(p.savedWorkoutOpen, isFalse);
    });

    testWidgets('in a workout a Buddy tap cycles to HISTORY too (D379)', (t) async {
      final p = await phone(t, plan: threeDays());
      pastWorkout(p, {squat: 2}, day: 'd1');
      await p.open();
      await tapKey(t, 'day-row-d1');
      await logSet(t);
      final said = <String>{};
      for (var i = 0; i < 6; i++) {
        await tapKey(t, 'workout-character');
        said.add(bubble(t));
      }
      expect(said.length, greaterThan(1));
      expect(said.where((s) => s.startsWith('Last time: ')), isNotEmpty, reason: '$said');
      expect(p.store.openSession!.totalSets, 1);
    });

    testWidgets('the first set shows only its own burst: no WORKOUT STARTED!', (t) async {
      final at = plainXpTime([squat]);
      final p = await phone(t, plan: threeDays(), at: at);
      await p.open();
      await t.tap(k('dialogue-done'));
      await frames(t, 4);
      expect(burst(t), startsWith('FIRST SET!'));
      expect(find.textContaining('WORKOUT STARTED'), findsNothing);
      expect(find.textContaining('WORKOUT\nSTARTED'), findsNothing);
    });
  });

  testWidgets('HOME uses one word for one thing: REMOVE for a set, no session or move nouns (D413-D415)', (t) async {
    final p = await phone(t, plan: threeDays());
    await p.open();
    await logSet(t);
    for (final word in ['SESSION', 'DELETE', 'NEXT MOVE', 'DIFFICULTY', 'Sweat Rookie']) {
      expect(find.textContaining(word), findsNothing, reason: word);
    }
    await t.longPress(k('set-row-0'));
    await frames(t);
    expect(find.text('REMOVE SET 1?'), findsOneWidget);
    expect(find.text('REMOVE'), findsOneWidget);
    expect(find.textContaining('DELETE'), findsNothing);
    await tapKey(t, 'set-remove-cancel');
    expect(p.store.openSession!.totalSets, 1);
  });

  testWidgets('HOME fits 360 x 780 dp in Romanian at text scale 1.6, before and in a workout', (t) async {
    bigRomanian(t);
    final p = await phone(t, plan: threeDays());
    pastWorkout(p, {squat: 2}, day: 'd1');
    await p.open();
    expect(t.takeException(), isNull);
    final screen = Offset.zero & const Size(360, 780);
    for (final key in ['dialogue-done', 'dialogue-next']) {
      final r = t.getRect(k(key));
      expect(screen.contains(r.topLeft) && screen.contains(r.bottomRight - const Offset(0.5, 0.5)), isTrue, reason: key);
    }
    await logSet(t);
    expect(t.takeException(), isNull);
    expect(screen.contains(t.getRect(k('complete-quest')).center), isTrue);
    await tapKey(t, 'undo-plate');
    await t.ensureVisible(k('day-row-new'));
    await tapKey(t, 'day-row-new');
    expect(t.takeException(), isNull);
  });
}
