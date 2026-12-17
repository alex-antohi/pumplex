// LOG SET button (owner, 16 Dec 2026: no swipes on a set row): a tap on LOG SET
// logs the open set, through the same path the swipe had. On a logged set open
// for edit the right end has DONE and the trash. Real phone insets: a top one
// of 36 dp and a bottom one of 24 dp, at 360 x 780 and 360 x 791 dp.

import 'dart:convert';

import 'package:flutter/material.dart' show ClipRect, Offset, Size, SizedBox, Text;
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/store.dart';

import 'support.dart';

Future<Phone> open(WidgetTester t, {Size size = const Size(360, 780)}) async {
  final p = await phone(t, plan: threeDays(), at: plainXpTime([squat, bench]));
  pastWorkout(p, {squat: 3, bench: 3}, day: 'd3'); // three rows each
  t.view.physicalSize = size * 3;
  t.view.padding = const FakeViewPadding(top: 108, bottom: 72);
  t.view.viewPadding = const FakeViewPadding(top: 108, bottom: 72);
  await p.open();
  return p;
}

/// An open set with no reps ('—'): a set saved by a build from before D468,
/// deleted again, so its row opens with no reps.
Future<Phone> openNoReps(WidgetTester t) async {
  final p = await phone(t, plan: threeDays());
  await p.open();
  await typeKg(t, '10');
  await holdLog(t);
  await frames(t);
  final saved = p.prefs.getString(LogStore.openSessionKey)!;
  await p.prefs.setString(LogStore.openSessionKey, jsonEncode(jsonDecode(saved, reviver: (key, value) {
    if (value is Map) value.remove('reps');
    return value;
  })));
  await p.open();
  await deleteSet(t, 0, id: squat);
  await tapOn(t, inSection(squat, 'set-row-0'));
  expect(t.widget<Text>(k('log-reps-number')).data, '—');
  return p;
}

int sets(Phone p) => p.store.openSession?.totalSets ?? 0;

void main() {
  flowSetUp();

  for (final size in const [Size(360, 780), Size(360, 791)]) {
    group('${size.width.toInt()} x ${size.height.toInt()}', () {
      testWidgets('LOG SET logs the set: XP, FIRST SET!, the next row opens, the workout starts', (t) async {
        final p = await open(t, size: size);
        expect(p.store.started, isFalse);
        final xp = p.store.totalXp;
        final day = dayTitle(t);
        await logSet(t);
        expect(sets(p), 1);
        expect(p.store.setsToday(squat), 1);
        expect(p.store.started, isTrue, reason: 'the first set starts the workout (D374)');
        expect(p.store.totalXp, greaterThan(xp));
        expect(burst(t), startsWith('FIRST SET!'));
        expect(openExercise(t), squat);
        expect(find.descendant(of: k('open-set'), matching: k('set-row-1')), findsOneWidget, reason: 'the next row opens (D443)');
        expect(p.store.cardKey, 'd1', reason: 'the log never changes the day page');
        expect(dayTitle(t), day);
        expect(t.takeException(), isNull, reason: 'the open row fits the width');
      });
    });
  }

  testWidgets('no row swipes: a sideways drag on the open set logs nothing', (t) async {
    final p = await open(t);
    await t.ensureVisible(k('open-set'));
    await t.dragFrom(t.getCenter(k('log-reps-value')), const Offset(220, 0));
    await frames(t);
    expect(sets(p), 0);
  });

  testWidgets('with no reps LOG SET is off and logs nothing; with reps it logs (D468)', (t) async {
    final p = await openNoReps(t);
    await holdLog(t);
    await frames(t);
    expect(sets(p), 0);
    expect(p.store.started, isFalse);
    await setReps(t);
    await holdLog(t);
    await frames(t);
    expect(sets(p), 1);
  });

  testWidgets('a set with no reps input (cardio) logs by LOG SET', (t) async {
    const run = 'Running_Treadmill';
    final p = await phone(t, plan: threeDays());
    p.store.addToToday(run);
    p.store.setPickedCard(run);
    await p.open();
    await tapOn(t, inSection(run, 'set-row-0'));
    await logSet(t);
    expect(p.store.setsToday(run), 1);
    expect(p.store.setLogs(run).single.reps, isNull);
  });

  testWidgets('no + and - buttons: the numbers are typed on the keypad; the set number is left, LOG SET right', (t) async {
    final p = await open(t);
    for (final key in ['kg-up', 'kg-down', 'kg-up-big', 'kg-down-big', 'reps-up', 'reps-down']) {
      expect(k(key), findsNothing, reason: key);
    }
    await typeReps(t, 12);
    expect(p.store.nextSetLog(squat).reps, 12);
    expect(sets(p), 0);
    final number = t.getRect(find.descendant(of: k('open-set'), matching: k('set-row-0'))), reps = t.getRect(k('log-reps-value')), log = t.getRect(openSwipe);
    expect(number.right, lessThanOrEqualTo(reps.left));
    expect(log.left, greaterThanOrEqualTo(reps.right));
  });

  group('LOG SET is a press and hold (17 Dec 2026)', () {
    Future<void> wait(WidgetTester t, int ms) async {
      for (var i = 0; i < ms; i += 50) {
        await t.pump(const Duration(milliseconds: 50));
      }
    }

    testWidgets('the set is logged when the 2 s end, with the finger still down; the row stays editable', (t) async {
      final p = await open(t);
      final g = await t.startGesture(t.getCenter(openSwipe));
      await wait(t, 1900);
      expect(sets(p), 0, reason: 'not before 2 s');
      await wait(t, 200);
      expect(sets(p), 1, reason: 'logged at 2 s, on the hold, not on the release');
      await g.up();
      await frames(t);
      expect(sets(p), 1, reason: 'the release logs nothing more');
      // The logged set opens for edit with a tap on its row, as before.
      await tapOn(t, inSection(squat, 'set-row-0'));
      expect(find.descendant(of: k('open-set'), matching: k('set-done')), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('a release before 2 s logs nothing and the fire drains; a short tap logs nothing', (t) async {
      final p = await open(t);
      await holdLog(t, hold: const Duration(milliseconds: 1500));
      await frames(t, 60);
      expect(sets(p), 0);
      expect(p.store.started, isFalse);
      await t.tap(openSwipe);
      await frames(t, 60);
      expect(sets(p), 0, reason: 'a tap does not log');
      // The button still works after both.
      await holdLog(t);
      await frames(t);
      expect(sets(p), 1);
    });

    testWidgets('LOG SET takes half the open row; the weight and reps column the other half (owner, 17 Dec 2026)', (t) async {
      await open(t);
      final button = t.getRect(openSwipe), reps = t.getRect(k('log-reps-value'));
      expect((button.width - reps.width).abs(), lessThan(8), reason: 'LOG SET ${button.width}, reps ${reps.width}');
      expect(button.left, greaterThan(reps.right));
      expect(find.descendant(of: openSwipe, matching: find.text('LOG SET')), findsOneWidget, reason: 'one line');
      expect(t.takeException(), isNull);
    });

    testWidgets('the fire fills the whole button, not only its label (owner, 17 Dec 2026)', (t) async {
      await open(t);
      final g = await t.startGesture(t.getCenter(openSwipe));
      await wait(t, 1000);
      final button = t.getSize(openSwipe);
      final fire = t.getSize(find.descendant(of: openSwipe, matching: find.byType(ClipRect)).first);
      // Inside the 2 dp border on each side.
      expect(fire.width, closeTo(button.width - 4, 0.5));
      expect(fire.height, closeTo(button.height - 4, 0.5));
      await g.up();
      await frames(t, 30);
    });

    testWidgets('a finger that moves more than 12 dp cancels the hold; so does a drag that scrolls', (t) async {
      final p = await open(t);
      final g = await t.startGesture(t.getCenter(openSwipe));
      await wait(t, 500);
      await g.moveBy(const Offset(0, -20));
      await wait(t, 2500);
      await g.up();
      await frames(t);
      expect(sets(p), 0);
    });

    testWidgets('a screen reader: a double tap on LOG SET logs at once', (t) async {
      final h = t.ensureSemantics();
      final p = await open(t);
      final node = t.getSemantics(openSwipe);
      expect(node.label, 'LOG SET');
      expect(node.flagsCollection.isButton, isTrue);
      t.semantics.tap(find.semantics.byLabel('LOG SET'));
      await frames(t);
      expect(sets(p), 1);
      h.dispose();
    });

    testWidgets('with animations off a plain tap logs; there is no fire', (t) async {
      t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final p = await open(t);
      await tapOn(t, openSwipe);
      await frames(t);
      expect(sets(p), 1);
    });
  });

  group('an open set stays open', () {
    testWidgets('a logged set open for edit is still open after you leave the Home and come back', (t) async {
      final p = await open(t);
      await logSet(t);
      await tapOn(t, inSection(squat, 'set-row-0'));
      expect(find.descendant(of: k('open-set'), matching: k('set-done')), findsOneWidget);
      await t.pumpWidget(const SizedBox()); // the Home goes
      await p.show(); // and comes back, the same app session
      expect(find.descendant(of: k('open-set'), matching: k('set-done')), findsOneWidget);
      expect(find.descendant(of: k('open-set'), matching: k('set-delete')), findsOneWidget);
      // DONE closes it; leaving again brings back the coming set, not the old edit.
      await tapKey(t, 'set-done');
      await frames(t);
      await t.pumpWidget(const SizedBox());
      await p.show();
      expect(find.descendant(of: k('open-set'), matching: k('set-done')), findsNothing);
      expect(openSwipe, findsOneWidget);
    });

    Future<void> swipeDay(WidgetTester t, String id, double by) async {
      await t.dragFrom(dayPoint(t), Offset(by, 0));
      await frames(t);
    }

    testWidgets('a greyed day keeps its tapped-open set, LOG SET and all, when you leave the day and come back', (t) async {
      final p = await open(t);
      await swipeDay(t, squat, -220);
      expect(p.store.cardKey, 'd2');
      await tapOn(t, inSection(row, 'set-row-0'));
      expect(openSwipe, findsOneWidget);
      await swipeDay(t, row, 220);
      expect(p.store.cardKey, 'd1');
      await swipeDay(t, squat, -220);
      expect(p.store.cardKey, 'd2');
      expect(openExercise(t), row, reason: 'the set is still open (owner, 17 Dec 2026)');
      expect(openSwipe, findsOneWidget, reason: 'LOG SET still shows');
    });

    testWidgets('LOG SET of the day you swipe back to shows during the slide, not after it (owner, 17 Dec 2026)', (t) async {
      final p = await open(t);
      await swipeDay(t, squat, -220);
      expect(p.store.cardKey, 'd2');
      await tapOn(t, inSection(row, 'set-row-0'));
      final g = await t.startGesture(dayPoint(t));
      for (var i = 0; i < 9; i++) {
        await g.moveBy(const Offset(15, 0));
        await t.pump(const Duration(milliseconds: 16));
      }
      expect(k('log-set'), findsNWidgets(2), reason: 'the open set of DAY 1 slides in with its LOG SET');
      await g.up();
      await frames(t, 12);
    });

    testWidgets('a greyed day you tapped open slides back in with its open set', (t) async {
      final p = await open(t);
      await swipeDay(t, squat, -220);
      await tapOn(t, inSection(row, 'set-row-0'));
      await swipeDay(t, row, 220);
      expect(p.store.cardKey, 'd1');
      final g = await t.startGesture(dayPoint(t));
      for (var i = 0; i < 9; i++) {
        await g.moveBy(const Offset(-15, 0));
        await t.pump(const Duration(milliseconds: 16));
      }
      expect(k('log-set'), findsNWidgets(2), reason: 'DAY 2 slides in with its open set and LOG SET');
      await g.up();
      await frames(t, 12);
    });

    testWidgets('each day keeps its own open card when another day opens one', (t) async {
      final p = await open(t);
      await tapOn(t, inSection(bench, 'set-row-0'));
      expect(openExercise(t), bench);
      await swipeDay(t, bench, -220);
      await tapOn(t, inSection(row, 'set-row-0'));
      expect(openExercise(t), row);
      await swipeDay(t, row, 220);
      expect(p.store.cardKey, 'd1');
      expect(openExercise(t), bench, reason: 'the card open on this day before');
    });

    testWidgets('a set that is deleted is not kept open', (t) async {
      final p = await open(t);
      await logSet(t);
      await tapOn(t, inSection(squat, 'set-row-0'));
      await tapKey(t, 'set-delete');
      await frames(t);
      await t.pumpWidget(const SizedBox());
      await p.show();
      expect(find.descendant(of: k('open-set'), matching: k('set-done')), findsNothing);
      expect(p.store.setsToday(squat), 0);
    });
  });

  testWidgets('a greyed plan day logs after its row is tapped open (D501)', (t) async {
    final p = await open(t);
    await t.dragFrom(t.getCenter(inSection(squat, 'exercise-title')), const Offset(-220, 0));
    await frames(t);
    expect(p.store.cardKey, 'd2');
    expect(k('open-set'), findsNothing, reason: 'a greyed page opens no row before a tap');
    await tapOn(t, inSection(row, 'set-row-0'));
    await logSet(t);
    expect(p.store.setsToday(row), 1);
  });

  testWidgets('a copy of the list (the held card) has no LOG SET', (t) async {
    await open(t);
    expect(k('log-set'), findsOneWidget);
    final thumb = await longPress(t, inSection(squat, 'exercise-title'));
    expect(k('open-set'), findsWidgets, reason: 'the held card shows its open set');
    expect(k('log-set').evaluate().length, lessThanOrEqualTo(1), reason: 'the held card is a copy');
    await release(t, thumb);
  });

  testWidgets('a logged set open for edit: DONE closes it, the trash deletes it', (t) async {
    final p = await open(t);
    await logSet(t);
    await logSet(t);
    await tapOn(t, inSection(squat, 'set-row-1'));
    expect(openSwipe, findsNothing, reason: 'no LOG SET on a logged set');
    await swipeDone(t);
    expect(sets(p), 2);
    await deleteSet(t, 1, id: squat, settle: 4);
    expect(p.store.setsToday(squat), 1);
    expect(k('undo-text'), findsOneWidget);
  });

  testWidgets('an exercise with exactly one set row shows + ONE MORE SET, logged or not', (t) async {
    const run = 'Running_Treadmill';
    final p = await phone(t, plan: threeDays());
    p.store.addToToday(run);
    p.store.setPickedCard(run);
    await p.open();
    expect(p.store.plannedSets(run), 1);
    expect(inSection(run, 'set-more'), findsOneWidget);
    await tapOn(t, inSection(run, 'set-row-0'));
    await logSet(t);
    expect(inSection(run, 'set-more'), findsOneWidget);
  });

  testWidgets('a first and only set that is not open shows no + ONE MORE SET; open, it does (owner, 17 Dec 2026)', (t) async {
    const run = 'Running_Treadmill';
    final p = await phone(t, plan: threeDays());
    p.store.addToToday(run);
    p.store.setPickedCard(squat);
    await p.open();
    expect(p.store.plannedSets(run), 1);
    expect(openExercise(t), squat);
    expect(inSection(run, 'set-more'), findsNothing, reason: 'its row is not open');
    await tapOn(t, inSection(run, 'set-row-0'));
    expect(inSection(run, 'set-more'), findsOneWidget);
  });
}
