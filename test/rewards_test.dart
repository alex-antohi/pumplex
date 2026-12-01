// REWARDS (D93, D94, D95): loaded moves pay the full mode rate, the
// critical set (8%, x3), and what the burst of the last set shows.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/game/rules.dart';
import 'package:gym_app/store.dart';
import 'fixtures/started.dart';

const _profile = Profile(
  character: Character(sex: 'female', height: 80, muscle: 100, fat: 0),
  classId: 'paladin',
  difficultyId: 'nightmare',
  areaId: 'gainsgard',
);

const _squat = 'Barbell_Squat'; // loaded
const _pushups = 'Pushups'; // bodyweight

void main() {
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));

  Future<LogStore> newStore() async {
    SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile.toJson())});
    return LogStore(await SharedPreferences.getInstance(), clock: () => DateTime(2026, 11, 21, 10));
  }

  test('D93: a loaded move pays the mode rate, with no score cap', () {
    expect(xpRate(difficulty: 5, score: 1), 1.0);
    expect(xpRate(difficulty: 5, score: 1, loaded: true), 2.0);
    expect(xpRate(difficulty: 2, score: 6, loaded: true), 1.4);
    expect(xpForSet(setNumber: 1, difficulty: 5, score: 2, loaded: true), 20);
    expect(xpForSet(setNumber: 1, difficulty: 5, score: 2), 12);
    expect(xpForSet(setNumber: 11, difficulty: 5, score: 2, loaded: true), 0);
  });

  test('D94: the critical set is 8%, x3', () {
    expect(critChance, 0.08);
    expect(critMultiplier, 3);
    expect(xpForSet(setNumber: 1, difficulty: 0, critical: true), 30);
    final crits = [for (var i = 1; i <= 10000; i++) isCritical('2026-11-21', 'x', i)].where((c) => c).length;
    expect(crits, inInclusiveRange(700, 900));
  });

  test('D93: the entry saves the loaded flag only when true; old entries read false', () {
    expect(const SessionExercise(exerciseId: 'a', sets: 1).toJson().containsKey('loaded'), isFalse);
    expect(const SessionExercise(exerciseId: 'a', sets: 1, loaded: true).toJson()['loaded'], isTrue);
    expect(SessionExercise.fromJson({'exerciseId': 'a', 'sets': 1}).loaded, isFalse);
    expect(SessionExercise.fromJson({'exerciseId': 'a', 'sets': 1, 'loaded': true}).loaded, isTrue);
  });

  test('D95: lastSetReward for the first set, a normal set, a bodyweight move and set 11', () async {
    final store = await newStore();
    final g = exerciseCatalog.groupKeyOf(_squat);
    logSet(store, _squat);
    expect(store.openSession!.exercises.single.loaded, isTrue);
    var r = store.lastSetReward(_squat);
    expect(r.firstOfSession, isTrue);
    expect(r.critical, isCritical('2026-11-21', g, 1));
    expect(r.xp, (r.critical ? 60 : 20) + xpFirstSetOfSession); // Nightmare, loaded, + the day bonus

    logSet(store, _squat);
    r = store.lastSetReward(_squat);
    expect(r.firstOfSession, isFalse);
    expect(r.critical, isCritical('2026-11-21', g, 2));
    expect(r.xp, r.critical ? 60 : 20);

    logSet(store, _pushups); // bodyweight: not loaded, the score caps the rate
    expect(store.openSession!.exercises.last.loaded, isFalse);
    final score = exerciseCatalog.byId[_pushups]!.score;
    final p = store.lastSetReward(_pushups);
    expect(p.xp, xpForSet(setNumber: 1, difficulty: 5, score: score, critical: p.critical));

    for (var i = 0; i < 9; i++) {
      logSet(store, _squat);
    }
    expect(store.setsToday(_squat), 11);
    r = store.lastSetReward(_squat);
    expect(r.critical, isFalse); // past the cap
    expect(r.xp, 0);
    expect(r.moveSet, 11);
  });
}
