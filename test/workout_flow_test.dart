// FINISH goes back to the workout selection (D140).

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/game/plan.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/store.dart';

void main() {
  setUpAll(() {
    exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync());
    I18n.instance.useJson({for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()});
  });

  test('endWorkout empties Today, keeps the sets and the done mark; a new workout starts clean', () async {
    const profile = Profile(
      character: Character(),
      classId: 'cablemancer',
      difficultyId: 'sofa',
      areaId: 'gainsgard',
    );
    SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(profile.toJson())});
    final prefs = await SharedPreferences.getInstance();
    var now = DateTime(2026, 11, 30, 10);
    final store = LogStore(prefs, clock: () => now);
    final ids = exerciseCatalog.byId.keys.take(3).toList();
    store.addSet(ids[0]);
    store.addSet(ids[1]);
    store.completeQuest();
    final sets = store.todaySession!.totalSets;

    store.endWorkout();

    expect(store.todayIds, isEmpty);
    expect(store.todaySession!.totalSets, sets);
    expect(store.questDoneToday, isTrue);
    // After a restart the finished exercises still stay out of Today.
    expect(LogStore(prefs, clock: () => now).todayIds, isEmpty);
    // A new exercise the same day starts a new Today with only itself.
    expect(store.todayIds, isEmpty);
    store.addToToday(ids[2]);
    expect(store.todayIds, [ids[2]]);
    // The next day nothing is ended.
    now = DateTime(2026, 12, 1, 10);
    expect(LogStore(prefs, clock: () => now).todayIds, isEmpty);
  });

  test('after FINISH, NEXT UP is the plan day after the one just done', () async {
    const profile = Profile(character: Character(), classId: 'cablemancer', difficultyId: 'sofa', areaId: 'gainsgard');
    SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(profile.toJson())});
    final prefs = await SharedPreferences.getInstance();
    final store = LogStore(prefs, clock: () => DateTime(2026, 11, 30, 10));
    store.setPlan(Plan(starterCycle('cablemancer', 0)));
    final days = store.plan!.days;
    store.acceptQuest(days[0].id);
    expect(store.nextPlanDay?.id, days[0].id); // a workout on: today does not count yet
    store.addSet(store.todayIds.first);
    store.completeQuest();
    store.endWorkout();
    expect(store.nextPlanDay?.id, days[1].id);
    expect(store.questOptions.first.id, days[1].id);
  });
}
