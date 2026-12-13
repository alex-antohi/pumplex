// HOME and the workout: opening order, the draft, the first set, the day rows,
// NEXT | LOG SET, the Buddy (user stories 1-9, 16b-19; D374, D375, D379-D381,
// D422, D426, D434).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/plan.dart';
import 'package:gym_app/store.dart';
import 'package:gym_app/views/day_ladder.dart';
import 'package:gym_app/views/set_log.dart';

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

    testWidgets('with no plan and no history the empty card also offers BUILD A PLAN (D389)', (t) async {
      final p = await phone(t);
      await p.open();
      expect(find.text('BUILD A PLAN'), findsOneWidget);
    });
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
    skippedTest('a day row tapped on the ADD EXERCISE card opens that day with its ladder, also when the days share an exercise (D374, D375)',
        (t) async {
      final p = await phone(t,
          plan: Plan([
            const PlanDay(id: 'd1', kind: 'push', exercises: [squat, bench]),
            const PlanDay(id: 'd2', kind: 'pull', exercises: [bench, row]),
          ]));
      await p.open();
      await tapKey(t, 'dialogue-next');
      await tapKey(t, 'dialogue-next');
      expect(k('today-open-chalk'), findsOneWidget, reason: 'on the ADD EXERCISE card');
      await t.ensureVisible(k('day-row-d2'));
      await tapKey(t, 'day-row-d2');
      expect(dayTitle(t), dayName(p, 'd2'));
      expect(k('set-row-0'), findsOneWidget, reason: 'the open day card shows its set ladder');
      expect(cardName(t), nameOf(bench));
    }, skip: 'BUG: a day row keeps the ADD EXERCISE card');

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

  group('the card is never clipped by the day rows', () {
    Rect rect(WidgetTester t, Finder f) => t.getRect(f.first);

    /// The open row of the card (or the buttons of an empty card) is whole,
    /// and the card ends above the day rows, which end above the bar.
    void expectWhole(WidgetTester t, String when, {bool empty = false, bool buildPlan = false}) {
      expect(t.takeException(), isNull, reason: when);
      final rows = find.byType(DayRows);
      expect(rows, findsOneWidget, reason: when);
      final top = rect(t, rows).top;
      expect(rect(t, rows).bottom, lessThanOrEqualTo(rect(t, k('dialogue-next')).top + 0.5), reason: when);
      if (!empty) {
        final view = rect(t, k('set-rows'));
        final open = find.byType(LogStrip).evaluate().isNotEmpty ? find.byType(LogStrip) : k('set-row-0');
        final row = rect(t, open);
        expect(view.bottom, lessThanOrEqualTo(top + 0.5), reason: '$when: the ladder goes under the rows');
        expect(row.top, greaterThanOrEqualTo(view.top - 0.5), reason: '$when: open row cut at the top, $row in $view');
        expect(row.bottom, lessThanOrEqualTo(view.bottom + 0.5), reason: '$when: open row cut, $row in $view');
        expect(rect(t, k('exercise-title')).bottom, lessThanOrEqualTo(row.top + 0.5), reason: '$when: title');
      } else {
        for (final button in ['today-open-chalk', if (buildPlan) 'today-build-plan']) {
          expect(k(button), findsOneWidget, reason: '$when: $button');
          expect(rect(t, k(button)).bottom, lessThanOrEqualTo(top + 0.5), reason: '$when: $button is under the rows');
          expect(rect(t, k(button)).top, greaterThanOrEqualTo(rect(t, k('exercise-part')).top - 0.5), reason: '$when: $button');
        }
      }
    }

    const long = 'Barbell_Bench_Press_-_Medium_Grip';
    for (final (lang, scale) in [('en', 1.0), ('ro', 1.0), ('ro', 1.3), ('ro', 1.6)]) {
      for (final hole in [0.0, 32.0]) {
        final size = '$lang, text $scale, ${hole.round()} dp camera inset';

        testWidgets('60 kg, bodyweight, empty and LAST TIME cards with 7 plan days ($size)', (t) async {
          if (lang == 'ro') bigRomanian(t);
          t.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
          final p = await phone(t,
              plan: Plan([
                const PlanDay(id: 'd1', kind: 'push', exercises: [long, 'Pullups']),
                const PlanDay(id: 'd2', kind: 'pull', exercises: ['Pullups']),
                const PlanDay(id: 'd3', kind: 'legs', exercises: []),
                for (var i = 4; i <= 7; i++) PlanDay(id: 'd$i', kind: 'full', exercises: const [squat]),
              ]));
          t.view.padding = FakeViewPadding(top: hole * 3);
          pastWorkout(p, {squat: 3}, day: 'd7');
          await p.open();
          expectWhole(t, 'd1 weighted');
          await tapKey(t, 'dialogue-next');
          expectWhole(t, 'd1 bodyweight');
          for (final day in ['d2', 'd3', 'last']) {
            await t.ensureVisible(k('day-row-$day'));
            await tapKey(t, 'day-row-$day');
            expectWhole(t, day, empty: day == 'd3');
          }
          await t.ensureVisible(k('day-row-d1'));
          await tapKey(t, 'day-row-d1');
          await tapKey(t, 'dialogue-next');
          await tapKey(t, 'dialogue-next');
          expectWhole(t, 'd1 ADD EXERCISE', empty: true);
        });

        testWidgets('the card with no plan: LAST TIME and its BUILD A PLAN card ($size)', (t) async {
          if (lang == 'ro') bigRomanian(t);
          t.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
          final p = await phone(t);
          t.view.padding = FakeViewPadding(top: hole * 3);
          pastWorkout(p, {long: 2});
          await p.open();
          expectWhole(t, 'LAST TIME');
          await tapKey(t, 'dialogue-next');
          expectWhole(t, 'the ADD EXERCISE card', empty: true, buildPlan: true);
        });
      }
    }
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
