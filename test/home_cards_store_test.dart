// The store's reads and changes for the home cards (docs/tickets/home-cards,
// ticket 01): the cards of any day page without opening it, a move to an
// index, the removal of an exercise with its sets, and a new plan day with its
// first exercise (D478-D485).

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/store.dart';

import 'flows/support.dart';

void main() {
  flowSetUp();

  Future<LogStore> newStore({bool plan = true, DateTime? at}) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = LogStore(prefs, clock: () => at ?? DateTime(2026, 11, 21, 10));
    if (plan) store.setPlan(threeDays());
    return store;
  }

  List<String> cards(LogStore store, String key) => [for (final e in store.cardsOf(key)) e.id];

  group('the cards of a day page (D482)', () {
    test('any plan day, without opening it', () async {
      final store = await newStore();
      expect(store.cardKey, 'd1');
      expect(cards(store, 'd2'), [row, curl]);
      expect(cards(store, 'd3'), [deadlift]);
      expect(store.cardKey, 'd1');
      expect(store.todayIds, [squat, bench]);
      expect(store.pickedCard, isNull);
    });

    test('the open page gives its own cards, sets and all', () async {
      final store = await newStore();
      store.addToToday(curl); // an exercise gets sets only on a card (D489)
      store.addSet(curl);
      expect(cards(store, 'd1'), [squat, bench, curl]);
    });

    test('+ NEW WORKOUT and a page that is gone have none', () async {
      final store = await newStore();
      expect(cards(store, LogStore.newKey), isEmpty);
      expect(cards(store, 'd9'), isEmpty);
    });

    test('no plan, a past workout: one page, the empty first day', () async {
      final store = await newStore(plan: false);
      store.addToToday(row);
      store.addSet(row);
      store.finishWorkout();
      expect(store.dayPages, [LogStore.freeKey]);
      expect(store.cardKey, LogStore.freeKey);
      expect(cards(store, LogStore.freeKey), isEmpty);
    });
  });

  group('the open set before the first set (D500, D505)', () {
    test('D500: adding exercises does not move the open set from the first card', () async {
      final store = await newStore();
      expect(store.openSet?.id, squat);
      store.addToToday(curl);
      store.addToToday(row);
      expect(store.todayIds, [squat, bench, curl, row]);
      expect(store.openSet?.id, squat);
      expect(store.pickedCard, isNot(row));
    });

    test('D505: a new exercise plans one set row, one with a last day plans that count', () async {
      final store = await newStore();
      store.addToToday(curl);
      expect(store.plannedSets(curl), 1);
      expect(LogStore.defaultTargetSets, 1);
      store.addPlannedSet(curl);
      expect(store.plannedSets(curl), 2);
    });
  });

  group('a move to an index (D477, D480)', () {
    test('an exercise, saved in the plan day, the open set stays', () async {
      final store = await newStore();
      store.addToToday(curl);
      store.setPickedCard(squat);
      store.moveInTodayTo(curl, 0);
      expect(store.todayIds, [curl, squat, bench]);
      expect(store.plan!.dayById('d1')!.exercises, [curl, squat, bench]);
      expect(store.openSet?.id, squat);
      store.moveInTodayTo(curl, 2);
      expect(store.todayIds, [squat, bench, curl]);
      store.moveInTodayTo(curl, 99); // past the end: the end
      store.moveInTodayTo(squat, -1); // before the start: the start
      expect(store.todayIds, [squat, bench, curl]);
    });

    test('a plan day', () async {
      final store = await newStore();
      store.moveDayTo('d3', 0);
      expect([for (final d in store.plan!.days) d.id], ['d3', 'd1', 'd2']);
      store.moveDayTo('d3', 99);
      expect([for (final d in store.plan!.days) d.id], ['d1', 'd2', 'd3']);
      expect(store.cardKey, 'd1', reason: 'the page shown does not change');
    });
  });

  group('remove an exercise (D479)', () {
    test('it leaves the plan day with its sets, and their XP goes', () async {
      final store = await newStore(at: plainXpTime([squat, bench]));
      store.addSet(squat);
      store.addSet(squat);
      store.addSet(bench);
      expect(store.totalXp, 80);
      store.setPickedCard(squat);
      expect(store.removeExercise(squat), isFalse);
      expect(store.todayIds, [bench]);
      expect(store.plan!.dayById('d1')!.exercises, [bench]);
      expect(store.setsToday(squat), 0);
      expect(store.totalXp, 60);
      expect(store.started, isTrue);
      expect(store.pickedCard, bench);
    });

    test('with no logged set left the workout is a draft again', () async {
      final store = await newStore();
      store.addSet(squat);
      store.removeExercise(squat);
      expect(store.started, isFalse);
      expect(store.totalXp, 0);
      expect(store.cardKey, 'd1');
      expect(store.todayIds, [bench]);
    });

    test('the only exercise takes its day, and + NEW WORKOUT opens', () async {
      final store = await newStore();
      store.openCard('d3');
      store.addSet(deadlift);
      expect(store.removeExercise(deadlift), isTrue);
      expect([for (final d in store.plan!.days) d.id], ['d1', 'd2']);
      expect(store.started, isFalse);
      expect(store.totalXp, 0);
      expect(store.cardKey, LogStore.newKey);
    });

    test('the last plan day ends the plan', () async {
      final store = await newStore();
      store.removePlanDay('d1');
      store.removePlanDay('d2');
      expect(store.removeExercise(deadlift), isTrue);
      expect(store.plan, isNull);
      expect(store.cardKey, LogStore.freeKey);
    });

    test('the last day removed on REORDER DAYS: the empty first day opens', () async {
      final store = await newStore();
      for (final id in ['d1', 'd2', 'd3']) {
        store.openCard(LogStore.newKey);
        store.removePlanDay(id);
      }
      expect(store.plan, isNull);
      expect(store.cardKey, LogStore.freeKey);
      expect(store.dayPages, contains(store.cardKey));
    });

    test('a one-off card: its only exercise ends the workout', () async {
      final store = await newStore(plan: false);
      store.addSet(row);
      expect(store.removeExercise(row), isTrue);
      expect(store.started, isFalse);
      expect(store.totalXp, 0);
      expect(store.todayIds, isEmpty);
    });

    test('an exercise that is no card: nothing changes', () async {
      final store = await newStore();
      expect(store.removeExercise(row), isFalse);
      expect(store.todayIds, [squat, bench]);
    });
  });

  group('a new plan day with its first exercise (D483)', () {
    test('made, opened and picked in one step', () async {
      final store = await newStore();
      final day = store.addPlanDayWith(row)!;
      expect(store.plan!.days.length, 4);
      expect(store.plan!.days.last.exercises, [row]);
      expect(store.cardKey, day.id);
      expect(store.pickedCard, row);
      expect(store.started, isFalse);
    });

    test('the first plan day with no plan', () async {
      final store = await newStore(plan: false);
      final day = store.addPlanDayWith(row)!;
      expect([for (final d in store.plan!.days) d.id], [day.id]);
      expect(store.todayIds, [row]);
    });

    test('none when a workout is open or the id is unknown; any number of days', () async {
      final store = await newStore();
      expect(store.addPlanDayWith('no_such_exercise'), isNull);
      expect(store.plan!.days.length, 3);
      for (var i = 3; i < 12; i++) {
        expect(store.addPlanDayWith(row), isNotNull);
      }
      expect(store.plan!.days.length, 12);
      expect(store.addPlanDayWith(curl), isNotNull, reason: 'no cap (D531)');
      expect({for (final d in store.plan!.days) d.id}.length, 13);
      store.openCard('d1');
      store.removePlanDay('d2');
      store.addSet(squat);
      expect(store.addPlanDayWith(curl), isNull, reason: 'a workout is open');
    });
  });
}
