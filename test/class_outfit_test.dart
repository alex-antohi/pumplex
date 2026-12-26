// The class is only an outfit (tool on the card, ticket 05): an old save
// keeps its outfit and its two old values ("my gear" and the picks per
// card), which have no effect, and a filled day is the same for each class.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/backup.dart';
import 'package:gym_app/game/chalk.dart';
import 'package:gym_app/game/content.dart';
import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/game/plan.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/store.dart';

const _squat = 'Barbell_Squat';

// Old values as the old app wrote them: an old card key, an old exercise id.
const _gear = {
  'added': ['cable'],
  'removed': ['barbell'],
};
const _picks = {
  'move:bench press': ['Decline_Barbell_Bench_Press', 'no_such_exercise'],
};

String _profile(String classId) =>
    jsonEncode(Profile(character: const Character(), classId: classId, difficultyId: 'sweat', areaId: 'riptide').toJson());

Future<(LogStore, SharedPreferences)> _phone([String classId = 'paladin', Map<String, Object> extra = const {}]) async {
  SharedPreferences.setMockInitialValues({'profile_v1': _profile(classId), ...extra});
  final prefs = await SharedPreferences.getInstance();
  return (LogStore(prefs, clock: () => DateTime(2026, 11, 21, 10)), prefs);
}

Map<String, dynamic> _file(LogStore s) => jsonDecode(s.backupJson()) as Map<String, dynamic>;

void main() {
  setUpAll(() {
    exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync());
    I18n.instance.useJson({for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()});
  });

  test('a save with each class loads and keeps its outfit', () async {
    for (final c in ['scrapper', 'bruiser', 'paladin', 'cablemancer']) {
      final (store, _) = await _phone(c);
      expect((store.profile!.classId, store.gameClass.id), (c, c));
      final (other, _) = await _phone();
      await other.importBackup(store.backupJson());
      expect(other.gameClass.id, c);
    }
  });

  test('the old values stay on the phone, go into a new backup and load again, as they are', () async {
    final (store, prefs) = await _phone('paladin', {
      LogStore.myGearKey: jsonEncode(_gear),
      LogStore.pickedVariantsKey: jsonEncode(_picks),
    });
    store.addSet(_squat);
    expect(prefs.getString(LogStore.myGearKey), jsonEncode(_gear));
    expect(prefs.getString(LogStore.pickedVariantsKey), jsonEncode(_picks));
    final file = _file(store);
    expect(file[LogStore.myGearKey], _gear);
    expect(file[LogStore.pickedVariantsKey], _picks);

    final (other, otherPrefs) = await _phone();
    await other.importBackup(jsonEncode(file));
    expect(jsonDecode(otherPrefs.getString(LogStore.myGearKey)!), _gear);
    expect(jsonDecode(otherPrefs.getString(LogStore.pickedVariantsKey)!), _picks);
    expect(_file(other), file);
  });

  test('a file with no old values loads, and the values of the phone go with its data', () async {
    final (store, prefs) = await _phone('paladin', {
      LogStore.myGearKey: jsonEncode(_gear),
      LogStore.pickedVariantsKey: jsonEncode(_picks),
    });
    final file = _file(store)
      ..remove(LogStore.myGearKey)
      ..remove(LogStore.pickedVariantsKey);
    await store.importBackup(jsonEncode(file));
    expect(jsonDecode(prefs.getString(LogStore.myGearKey)!), {'added': [], 'removed': []});
    expect(jsonDecode(prefs.getString(LogStore.pickedVariantsKey)!), {});
  });

  test('a broken old value stays on the phone, and the new backup still loads', () async {
    for (final (gear, picks) in [
      ('not json', 'not json'),
      ('[1]', '7'),
      (jsonEncode({'added': 1, 'removed': ['rings', 5, '']}), jsonEncode({'a': 3, 'b': ['x', null, '']})),
    ]) {
      final (store, prefs) = await _phone('bruiser', {LogStore.myGearKey: gear, LogStore.pickedVariantsKey: picks});
      expect(store.gameClass.id, 'bruiser', reason: gear);
      final file = store.backupJson();
      expect(readBackup(file), isNotNull, reason: gear);
      expect(prefs.getString(LogStore.myGearKey), gear);
      expect(prefs.getString(LogStore.pickedVariantsKey), picks);
    }
    // The good parts of a half-broken value are kept in the backup.
    final (store, _) = await _phone('bruiser', {
      LogStore.myGearKey: jsonEncode({'added': 1, 'removed': ['rings', 5, '']}),
      LogStore.pickedVariantsKey: jsonEncode({'a': 3, 'b': ['x', null, '']}),
    });
    expect(_file(store)[LogStore.myGearKey], {'added': [], 'removed': ['rings']});
    expect(_file(store)[LogStore.pickedVariantsKey], {'b': ['x']});
  });

  test('a saved day with a gone exercise is filled with the usual tool: the same for each class, also after a set', () async {
    const day = PlanDay(id: 'd1', kind: 'push', exercises: [_squat, 'no_such_1', 'no_such_2', 'no_such_3']);
    final filled = <String, List<String>>{};
    for (final c in ['scrapper', 'bruiser', 'paladin', 'cablemancer']) {
      final (store, _) = await _phone(c, {
        LogStore.myGearKey: jsonEncode(_gear),
      });
      store.setPlan(Plan(const [day]));
      final got = store.questTemplate(day);
      expect(got.length, 4, reason: c);
      for (final id in got.skip(1)) {
        final card = exerciseCatalog.groupOf(id)!;
        // The usual tool; an easier variant only when that one is HARD.
        expect(id, dayVariant(card, difficulty: store.difficulty)!.id, reason: '$c $id');
        final usual = rackDefault(card);
        if (!isHardFor(usual, store.difficulty)) expect(id, usual.id, reason: '$c $id');
      }
      // A set with another tool of a filled card: the day stays.
      final other = exerciseCatalog.groupOf(got[1])!.variants.firstWhere((v) => chalkToolOf(v) != chalkToolOf(exerciseCatalog.byId[got[1]]!));
      store.addSet(other.id);
      expect(store.questTemplate(day), got, reason: c);
      filled[c] = got;
    }
    expect({for (final f in filled.values) f.join(',')}.length, 1, reason: '$filled');
  });

  test('SIDE QUEST is the same for each class', () async {
    final quests = <String>{};
    for (final c in gameClasses) {
      final (store, _) = await _phone(c.id);
      quests.add(store.sideQuest.join(','));
    }
    expect(quests.length, 1, reason: '$quests');
  });
}
