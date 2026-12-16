// The nudge, swipe-log ticket 06 (docs/tickets/swipe-log, D512, D515, D517;
// stories 44-49b): until the lifter has logged 3 sets in the app, each newly
// opened set slides right and back once, with lime under it. Paint only: a
// tap during it hits the button where the row stands, and a touch stops it.
// Not with reduced motion, not for a row that opens again after DONE or a
// delete. Every test here needs the nudge: it switches SwipeRow.nudges on
// (off in all other tests, flutter_test_config.dart).

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/main.dart';
import 'package:gym_app/pumplex.dart';
import 'package:gym_app/views/swipe_row.dart';

import 'support.dart';

/// A lifter with [past] sets of squat in a saved workout, on a phone of
/// [size] with real insets. Day 1 has squat and bench, plus row and curl: a
/// new lifter plans one set of each. The app is pumped once: the open set's
/// nudge has not run yet.
Future<Phone> start(WidgetTester t, {int past = 0, Size size = const Size(360, 780)}) async {
  final p = await phone(t, plan: threeDays());
  if (past > 0) pastWorkout(p, {squat: past}, day: 'd3');
  p.store.openCard('d1');
  for (final id in [row, curl]) {
    if (!p.store.inToday(id)) p.store.addToToday(id);
  }
  t.view.physicalSize = size * 3;
  t.view.padding = const FakeViewPadding(top: 108, bottom: 72);
  t.view.viewPadding = const FakeViewPadding(top: 108, bottom: 72);
  await t.pumpWidget(GymApp(store: p.store));
  return p;
}

/// The paint offset of the open set's row.
double rowLeft(WidgetTester t) => t.getTopLeft(find.descendant(of: openSwipe, matching: kPrefix('set-row-')).first).dx;

/// How far the open set's look moved right over [n] frames of 50 ms, and
/// whether lime showed under it then.
Future<({double dx, bool lime})> watch(WidgetTester t, {int n = 30}) async {
  var lo = double.infinity, hi = double.negativeInfinity;
  var lime = false;
  for (var i = 0; i < n; i++) {
    if (openSwipe.evaluate().isNotEmpty) {
      final x = rowLeft(t);
      lo = min(lo, x);
      hi = max(hi, x);
      final boxes = t.widgetList<ColoredBox>(find.descendant(of: openSwipe, matching: find.byType(ColoredBox)));
      if (boxes.isNotEmpty && boxes.first.color == Pal.dark.lime) lime = true;
    }
    await t.pump(const Duration(milliseconds: 50));
  }
  return (dx: hi.isFinite ? hi - lo : 0.0, lime: lime);
}

/// Logs the open set by a swipe, then watches the row that opens next.
Future<({double dx, bool lime})> logAndWatch(WidgetTester t) async {
  await logSet(t, settle: 0);
  await t.pump();
  return watch(t);
}

/// The texts of the open set.
List<String?> texts(WidgetTester t) =>
    [for (final w in t.widgetList<Text>(find.descendant(of: openSwipe, matching: find.byType(Text)))) w.data];

void main() {
  flowSetUp();
  setUp(() => SwipeRow.nudges = true);
  tearDown(() => SwipeRow.nudges = false);

  for (final size in const [Size(360, 780), Size(360, 791)]) {
    testWidgets('${size.width.toInt()} x ${size.height.toInt()}: the first 3 sets nudge right once with lime under them, then none (stories 44, 45, 48)', (t) async {
      final p = await start(t, size: size);
      final rest = texts(t);
      final first = await watch(t);
      expect(first.dx, greaterThan(8), reason: 'the first open set nudges');
      expect(first.lime, isTrue, reason: 'lime under the nudge');
      expect(texts(t), rest, reason: 'no hint text (D510)');
      expect((await watch(t)).dx, 0, reason: 'once only');
      expect((await logAndWatch(t)).dx, greaterThan(8), reason: 'set 2 nudges');
      expect((await logAndWatch(t)).dx, greaterThan(8), reason: 'set 3 nudges');
      expect((await logAndWatch(t)).dx, 0, reason: '3 sets logged: no more nudge');
      expect(p.store.openSession!.totalSets, 3);
    });
  }

  testWidgets('Romanian at 1.6 on 360 x 791: the open set nudges, no hint text', (t) async {
    bigRomanian(t);
    await start(t, size: const Size(360, 791));
    final rest = texts(t);
    expect((await watch(t)).dx, greaterThan(8));
    expect(texts(t), rest);
  });

  testWidgets('sets of saved workouts count: 2 before, the open set nudges; 3 before (an old user), it never does (stories 45, 46)', (t) async {
    await start(t, past: 2);
    expect((await watch(t)).dx, greaterThan(8));
    expect((await logAndWatch(t)).dx, 0, reason: '2 saved + 1 open = 3');
    await start(t, past: 3);
    expect((await watch(t)).dx, 0);
  });

  testWidgets('no nudge with reduced motion (D207; story 47)', (t) async {
    t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await start(t);
    expect((await watch(t)).dx, 0);
    expect((await logAndWatch(t)).dx, 0);
  });

  testWidgets('a tap during the nudge hits the button where the row stands, logs nothing, and stops the nudge (D517; stories 49, 49a)', (t) async {
    final p = await start(t);
    await t.pump();
    final plus = t.getCenter(k('kg-up-big'));
    final rest = rowLeft(t);
    final kg = p.store.nextSetLog(squat).kg ?? 0;
    // Into the slide out: the look has moved right.
    await t.pump(const Duration(milliseconds: 650));
    expect(rowLeft(t), greaterThan(rest + 8));
    await t.tapAt(plus);
    await t.pump();
    expect(rowLeft(t), rest, reason: 'a touch stops the nudge');
    expect(p.store.nextSetLog(squat).kg ?? 0, greaterThan(kg), reason: 'the tap hit +');
    expect(p.store.openSession?.totalSets ?? 0, 0, reason: 'a tap never logs');
    expect((await watch(t)).dx, 0, reason: 'it does not start again');
  });

  testWidgets('a row that opens again after DONE does not nudge (D517; story 49b)', (t) async {
    final p = await start(t);
    await watch(t);
    await logAndWatch(t); // squat logged, bench opens and nudges
    expect(p.store.openSet?.id, bench);
    // DONE: the squat set opens to edit, DONE closes it, bench opens again.
    await tapOn(t, inSection(squat, 'set-row-0'));
    await swipeDone(t);
    expect(p.store.openSet?.id, bench);
    expect(find.descendant(of: section(bench), matching: openSwipe), findsOneWidget);
    expect((await watch(t)).dx, 0);
  });

  testWidgets('a row that opens again after a delete does not nudge, also below 3 sets again (D517; story 49b)', (t) async {
    final p = await start(t, past: 2);
    await watch(t);
    await logSet(t);
    expect(p.store.setsInApp, 3);
    // After a restart no row has nudged on this screen yet.
    await p.open();
    await t.pump(const Duration(seconds: 2));
    // The delete brings the sets in the app below 3, and squat set 1 opens again.
    await deleteSet(t, 0, id: squat);
    expect(p.store.setsInApp, 2);
    expect(p.store.openSet, (id: squat, at: 0));
    expect((await watch(t)).dx, 0);
  });

  testWidgets('the same set of the next workout is new: it nudges again (D512)', (t) async {
    final p = await start(t);
    await watch(t); // squat set 1 nudged
    await logAndWatch(t);
    await finishAndSave(t);
    expect(p.store.setsInApp, 1);
    // The next workout, on the same screen: day 1 again, a tap opens squat
    // set 1 (a greyed day, D501).
    p.store.openCard('d1');
    await p.show();
    await t.tap(inSection(squat, 'set-row-0'));
    await t.pump();
    expect(p.store.openSet, (id: squat, at: 0));
    expect((await watch(t)).dx, greaterThan(8));
  });
}
