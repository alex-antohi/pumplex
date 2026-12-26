// The backup and delete rows of the Menu (burger-menu build ticket 04; D540,
// D543, D584, D590, D591, D592, D594). DataButtons is gone from the profile.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/i18n.dart';
import 'package:gym_app/pumplex.dart';

import 'support.dart';

Finder get menu => k('menu-sheet');

Future<void> openMenu(WidgetTester t) => tapKey(t, 'menu-open');

/// A phone on Home with one past workout and the fake file channel.
/// [files]: the fake already set up (a second one would replace it).
Future<(Phone, Files)> onHome(WidgetTester t, [Files? files]) async {
  files ??= Files(t);
  final p = await phone(t, plan: threeDays());
  pastWorkout(p, {squat: 3}, day: 'd1');
  await p.open();
  return (p, files);
}

/// A backup file of a phone with [sets] squat sets in one past workout.
Future<String> aBackup(WidgetTester t, Files files, {int sets = 5}) async {
  final old = await phone(t, plan: threeDays());
  pastWorkout(old, {squat: sets}, day: 'd2');
  await old.open();
  await openMenu(t);
  await tapKey(t, 'backup-save');
  return files.saved!;
}

/// The text under Menu row [id] (D591).
Finder lineUnder(String id) => find.descendant(of: k(id), matching: k('$id-line'));

String lineText(WidgetTester t, String id) => t.widget<Text>(lineUnder(id)).data!;

void main() {
  flowSetUp();

  testWidgets('the Menu groups: settings, backup, links, DELETE CHARACTER alone and last (D590)', (t) async {
    await onHome(t);
    await openMenu(t);
    final order = ['menu-sound', 'backup-save', 'backup-load', 'menu-contact', 'menu-privacy', 'delete-character'];
    for (var i = 1; i < order.length; i++) {
      expect(t.getRect(k(order[i])).top, greaterThanOrEqualTo(t.getRect(k(order[i - 1])).bottom - 1), reason: order[i]);
    }
    for (final id in ['backup-save', 'backup-load', 'delete-character']) {
      expect(t.getRect(k(id)).height, greaterThanOrEqualTo(48), reason: id);
      expect(t.getRect(k(id)).bottom, lessThanOrEqualTo(780), reason: id);
    }
    expect(find.descendant(of: k('backup-save'), matching: find.text('SAVE BACKUP')), findsOneWidget);
    expect(find.descendant(of: k('backup-load'), matching: find.text('LOAD BACKUP')), findsOneWidget);
    // DELETE CHARACTER keeps its danger colour.
    final delete = t.widget<Text>(find.descendant(of: k('delete-character'), matching: find.text('DELETE CHARACTER')));
    final p = Pal.of(t.element(k('delete-character')));
    expect(delete.style?.color, p.pink);
    expect(t.takeException(), isNull);
  });

  testWidgets('SAVE BACKUP keeps the Menu open and says BACKUP SAVED. under the row (D584, D591)', (t) async {
    final (p, files) = await onHome(t);
    await openMenu(t);
    await tapKey(t, 'backup-save');
    expect(files.saved, p.store.backupJson());
    expect(menu, findsOneWidget);
    expect(lineText(t, 'backup-save'), 'BACKUP SAVED.');
    expect(find.byType(SnackBar), findsNothing, reason: 'no Home snack under the Menu');
  });

  testWidgets('a cancelled save keeps the Menu open and says NOT SAVED. under the row', (t) async {
    final (_, files) = await onHome(t);
    files.saveOk = false;
    await openMenu(t);
    await tapKey(t, 'backup-save');
    expect(menu, findsOneWidget);
    expect(lineText(t, 'backup-save'), 'NOT SAVED. NOTHING CHANGED.');
  });

  testWidgets('LOAD BACKUP with no file: the line under the row, the Menu stays open (D591)', (t) async {
    final (p, files) = await onHome(t);
    final before = p.dump();
    files.open = null;
    await openMenu(t);
    await tapKey(t, 'backup-load');
    expect(menu, findsOneWidget);
    expect(lineText(t, 'backup-load'), 'NO FILE PICKED. NOTHING CHANGED.');
    expect(find.byType(SnackBar), findsNothing);
    expect(p.dump(), before);
  });

  testWidgets('LOAD BACKUP of a file that is not a backup: the line under the row, no question', (t) async {
    final (p, files) = await onHome(t);
    final before = p.dump();
    files.open = '{"some": "json"}';
    await openMenu(t);
    await tapKey(t, 'backup-load');
    expect(k('backup-replace-dialog'), findsNothing);
    expect(menu, findsOneWidget);
    expect(lineText(t, 'backup-load'), 'NOT A PUMPLEX BACKUP. NOTHING CHANGED.');
    expect(p.dump(), before);
  });

  testWidgets('CANCEL at the LOAD question keeps the Menu open and the data (D584)', (t) async {
    final files = Files(t);
    final file = await aBackup(t, files);
    final (p, _) = await onHome(t, files);
    final before = p.dump();
    files.open = file;
    await openMenu(t);
    await tapKey(t, 'backup-load');
    expect(k('backup-replace-dialog'), findsOneWidget);
    await tapKey(t, 'backup-replace-cancel');
    expect(menu, findsOneWidget);
    expect(p.dump(), before);
  });

  testWidgets('a done LOAD BACKUP closes the Menu; Home shows the loaded data (D591, D592)', (t) async {
    final files = Files(t);
    final file = await aBackup(t, files, sets: 5);
    final (p, _) = await onHome(t, files);
    files.open = file;
    await openMenu(t);
    await tapKey(t, 'backup-load');
    await tapKey(t, 'backup-replace-confirm');
    expect(menu, findsNothing);
    expect(k('backup-replace-dialog'), findsNothing);
    expect(p.store.history.single.totalSets, 5);
    expect(find.text('BACKUP LOADED.'), findsOneWidget);
    expect(k('menu-open').hitTestable(), findsOneWidget, reason: 'Home, no sheet over it');
    expect(t.takeException(), isNull);
  });

  testWidgets('KEEP at DELETE EVERYTHING? keeps the Menu open and the character (D584)', (t) async {
    final (p, _) = await onHome(t);
    await openMenu(t);
    await tapKey(t, 'delete-character');
    expect(find.text('DELETE EVERYTHING?'), findsOneWidget);
    await tapKey(t, 'delete-character-cancel');
    expect(menu, findsOneWidget);
    expect(p.store.profile, isNotNull);
    expect(p.store.history, hasLength(1));
  });

  testWidgets('a done DELETE CHARACTER closes the Menu; setup opens with no sheet over it (D592)', (t) async {
    final (p, _) = await onHome(t);
    await openMenu(t);
    await tapKey(t, 'delete-character');
    await tapKey(t, 'delete-character-confirm');
    expect(menu, findsNothing);
    expect(p.store.profile, isNull);
    expect(p.store.history, isEmpty);
    expect(k('menu-open'), findsNothing, reason: 'setup has no burger (D541)');
    expect(find.text("LET'S GO!!!").hitTestable(), findsOneWidget, reason: 'setup, the one screen');
    expect(t.takeException(), isNull);
  });

  testWidgets('during an open workout LOAD BACKUP asks the same question; the workout goes (D543)', (t) async {
    final files = Files(t);
    final file = await aBackup(t, files, sets: 5);
    final (p, _) = await onHome(t, files);
    p.store.openCard('d1');
    p.store.setNextSetLog(squat, kg: 40, reps: 8);
    p.store.addSet(squat);
    await p.open();
    expect(p.savedWorkoutOpen, isTrue);
    files.open = file;
    await openMenu(t);
    await tapKey(t, 'backup-load');
    expect(k('backup-replace-dialog'), findsOneWidget);
    await tapKey(t, 'backup-replace-confirm');
    expect(menu, findsNothing);
    expect(p.savedWorkoutOpen, isFalse);
    expect(p.store.history.single.totalSets, 5);
  });

  testWidgets('during an open workout DELETE CHARACTER asks the same question; all goes (D543)', (t) async {
    final (p, _) = await onHome(t);
    p.store.openCard('d1');
    p.store.setNextSetLog(squat, kg: 40, reps: 8);
    p.store.addSet(squat);
    await p.open();
    await openMenu(t);
    await tapKey(t, 'delete-character');
    expect(find.text('DELETE EVERYTHING?'), findsOneWidget);
    await tapKey(t, 'delete-character-confirm');
    expect(menu, findsNothing);
    expect(p.savedWorkoutOpen, isFalse);
    expect(p.store.profile, isNull);
  });

  testWidgets('a new phone: setup, then LOAD BACKUP from the Menu on Home replaces the profile (D540)', (t) async {
    final files = Files(t);
    final file = await aBackup(t, files, sets: 4);
    final p = await phone(t, profile: null);
    await p.open();
    expect(k('menu-open'), findsNothing);
    await tapText(t, "LET'S GO!!!");
    await frames(t);
    expect(p.store.profile, isNotNull);
    files.open = file;
    await openMenu(t);
    await tapKey(t, 'backup-load');
    await tapKey(t, 'backup-replace-confirm');
    expect(menu, findsNothing);
    expect(p.store.history.single.totalSets, 4);
  });

  testWidgets('the rows follow the language: RO texts in the open Menu (D593)', (t) async {
    await onHome(t);
    await openMenu(t);
    switchLanguage(I18n.instance.language == 'en' ? 'ro' : 'en');
    await frames(t);
    expect(I18n.instance.language, 'ro');
    for (final (id, key) in [('backup-save', 'backup.save'), ('backup-load', 'backup.load'), ('delete-character', 'profile.deleteCharacter')]) {
      expect(find.descendant(of: k(id), matching: find.text(tr(key))), findsOneWidget, reason: id);
    }
    await tapKey(t, 'backup-save');
    expect(lineText(t, 'backup-save'), tr('backup.saved'));
    switchLanguage(I18n.instance.language == 'en' ? 'ro' : 'en');
    await frames(t);
  });

  testWidgets('the profile WORKOUTS tab has only the past workouts: no backup or delete buttons (D594)', (t) async {
    await onHome(t);
    await openProfile(t);
    await tapText(t, 'WORKOUTS');
    expect(kPrefix('session-row-'), findsOneWidget);
    for (final id in ['backup-save', 'backup-load', 'delete-character']) {
      expect(k(id), findsNothing, reason: id);
    }
    expect(find.text('DELETE CHARACTER'), findsNothing);
    expect(find.textContaining('BACKUP'), findsNothing);
  });
}

/// The i18n lookup (the test's own WidgetTester is named t).
String tr(String key) => t(key);
