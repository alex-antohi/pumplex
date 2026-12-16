// Highest level (D555, D556, D558, D571, D572): the store keeps the level a
// lifter reached, so what opened never locks again.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/backup.dart';
import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/game/rules.dart';
import 'package:gym_app/store.dart';

const _character = Character(sex: 'female', height: 80, muscle: 100, fat: 0);

Profile _profile({String area = 'riptide', int? highest, String? kept, String ink = 'natural'}) => Profile(
      character: _character,
      classId: 'paladin',
      difficultyId: 'sweat',
      areaId: area,
      ink: ink,
      highestLevel: highest,
      keptAreaId: kept,
    );

void main() {
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));

  /// Past workouts of the squat (20 sets, 250 XP each), their ids picked so
  /// that no set is a CRITICAL!: the XP is exact. Enough of them to reach at
  /// least [level].
  List<Map<String, Object>> pastTo(int level, {int sessions = -1}) {
    final group = exerciseCatalog.groupKeyOf('Barbell_Squat');
    final out = <Map<String, Object>>[];
    var k = 0, xp = 0;
    while (sessions < 0 ? levelFor(xp).level < level : out.length < sessions) {
      String id;
      do {
        id = '2026-11-01T10:00:00#${k++}';
      } while ([for (var i = 1; i <= 20; i++) isCritical(id, group, i)].contains(true));
      xp += 250;
      out.add({
        'id': id,
        'day': '2026-11-01',
        'endedAt': '2026-11-01T11:00:00',
        'exercises': [
          {'exerciseId': 'Barbell_Squat', 'sets': 20},
        ],
      });
    }
    return out;
  }

  Future<LogStore> open(Map<String, Object> saved) async {
    SharedPreferences.setMockInitialValues({...saved});
    return LogStore(await SharedPreferences.getInstance(), clock: () => DateTime(2026, 12, 1, 10));
  }

  Map<String, Object> saved(Profile p, [List<Map<String, Object>> sessions = const []]) =>
      {'profile_v1': jsonEncode(p.toJson()), LogStore.sessionsKey: jsonEncode(sessions)};

  Future<Map<String, dynamic>> stored() async =>
      jsonDecode((await SharedPreferences.getInstance()).getString('profile_v1')!) as Map<String, dynamic>;

  group('the profile fields', () {
    test('round trip, and left out when not set', () {
      final p = Profile.fromJson(_profile(highest: 13, kept: 'rustbelt').toJson());
      expect(p.highestLevel, 13);
      expect(p.keptAreaId, 'rustbelt');
      final j = _profile().toJson();
      expect(j.containsKey('highestLevel'), isFalse);
      expect(j.containsKey('keptAreaId'), isFalse);
    });

    test('a field that is not a whole number from 1 up is ignored', () {
      for (final bad in <Object?>[0, -3, 3.5, 'x', null, true]) {
        expect(Profile.fromJson({..._profile().toJson(), 'highestLevel': bad}).highestLevel, isNull, reason: '$bad');
      }
      expect(Profile.fromJson({..._profile().toJson(), 'highestLevel': 12.0}).highestLevel, 12);
      // A damaged huge value must not open the whole ladder for good.
      expect(Profile.fromJson({..._profile().toJson(), 'highestLevel': 99999999}).highestLevel, isNull);
      expect(Profile.fromJson({..._profile().toJson(), 'highestLevel': 10000}).highestLevel, isNull);
      expect(Profile.fromJson({..._profile().toJson(), 'highestLevel': 9999}).highestLevel, 9999);
      expect(Profile.fromJson({..._profile().toJson(), 'keptAreaId': 'nowhere'}).keptAreaId, isNull);
    });

    test('copyWith keeps both fields', () {
      final p = _profile(highest: 9, kept: 'arcade').copyWith(areaId: 'riptide');
      expect(p.highestLevel, 9);
      expect(p.keptAreaId, 'arcade');
    });
  });

  group('an old profile with no field (D558, D572)', () {
    test('gets the level counted now, quietly, and saves it', () async {
      final s = await open(saved(_profile(), pastTo(6)));
      final level = levelFor(s.totalXp).level;
      expect(level, greaterThanOrEqualTo(6));
      expect(s.highestLevel, level);
      expect(s.profile!.highestLevel, level);
      expect((await stored())['highestLevel'], level);
    });

    test('an area above that level is kept for good', () async {
      final s = await open(saved(_profile(area: 'rustbelt'), pastTo(6)));
      expect(s.profile!.keptAreaId, 'rustbelt'); // Rustbelt opens at 13
      expect((await stored())['keptAreaId'], 'rustbelt');
      // A restart keeps it.
      final again = LogStore(await SharedPreferences.getInstance());
      expect(again.profile!.keptAreaId, 'rustbelt');
    });

    test('an area the level has reached is not kept', () async {
      final s = await open(saved(_profile(area: 'gainsgard'), pastTo(9)));
      expect(s.profile!.keptAreaId, isNull);
      final first = await open(saved(_profile(area: 'riptide')));
      expect(first.profile!.keptAreaId, isNull);
      expect(first.highestLevel, 1);
    });

    test('the quiet write keeps the body, createdAt and ink', () async {
      final old = _profile(ink: 'sky', area: 'rustbelt').copyWith(createdAt: '2026-10-01T09:00:00');
      final s = await open(saved(old, pastTo(10)));
      final j = await stored();
      expect(j['character'], old.toJson()['character']);
      expect(j['createdAt'], '2026-10-01T09:00:00');
      expect(j['ink'], 'sky');
      expect(s.profile!.highestLevel, isNotNull);
    });

    test('with no sets it is level 1', () async {
      final s = await open(saved(_profile(area: 'frostbite')));
      expect(s.highestLevel, 1);
      expect(s.profile!.keptAreaId, 'frostbite');
    });
  });

  group('the Highest level never goes down (D556, D571)', () {
    test('Highest 13, sets down to level 7, an AREA edit, a restart', () async {
      final s = await open(saved(_profile(area: 'rustbelt', highest: 13), pastTo(0, sessions: 1)));
      final now = levelFor(s.totalXp).level;
      expect(now, lessThan(13));
      expect(s.highestLevel, 13);
      // The editor's draft does not know the fields.
      s.setProfile(_profile(area: 'gainsgard'));
      expect(s.highestLevel, 13);
      expect(s.profile!.highestLevel, 13);
      expect((await stored())['highestLevel'], 13);
      final again = LogStore(await SharedPreferences.getInstance());
      expect(again.highestLevel, 13);
      expect(again.profile!.areaId, 'gainsgard');
    });

    test('an edit keeps the kept area', () async {
      final s = await open(saved(_profile(area: 'rustbelt', highest: 3, kept: 'rustbelt')));
      s.setProfile(_profile(area: 'riptide'));
      expect(s.profile!.keptAreaId, 'rustbelt');
      expect(s.profile!.highestLevel, 3);
    });

    test('removing the sets of the past does not lower it', () async {
      final s = await open(saved(_profile(), pastTo(8)));
      final top = s.highestLevel;
      expect(top, greaterThanOrEqualTo(8));
      s.addSet('Barbell_Squat');
      s.removeSet('Barbell_Squat');
      s.cancelWorkout();
      expect(s.highestLevel, top);
      expect(s.profile!.highestLevel, top);
    });

    test('a set that raises the level saves the new Highest', () async {
      final s = await open(saved(_profile(), pastTo(0, sessions: 1)));
      final before = s.highestLevel;
      var guard = 0;
      while (s.highestLevel == before && guard++ < 200) {
        s.addSet('Barbell_Squat');
      }
      expect(s.highestLevel, greaterThan(before));
      expect(s.highestLevel, levelFor(s.totalXp).level);
      expect((await stored())['highestLevel'], s.highestLevel);
    });

    test('a set below the Highest does not change the saved field', () async {
      final s = await open(saved(_profile(highest: 13), pastTo(0, sessions: 1)));
      s.addSet('Barbell_Squat');
      expect(s.highestLevel, 13);
      expect((await stored())['highestLevel'], 13);
    });

    test('a mark colour stays picked when the level falls, and opens by the Highest', () async {
      final s = await open(saved(_profile(ink: 'orange', highest: 12), pastTo(0, sessions: 1)));
      expect(s.profile!.ink, 'orange');
      s.setInk('violet'); // 15: still locked at Highest 12
      expect(s.profile!.ink, 'orange');
      s.setInk('sky'); // 6: open by the Highest, though the level now is lower
      expect(s.profile!.ink, 'sky');
    });
  });

  test('setup writes 1 for a new character', () async {
    final s = await open({});
    s.setProfile(_profile());
    expect(s.profile!.highestLevel, 1);
    expect((await stored())['highestLevel'], 1);
  });

  test('DELETE CHARACTER wipes the Highest level', () async {
    final s = await open(saved(_profile(highest: 20), pastTo(0, sessions: 1)));
    await s.deleteEverything();
    expect(s.profile, isNull);
    expect(s.highestLevel, 1);
    s.setProfile(_profile());
    expect(s.highestLevel, 1);
  });

  group('LOAD BACKUP (D557, D571)', () {
    Future<LogStore> loadInto(LogStore s, Profile p, List<Map<String, Object>> sessions) {
      final raw = jsonEncode({
        'app': 'pumplex',
        'version': backupVersion,
        'profile_v1': p.toJson(),
        'body_v1': [],
        LogStore.sessionsKey: sessions,
      });
      return s.importBackup(raw).then((_) => s);
    }

    test('a file with no field: counted from its sets, the old phone number goes', () async {
      final s = await open(saved(_profile(highest: 30), pastTo(0, sessions: 1)));
      await loadInto(s, _profile(), pastTo(6));
      expect(s.highestLevel, levelFor(s.totalXp).level);
      expect(s.profile!.highestLevel, s.highestLevel);
    });

    test('a file with the field: the larger of the field and the count', () async {
      final s = await open({});
      await loadInto(s, _profile(highest: 20), pastTo(0, sessions: 1));
      expect(s.highestLevel, 20);
      await loadInto(s, _profile(highest: 2), pastTo(6));
      expect(s.highestLevel, levelFor(s.totalXp).level);
    });

    test('a bad field is ignored and the file loads', () async {
      final s = await open({});
      final raw = jsonEncode({
        'app': 'pumplex',
        'version': backupVersion,
        'profile_v1': {..._profile().toJson(), 'highestLevel': 'ten', 'keptAreaId': 7},
        'body_v1': [],
        LogStore.sessionsKey: pastTo(6),
      });
      await s.importBackup(raw);
      expect(s.highestLevel, levelFor(s.totalXp).level);
      expect(s.profile!.keptAreaId, isNull);
    });

    test('the field rides in the backup', () async {
      final s = await open(saved(_profile(area: 'rustbelt', highest: 13, kept: 'rustbelt')));
      final j = jsonDecode(s.backupJson()) as Map<String, dynamic>;
      expect((j['profile_v1'] as Map)['highestLevel'], 13);
      expect((j['profile_v1'] as Map)['keptAreaId'], 'rustbelt');
    });
  });
}
