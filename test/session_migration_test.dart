// The sessions by day become sessions with ids (D150, docs/data-schema.md
// §7.5, §7.6, §7.8): nothing is lost, the total XP does not change, a
// second run gives the same result, the workout of the day of the update
// stays open (Q43), and the backup file is version 8.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/content.dart';
import 'package:gym_app/game/exercises.dart';
import 'fixtures/started.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/game/plan.dart';
import 'package:gym_app/game/rules.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/store.dart';

const _profile = Profile(character: Character(), classId: 'paladin', difficultyId: 'pain', areaId: 'gainsgard');
const _squat = 'Barbell_Squat', _bench = 'Barbell_Bench_Press_-_Medium_Grip', _curl = 'Dumbbell_Bicep_Curl';

Map<String, dynamic> _day(List<(String, int)> sets, {bool logs = false, String? first, String? last, String mode = 'pain'}) => {
      'classId': 'paladin',
      'difficultyId': mode,
      'areaId': 'gainsgard',
      'firstMarkAt': ?first,
      'lastMarkAt': ?last,
      'legacy': false,
      'exercises': [
        for (final (id, n) in sets)
          {
            'exerciseId': id,
            'sets': n,
            if (logs) 'log': [for (var k = 0; k < n; k++) {'kg': 20.0 + k, 'reps': 8}],
            'score': 4,
            'loaded': true,
          },
      ],
    };

/// The old data: a legacy day, a day frozen by D54 (old pool ids), days
/// with logs and many sets (crits), a day with 0 sets, a day of two
/// workouts (D140), and the plan history.
Map<String, Object> _old({Map<String, Object> today = const {}}) => {
      'profile_v1': jsonEncode(_profile.toJson()),
      'streak_xp_frozen_v1': true,
      'sessions_v3': jsonEncode({
        '2026-10-01': {'classId': '', 'difficultyId': '', 'areaId': '', 'legacy': true, 'exercises': []},
        '2026-10-05': {
          'classId': 'paladin',
          'difficultyId': 'pain',
          'areaId': 'gainsgard',
          'legacy': false,
          'lastMarkAt': '2026-10-05T19:00:00',
          'exercises': [
            {'exerciseId': 'paladin.squat', 'sets': 4, 'targetSets': 3},
          ],
        },
        '2026-11-20': _day([(_squat, 12), (_bench, 3)], logs: true, first: '2026-11-20T18:00:00', last: '2026-11-20T19:00:00'),
        '2026-11-22': _day([(_curl, 4)], first: '2026-11-22T08:00:00', last: '2026-11-22T08:30:00', mode: 'sweat'),
        '2026-11-24': _day(const []),
        '2026-11-26': _day([(_squat, 5), (_curl, 6)], logs: true, first: '2026-11-26T07:00:00', last: '2026-11-26T20:00:00'),
      }),
      'xp_events_v1': jsonEncode([
        {'at': '2026-10-01T00:00:00', 'source': 'legacy', 'amount': 150, 'ref': '2026-10-01'},
        {'at': '2026-11-20T19:00:00', 'source': 'streak', 'amount': 7, 'ref': '2026-11-20'},
      ]),
      'quest_days_v1': jsonEncode({'2026-11-20': 'd1', '2026-11-26': 'd2'}),
      'quest_done_v1': jsonEncode(['2026-11-20', '2026-11-26']),
      'plan_v1': jsonEncode(Plan([
        PlanDay(id: 'd1', kind: 'legs', exercises: const [_squat]),
        PlanDay(id: 'd2', kind: 'push', exercises: const [_bench, _curl]),
      ]).toJson()),
      ...today,
    };

/// The total XP by the rules before D150, from the old date map: per date
/// the set XP (crit seed = the date, cap per move), +50 unless a D54 event
/// holds it, plus the saved events (they are the same code before and after).
int _oldTotal(SharedPreferences prefs, Map<String, dynamic> days) {
  final events = [for (final e in jsonDecode(prefs.getString('xp_events_v1')!) as List) XpEvent.fromJson(e as Map<String, dynamic>)];
  var xp = events.fold(0, (a, e) => a + e.amount);
  final frozen = {for (final e in events) if (e.source == 'workout') e.ref};
  for (final MapEntry(key: date, value: s as Map) in days.entries) {
    final ex = s['exercises'] as List;
    if (s['legacy'] == true || frozen.contains(date)) continue;
    final n = <String, int>{};
    var sets = 0;
    for (final e in ex) {
      final g = exerciseCatalog.groupKeyOf(e['exerciseId'] as String);
      for (var i = 0; i < (e['sets'] as int); i++) {
        final k = n[g] = (n[g] ?? 0) + 1;
        sets++;
        xp += xpForSet(
            setNumber: k,
            difficulty: difficultyIndex(s['difficultyId'] as String),
            score: e['score'] as int?,
            loaded: e['loaded'] == true,
            critical: isCritical(date, g, k));
      }
    }
    if (sets > 0) xp += xpFirstSetOfSession;
  }
  return xp;
}

Map<String, Object?> _all(SharedPreferences prefs) => {for (final k in prefs.getKeys()) k: prefs.get(k)};

void main() {
  setUpAll(() {
    exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync());
    I18n.instance.useJson({for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()});
  });

  Future<(LogStore, SharedPreferences)> load(Map<String, Object> data, DateTime now) async {
    SharedPreferences.setMockInitialValues(data);
    final prefs = await SharedPreferences.getInstance();
    return (LogStore(prefs, clock: () => now), prefs);
  }

  final later = DateTime(2026, 12, 1, 10);

  test('nothing is lost: the same past sessions, sets and logs; the old text is kept once', () async {
    final data = _old();
    final (store, prefs) = await load(data, later);
    expect(prefs.containsKey('sessions_v3'), isFalse);
    for (final k in ['today_v2', 'ended_today_v1', 'quest_days_v1', 'quest_done_v1']) {
      expect(prefs.containsKey(k), isFalse, reason: k);
    }
    expect(prefs.containsKey(LogStore.sessionsKey), isTrue);
    final backup = jsonDecode(prefs.getString(LogStore.sessionsBackupKey)!) as Map;
    // The text as the step found it (the D54 freeze ran first and kept its own copy).
    expect((jsonDecode(backup['sessions_v3'] as String) as Map).keys.length, 6);
    expect(prefs.getString(LogStore.oldExercisesBackupKey), data['sessions_v3']);
    expect(backup['quest_days_v1'], data['quest_days_v1']);
    // Legacy, D54, three days with sets; the day with 0 sets is dropped.
    expect(store.sessions.keys.toSet(), {'2026-10-01', '2026-10-05', '2026-11-20', '2026-11-22', '2026-11-26'});
    expect(store.history.length, 5);
    final s = store.sessionById('2026-11-20')!;
    expect(s.day, '2026-11-20');
    expect(s.startedAt, '2026-11-20T18:00:00');
    expect(s.endedAt, '2026-11-20T19:00:00');
    expect(s.from?.planDayId, 'd1');
    expect(s.exercises.map((e) => e.sets), [12, 3]);
    expect(s.exercises.first.log[3], const SetLog(kg: 23, reps: 8));
    expect(store.sessionById('2026-10-05')!.legacy, isTrue);
    expect(store.started, isFalse);
    expect(store.pickedMoves, isEmpty);
    // NEXT UP still follows the plan history (d2 was last: d1 is next).
    expect(store.nextPlanDay?.id, 'd1');
  });

  test('the total XP and the level are the same before and after (crits, D54, legacy, a D140 day)', () async {
    final data = _old();
    SharedPreferences.setMockInitialValues(data);
    final prefs = await SharedPreferences.getInstance();
    final store = LogStore(prefs, clock: () => later);
    final days = jsonDecode(jsonDecode(prefs.getString(LogStore.sessionsBackupKey)!)['sessions_v3'] as String) as Map<String, dynamic>;
    // The D54 day was frozen into a saved `workout` event before the step.
    final before = _oldTotal(prefs, days);
    expect(store.totalXp, before);
    expect(levelFor(store.totalXp).level, levelFor(before).level);
    // Some set of the test data is a critical one, so the seed is tested.
    final crits = [for (var k = 1; k <= 10; k++) isCritical('2026-11-20', exerciseCatalog.groupKeyOf(_squat), k)];
    expect(crits.contains(true) || [for (var k = 1; k <= 6; k++) isCritical('2026-11-26', exerciseCatalog.groupKeyOf(_curl), k)].contains(true), isTrue);
  });

  test('a second run gives the same keys and values; a stop in the last step only deletes the old keys', () async {
    final (_, prefs) = await load(_old(), later);
    final first = _all(prefs);
    LogStore(prefs, clock: () => later);
    expect(_all(prefs), first);
    // The same input again gives the same result.
    final (_, prefs2) = await load(_old(), later);
    expect(_all(prefs2), first);
    // The app died in step 7: sessions_v4 is there, old keys are left.
    final left = {...first, 'sessions_v3': _old()['sessions_v3']!, 'today_v2': '{"date":"2026-12-01","exercises":["$_curl"]}'};
    final (again, prefs3) = await load({for (final e in left.entries) e.key: e.value!}, later);
    expect(prefs3.containsKey('sessions_v3'), isFalse);
    expect(prefs3.containsKey('today_v2'), isFalse);
    expect(prefs3.getString(LogStore.sessionsKey), first[LogStore.sessionsKey]);
    expect(again.pickedMoves, isEmpty);
  });

  final upgradeDay = DateTime(2026, 11, 26, 21);

  test('in a workout with sets on the day of the update: it stays open with its sets', () async {
    final (store, _) = await load(_old(today: {
      'today_v2': jsonEncode({'date': '2026-11-26', 'exercises': [_squat, _curl, _bench]}),
    }), upgradeDay);
    expect(store.started, isTrue);
    final s = store.openSession!;
    expect(s.id, '2026-11-26');
    expect(s.endedAt, isNull);
    expect(s.moves, [_squat, _curl, _bench]);
    expect(store.setsToday(_squat), 5);
    expect(s.setOrder.length, 11);
    expect(store.sessions.containsKey('2026-11-26'), isFalse);
    expect(store.history.length, 4);
    // The XP is the same, now counted on the open session.
    expect(store.xpEvents.where((e) => e.ref == '2026-11-26').fold(0, (a, e) => a + e.amount), greaterThan(0));
  });

  test('Q43: a workout finished earlier that day and another one running: one open session with all the sets', () async {
    final data = _old(today: {
      'today_v2': jsonEncode({'date': '2026-11-26', 'exercises': [_bench]}),
      'ended_today_v1': jsonEncode({'date': '2026-11-26', 'ids': [_squat]}),
    });
    final (store, prefs) = await load(data, upgradeDay);
    final days = jsonDecode(data['sessions_v3']! as String) as Map<String, dynamic>;
    expect(store.started, isTrue);
    // The finished moves with sets first, then today's list; the curl had
    // sets and was not ended, so it is in today's list too.
    expect(store.todayIds, [_squat, _bench, _curl]);
    expect(store.openSession!.totalSets, 11);
    expect(store.totalXp, _oldTotal(prefs, days));
  });

  test('a workout finished earlier that day and nothing running: a finished session', () async {
    final (store, _) = await load(_old(today: {
      'ended_today_v1': jsonEncode({'date': '2026-11-26', 'ids': [_squat, _curl]}),
    }), upgradeDay);
    expect(store.started, isFalse);
    expect(store.sessionById('2026-11-26')!.totalSets, 11);
  });

  test('cards and no set on the day of the update: picked, or nothing when they are the plan day', () async {
    final picked = await load(_old(today: {
      'today_v2': jsonEncode({'date': '2026-12-01', 'exercises': [_curl, _squat]}),
    }), later);
    expect(picked.$1.started, isFalse);
    expect(picked.$1.pickedMoves, [_curl, _squat]);
    final plan = await load(_old(today: {
      'today_v2': jsonEncode({'date': '2026-12-01', 'exercises': [_bench, _curl]}),
      'quest_days_v1': jsonEncode({'2026-11-20': 'd1', '2026-11-26': 'd2', '2026-12-01': 'd2'}),
    }), later);
    expect(plan.$1.started, isFalse);
    expect(plan.$1.pickedMoves, isEmpty);
    // An old Today of another day is simply gone.
    final old = await load(_old(today: {
      'today_v2': jsonEncode({'date': '2026-11-30', 'exercises': [_curl]}),
    }), later);
    expect(old.$1.pickedMoves, isEmpty);
    expect(old.$1.started, isFalse);
  });

  test('backup version 8: two sessions on one day and an open session go and come back', () async {
    final (store, _) = await load({'profile_v1': jsonEncode(_profile.toJson())}, later);
    startWorkout(store, [_squat], {_squat: 2});
    store.finishWorkout();
    startWorkout(store, [_curl], {_curl: 3});
    store.finishWorkout();
    startWorkout(store, [_bench], {_bench: 1});
    store.addToToday(_curl);
    final xp = store.totalXp;
    final file = store.backupJson();
    final j = jsonDecode(file) as Map;
    expect(j['version'], 8);
    expect((j[LogStore.sessionsKey] as List).length, 2);
    expect(j[LogStore.openSessionKey], isA<Map>());
    expect(j.containsKey('sessions_v3'), isFalse);
    expect(j.containsKey('quest_days_v1'), isFalse);
    final (other, _) = await load({'profile_v1': jsonEncode(_profile.toJson())}, later);
    await other.importBackup(file);
    expect(other.history.length, 2);
    expect(other.history.map((s) => s.date).toSet(), {'2026-12-01'});
    expect(other.started, isTrue);
    expect(other.todayIds, [_bench, _curl]);
    expect(other.setsToday(_bench), 1);
    expect(other.totalXp, xp);
  });

  test('a version 7 backup: its sessions become sessions with ids; no session open, nothing picked; no old card stays (D157)', () async {
    final data = _old();
    final v7 = jsonEncode({
      'app': 'pumplex',
      'version': 7,
      'profile_v1': _profile.toJson(),
      'sessions_v3': jsonDecode(data['sessions_v3']! as String),
      'xp_events_v1': jsonDecode(data['xp_events_v1']! as String),
      'quest_days_v1': jsonDecode(data['quest_days_v1']! as String),
      'quest_done_v1': jsonDecode(data['quest_done_v1']! as String),
      'plan_v1': jsonDecode(data['plan_v1']! as String),
    });
    final (store, prefs) = await load({'profile_v1': jsonEncode(_profile.toJson())}, later);
    // The phone has a running workout and picked moves.
    store.addToToday(_curl);
    startWorkout(store, [_bench], {_bench: 2});
    await store.importBackup(v7);
    expect(store.started, isFalse);
    expect(store.todayIds, isEmpty);
    expect(store.carousel, isEmpty);
    expect(store.pickedMoves, isEmpty);
    expect(store.pickedCard, isNull);
    expect(prefs.containsKey('sessions_v3'), isFalse);
    expect(prefs.containsKey('quest_days_v1'), isFalse);
    expect(prefs.containsKey(LogStore.sessionsBackupKey), isFalse); // the user has the file
    expect(store.history.length, 5);
    expect(store.sessionById('2026-11-26')!.from?.planDayId, 'd2');
    expect(store.nextPlanDay?.id, 'd1');
  });

  test('LOAD BACKUP of a file with no open session after a workout on the phone: NOT STARTED (D157)', () async {
    final (store, _) = await load({'profile_v1': jsonEncode(_profile.toJson())}, later);
    final file = store.backupJson();
    startWorkout(store, [_squat, _curl], {_squat: 1});
    await store.importBackup(file);
    expect(store.started, isFalse);
    expect(store.todayIds, isEmpty);
    expect(store.totalXp, 0);
  });
}
