// Save and backup (user stories 44, 61-63; D416, D419, D421, D424). The
// player drives SAVE BACKUP and LOAD BACKUP in the profile; the file screens
// of Android are answered by the test.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/store.dart';

import 'support.dart';

/// A phone with a plan, a past workout, a forged exercise, gear and a chosen
/// variant.
Future<Phone> full(WidgetTester t) async {
  final p = await phone(t, plan: threeDays());
  final move = p.store.forge({'move.curl', 'tool.dumbbell'}, 'biceps', null, toToday: false);
  pastWorkout(p, {squat: 2, move.id: 1}, day: 'd1');
  p.store.pickVariant(row);
  p.store.toggleGear('kettlebell');
  return p;
}

/// SAVE BACKUP on [p]: the file's text.
Future<String> saveBackup(WidgetTester t, Phone p, Files files) async {
  await p.open();
  await openBackupButtons(t);
  await tapKey(t, 'backup-save');
  return files.saved!;
}

/// LOAD BACKUP of [file] on the open profile, and yes to the question.
Future<void> loadBackup(WidgetTester t, Files files, String? file) async {
  files.open = file;
  await tapKey(t, 'backup-load');
  if (k('backup-replace-confirm').evaluate().isNotEmpty) await tapKey(t, 'backup-replace-confirm');
}

void main() {
  flowSetUp();

  testWidgets('a backup loads in full on a new phone (D404, D419)', (t) async {
    final files = Files(t);
    final old = await full(t);
    final file = await saveBackup(t, old, files);
    final plan = old.store.plan!.toJson();
    final xp = old.store.totalXp;

    final p = await phone(t);
    await p.open();
    await openBackupButtons(t);
    await loadBackup(t, files, file);
    expect(find.text('BACKUP LOADED.'), findsOneWidget);
    expect(p.store.plan!.toJson(), plan);
    expect(p.store.history.single.totalSets, 3);
    expect(p.store.forged.length, 1);
    expect(p.store.totalXp, xp);
  });

  testWidgets('the backup also holds the chosen variants (D419)', (t) async {
    final files = Files(t);
    final old = await full(t);
    final file = await saveBackup(t, old, files);

    final p = await phone(t);
    await p.open();
    await openBackupButtons(t);
    await loadBackup(t, files, file);
    expect(p.prefs.getString(LogStore.pickedVariantsKey), contains(row));
  });

  testWidgets('XP comes from the sets: the backup has no XP events (D416)', (t) async {
    final files = Files(t);
    final old = await full(t);
    final file = jsonDecode(await saveBackup(t, old, files)) as Map;
    expect(file.containsKey('xp_events_v1'), isFalse);
    expect(file['version'], 9);
    expect(old.prefs.containsKey('xp_events_v1'), isFalse);
  });

  /// LOAD of [file] on a full phone changes nothing and says why.
  Future<void> refused(WidgetTester t, String? file, {String says = 'NOT A PUMPLEX BACKUP. NOTHING CHANGED.'}) async {
    final files = Files(t);
    final p = await full(t);
    await p.open();
    await openBackupButtons(t);
    final before = p.dump();
    await loadBackup(t, files, file);
    expect(find.text(says), findsOneWidget);
    expect(p.dump(), before);
    expect(t.takeException(), isNull);
  }

  testWidgets('a file that is not JSON changes nothing', (t) async {
    await refused(t, 'not a backup');
  });

  testWidgets('another app\'s JSON changes nothing', (t) async {
    await refused(t, '{"app":"other","version":9}');
  });

  testWidgets('a half file changes nothing', (t) async {
    await refused(t, '{"app":"pumplex","version":');
  });

  testWidgets('the player can back out of the file screen', (t) async {
    await refused(t, null, says: 'NO FILE PICKED. NOTHING CHANGED.');
  });

  testWidgets('a version-8 file changes nothing (D421)', (t) async {
    await refused(t, '{"app":"pumplex","version":8,"sessions_v4":[],"profile_v1":${jsonEncode(paladin.toJson())}}');
  });

  testWidgets('a newer version changes nothing', (t) async {
    await refused(t, '{"app":"pumplex","version":99}');
  });

  testWidgets('a good version with a broken part loads nothing at all (D421)', (t) async {
    final files = Files(t);
    final old = await full(t);
    final file = jsonDecode(await saveBackup(t, old, files)) as Map;
    file[LogStore.sessionsKey] = [
      {'id': 5, 'day': null},
    ];
    final p = await phone(t);
    pastWorkout(p, {bench: 4});
    await p.open();
    await openBackupButtons(t);
    final before = p.dump();
    await loadBackup(t, files, jsonEncode(file));
    expect(p.dump(), before);
    expect(t.takeException(), isNull);
    expect(find.text('BACKUP LOADED.'), findsNothing);
  });

  testWidgets('a broken part shows NOT A PUMPLEX BACKUP (D421)', (t) async {
    await refused(t, '{"app":"pumplex","version":9,"sessions_v4":[{"id":5}]}');
  });

  // A real backup with one thing wrong in it: nothing is asked, nothing changes.
  final broken = <String, void Function(Map file)>{
    'no profile': (f) => f.remove('profile_v1'),
    'workouts that are not a list': (f) => f[LogStore.sessionsKey] = {'a': 1},
    'the same workout twice': (f) => (f[LogStore.sessionsKey] as List).add((f[LogStore.sessionsKey] as List).first),
    'a workout day that is no date': (f) => (f[LogStore.sessionsKey] as List).first['day'] = 'yesterday',
    'less than no sets': (f) => (f[LogStore.sessionsKey] as List).first['exercises'][0]['sets'] = -1,
    'sets as a word': (f) => (f[LogStore.sessionsKey] as List).first['exercises'][0]['sets'] = 'two',
    'plan exercises as a word': (f) => f[LogStore.planKey]['days'][0]['exercises'] = 'squat',
    'more than 7 plan days': (f) => f[LogStore.planKey]['days'] = [
          for (var i = 0; i < 8; i++) {...f[LogStore.planKey]['days'][0] as Map, 'id': 'x$i'},
        ],
    'a forged exercise with a number for a muscle': (f) => f[LogStore.forgedKey][0]['muscle'] = 5,
    'chosen variants that are not lists': (f) => f[LogStore.pickedVariantsKey] = {'row': 3},
  };
  for (final wrong in broken.entries) {
    testWidgets('a backup with ${wrong.key} changes nothing (D421)', (t) async {
      final files = Files(t);
      final old = await full(t);
      final file = jsonDecode(await saveBackup(t, old, files)) as Map;
      wrong.value(file);

      final p = await phone(t, plan: threeDays());
      pastWorkout(p, {bench: 4}, day: 'd2');
      await p.open();
      await openBackupButtons(t);
      final before = p.dump();
      files.open = jsonEncode(file);
      await tapKey(t, 'backup-load');
      expect(k('backup-replace-dialog'), findsNothing);
      expect(find.text('NOT A PUMPLEX BACKUP. NOTHING CHANGED.'), findsOneWidget);
      expect(p.dump(), before);
      expect(t.takeException(), isNull);
      await p.open();
      expect(p.dump(), before, reason: 'also after a restart');
      expect(p.store.history.single.totalSets, 4);
    });
  }

  testWidgets('no at the LOAD question changes nothing', (t) async {
    final files = Files(t);
    final old = await full(t);
    final file = await saveBackup(t, old, files);
    final p = await phone(t);
    await p.open();
    await openBackupButtons(t);
    final before = p.dump();
    files.open = file;
    await tapKey(t, 'backup-load');
    await tapKey(t, 'backup-replace-cancel');
    expect(p.dump(), before);
  });
}
