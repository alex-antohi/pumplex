// Mark colours (D110): the level opens the inks.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/game/rules.dart';
import 'package:gym_app/store.dart';
import 'package:gym_app/views/area_scene.dart';

Profile _profile({String ink = 'natural'}) => Profile(
      character: const Character(sex: 'female', height: 80, muscle: 100, fat: 0),
      classId: 'paladin',
      difficultyId: 'sweat',
      areaId: 'gainsgard',
      ink: ink,
    );

void main() {
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));

  test('inkOpen, nextInkLevel and inkAtLevel', () {
    expect(inkOpen('natural', 1), isTrue);
    expect(inkOpen('sky', 5), isFalse);
    expect(inkOpen('sky', 6), isTrue); // a title level (D410)
    expect(inkOpen('pink', 19), isFalse);
    expect(inkOpen('pink', 20), isTrue);
    expect(inkOpen('nope', 99), isFalse);
    expect(nextInkLevel(1), 6);
    expect(nextInkLevel(6), 10);
    expect(nextInkLevel(19), 20);
    expect(nextInkLevel(20), isNull);
    expect(inkAtLevel(6), 'sky');
    expect(inkAtLevel(10), 'orange');
    expect(inkAtLevel(15), 'violet');
    expect(inkAtLevel(20), 'pink');
    expect(inkAtLevel(1), isNull);
    expect(inkAtLevel(5), isNull);
  });

  test('markColor: no ink is as before', () {
    expect(markColor(0, null), markFirst);
    for (var lap = 1; lap < 9; lap++) {
      expect(markColor(lap, null), markLaps[(lap - 1) % markLaps.length]);
    }
  });

  test('markColor: ink sky', () {
    final sky = inkColors['sky']!;
    expect(markColor(0, sky), sky);
    expect(markColor(1, sky), markFirst);
    for (var lap = 2; lap < 12; lap++) {
      expect(markColor(lap, sky), isNot(sky));
      expect(markLaps.contains(markColor(lap, sky)), isTrue);
    }
    expect(inkColors['natural'], isNull);
  });

  /// Past workouts of the squat, one with each number of [sets] (50 + 10 a
  /// set), their ids picked so that no set is a CRITICAL!.
  List<Map<String, Object>> past(List<int> sets) {
    final group = exerciseCatalog.groupKeyOf('Barbell_Squat');
    final out = <Map<String, Object>>[];
    var k = 0;
    for (final n in sets) {
      String id;
      do {
        id = '2026-11-01T10:00:00#${k++}';
      } while ([for (var i = 1; i <= n; i++) isCritical(id, group, i)].contains(true));
      out.add({
        'id': id,
        'day': '2026-11-01',
        'endedAt': '2026-11-01T11:00:00',
        'exercises': [
          {'exerciseId': 'Barbell_Squat', 'sets': n},
        ],
      });
    }
    return out;
  }

  Future<LogStore> store({String ink = 'natural', List<int> sets = const []}) async {
    SharedPreferences.setMockInitialValues({
      'profile_v1': jsonEncode(_profile(ink: ink).toJson()),
      LogStore.sessionsKey: jsonEncode(past(sets)),
    });
    return LogStore(await SharedPreferences.getInstance(), clock: () => DateTime(2026, 11, 21, 10));
  }

  test('setInk refuses a locked ink and saves an open one', () async {
    final s = await store(sets: [8, 8, 8]); // 390 XP: level 5
    expect(s.totalXp, 390);
    expect(levelFor(s.totalXp).level, 5);
    s.setInk('sky');
    expect(s.profile!.ink, 'natural');
    final s2 = await store(sets: [3, 3, 3, 3, 3]); // 400 XP: level 6
    expect(s2.totalXp, 25 + 50 + 75 + 100 + 150);
    expect(levelFor(s2.totalXp).level, greaterThanOrEqualTo(6));
    s2.setInk('sky');
    expect(s2.profile!.ink, 'sky');
    s2.setInk('pink');
    expect(s2.profile!.ink, 'sky');
    final prefs = await SharedPreferences.getInstance();
    expect(jsonDecode(prefs.getString('profile_v1')!)['ink'], 'sky');
    // An editor draft (no ink) keeps the saved ink.
    s2.setProfile(_profile());
    expect(s2.profile!.ink, 'sky');
  });

  test('a saved ink stays at a low level', () async {
    final s = await store(ink: 'violet');
    expect(s.profile!.ink, 'violet');
  });

  test('Profile JSON round trip with and without ink', () {
    expect(Profile.fromJson(_profile(ink: 'orange').toJson()).ink, 'orange');
    final j = _profile().toJson()..remove('ink');
    expect(Profile.fromJson(j).ink, 'natural');
    expect(Profile.fromJson({...j, 'ink': 'banana'}).ink, 'natural');
    expect(_profile().toJson()['ink'], 'natural');
  });

  test('ink colours are the planned ones', () {
    expect(inkColors['sky'], const Color(0xFF3FD2FF));
    expect(inkColors['pink'], const Color(0xFFFF5FB0));
  });
}
