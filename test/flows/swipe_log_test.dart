// Swipe to log, ticket 02 (docs/tickets/swipe-log, D506, D513, D514, D516):
// a swipe to the right on the open set logs it, through the same path as
// LOG SET. LOG SET still works until ticket 07. Real phone insets: a top one
// of 36 dp and a bottom one of 24 dp, at 360 x 780 and 360 x 791 dp.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/pumplex.dart';
import 'package:gym_app/store.dart';
import 'package:gym_app/views/swipe_row.dart';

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
/// deleted again, so its row opens with no reps (as in owner_rules_test).
Future<Phone> openNoReps(WidgetTester t) async {
  final p = await phone(t, plan: threeDays());
  await p.open();
  await tapKey(t, 'kg-up-big');
  await tapKey(t, 'dialogue-done');
  final saved = p.prefs.getString(LogStore.openSessionKey)!;
  await p.prefs.setString(LogStore.openSessionKey, jsonEncode(jsonDecode(saved, reviver: (key, value) {
    if (value is Map) value.remove('reps');
    return value;
  })));
  await p.open();
  await trashSet(t, 0, id: squat);
  await tapOn(t, inSection(squat, 'set-row-0'));
  expect(t.widget<Text>(k('log-reps-number')).data, '—');
  return p;
}

int sets(Phone p) => p.store.openSession?.totalSets ?? 0;

/// The paint offset of the open set's row (its log strip or its thin row).
double rowLeft(WidgetTester t) => t.getTopLeft(find.descendant(of: openSwipe, matching: kPrefix('set-row-')).first).dx;

/// The colour painted under the open set while it moves.
Color? under(WidgetTester t) {
  final boxes = t.widgetList<ColoredBox>(find.descendant(of: openSwipe, matching: find.byType(ColoredBox)));
  return boxes.isEmpty ? null : boxes.first.color;
}

void main() {
  flowSetUp();

  for (final size in const [Size(360, 780), Size(360, 791)]) {
    group('${size.width.toInt()} x ${size.height.toInt()}', () {
      testWidgets('a swipe past half logs the set: XP, FIRST SET!, the next row opens, the workout starts (stories 1-9)', (t) async {
        final p = await open(t, size: size);
        expect(p.store.started, isFalse);
        final xp = p.store.totalXp;
        final day = dayTitle(t);
        await swipeOpenSet(t);
        expect(sets(p), 1);
        expect(p.store.setsToday(squat), 1);
        expect(p.store.started, isTrue, reason: 'the first swipe starts the workout (D374)');
        expect(p.store.totalXp, greaterThan(xp));
        expect(burst(t), startsWith('FIRST SET!'));
        expect(openExercise(t), squat);
        expect(find.descendant(of: k('open-set'), matching: k('set-row-1')), findsOneWidget, reason: 'the next row opens (D443)');
        expect(p.store.cardKey, 'd1', reason: 'the log never changes the day page');
        expect(dayTitle(t), day);
      });

      testWidgets('the row follows the finger with lime under it; let go before half and it springs back (stories 2-5)', (t) async {
        final p = await open(t, size: size);
        final left = rowLeft(t);
        final thumb = await swipeOpenSet(t, fraction: 0.3, lift: false);
        expect(rowLeft(t), greaterThan(left + 60), reason: 'the row follows the finger');
        expect(under(t), Pal.dark.lime);
        await thumb.up();
        await frames(t);
        expect(rowLeft(t), left);
        expect(sets(p), 0);
        expect(p.store.started, isFalse);
      });

      testWidgets('a fast short flick logs nothing (D513)', (t) async {
        final p = await open(t, size: size);
        await t.ensureVisible(k('open-set'));
        await t.flingFrom(t.getCenter(find.descendant(of: openSwipe, matching: kPrefix('set-row-')).first), const Offset(80, 0), 3000);
        await frames(t);
        expect(sets(p), 0);
      });
    });
  }

  testWidgets('with no reps the row resists and logs nothing; with reps it logs (D468, D514; story 10)', (t) async {
    final p = await openNoReps(t);
    final left = rowLeft(t);
    final thumb = await swipeOpenSet(t, lift: false);
    expect(rowLeft(t), lessThanOrEqualTo(left + SwipeRow.resist), reason: 'it moves only a little');
    expect(under(t), isNot(Pal.dark.lime));
    await thumb.up();
    await frames(t);
    expect(sets(p), 0);
    expect(p.store.started, isFalse);
    await setReps(t);
    await swipeOpenSet(t);
    expect(sets(p), 1);
  });

  testWidgets('a set with no reps input (cardio) logs by swipe (story 11)', (t) async {
    const run = 'Running_Treadmill';
    final p = await phone(t, plan: threeDays());
    p.store.addToToday(run);
    p.store.setPickedCard(run);
    await p.open();
    await tapOn(t, inSection(run, 'set-row-0'));
    await swipeOpenSet(t);
    expect(p.store.setsToday(run), 1);
    expect(p.store.setLogs(run).single.reps, isNull);
  });

  testWidgets('a swipe to the left on the open set does nothing and keeps the day (stories 12, 18)', (t) async {
    final p = await open(t);
    final day = dayTitle(t);
    await swipeOpenSet(t, fraction: -0.7);
    expect(sets(p), 0);
    expect(p.store.cardKey, 'd1');
    expect(dayTitle(t), day);
  });

  testWidgets('a sideways swipe beside the open set still changes the day before the first set (story 19)', (t) async {
    final p = await open(t);
    // The title of the open card, not on the open set.
    final from = t.getCenter(inSection(squat, 'exercise-title'));
    await t.dragFrom(from, const Offset(-220, 0));
    await frames(t);
    expect(p.store.cardKey, 'd2');
    expect(sets(p), 0);
  });

  testWidgets('a vertical drag on the open set scrolls the list and logs nothing (story 14)', (t) async {
    final p = await open(t);
    final top = t.getTopLeft(k('open-set')).dy;
    await t.dragFrom(t.getCenter(find.descendant(of: openSwipe, matching: kPrefix('set-row-')).first), const Offset(0, -120));
    await frames(t);
    expect(t.getTopLeft(k('open-set')).dy, lessThan(top));
    expect(sets(p), 0);
  });

  testWidgets('the + and - buttons keep their taps; a tap on the reps opens the keypad (stories 15, 16)', (t) async {
    final p = await open(t);
    final reps = p.store.nextSetLog(squat).reps!;
    await tapKey(t, 'reps-up');
    expect(p.store.nextSetLog(squat).reps, reps + 1);
    await tapKey(t, 'log-reps-value');
    expect(k('arcade-keypad'), findsOneWidget);
    await tapKey(t, 'pad-ok');
    expect(sets(p), 0);
  });

  testWidgets('a hold on + that drifts sideways past half never logs (story 21c)', (t) async {
    final p = await open(t);
    final g = await t.startGesture(t.getCenter(k('kg-up')));
    await frames(t, 14); // 700 ms: the hold repeats
    for (var i = 0; i < 12; i++) {
      await g.moveBy(const Offset(20, 0));
      await t.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await frames(t);
    expect(sets(p), 0);
    expect(p.store.cardKey, 'd1');
  });

  testWidgets('a greyed plan day logs by swipe after its row is tapped open (D501; story 17)', (t) async {
    final p = await open(t);
    await t.dragFrom(t.getCenter(inSection(squat, 'exercise-title')), const Offset(-220, 0));
    await frames(t);
    expect(p.store.cardKey, 'd2');
    expect(k('open-set'), findsNothing, reason: 'a greyed page opens no row before a tap');
    await tapOn(t, inSection(row, 'set-row-0'));
    await setReps(t);
    await swipeOpenSet(t);
    expect(p.store.setsToday(row), 1);
  });

  testWidgets('LOG SET in the bar still logs (until ticket 07)', (t) async {
    final p = await open(t);
    await tapKey(t, 'dialogue-done');
    expect(sets(p), 1);
  });

  testWidgets('copies of the list (held card, Day rail) have no swipe row (D621)', (t) async {
    await open(t);
    expect(find.byType(SwipeRow), findsOneWidget);
    final thumb = await longPress(t, inSection(squat, 'exercise-title'));
    expect(k('open-set'), findsWidgets, reason: 'the held card shows its open set');
    expect(find.byType(SwipeRow).evaluate().length, lessThanOrEqualTo(1), reason: 'the held card is a copy');
    await release(t, thumb);
    final day = await longPress(t, k('day-title'));
    expect(k('open-set').evaluate().length, greaterThan(1), reason: 'the rail days show their open set');
    expect(find.byType(SwipeRow).evaluate().length, lessThanOrEqualTo(1), reason: 'the rail days are copies');
    await release(t, day);
  });

  testWidgets('screen reader: the open set is a node with Log set; its buttons stay their own nodes (D516; story 50)', (t) async {
    final p = await open(t);
    final handle = t.ensureSemantics();
    final node = t.getSemantics(openSwipe);
    final log = CustomSemanticsAction.getIdentifier(const CustomSemanticsAction(label: 'Log set'));
    expect(node.getSemanticsData().customSemanticsActionIds, contains(log));
    final plus = t.getSemantics(k('reps-up'));
    expect(plus.id, isNot(node.id), reason: 'the + button is its own node');
    node.owner!.performAction(node.id, SemanticsAction.customAction, log);
    handle.dispose();
    await frames(t);
    expect(sets(p), 1);
  });

  testWidgets('screen reader: no Log set with no reps (D468)', (t) async {
    final p = await openNoReps(t);
    final handle = t.ensureSemantics();
    final node = t.getSemantics(openSwipe);
    final log = CustomSemanticsAction.getIdentifier(const CustomSemanticsAction(label: 'Log set'));
    if (node.getSemanticsData().customSemanticsActionIds?.contains(log) ?? false) {
      node.owner!.performAction(node.id, SemanticsAction.customAction, log);
    }
    handle.dispose();
    await frames(t);
    expect(sets(p), 0);
  });

  testWidgets('Romanian at 1.6 on 360 x 791: the swipe logs, the action reads in Romanian', (t) async {
    bigRomanian(t);
    final p = await open(t, size: const Size(360, 791));
    final handle = t.ensureSemantics();
    final node = t.getSemantics(openSwipe);
    final log = CustomSemanticsAction.getIdentifier(const CustomSemanticsAction(label: 'Notează seria'));
    expect(node.getSemanticsData().customSemanticsActionIds, contains(log));
    handle.dispose();
    await swipeOpenSet(t);
    expect(sets(p), 1);
    expect(t.takeException(), isNull);
  });
}
