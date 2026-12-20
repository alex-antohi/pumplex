// Home as one list, H2: logged sets (docs/tickets/home-list, D445-D447, D457,
// D461); a set row is always open and its check logs and un-logs it (owner,
// 20 Dec 2026, docs/tickets/rows-setup-sheets/01).
// Real phone insets: a top one of 36 dp and a bottom one.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/pumplex.dart' show BrutalButton;

import 'package:gym_app/views/area_scene.dart';

import 'support.dart';

Future<Phone> open(WidgetTester t, {DateTime? at, Size size = const Size(360, 780)}) async {
  final p = await phone(t, plan: threeDays(), at: at ?? plainXpTime([squat, bench]));
  t.view.physicalSize = size * 3;
  t.view.padding = const FakeViewPadding(top: 108, bottom: 72);
  t.view.viewPadding = const FakeViewPadding(top: 108, bottom: 72);
  await p.open();
  // A new exercise plans one row (D505): plan three, as these tests count on.
  for (final id in p.store.todayIds) {
    while (p.store.plannedSets(id) < 3) {
      p.store.addPlannedSet(id);
    }
  }
  await frames(t);
  return p;
}

/// The row [at] of exercise [id] (null: of the open one).
Finder setRow(int at, [String? id]) => find.descendant(of: id == null ? openSection : section(id), matching: k('set-row-$at'));

/// The check of row [at] of exercise [id].
Finder checkOf(int at, String id) => inSection(id, 'set-check-$at');

void main() {
  flowSetUp();

  group('a logged set keeps its row (owner, 20 Dec 2026)', () {
    testWidgets('a tap on its box opens the keypad; the new value saves and the set stays logged', (t) async {
      final p = await open(t);
      await logSet(t);
      final xp = p.store.totalXp;
      await typeOnPad(t, inSection(squat, 'set-reps-0'), '5');
      expect(p.store.setLogs(squat).map((l) => l.reps), [5]);
      expect(p.store.setsToday(squat), 1, reason: 'the set stays logged');
      expect(p.store.totalXp, xp, reason: 'an edit is no set');
      await p.open();
      expect(p.store.setLogs(squat).map((l) => l.reps), [5], reason: 'saved at once');
    });

    testWidgets('a set row has no DONE and no trash, logged or not', (t) async {
      await open(t);
      expect(k('set-done'), findsNothing);
      expect(k('set-delete'), findsNothing);
      expect(k('set-trash'), findsNothing);
      await logSet(t);
      expect(k('set-done'), findsNothing);
      expect(k('set-delete'), findsNothing);
      await t.longPress(setRow(0, squat));
      await frames(t);
      expect(k('set-remove-dialog'), findsNothing);
    });
  });

  group('un-log by the lit check (owner, 20 Dec 2026)', () {
    testWidgets('a lit check un-logs: no question, −1 SET, the XP counted fresh, the values stay', (t) async {
      final p = await open(t);
      await typeKg(t, '70');
      await logSet(t);
      await logSet(t);
      expect(p.store.totalXp, 70);
      await t.tap(checkOf(1, squat));
      await frames(t, 4);
      expect(k('set-remove-dialog'), findsNothing);
      expect(t.widget<Text>(k('undo-text')).data, '−1 SET');
      expect(p.store.setsToday(squat), 1);
      expect(p.store.totalXp, 60);
      expect(shownXp(t), barFor(60));
      expect(bubble(t), 'Set 2 taken back.');
      await frames(t);
      expect(find.descendant(of: k('open-set'), matching: k('set-row-1')), findsOneWidget, reason: 'the open row is the first not logged');
      expect(t.widget<Text>(inSection(squat, 'set-row-kg-1')).data, '70', reason: 'the values stay');
    });

    testWidgets('a second tap logs it again with the same values', (t) async {
      final p = await open(t);
      await typeKg(t, '72.5');
      await typeReps(t, 6);
      await logSet(t);
      await t.tap(checkOf(0, squat));
      await frames(t);
      expect(p.store.setsToday(squat), 0);
      await t.tap(checkOf(0, squat));
      await frames(t);
      expect(p.store.setsToday(squat), 1);
      final l = p.store.setLogs(squat).single;
      expect((l.kg, l.reps), (72.5, 6));
    });

    testWidgets('the XP comes back with the second log and the bar follows', (t) async {
      final p = await open(t);
      await logSet(t);
      final xp = p.store.totalXp;
      await t.tap(checkOf(0, squat));
      await frames(t);
      expect(p.store.totalXp, 0);
      await t.tap(checkOf(0, squat));
      await frames(t);
      expect(p.store.totalXp, xp);
    });

    testWidgets('a cardio row has its number and its check only, and logs and un-logs', (t) async {
      final p = await open(t);
      p.store.addToToday('Running_Treadmill');
      await p.show();
      expect(inSection('Running_Treadmill', 'set-kg-0'), findsNothing);
      expect(inSection('Running_Treadmill', 'set-reps-0'), findsNothing);
      await t.ensureVisible(checkOf(0, 'Running_Treadmill'));
      await t.tap(checkOf(0, 'Running_Treadmill'));
      await frames(t);
      expect(p.store.setsToday('Running_Treadmill'), 1);
      await t.ensureVisible(checkOf(0, 'Running_Treadmill'));
      await t.tap(checkOf(0, 'Running_Treadmill'));
      await frames(t);
      expect(p.store.setsToday('Running_Treadmill'), 0);
    });

    testWidgets('each row keeps its own value: typing row 1 leaves rows 2 and 3 as they were', (t) async {
      final p = await open(t);
      final before = [for (var i = 1; i < 3; i++) t.widget<Text>(inSection(squat, 'set-row-reps-$i')).data];
      await typeOnPad(t, inSection(squat, 'set-reps-0'), '12');
      expect(t.widget<Text>(inSection(squat, 'set-row-reps-0')).data, '12');
      expect([for (var i = 1; i < 3; i++) t.widget<Text>(inSection(squat, 'set-row-reps-$i')).data], before);
      expect(p.store.setsToday(squat), 0, reason: 'a typed value logs nothing');
      // Row 2 typed on its own does not touch row 3 or row 1.
      await typeOnPad(t, inSection(squat, 'set-kg-1'), '55');
      expect(t.widget<Text>(inSection(squat, 'set-row-kg-1')).data, '55');
      expect(t.widget<Text>(inSection(squat, 'set-row-reps-0')).data, '12');
      expect(t.widget<Text>(inSection(squat, 'set-row-kg-2')).data, isNot('55'));
    });

    testWidgets('a typed value shows white, a planned one grey', (t) async {
      await open(t);
      Color? ink(String key) => t.widget<Text>(inSection(squat, key)).style?.color;
      final grey = ink('set-row-reps-0');
      await typeOnPad(t, inSection(squat, 'set-reps-0'), '9');
      expect(ink('set-row-reps-0'), isNot(grey));
      expect(ink('set-row-reps-1'), grey);
    });
  });

  group('un-log of the only set (D457)', () {
    testWidgets('a draft again: FINISH hides, the XP goes, the scene has no mark', (t) async {
      final p = await open(t);
      await logSet(t);
      expect(k('complete-quest'), findsOneWidget);
      await deleteSet(t, 0, id: squat);
      expect(p.store.started, isFalse);
      expect(p.savedWorkoutOpen, isFalse);
      expect(p.store.totalXp, 0);
      expect(t.widget<BrutalButton>(k('complete-quest')).onTap, isNull, reason: 'greyed again (D692)');
      expect(t.widget<AreaScene>(find.byType(AreaScene)).count, 0);
    });
  });

  group('the first row not logged is the next set', () {
    testWidgets('it is the open row of the list and drives the Buddy line after an un-log', (t) async {
      final p = await open(t);
      await logSet(t);
      await logSet(t);
      expect(p.store.openSet, (id: squat, at: 2));
      await t.tap(checkOf(0, squat));
      await frames(t);
      expect(p.store.openSet, (id: squat, at: 1));
      expect(openExercise(t), squat);
    });
  });

  group('+ ONE MORE SET (D447, D444)', () {
    testWidgets('not before a set, not before the last planned one', (t) async {
      await open(t);
      expect(k('set-more'), findsNothing);
      await logSet(t);
      expect(k('set-more'), findsNothing);
      await logSet(t);
      expect(inSection(squat, 'set-more'), findsOneWidget, reason: 'the open row is the last planned set');
    });

    testWidgets('it stays under the exercise after the lifter moves on', (t) async {
      await open(t);
      for (var i = 0; i < 3; i++) {
        await logSet(t);
      }
      expect(openExercise(t), bench);
      expect(inSection(squat, 'set-more'), findsOneWidget);
      expect(inSection(bench, 'set-more'), findsNothing);
    });

    testWidgets('its tap adds a row, opens it and the list shows it', (t) async {
      final p = await open(t);
      for (var i = 0; i < 3; i++) {
        await logSet(t);
      }
      await tapOn(t, inSection(squat, 'set-more'));
      expect(openExercise(t), squat);
      expect(find.descendant(of: k('open-set'), matching: k('set-row-3')), findsOneWidget);
      final view = t.getRect(k('exercise-list')), row = t.getRect(k('open-set'));
      expect(row.top, greaterThanOrEqualTo(view.top - 0.5));
      expect(row.bottom, lessThanOrEqualTo(view.bottom + 0.5));
      expect(inSection(squat, 'set-more'), findsOneWidget, reason: 'the new row is the last planned one');
      await logSet(t);
      expect(p.store.setsToday(squat), 4);
    });

    testWidgets('on the last planned set the new row shows in the list too', (t) async {
      await open(t);
      await logSet(t);
      await logSet(t);
      await tapOn(t, inSection(squat, 'set-more'));
      final view = t.getRect(k('exercise-list')), added = t.getRect(inSection(squat, 'set-row-3'));
      expect(added.bottom, lessThanOrEqualTo(view.bottom + 0.5));
      expect(k('set-more'), findsNothing);
    });
  });

  for (final size in const [Size(360, 780), Size(360, 791)]) {
    testWidgets('a row fits ${size.height.toInt()} dp in Romanian at 1.6, logged and not', (t) async {
      bigRomanian(t);
      final p = await open(t, size: size);
      await typeKg(t, '127.5');
      await logSet(t);
      expect(t.takeException(), isNull);
      final screen = Offset.zero & size;
      for (final key in ['set-kg-0', 'set-reps-0', 'set-check-0', 'set-kg-1', 'set-check-1']) {
        final r = t.getRect(inSection(squat, key));
        expect(screen.contains(r.topLeft) && screen.contains(r.bottomRight - const Offset(0.5, 0.5)), isTrue, reason: key);
      }
      // No overlap in a row: number, WEIGHT, REPS, CHECK left to right.
      final kg = t.getRect(inSection(squat, 'set-kg-0')), reps = t.getRect(inSection(squat, 'set-reps-0')), check = t.getRect(inSection(squat, 'set-check-0'));
      expect(kg.right, lessThan(reps.left));
      expect(reps.right, lessThan(check.left));
      await t.tap(checkOf(0, squat));
      await frames(t);
      expect(t.takeException(), isNull);
      expect(p.store.started, isFalse);
    });
  }
}
