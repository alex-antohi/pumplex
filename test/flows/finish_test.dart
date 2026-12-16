// The end of a workout: FINISH, SAVE / DISCARD / KEEP GOING, the result lines
// and auto-save (user stories 10-16a; D376-D378, D387, D427, D430).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/pumplex.dart' show BrutalButton;

import 'package:gym_app/game/plan.dart';
import 'package:gym_app/store.dart';

import 'support.dart';

/// Comes back from the background, as the phone does.
Future<void> resume(WidgetTester t) async {
  t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
  t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await frames(t);
}

void main() {
  flowSetUp();

  testWidgets('FINISH shows only while a workout is open, and there is no CANCEL', (t) async {
    final p = await phone(t, plan: threeDays());
    await p.open();
    expect(t.widget<BrutalButton>(k('complete-quest')).onTap, isNull, reason: 'FINISH is greyed and off before the first set (D692)');
    await logSet(t);
    expect(k('complete-quest'), findsOneWidget);
    expect(find.text('CANCEL'), findsNothing);
    await finishAndSave(t);
    expect(t.widget<BrutalButton>(k('complete-quest')).onTap, isNull, reason: 'FINISH is greyed and off before the first set (D692)');
  });

  testWidgets('FINISH asks SAVE, DISCARD or KEEP GOING', (t) async {
    final p = await phone(t, plan: threeDays());
    await p.open();
    await logSet(t);
    await tapKey(t, 'complete-quest');
    for (final word in ['SAVE', 'DISCARD', 'KEEP GOING']) {
      expect(find.text(word), findsOneWidget, reason: word);
    }
    await tapKey(t, 'finish-keep');
    expect(k('finish-dialog'), findsNothing);
    expect(p.store.started, isTrue);
    expect(p.store.openSession!.totalSets, 1);
    expect(p.store.history, isEmpty);
  });

  testWidgets('the phone back closes the FINISH question and keeps the workout', (t) async {
    final p = await phone(t, plan: threeDays());
    await p.open();
    await logSet(t);
    await tapKey(t, 'complete-quest');
    await phoneBack(t);
    expect(k('finish-dialog'), findsNothing);
    expect(p.store.started, isTrue);
    expect(p.store.history, isEmpty);
  });

  testWidgets('SAVE takes 2 taps and keeps every set', (t) async {
    final p = await phone(t, plan: threeDays(), at: plainXpTime([squat]));
    await p.open();
    await logSet(t);
    await logSet(t);
    await finishAndSave(t);
    expect(p.store.started, isFalse);
    expect(p.savedWorkoutOpen, isFalse);
    expect(p.store.history.single.totalSets, 2);
    expect(p.store.totalXp, 70);
    expect(shownXp(t), barFor(70));
    await p.open();
    expect(p.store.history.single.totalSets, 2);
    expect(p.store.totalXp, 70);
  });

  testWidgets('DISCARD removes the sets and their XP and leaves no trace', (t) async {
    final p = await phone(t, plan: threeDays());
    pastWorkout(p, {squat: 2}, day: 'd1');
    final xp = p.store.totalXp;
    await p.open();
    await logSet(t);
    await logSet(t);
    await finishAndDiscard(t);
    expect(p.store.started, isFalse);
    expect(p.savedWorkoutOpen, isFalse);
    expect(p.store.history.length, 1);
    expect(p.store.totalXp, xp);
    expect(shownXp(t), barFor(xp));
    expect(dayTitle(t), dayName(p, 'd2'), reason: 'the plan pointer did not move');
    await p.open();
    expect(p.store.history.length, 1);
    expect(p.store.totalXp, xp);
  });

  testWidgets('DISCARD keeps the plan edits made during the workout (D387)', (t) async {
    final p = await phone(t, plan: threeDays());
    await p.open();
    await logSet(t);
    expect(await titleAction(t, bench, 'REMOVE'), isTrue); // bench, no sets: no question (D479)
    await finishAndDiscard(t);
    expect(p.store.plan!.dayById('d1')!.exercises, [squat]);
  });

  testWidgets('SAVE opens the next plan day with the result lines in the bubble, no results screen', (t) async {
    final p = await phone(t, plan: threeDays(), at: plainXpTime([squat]));
    await p.open();
    await logSet(t);
    await finishAndSave(t);
    expect(dayTitle(t), dayName(p, 'd2'));
    expect(cardName(t), nameOf(row));
    expect(k('open-set'), findsOneWidget);
    expect(k('dialogue-done'), findsNothing);
    expect(bubble(t), contains('1 set'));
    expect(bubble(t), contains('1 exercise, +60 XP.'));
    expect(find.text('BACK HOME'), findsNothing);
    expect(find.text('SEE SESSION'), findsNothing);
  });

  testWidgets('after the last plan day, SAVE opens the first one again', (t) async {
    final p = await phone(t, plan: threeDays());
    pastWorkout(p, {squat: 1}, day: 'd1');
    pastWorkout(p, {row: 1}, day: 'd2');
    await p.open();
    expect(dayTitle(t), dayName(p, 'd3'));
    await logSet(t);
    await finishAndSave(t);
    expect(dayTitle(t), dayName(p, 'd1'));
  });

  testWidgets('a new best weight is named; a lighter workout names none', (t) async {
    final p = await phone(t, plan: threeDays());
    pastWorkout(p, {squat: 2}, day: 'd1', kg: 100);
    await p.open();
    await tapKey(t, 'day-sq-d1');
    await tapOn(t, inSection(squat, 'set-row-0'));
    p.store.setNextSetLog(squat, kg: 102.5, reps: 8);
    await logSet(t);
    await finishAndSave(t);
    expect(bubble(t), contains('102.5 kg'));
    expect(bubble(t), contains('New best'));

    await tapKey(t, 'day-sq-d1');
    await tapOn(t, inSection(squat, 'set-row-0'));
    p.store.setNextSetLog(squat, kg: 80, reps: 8);
    await logSet(t);
    await finishAndSave(t);
    expect(bubble(t), isNot(contains('New best')));
  });

  group('the result lines stay until the next Buddy tap or set (D430)', () {
    testWidgets('they stay over a tap on a row and a day change, and go on a Buddy tap', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await logSet(t);
      await finishAndSave(t);
      final lines = bubble(t);
      await frames(t, 200); // no time limit
      expect(bubble(t), lines);
      await tapOn(t, inSection(row, 'set-row-0'));
      expect(bubble(t), lines);
      await tapKey(t, 'day-sq-d3');
      expect(bubble(t), lines);
      await tapKey(t, 'workout-character');
      expect(bubble(t), isNot(lines));
    });

    testWidgets('they go at the next set', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await logSet(t);
      await finishAndSave(t);
      final lines = bubble(t);
      await logSet(t);
      expect(bubble(t), isNot(lines));
    });
  });

  group('auto-save after 4 hours with no new set (D377, D427, D430)', () {
    Future<Phone> openWithTwoSets(WidgetTester t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await logSet(t);
      p.now = DateTime(2026, 11, 21, 10, 20);
      await logSet(t);
      return p;
    }

    testWidgets('at app open, 4 h after the last set: saved at the last-set time', (t) async {
      final p = await openWithTwoSets(t);
      p.now = DateTime(2026, 11, 21, 14, 20);
      await p.open();
      expect(p.store.started, isFalse);
      expect(p.store.history.single.totalSets, 2);
      expect(p.store.history.single.endedAt, '2026-11-21T10:20:00');
      expect(t.widget<BrutalButton>(k('complete-quest')).onTap, isNull, reason: 'FINISH is greyed and off before the first set (D692)');
      expect(dayTitle(t), dayName(p, 'd2'));
      expect(bubble(t), contains('2 sets'));
    });

    testWidgets('at 3 h 59 min the workout stays open', (t) async {
      final p = await openWithTwoSets(t);
      p.now = DateTime(2026, 11, 21, 14, 19);
      await p.open();
      expect(p.store.started, isTrue);
      expect(p.store.history, isEmpty);
      expect(k('complete-quest'), findsOneWidget);
    });

    testWidgets('on resume from the background', (t) async {
      final p = await openWithTwoSets(t);
      p.now = DateTime(2026, 11, 21, 18);
      await resume(t);
      expect(p.store.started, isFalse);
      expect(p.store.history.single.endedAt, '2026-11-21T10:20:00');
      expect(t.widget<BrutalButton>(k('complete-quest')).onTap, isNull, reason: 'FINISH is greyed and off before the first set (D692)');
      expect(bubble(t), contains('2 sets'));
    });

    testWidgets('the Buddy gives the result lines once', (t) async {
      final p = await openWithTwoSets(t);
      p.now = DateTime(2026, 11, 21, 15);
      await p.open();
      expect(bubble(t), contains('2 sets'));
      await p.open();
      expect(bubble(t), isNot(contains('2 sets')));
      await resume(t);
      expect(bubble(t), isNot(contains('2 sets')));
      expect(p.store.history.length, 1);
    });

    testWidgets('a later set restarts the 4 hours', (t) async {
      final p = await openWithTwoSets(t);
      p.now = DateTime(2026, 11, 21, 14, 19);
      p.store.addPlannedSet(squat);
      await frames(t);
      await logSet(t);
      p.now = DateTime(2026, 11, 21, 18, 18);
      await p.open();
      expect(p.store.started, isTrue);
    });

    testWidgets('over midnight the workout keeps its day and is saved later', (t) async {
      final p = await phone(t, plan: threeDays(), at: DateTime(2026, 11, 21, 23, 50));
      await p.open();
      await logSet(t);
      p.now = DateTime(2026, 11, 22, 1);
      await p.open();
      expect(p.store.started, isTrue);
      p.now = DateTime(2026, 11, 22, 9);
      await p.open();
      expect(p.store.history.single.date, '2026-11-21');
    });

    testWidgets('a one-off workout is auto-saved too, with no plan', (t) async {
      final p = await phone(t);
      p.store.openCard(LogStore.freeKey);
      p.store.addToToday(squat);
      await p.show();
      await logSet(t);
      p.now = DateTime(2026, 11, 22, 10);
      await p.open();
      expect(p.store.history.single.totalSets, 1);
      expect(dayTitle(t), 'LAST TIME');
      expect(bubble(t), contains('1 set'));
    });
  });

  testWidgets('no KEEP CHANGES or SAVE AS A PLAN DAY question after SAVE (D387)', (t) async {
    final p = await phone(t, plan: threeDays());
    await p.open();
    p.store.moveInTodayTo(squat, 1); // the lift of a card comes with ticket 07
    await frames(t);
    await logSet(t);
    await tapKey(t, 'complete-quest');
    await tapKey(t, 'finish-save');
    expect(find.textContaining('KEEP CHANGES'), findsNothing);
    expect(find.textContaining('SAVE AS'), findsNothing);
    expect(p.store.started, isFalse);
  });

  testWidgets('an open workout keeps its exercises, sets and newest set after an app kill (D427)', (t) async {
    final p = await phone(t, plan: threeDays());
    pastWorkout(p, {squat: 1, bench: 2}, day: 'd1'); // bench plans 2 rows (D505)
    await p.open();
    await tapKey(t, 'day-sq-d1');
    await tapOn(t, inSection(squat, 'set-row-0'));
    await logSet(t);
    await tapOn(t, inSection(bench, 'set-row-0'));
    await logSet(t);
    p.now = p.now.add(const Duration(minutes: 30));
    await p.open();
    expect(p.store.started, isTrue);
    expect(p.store.todayIds, [squat, bench]);
    expect(p.store.setsToday(squat), 1);
    expect(p.store.setsToday(bench), 1);
    expect(p.store.openSession!.setOrder, [squat, bench]);
    expect(cardName(t), nameOf(bench), reason: 'it carries on where the lifter stopped');
  });

  testWidgets('SAVE on a FINISH question that is older than 4 h saves one workout, once', (t) async {
    final p = await phone(t, plan: threeDays());
    await p.open();
    await logSet(t);
    await tapKey(t, 'complete-quest');
    p.now = DateTime(2026, 11, 21, 18);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await frames(t);
    if (k('finish-save').evaluate().isNotEmpty) await tapKey(t, 'finish-save');
    expect(t.takeException(), isNull);
    expect(p.store.history.length, 1);
    expect(p.store.history.single.endedAt, '2026-11-21T10:00:00');
    expect(p.store.totalXp, greaterThan(0));
  });

  testWidgets('the dialog and the result lines fit 360 x 780 dp in Romanian at text scale 1.6', (t) async {
    bigRomanian(t);
    final p = await phone(t, plan: Plan(threeDays().days));
    pastWorkout(p, {squat: 1}, day: 'd1');
    await p.open();
    await tapKey(t, 'day-sq-d1');
    await tapOn(t, inSection(squat, 'set-row-0'));
    p.store.setNextSetLog(squat, kg: 140, reps: 8);
    await logSet(t);
    await tapKey(t, 'complete-quest');
    expect(t.takeException(), isNull);
    const screen = Size(360, 780);
    for (final key in ['finish-save', 'finish-discard', 'finish-keep']) {
      final r = t.getRect(k(key));
      expect((Offset.zero & screen).contains(r.center), isTrue, reason: key);
    }
    await tapKey(t, 'finish-save');
    expect(t.takeException(), isNull);
    expect(bubble(t), isNotEmpty);
    expect(t.getRect(k('coach-bubble')).bottom, lessThanOrEqualTo(t.getRect(k('exercise-part')).top));
  });
}
