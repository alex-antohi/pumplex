// CHALK and FORGE (user stories 20-22, 25, 26; D384, D385, D392, D425).
// Ticket 08 builds the new flow.

import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/plan.dart';

import 'support.dart';

/// Opens CHALK from the empty card (no plan, no history), with [words] picked,
/// so that it starts on its results with FORGE IT.
Future<Phone> onForge(WidgetTester t, {Set<String> words = const {'tool.dumbbell', 'move.curl'}}) async {
  final p = await phone(t);
  await p.open();
  await tapKey(t, 'today-open-chalk');
  await tapKey(t, 'chalk-forge-it');
  expect(k('forge-card'), findsOneWidget);
  return p;
}

/// Picks a word for the empty MOVE slot, so FORGE IT is on.
Future<void> pickMove(WidgetTester t) async {
  await tapKey(t, 'forge-slot-move');
  await tapOn(t, kPrefix('forge-move.').first);
}

Future<void> forgeIt(WidgetTester t) async {
  await pickMove(t);
  await t.ensureVisible(k('forge-it'));
  await t.tap(k('forge-it'));
  await t.pump(const Duration(milliseconds: 100));
}

/// A forged exercise on plan days d1 and d2 with 2 logged sets, on the card.
Future<(Phone, String)> forgedInPlan(WidgetTester t) async {
  final p = await phone(t, plan: threeDays());
  final move = p.store.forge({'move.curl', 'tool.dumbbell'}, 'biceps', null, toToday: false);
  p.store.setPlan(Plan([
    for (final d in p.store.plan!.days)
      d.id == 'd3' ? d : d.copyWith(exercises: [move.id, ...d.exercises!]),
  ]));
  pastWorkout(p, {move.id: 2}, day: 'd1');
  await p.open();
  await tapKey(t, 'day-dot-d1');
  return (p, move.id);
}

/// EDIT of the forged card, then its FORGE page.
Future<void> editForged(WidgetTester t) async {
  await tapOn(t, inOpen('today-edit'));
  await tapKey(t, 'edit-name-forge');
}

void main() {
  flowSetUp();

  testWidgets('CHALK adds an exercise and also forges a new one (D384)', (t) async {
    await onForge(t);
  });

  testWidgets('FORGE IT plays the anvil reveal, then the sheet closes with the new exercise on the card (D385)',
      (t) async {
    final p = await onForge(t);
    await forgeIt(t);
    expect(k('forge-reveal'), findsOneWidget);
    await frames(t, 60);
    await tapKey(t, 'forge-reveal'); // the loot card closes
    expect(k('forge-reveal'), findsNothing);
    expect(k('forge-sheet'), findsNothing);
    expect(k('chalk-sheet'), findsNothing, reason: 'CHALK does not open again');
    expect(find.textContaining('ADDED TO'), findsNothing);
    final id = p.store.forged.single.id;
    expect(p.store.todayIds, [id], reason: 'added one time only');
    expect(cardName(t), nameOf(id));
  });

  testWidgets('a tap during the reveal skips it (D385)', (t) async {
    final p = await onForge(t);
    await forgeIt(t);
    await t.tap(k('forge-reveal'));
    await frames(t, 4);
    await t.tap(k('forge-reveal'));
    await frames(t);
    expect(k('forge-reveal'), findsNothing);
    expect(k('chalk-sheet'), findsNothing);
    expect(p.store.forged.length, 1);
    expect(p.store.todayIds.length, 1);
  });

  testWidgets('phone back goes FORGE page, CHALK list, closed (D425)', (t) async {
    await onForge(t);
    await phoneBack(t);
    expect(k('forge-sheet'), findsNothing);
    expect(k('chalk-sheet'), findsOneWidget);
    await phoneBack(t);
    expect(k('chalk-sheet'), findsNothing);
    expect(k('today-empty-card'), findsOneWidget);
  });

  testWidgets('phone back during the reveal skips it and does not forge twice (D384, D385)', (t) async {
    final p = await onForge(t);
    await forgeIt(t);
    await phoneBack(t);
    await frames(t, 20);
    expect(k('forge-reveal'), findsNothing);
    expect(k('forge-sheet'), findsNothing);
    expect(k('chalk-sheet'), findsNothing);
    expect(p.store.forged.length, 1);
    expect(p.store.todayIds.length, 1);
  });

  testWidgets('FORGE IT during a SWAP takes the swapped exercise\'s place (D384)', (t) async {
    final p = await phone(t, plan: threeDays());
    await p.open();
    await tapOn(t, inOpen('today-edit'));
    await tapKey(t, 'edit-swap');
    await tapKey(t, 'chalk-forge-it');
    if (k('forge-it').evaluate().isNotEmpty) await t.ensureVisible(k('forge-it'));
    await t.tap(k('forge-it'));
    await frames(t, 4);
    await phoneBack(t);
    await frames(t, 20);
    expect(p.store.todayIds, [p.store.forged.single.id, bench]);
  });

  testWidgets('a forged exercise is edited from its EDIT sheet (D392)', (t) async {
    final (p, id) = await forgedInPlan(t);
    await editForged(t);
    expect(k('forge-sheet'), findsOneWidget);
    expect(k('forge-melt'), findsOneWidget);
    expect(find.text('SAVE'), findsOneWidget);
    expect(p.store.forgedById(id), isNotNull);
  });

  testWidgets('the MELT question counts the sets and the plan days (D392)', (t) async {
    await forgedInPlan(t);
    await editForged(t);
    await tapKey(t, 'forge-melt');
    expect(find.textContaining('2 SETS'), findsOneWidget);
    expect(find.textContaining('2 PLAN DAYS'), findsOneWidget);
  });

  testWidgets('MELT takes the sets, their XP and the exercise out of every plan day (D392)', (t) async {
    final (p, id) = await forgedInPlan(t);
    await editForged(t);
    await tapKey(t, 'forge-melt');
    await tapText(t, 'MELT');
    expect(p.store.forgedById(id), isNull);
    expect(p.store.totalXp, 0);
    expect(shownXp(t), barFor(0));
    for (final d in p.store.plan!.days) {
      expect(d.exercises, isNot(contains(id)), reason: d.id);
    }
    expect(exerciseCatalog.byId.containsKey(id), isFalse);
  });

  testWidgets('KEEP at the MELT question keeps everything', (t) async {
    final (p, id) = await forgedInPlan(t);
    final xp = p.store.totalXp;
    await editForged(t);
    await tapKey(t, 'forge-melt');
    await tapText(t, 'KEEP');
    expect(p.store.forgedById(id), isNotNull);
    expect(p.store.totalXp, xp);
  });

  testWidgets('FORGE fits 360 x 780 dp in Romanian at text scale 1.6', (t) async {
    bigRomanian(t);
    final p = await phone(t);
    await p.open();
    await tapKey(t, 'today-open-chalk');
    await tapKey(t, 'chalk-forge-it');
    expect(t.takeException(), isNull);
    await t.ensureVisible(k('forge-it'));
    expect(t.takeException(), isNull);
  });
}
