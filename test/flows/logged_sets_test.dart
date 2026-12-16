// Home as one list, H2: logged sets (docs/tickets/home-list, D445-D447, D457,
// D459, D461); DONE and delete are swipes (swipe-log 05, D507, D509, D511).
// Real phone insets: a top one of 36 dp and a bottom one.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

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

/// The done row [at] of exercise [id] (null: of the open one).
Finder setRow(int at, [String? id]) => find.descendant(of: id == null ? openSection : section(id), matching: k('set-row-$at'));

/// Types [digits] on the keypad of the open row's reps.
Future<void> typeReps(WidgetTester t, String digits) async {
  await tapKey(t, 'log-reps-value');
  for (final d in digits.split('')) {
    await tapKey(t, 'pad-$d');
  }
  await tapKey(t, 'pad-ok');
}

String barLabel(WidgetTester t) => t.widget<Text>(find.descendant(of: k('dialogue-done'), matching: find.byType(Text)).first).data!;

void main() {
  flowSetUp();

  group('a logged set opens again (D445, D459)', () {
    testWidgets('a tap opens it with dials, changes save at once, the button reads DONE', (t) async {
      final p = await open(t);
      await logSet(t);
      final xp = p.store.totalXp;
      await tapOn(t, setRow(0, squat));
      expect(inOpen('log-strip'), findsOneWidget);
      expect(find.descendant(of: k('open-set'), matching: k('set-row-0')), findsOneWidget);
      expect(barLabel(t), 'DONE');
      await typeReps(t, '5');
      expect(p.store.setLogs(squat).map((l) => l.reps), [5]);
      expect(p.store.totalXp, xp, reason: 'an edit is no set');
      await p.open();
      expect(p.store.setLogs(squat).map((l) => l.reps), [5], reason: 'saved without DONE');
    });

    testWidgets('DONE logs nothing and goes back to the row open before', (t) async {
      final p = await open(t);
      await logSet(t);
      await tapOn(t, inSection(bench, 'set-row-0'));
      expect(openExercise(t), bench);
      await tapOn(t, setRow(0, squat));
      expect(openExercise(t), squat);
      await swipeDone(t);
      expect(p.store.openSession!.totalSets, 1, reason: 'DONE never logs over a set');
      expect(openExercise(t), bench);
      expect(barLabel(t), 'LOG SET');
    });

    testWidgets('with every planned set logged, DONE still closes the row', (t) async {
      final p = await open(t);
      for (var i = 0; i < 6; i++) {
        await logSet(t);
      }
      expect(openExercise(t), isNull);
      await tapOn(t, setRow(1, squat));
      expect(barLabel(t), 'DONE');
      await swipeDone(t);
      expect(openExercise(t), isNull);
      expect(p.store.openSession!.totalSets, 6);
    });
  });

  group('delete by a swipe to the left (D509, D511, D446)', () {
    testWidgets('no trash on a set: not on the open set, not on a logged one, open or closed', (t) async {
      await open(t);
      expect(k('set-trash'), findsNothing);
      await logSet(t);
      expect(k('set-trash'), findsNothing, reason: 'the fresh set');
      await tapOn(t, setRow(0, squat));
      expect(k('set-trash'), findsNothing, reason: 'the set open for edit (D511)');
      expect(find.textContaining('REMOVE SET'), findsNothing);
    });

    testWidgets('a closed logged set: deletes with no question, shows −1 SET and counts the XP fresh', (t) async {
      final p = await open(t);
      await logSet(t);
      await logSet(t);
      expect(p.store.totalXp, 70);
      await tapOn(t, setRow(0, squat));
      await typeReps(t, '5');
      await swipeDone(t);
      await deleteSet(t, 0, id: squat, settle: 4);
      expect(k('set-remove-dialog'), findsNothing);
      expect(k('undo-text'), findsOneWidget);
      expect(t.widget<Text>(k('undo-text')).data, '−1 SET');
      expect(p.store.setsToday(squat), 1);
      expect(p.store.totalXp, 60);
      expect(shownXp(t), barFor(60));
      expect(bubble(t), 'Set 1 taken back.');
      await frames(t);
      expect(barLabel(t), 'LOG SET');
      expect(find.descendant(of: k('open-set'), matching: k('set-row-1')), findsOneWidget, reason: 'the open row is re-clamped (D457)');
    });

    testWidgets('a set open for edit: the left swipe deletes it too (D511)', (t) async {
      final p = await open(t);
      await logSet(t);
      await logSet(t);
      await tapOn(t, setRow(1, squat));
      await (await swipeOpenSet(t, fraction: -0.6, lift: false)).up();
      await frames(t, 4);
      expect(p.store.setsToday(squat), 1);
      expect(k('undo-text'), findsOneWidget);
    });

    testWidgets('the delete returns to the row open before (D459)', (t) async {
      final p = await open(t);
      await logSet(t);
      await tapOn(t, inSection(bench, 'set-row-0'));
      await tapOn(t, setRow(0, squat));
      await swipeOpenSet(t, fraction: -0.6);
      expect(openExercise(t), bench);
      expect(p.store.setsToday(squat), 0);
    });

    testWidgets('a done row with no dials deletes by a swipe too', (t) async {
      final p = await open(t);
      p.store.addToToday('Running_Treadmill');
      await p.show();
      await tapOn(t, inSection('Running_Treadmill', 'set-row-0'));
      await logSet(t);
      await tapOn(t, setRow(0, 'Running_Treadmill'));
      expect(barLabel(t), 'DONE');
      await swipeOpenSet(t, fraction: -0.6);
      expect(p.store.setsToday('Running_Treadmill'), 0, reason: 'open for edit');
      await tapOn(t, inSection('Running_Treadmill', 'set-row-0'));
      await logSet(t);
      await deleteSet(t, 0, id: 'Running_Treadmill');
      expect(p.store.setsToday('Running_Treadmill'), 0, reason: 'closed');
    });

    testWidgets('the UNDO plate and the hold to remove are gone', (t) async {
      final p = await open(t);
      await logSet(t);
      expect(k('undo-plate'), findsNothing);
      expect(find.text('UNDO'), findsNothing);
      await t.longPress(setRow(0, squat));
      await frames(t);
      expect(k('set-remove-dialog'), findsNothing);
      expect(p.store.setsToday(squat), 1);
    });
  });

  group('delete of the only set (D457)', () {
    testWidgets('a draft again: FINISH hides, the XP goes, the scene has no mark', (t) async {
      final p = await open(t);
      await logSet(t);
      expect(k('complete-quest'), findsOneWidget);
      await deleteSet(t, 0, id: squat);
      expect(p.store.started, isFalse);
      expect(p.savedWorkoutOpen, isFalse);
      expect(p.store.totalXp, 0);
      expect(k('complete-quest'), findsNothing);
      expect(barLabel(t), 'LOG SET');
      expect(t.widget<AreaScene>(find.byType(AreaScene)).count, 0);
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
    testWidgets('a logged set opens, GATA ✓ and ȘTERGE fit ${size.height.toInt()} dp in Romanian at 1.6', (t) async {
      bigRomanian(t);
      final p = await open(t, size: size);
      await logSet(t);
      await tapOn(t, setRow(0, squat));
      expect(t.takeException(), isNull);
      expect(barLabel(t), 'GATA');
      final screen = Offset.zero & size;
      for (final (fraction, word) in [(0.4, 'GATA ✓'), (-0.4, 'ȘTERGE')]) {
        final thumb = await swipeOpenSet(t, fraction: fraction, lift: false);
        final label = find.descendant(of: openSwipe, matching: find.text(word));
        expect(label, findsOneWidget, reason: word);
        final r = t.getRect(label);
        expect(screen.contains(r.topLeft) && screen.contains(r.bottomRight - const Offset(0.5, 0.5)), isTrue, reason: word);
        expect(t.getRect(openSwipe).contains(r.center), isTrue, reason: '$word under the row');
        await release(t, thumb); // under half: it springs back
        expect(t.takeException(), isNull);
      }
      expect(p.store.setsToday(squat), 1);
      await swipeOpenSet(t, fraction: -0.6);
      expect(t.takeException(), isNull);
      expect(p.store.started, isFalse);
    });
  }
}
