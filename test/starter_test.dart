// Starter Today (D98, TODAY IS NEVER EMPTY).

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/chalk.dart';
import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/game/plan.dart';
import 'package:gym_app/store.dart';

Profile _profile(String classId) => Profile(
      character: const Character(sex: 'female', height: 80, muscle: 100, fat: 0),
      classId: classId,
      difficultyId: 'sweat',
      areaId: 'gainsgard',
    );

void main() {
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));

  Future<LogStore> store(String classId) async {
    SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile(classId).toJson())});
    return LogStore(await SharedPreferences.getInstance(), clock: () => DateTime(2026, 11, 21, 10));
  }

  for (final c in classGear.keys) {
    test('starter Today for $c: a full-body day of the mode size, one card per move, class gear', () async {
      final s = await store(c);
      s.seedStarterToday();
      final ids = s.todayIds;
      expect(ids.length, daySize(s.difficulty)); // Sweat: 4
      expect({for (final id in ids) exerciseCatalog.groupKeyOf(id)}.length, ids.length);
      expect(ids, buildDay('full', difficulty: s.difficulty, fits: s.fitsMyGear));
      for (final id in ids) {
        expect(s.fitsMyGear(exerciseCatalog.byId[id]!), isTrue, reason: id);
      }
    });
  }

  test('with a plan, the starter Today is the plan\'s first day', () async {
    final s = await store('paladin');
    s.setPlan(Plan(starterCycle('paladin', s.difficulty, fits: s.fitsMyGear)));
    s.seedStarterToday();
    expect(s.questToday?.id, s.plan!.days.first.id);
    expect(s.todayIds, buildDay(s.plan!.days.first.kind!, difficulty: s.difficulty, fits: s.fitsMyGear));
  });

  test('no starter when a session has sets', () async {
    final s = await store('paladin');
    s.addSet(exerciseCatalog.byKey['move:bench press']!.variants.first.id);
    final before = s.todayIds;
    s.seedStarterToday();
    expect(s.todayIds, before);
  });

  test('an own plan with no moves: no full-body starter, Today stays empty (D138)', () async {
    final s = await store('paladin');
    s.seedStarterToday(fallback: false);
    expect(s.todayIds, isEmpty);
  });
}
