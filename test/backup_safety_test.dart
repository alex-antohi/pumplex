// LOAD BACKUP checks the whole file before it changes the phone: a file
// with a broken forged move must not wipe the data or stop the app.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/model.dart';
import 'package:gym_app/store.dart';

const _profile = Profile(
  character: Character(sex: 'female', height: 80, muscle: 100, fat: 0),
  classId: 'scrapper',
  difficultyId: 'sweat',
  areaId: 'gainsgard',
);

DateTime _clock() => DateTime(2026, 11, 21, 10);

void main() {
  test('a backup with a broken forged move changes nothing on the phone', () async {
    SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile.toJson())});
    final prefs = await SharedPreferences.getInstance();
    final store = LogStore(prefs, clock: _clock);
    final move = store.forge({'move.curl', 'tool.dumbbell'}, 'biceps', null);
    final before = {for (final k in prefs.getKeys()) k: prefs.get(k)};

    final file = jsonDecode(store.backupJson()) as Map;
    // A forged move with a number where the muscle name goes.
    file[LogStore.forgedKey] = [
      {'id': 'custom_9', 'words': ['move.curl'], 'muscle': 5},
    ];

    await expectLater(store.importBackup(jsonEncode(file)), throwsA(anything));

    // Nothing on the phone changed, and the app still starts.
    expect({for (final k in prefs.getKeys()) k: prefs.get(k)}, before);
    final again = LogStore(prefs, clock: _clock);
    expect(again.forgedById(move.id), isNotNull);
  });
}
