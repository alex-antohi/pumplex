// The save, load and delete handlers report done or cancelled, and a caller
// can take their result line (burger ticket 01; D591, D592). The profile
// buttons still show the line as the Home snack.

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/main.dart';

import 'support.dart';

GameShellState shell(WidgetTester t) => t.state<GameShellState>(find.byType(GameShell));

/// Runs [call] while the test answers its question with the key [answer]
/// (null: no question is expected).
Future<HandlerResult> ask(WidgetTester t, Future<HandlerResult> Function() call, {String? answer}) async {
  final result = call();
  await frames(t);
  if (answer != null) await tapKey(t, answer);
  return result;
}

void main() {
  flowSetUp();

  group('save', () {
    testWidgets('done: the file is saved, the line goes to the caller', (t) async {
      final files = Files(t);
      final p = await phone(t, plan: threeDays());
      await p.open();
      final lines = <String>[];
      expect(await shell(t).saveBackup(say: lines.add), HandlerResult.done);
      expect(files.saved, isNotNull);
      expect(lines, ['BACKUP SAVED.']);
      expect(find.text('BACKUP SAVED.'), findsNothing);
    });

    testWidgets('cancelled: the file screen is closed without a file', (t) async {
      const channel = MethodChannel('pumplex/files');
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async => false);
      addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));
      final p = await phone(t, plan: threeDays());
      await p.open();
      final lines = <String>[];
      expect(await shell(t).saveBackup(say: lines.add), HandlerResult.cancelled);
      expect(lines.length, 1);
    });

    testWidgets('cancelled: a platform error, the line goes to the caller', (t) async {
      const channel = MethodChannel('pumplex/files');
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async => throw PlatformException(code: 'x', message: 'boom'));
      addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));
      final p = await phone(t, plan: threeDays());
      await p.open();
      final lines = <String>[];
      expect(await shell(t).saveBackup(say: lines.add), HandlerResult.cancelled);
      expect(lines.single, contains('boom'));
    });

    testWidgets('the profile button shows the line as the Home snack', (t) async {
      Files(t);
      final p = await phone(t, plan: threeDays());
      await p.open();
      await openBackupButtons(t);
      await tapKey(t, 'backup-save');
      expect(find.text('BACKUP SAVED.'), findsOneWidget);
    });
  });

  group('load', () {
    Future<String> aBackup(WidgetTester t, Files files) async {
      final old = await phone(t, plan: threeDays());
      await old.open();
      await shell(t).saveBackup(say: (_) {});
      return files.saved!;
    }

    testWidgets('done: the data is replaced', (t) async {
      final files = Files(t);
      final file = await aBackup(t, files);
      final p = await phone(t);
      await p.open();
      files.open = file;
      expect(await ask(t, shell(t).loadBackup, answer: 'backup-replace-confirm'), HandlerResult.done);
      expect(p.store.plan, isNotNull);
    });

    testWidgets('cancelled: the player says no to the question', (t) async {
      final files = Files(t);
      final file = await aBackup(t, files);
      final p = await phone(t);
      await p.open();
      final before = p.dump();
      files.open = file;
      expect(await ask(t, shell(t).loadBackup, answer: 'backup-replace-cancel'), HandlerResult.cancelled);
      expect(p.dump(), before);
    });

    testWidgets('cancelled: no file, the line goes to the caller', (t) async {
      final files = Files(t);
      final p = await phone(t, plan: threeDays());
      await p.open();
      files.open = null;
      final lines = <String>[];
      expect(await shell(t).loadBackup(say: lines.add), HandlerResult.cancelled);
      expect(lines, ['NO FILE PICKED. NOTHING CHANGED.']);
      expect(find.text('NO FILE PICKED. NOTHING CHANGED.'), findsNothing);
    });

    testWidgets('cancelled: not a backup, the line goes to the caller', (t) async {
      final files = Files(t);
      final p = await phone(t, plan: threeDays());
      await p.open();
      files.open = 'not a backup';
      final lines = <String>[];
      expect(await shell(t).loadBackup(say: lines.add), HandlerResult.cancelled);
      expect(lines, ['NOT A PUMPLEX BACKUP. NOTHING CHANGED.']);
    });

    testWidgets('the profile button shows a failed load as the Home snack', (t) async {
      final files = Files(t);
      final p = await phone(t, plan: threeDays());
      await p.open();
      await openBackupButtons(t);
      files.open = null;
      await tapKey(t, 'backup-load');
      expect(find.text('NO FILE PICKED. NOTHING CHANGED.'), findsOneWidget);
    });
  });

  group('delete', () {
    testWidgets('done: the player says DELETE', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      expect(await ask(t, shell(t).deleteCharacter, answer: 'delete-character-confirm'), HandlerResult.done);
      expect(p.store.profile, isNull);
    });

    testWidgets('cancelled: the player says KEEP', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      final before = p.dump();
      expect(await ask(t, shell(t).deleteCharacter, answer: 'delete-character-cancel'), HandlerResult.cancelled);
      expect(p.dump(), before);
    });
  });
}
