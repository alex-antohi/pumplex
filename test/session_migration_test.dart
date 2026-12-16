// The sessions by day are not migrated any more (D416-D424): the old keys and
// the old backup files are not read. A version-9 backup carries the sessions
// and the open one.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/exercises.dart';
import 'fixtures/started.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/store.dart';

const _profile = Profile(character: Character(), classId: 'paladin', difficultyId: 'pain', areaId: 'gainsgard');
const _squat = 'Barbell_Squat', _bench = 'Barbell_Bench_Press_-_Medium_Grip', _curl = 'Dumbbell_Bicep_Curl';

Map<String, Object?> _all(SharedPreferences prefs) => {for (final k in prefs.getKeys()) k: prefs.get(k)};

void main() {
  setUpAll(() {
    exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync());
    I18n.instance.useJson({for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()});
  });

  Future<(LogStore, SharedPreferences)> load([Map<String, Object> data = const {}]) async {
    SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile.toJson()), ...data});
    final prefs = await SharedPreferences.getInstance();
    return (LogStore(prefs, clock: () => DateTime(2026, 12, 1, 10)), prefs);
  }

  final sessionsByDay = {
    '2026-11-20': {
      'classId': 'paladin',
      'difficultyId': 'pain',
      'areaId': 'gainsgard',
      'exercises': [
        {'exerciseId': _squat, 'sets': 12},
      ],
    },
  };

  test('sessions by day and the other old keys: not read, not changed, no backup key', () async {
    final old = <String, Object>{
      'sessions_v3': jsonEncode(sessionsByDay),
      'xp_events_v1': jsonEncode([{'at': '2026-10-01T00:00:00', 'source': 'legacy', 'amount': 150, 'ref': '2026-10-01'}]),
      'quest_days_v1': jsonEncode({'2026-11-20': 'd1'}),
      'quest_done_v1': jsonEncode(['2026-11-20']),
      'ended_today_v1': jsonEncode({'date': '2026-12-01', 'ids': [_squat]}),
      'today_v2': jsonEncode({'date': '2026-12-01', 'exercises': [_curl]}),
    };
    final (store, prefs) = await load(old);
    expect(store.history, isEmpty);
    expect(store.started, isFalse);
    expect(store.todayIds, isEmpty);
    expect(store.totalXp, 0);
    // Every other key stays exactly as it was.
    final now = _all(prefs);
    final profile = jsonDecode(now.remove('profile_v1') as String) as Map<String, dynamic>;
    expect(now, old);
    // The profile keeps every old field. Only the Highest level and the kept
    // area are new (D558, D572): the level counts from sessions_v4 only, so the
    // legacy XP and sessions by day give level 1, and Gainsgard (level 8) is kept.
    final wasProfile = _profile.toJson();
    expect(profile.keys.toSet(), {...wasProfile.keys, 'highestLevel', 'keptAreaId'});
    for (final key in ['classId', 'difficultyId', 'areaId', 'createdAt', 'ink', 'character', 'schemaVersion']) {
      expect(profile[key], wasProfile[key], reason: key);
    }
    expect(profile['highestLevel'], 1);
    expect(profile['keptAreaId'], 'gainsgard');
  });

  test('backup version 9: two sessions on one day and an open session go and come back', () async {
    final (store, _) = await load();
    startWorkout(store, [_squat], {_squat: 2});
    store.finishWorkout();
    startWorkout(store, [_curl], {_curl: 3});
    store.finishWorkout();
    startWorkout(store, [_bench], {_bench: 1});
    store.addToToday(_curl);
    final xp = store.totalXp;
    final file = store.backupJson();
    final j = jsonDecode(file) as Map;
    expect(j['version'], 9);
    expect((j[LogStore.sessionsKey] as List).length, 2);
    expect(j[LogStore.openSessionKey], isA<Map>());
    expect(j.containsKey('sessions_v3'), isFalse);
    expect(j.containsKey('quest_days_v1'), isFalse);
    final (other, _) = await load();
    await other.importBackup(file);
    expect(other.history.length, 2);
    expect(other.history.map((s) => s.date).toSet(), {'2026-12-01'});
    expect(other.started, isTrue);
    expect(other.todayIds, [_bench, _curl]);
    expect(other.setsToday(_bench), 1);
    expect(other.totalXp, xp);
  });

  test('a version 7 backup is refused: the running workout and the picked moves stay (D421)', () async {
    final (store, prefs) = await load();
    store.addToToday(_curl);
    startWorkout(store, [_bench], {_bench: 2});
    final before = _all(prefs);
    final v7 = jsonEncode({'app': 'pumplex', 'version': 7, 'profile_v1': _profile.toJson(), 'sessions_v3': sessionsByDay});
    await expectLater(store.importBackup(v7), throwsFormatException);
    expect(_all(prefs), before);
    expect(store.started, isTrue);
    expect(store.setsToday(_bench), 2);
    expect(store.history, isEmpty);
  });

  test('LOAD BACKUP of a file with no open session after a workout on the phone: NOT STARTED (D157)', () async {
    final (store, _) = await load();
    final file = store.backupJson();
    startWorkout(store, [_squat, _curl], {_squat: 1});
    await store.importBackup(file);
    expect(store.started, isFalse);
    expect(store.todayIds, isEmpty);
    expect(store.todayIds, isEmpty);
    expect(store.pickedCard, isNull);
    expect(store.totalXp, 0);
  });
}
