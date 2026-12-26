// LOAD BACKUP checks the whole file before it changes the phone (D421): a
// good file comes back the same, a bad one changes nothing, and a load that
// stopped half way is finished at the next start.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/backup.dart';
import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/game/plan.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/store.dart';

const _profile = Profile(
  character: Character(sex: 'female', height: 80, muscle: 100, fat: 0),
  classId: 'scrapper',
  difficultyId: 'sweat',
  areaId: 'gainsgard',
);

const _squat = 'Barbell_Squat', _row = 'Bent_Over_Barbell_Row';

DateTime _clock() => DateTime(2026, 11, 21, 10);

Future<(LogStore, SharedPreferences)> _phone([Map<String, Object> extra = const {}]) async {
  SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile.toJson()), ...extra});
  final prefs = await SharedPreferences.getInstance();
  return (LogStore(prefs, clock: _clock), prefs);
}

/// A phone with everything the player can make: a past and an open workout,
/// typed set values, a forged exercise, a plan, a favorite, and the two old
/// values ("my gear" and the picks per card).
Future<(LogStore, SharedPreferences)> _full() async {
  final (store, prefs) = await _phone({
    LogStore.myGearKey: jsonEncode({'added': ['kettlebell'], 'removed': <String>[]}),
    LogStore.pickedVariantsKey: jsonEncode({exerciseCatalog.groupKeyOf(_row): [_row]}),
  });
  store.setPlan(Plan(const [PlanDay(id: 'd1', kind: 'legs', exercises: [_squat])]));
  final move = store.forge({'move.curl', 'tool.dumbbell'}, 'biceps', 'Mine', toToday: false);
  store.setNextSetLog(_squat, kg: 62.5, reps: 5);
  store.addSet(_squat);
  store.finishWorkout();
  store.addToToday(move.id);
  store.addSet(move.id);
  store.toggleFavorite(_squat);
  return (store, prefs);
}

Map<String, Object?> _all(SharedPreferences p) => {for (final k in p.getKeys()) k: p.get(k)};

void main() {
  setUpAll(() {
    exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync());
    I18n.instance.useJson({for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()});
  });

  test('a saved file loads and saves again the same', () async {
    final (old, _) = await _full();
    final file = old.backupJson();
    final (store, prefs) = await _phone();
    await store.importBackup(file);
    expect(store.backupJson(), file);
    expect(prefs.containsKey(restorePendingKey), isFalse);
  });

  test('a backup with 12 plan days loads and keeps all 12 (D531)', () async {
    final (old, _) = await _full();
    old.setPlan(Plan([for (var i = 1; i <= 12; i++) PlanDay(id: 'd$i', kind: 'legs', exercises: const [_squat])]));
    final file = old.backupJson();
    final (store, _) = await _phone();
    await store.importBackup(file);
    expect(store.plan!.days.length, 12);
    expect({for (final d in store.plan!.days) d.id}.length, 12);
  });

  test('a saved workout holds only id, day, times, source and sets (D418)', () async {
    final (store, prefs) = await _full();
    final past = (jsonDecode(prefs.getString(LogStore.sessionsKey)!) as List).single as Map;
    expect(past.keys, ['id', 'day', 'startedAt', 'endedAt', 'from', 'exercises']);
    expect((past['exercises'] as List).single.keys, ['exerciseId', 'sets', 'log']);
    final open = jsonDecode(prefs.getString(LogStore.openSessionKey)!) as Map;
    expect(open.keys, ['id', 'day', 'startedAt', 'from', 'exercises', 'lastMarkAt', 'moves', 'setOrder']);
    expect(store.started, isTrue);
  });

  test('a broken part changes nothing on the phone', () async {
    final (old, _) = await _full();
    final good = old.backupJson();
    final (store, prefs) = await _full();
    final before = _all(prefs);

    void session(Map f, String key, Object? value) => ((f[LogStore.sessionsKey] as List).single as Map)[key] = value;
    final breaks = <String, void Function(Map)>{
      'a forged move with a number as its muscle': (f) => f[LogStore.forgedKey] = [{'id': 'custom_9', 'words': ['move.curl'], 'muscle': 5}],
      'a workout with no id': (f) => session(f, 'id', null),
      'two workouts with one id': (f) => (f[LogStore.sessionsKey] as List).add((f[LogStore.sessionsKey] as List).single),
      'a day that is no date': (f) => session(f, 'day', 'soon'),
      'a time that is no time': (f) => session(f, 'endedAt', 'later'),
      'a past workout with no end': (f) => session(f, 'endedAt', null),
      'sets below zero': (f) => session(f, 'exercises', [{'exerciseId': _squat, 'sets': -1}]),
      'sets as text': (f) => session(f, 'exercises', [{'exerciseId': _squat, 'sets': '2'}]),
      'a set log that is no set': (f) => session(f, 'exercises', [{'exerciseId': _squat, 'sets': 1, 'log': [7]}]),
      'a source of no known kind': (f) => session(f, 'from', {'kind': 'magic'}),
      'no workout list': (f) => f.remove(LogStore.sessionsKey),
      'no profile': (f) => f.remove(LogStore.profileKey),
      'a plan day with no id': (f) => f[LogStore.planKey] = {'days': [{'exercises': []}]},
      'two plan days with one id': (f) => f[LogStore.planKey] = {'days': [{'id': 'd1', 'exercises': []}, {'id': 'd1', 'exercises': []}]},
      'favorites that are no list': (f) => f[LogStore.favoritesKey] = 'all',
      'gear that is no list': (f) => f[LogStore.myGearKey] = {'added': 1},
      'picks that are no list': (f) => f[LogStore.pickedVariantsKey] = {'row': _row},
      'a body change with no time': (f) => f[LogStore.bodyKey] = [{'sex': 'male'}],
      'a made variant with no source': (f) => f[LogStore.madeKey] = [{'id': 'x'}],
      'version 8': (f) => f['version'] = 8,
    };
    for (final MapEntry(key: what, value: edit) in breaks.entries) {
      final file = jsonDecode(good) as Map;
      edit(file);
      expect(readBackup(jsonEncode(file)), isNull, reason: what);
      await expectLater(store.importBackup(jsonEncode(file)), throwsFormatException, reason: what);
      expect(_all(prefs), before, reason: what);
    }
    expect(readBackup(good), isNotNull);
    expect(readBackup('﻿$good'), isNotNull); // a byte order mark is fine
  });

  test('a load that stopped half way is finished at the next start', () async {
    final (old, _) = await _full();
    final file = old.backupJson();
    final (store, prefs) = await _phone({restorePendingKey: jsonEncode(readBackup(file))});
    expect(store.backupJson(), file);
    expect(prefs.containsKey(restorePendingKey), isFalse);
  });

  test('keys of the old saves are not read', () async {
    final (store, _) = await _phone({
      'sessions_v3': jsonEncode({'2026-11-20': {'exercises': [{'exerciseId': _squat, 'sets': 3}]}}),
      'xp_events_v1': jsonEncode([{'at': '2026-11-20T00:00:00', 'source': 'legacy', 'amount': 150, 'ref': '2026-11-20'}]),
      'sessions_v2': '[{"date":"2026-11-01"}]',
    });
    expect(store.history, isEmpty);
    expect(store.totalXp, 0);
  });
}
