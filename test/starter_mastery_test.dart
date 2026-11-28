// Starter Today (D98) and mastery (D99).

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/chalk.dart';
import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/game/rules.dart';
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
    test('starter Today for $c: 3 moves, 3 body parts, class gear', () async {
      final s = await store(c);
      s.seedStarterToday();
      final ids = s.todayIds;
      expect(ids.length, 3);
      final parts = {for (final id in ids) bodyPartOf(exerciseCatalog.byId[id]!.muscle)?.id};
      expect(parts.length, 3);
      expect(parts.contains(null), isFalse);
      for (final id in ids) {
        expect(s.fitsMyGear(exerciseCatalog.byId[id]!), isTrue, reason: id);
      }
    });
  }

  test('no starter when a session has sets', () async {
    final s = await store('paladin');
    s.addSet(exerciseCatalog.byKey['move:bench press']!.variants.first.id);
    final before = s.todayIds;
    s.seedStarterToday();
    expect(s.todayIds, before);
  });

  test('masteryLevel', () {
    expect([for (final n in [0, 9, 10, 49, 50, 500]) masteryLevel(n)], [0, 0, 1, 1, 2, 5]);
  });

  test('lifetimeSets adds the variations of one move', () async {
    final s = await store('paladin');
    final g = exerciseCatalog.groups.firstWhere((g) => g.variants.length > 1);
    s.addSet(g.variants[0].id);
    s.addSet(g.variants[0].id);
    s.addSet(g.variants[1].id);
    expect(s.lifetimeSets(g.variants[0].id), 3);
    expect(s.lifetimeSets(g.variants[1].id), 3);
  });
}
