// The check of a set row (owner, 20 Dec 2026: no swipes, no hold, no fire): a
// tap on the check logs the set; a tap on a lit check un-logs it. Real phone
// insets: a top one of 36 dp and a bottom one of 24 dp, at 360 x 780 and
// 360 x 791 dp.

import 'dart:convert';

import 'package:flutter/material.dart' show Size, SizedBox, Text;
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
/// un-logged, so its row shows no reps.
Future<Phone> openNoReps(WidgetTester t) async {
  final p = await phone(t, plan: threeDays());
  await p.open();
  await typeKg(t, '10');
  await logSet(t);
  await frames(t);
  final saved = p.prefs.getString(LogStore.openSessionKey)!;
  await p.prefs.setString(LogStore.openSessionKey, jsonEncode(jsonDecode(saved, reviver: (key, value) {
    if (value is Map) value.remove('reps');
    return value;
  })));
  await p.open();
  await deleteSet(t, 0, id: squat);
  expect(t.widget<Text>(inSection(squat, 'set-row-reps-0')).data, '—');
  return p;
}

int sets(Phone p) => p.store.openSession?.totalSets ?? 0;

void main() {
  flowSetUp();

  for (final size in const [Size(360, 780), Size(360, 791)]) {
    group('${size.width.toInt()} x ${size.height.toInt()}', () {
      testWidgets('a tap on the check logs the set: XP, FIRST SET!, the next row opens, the workout starts', (t) async {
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
        expect(find.descendant(of: k('open-set'), matching: k('set-row-1')), findsOneWidget, reason: 'the next row is the open one (D443)');
        expect(p.store.cardKey, 'd1', reason: 'the log never changes the day page');
        expect(dayTitle(t), day);
        expect(t.takeException(), isNull, reason: 'the rows fit the width');
      });
    });
  }

  testWidgets('every row is always open: weight, ×, reps and check on each of the three rows', (t) async {
    await open(t);
    for (var i = 0; i < 3; i++) {
      for (final key in ['set-row-$i', 'set-kg-$i', 'set-reps-$i', 'set-check-$i']) {
        expect(inSection(squat, key), findsOneWidget, reason: key);
      }
    }
    expect(find.descendant(of: section(squat), matching: find.text('×')), findsNWidgets(3));
    for (final key in ['log-strip', 'log-set', 'set-done', 'set-delete']) {
      expect(k(key), findsNothing, reason: key);
    }
  });

  testWidgets('no row swipes: a sideways drag on a row logs nothing', (t) async {
    final p = await open(t);
    await t.ensureVisible(k('open-set'));
    await t.dragFrom(t.getCenter(openRepsBox), const Offset(220, 0));
    await frames(t);
    expect(sets(p), 0);
  });

  testWidgets('with no reps the check logs nothing; with reps it logs (D468)', (t) async {
    final p = await openNoReps(t);
    await t.tap(inSection(squat, 'set-check-0'));
    await frames(t);
    expect(sets(p), 0);
    expect(p.store.started, isFalse);
    await typeOnPad(t, inSection(squat, 'set-reps-0'), '8');
    await t.tap(inSection(squat, 'set-check-0'));
    await frames(t);
    expect(sets(p), 1);
  });

  testWidgets('a set with no reps input (cardio) logs by its check', (t) async {
    const run = 'Running_Treadmill';
    final p = await phone(t, plan: threeDays());
    p.store.addToToday(run);
    p.store.setPickedCard(run);
    await p.open();
    await t.ensureVisible(inSection(run, 'set-check-0'));
    await t.tap(inSection(run, 'set-check-0'));
    await frames(t);
    expect(p.store.setsToday(run), 1);
    expect(p.store.setLogs(run).single.reps, isNull);
  });

  testWidgets('no + and - buttons: the numbers are typed on the keypad; the number is left, the check right', (t) async {
    final p = await open(t);
    for (final key in ['kg-up', 'kg-down', 'kg-up-big', 'kg-down-big', 'reps-up', 'reps-down']) {
      expect(k(key), findsNothing, reason: key);
    }
    await typeReps(t, 12);
    expect(p.store.nextSetLog(squat).reps, 12);
    expect(sets(p), 0);
    final number = t.getRect(find.descendant(of: k('open-set'), matching: k('set-row-0'))), kg = t.getRect(openKgBox), reps = t.getRect(openRepsBox), check = t.getRect(openSwipe);
    expect(number.left, lessThan(kg.left));
    expect(kg.right, lessThanOrEqualTo(reps.left));
    expect(check.left, greaterThanOrEqualTo(reps.right));
  });

  testWidgets('a tap logs at once: no hold, no fire', (t) async {
    final p = await open(t);
    await t.tap(openSwipe);
    await t.pump();
    expect(sets(p), 1);
    expect(k('log-fire'), findsNothing);
  });

  testWidgets('a screen reader: a row reads its set, the check is a button "Log set" / "Unlog set"', (t) async {
    final h = t.ensureSemantics();
    final p = await open(t);
    final row = t.getSemantics(inSection(squat, 'set-row-0'));
    expect(row.label, matches(RegExp(r'^Set 1, (.+ kg|no weight), .+ reps?, not logged$')));
    final node = t.getSemantics(openSwipe);
    expect(node.label, 'Log set 1');
    expect(node.flagsCollection.isButton, isTrue);
    t.semantics.tap(find.semantics.byLabel('Log set 1').first);
    await frames(t);
    expect(sets(p), 1);
    expect(t.getSemantics(inSection(squat, 'set-row-0')).label, matches(RegExp(r', logged$')));
    expect(t.getSemantics(inSection(squat, 'set-check-0')).label, 'Unlog set 1');
    h.dispose();
  });

  testWidgets('with animations off a plain tap logs', (t) async {
    t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final p = await open(t);
    await tapOn(t, openSwipe);
    await frames(t);
    expect(sets(p), 1);
  });

  testWidgets('rows stay as they are after you leave the Home and come back', (t) async {
    final p = await open(t);
    await logSet(t);
    await typeOnPad(t, inSection(squat, 'set-reps-0'), '5');
    await t.pumpWidget(const SizedBox()); // the Home goes
    await p.show(); // and comes back, the same app session
    expect(p.store.setLogs(squat).map((l) => l.reps), [5]);
    expect(openSwipe, findsOneWidget);
  });

  testWidgets('a greyed plan day logs after its row is touched (D501)', (t) async {
    final p = await open(t);
    await t.dragFrom(t.getCenter(inSection(squat, 'exercise-title')), const Offset(-220, 0));
    await frames(t);
    expect(p.store.cardKey, 'd2');
    expect(k('open-set'), findsNothing, reason: 'a greyed page opens no row before a tap');
    await t.tap(inSection(row, 'set-check-0'));
    await frames(t);
    expect(p.store.setsToday(row), 1);
  });

  testWidgets('a copy of the list (the held card) takes no tap and has no check that logs', (t) async {
    final p = await open(t);
    final thumb = await longPress(t, inSection(squat, 'exercise-title'));
    expect(k('open-set'), findsWidgets, reason: 'the held card shows its open set');
    await release(t, thumb);
    expect(sets(p), 0);
  });

  testWidgets('an exercise with exactly one set row shows + ONE MORE SET, logged or not', (t) async {
    const run = 'Running_Treadmill';
    final p = await phone(t, plan: threeDays());
    p.store.addToToday(run);
    p.store.setPickedCard(run);
    await p.open();
    expect(p.store.plannedSets(run), 1);
    expect(inSection(run, 'set-more'), findsOneWidget);
    await t.ensureVisible(inSection(run, 'set-check-0'));
    await t.tap(inSection(run, 'set-check-0'));
    await frames(t);
    expect(inSection(run, 'set-more'), findsOneWidget);
  });
}
