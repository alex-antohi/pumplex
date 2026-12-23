// What the lifter typed on a set row is never lost and never logged by
// surprise (review of the open set rows, 23 Dec 2026).

import 'package:flutter/material.dart' show Text;
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/store.dart';

import 'support.dart';

Future<Phone> open(WidgetTester t) async {
  final p = await phone(t, plan: threeDays());
  pastWorkout(p, {squat: 3}, day: 'd3'); // three rows of 40 kg x 8
  await p.open();
  return p;
}

String? kgOf(WidgetTester t, int row) => t.widget<Text>(inSection(squat, 'set-row-kg-$row')).data;

Future<void> typeRow(WidgetTester t, int row, String kg) => typeOnPad(t, inSection(squat, 'set-kg-$row'), kg);

Future<void> check(WidgetTester t, int row) => tapOn(t, inSection(squat, 'set-check-$row'));

void main() {
  flowSetUp();

  testWidgets('log, un-log, type, log: the set takes the new value', (t) async {
    final p = await open(t);
    await typeRow(t, 0, '60');
    await check(t, 0);
    await check(t, 0);
    expect(p.store.setsToday(squat), 0);
    expect(kgOf(t, 0), '60', reason: 'an un-log keeps the values');
    await typeRow(t, 0, '65');
    expect(kgOf(t, 0), '65');
    await check(t, 0);
    expect(p.store.setLogs(squat).map((l) => l.kg), [65]);
    expect(kgOf(t, 1), '40', reason: 'the next row keeps its own value');
  });

  testWidgets('a check on a later row keeps the values typed on the first row', (t) async {
    final p = await open(t);
    await typeRow(t, 0, '60');
    await typeRow(t, 1, '70');
    await typeRow(t, 2, '80');
    await check(t, 2);
    expect(p.store.setLogs(squat).map((l) => l.kg), [80], reason: 'logged in the first open row');
    expect(kgOf(t, 1), '70', reason: 'a row between keeps its own value');
    expect(kgOf(t, 2), '60', reason: 'the first row\'s values move to the row that was checked');
    await check(t, 1);
    await check(t, 2);
    expect(p.store.setLogs(squat).map((l) => l.kg), [80, 70, 60]);
  });

  for (final save in [true, false]) {
    testWidgets('values typed but not logged do not come back after ${save ? 'SAVE' : 'DISCARD'}', (t) async {
      final p = await open(t);
      await check(t, 0);
      await typeRow(t, 2, '100');
      await (save ? finishAndSave(t) : finishAndDiscard(t));
      p.store.openCard('d1');
      p.store.addPlannedSet(squat);
      p.store.addPlannedSet(squat);
      expect([for (var i = 0; i < 3; i++) p.store.plannedSetLog(squat, i).kg], everyElement(40));
      expect([for (var i = 0; i < 3; i++) p.store.plannedSetLog(squat, i).kgTyped], everyElement(isFalse));
    });
  }

  testWidgets('an un-log of an extra set after an app restart keeps its row and values', (t) async {
    final p = await open(t);
    for (var i = 0; i < 3; i++) {
      await check(t, i);
    }
    await tapOn(t, inSection(squat, 'set-more'));
    await typeRow(t, 3, '50');
    await check(t, 3);
    await p.open(); // Android ended the app
    expect(p.store.setsToday(squat), 4);
    await check(t, 3);
    expect(p.store.setsToday(squat), 3);
    expect(kgOf(t, 3), '50');
    await check(t, 3);
    expect(p.store.setLogs(squat).map((l) => l.kg), [40, 40, 40, 50]);
    expect(p.store.openSession?.totalSets, 4);
    expect(p.prefs.containsKey(LogStore.openSessionKey), isTrue);
  });
}
