// The DAY sheet (D390) and BUILD A PLAN (D389, D432): what the PLAN sheet did
// for a day and for the plan, on the card now. Plus the app keyboard of the
// day name (D173, D197).

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/plan.dart';
import 'package:gym_app/i18n.dart' as i18n;
import 'package:gym_app/pumplex.dart';
import 'package:gym_app/store.dart';
import 'package:gym_app/views/forge.dart' show ArcadeKeyboard;

import 'flows/support.dart';

Plan twoDays() => Plan(threeDays().days.take(2).toList());

String nameText(WidgetTester t) => t.widget<Text>(k('day-name-text')).data!;

Future<void> openDay(WidgetTester t) => tapKey(t, 'day-edit');

bool off(WidgetTester t, String key) => t.widget<BrutalButton>(k(key)).onTap == null;

/// The app text of [key] (the tests name their tester `t`).
String t_(String key) => i18n.t(key);

/// A plan of [n] days, DAY 1 to DAY n, each with a squat.
Plan manyDays(int n) => Plan([for (var i = 1; i <= n; i++) PlanDay(id: 'd$i', kind: 'push', exercises: const [squat])]);

/// The day ids of the ORDER rows, top to bottom (D660).
List<String> orderIds(WidgetTester t) {
  final rows = kPrefix('order-row-').evaluate().map((e) => (e.widget.key! as ValueKey<String>).value.substring('order-row-'.length)).toList();
  rows.sort((a, b) => t.getTopLeft(k('order-row-$a')).dy.compareTo(t.getTopLeft(k('order-row-$b')).dy));
  return rows;
}

/// The name shown on day [id]'s ORDER row.
String orderName(WidgetTester t, String id) => t.widget<Text>(k('order-name-$id')).data!;

/// The day id of the row that carries the TODAY tag (D662).
String todayRow(WidgetTester t) => orderIds(t).firstWhere(
    (id) => find.descendant(of: k('order-row-$id'), matching: k('order-today')).evaluate().isNotEmpty);

/// The screen-reader action [label] of day [id]'s ORDER row; false: it has none.
Future<bool> orderAction(WidgetTester t, String id, String label) async {
  final handle = t.ensureSemantics();
  final node = t.getSemantics(k('order-row-$id'));
  final action = CustomSemanticsAction.getIdentifier(CustomSemanticsAction(label: label));
  final has = node.getSemanticsData().customSemanticsActionIds?.contains(action) ?? false;
  if (has) node.owner!.performAction(node.id, SemanticsAction.customAction, action);
  handle.dispose();
  await frames(t);
  return has;
}

/// The rack with none of the class tools.
const noGear = {LogStore.myGearKey: '{"added":[],"removed":["barbell","ezbar","dumbbell","kettlebell","bodyweight"]}'};

void main() {
  flowSetUp();

  group('the DAY sheet (D390)', () {
    testWidgets('the name: the app keyboard; OK saves; empty goes back to DAY n', (t) async {
      final p = await phone(t, plan: twoDays());
      await p.open();
      await openDay(t);
      expect(nameText(t), 'DAY 1');
      await tapKey(t, 'day-name');
      expect(find.byType(ArcadeKeyboard), findsOneWidget);
      await tapKey(t, 'key-A');
      await tapKey(t, 'key-B');
      await tapKey(t, 'key-ok');
      expect(find.byType(ArcadeKeyboard), findsNothing);
      expect(nameText(t), 'AB');
      expect(dayTitle(t), 'AB');
      await tapKey(t, 'day-name');
      await tapKey(t, 'key-del');
      await tapKey(t, 'key-del');
      await tapKey(t, 'key-ok');
      expect(nameText(t), 'DAY 1');
      expect(p.store.plan!.days.first.name, isNull);
    });

    testWidgets('no MOVE EARLIER, MOVE LATER or REMOVE DAY: the lift does them (D481; test/flows/lift_day_test.dart)', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await openDay(t);
      expect(k('day-name'), findsOneWidget);
      expect(k('day-earlier'), findsNothing);
      expect(k('day-later'), findsNothing);
      expect(k('day-remove'), findsNothing);
    });

    testWidgets('a LAST TIME card: the sign opens the sheet; SAVE AS PLAN DAY opens the new day', (t) async {
      final p = await phone(t); // no plan: it opens on LAST TIME (D450)
      pastWorkout(p, {curl: 1});
      await p.open();
      await openDay(t);
      expect(k('day-remove'), findsNothing);
      expect(k('day-order'), findsNothing);
      await tapKey(t, 'day-save');
      expect(k('day-sheet'), findsNothing);
      expect(p.store.plan!.days.single.exercises, [curl]);
      expect(p.store.cardKey, p.store.plan!.days.single.id);
      expect(p.savedWorkoutOpen, isFalse);
    });

    testWidgets('a one-off card with no exercise: the day name takes no tap', (t) async {
      final p = await phone(t, plan: twoDays());
      p.store.openCard(LogStore.freeKey);
      await p.show();
      expect(t.widget<Semantics>(k('day-edit')).properties.onTap, isNull);
      await openDay(t);
      expect(k('day-sheet'), findsNothing);
    });

  });

  group('ORDER in the DAY sheet (D660, D662, D663, D664)', () {
    testWidgets('one row for each plan day: place, name, trash; TODAY on today\'s place', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await openDay(t);
      expect(k('day-order'), findsOneWidget);
      expect(orderIds(t), ['d1', 'd2', 'd3']);
      expect([for (final id in orderIds(t)) orderName(t, id)], [for (final id in ['d1', 'd2', 'd3']) dayName(p, id)]);
      expect(t.widget<Text>(find.descendant(of: k('order-row-d2'), matching: k('order-place'))).data, '2');
      expect(k('order-trash-d3'), findsOneWidget);
      expect(k('order-today'), findsOneWidget);
      expect(todayRow(t), p.store.nextPlanDay!.id);
      expect(kPrefix('order-row-${LogStore.lastKey}'), findsNothing);
      expect(kPrefix('order-row-${LogStore.newKey}'), findsNothing);
    });

    testWidgets('DAY n names follow the place', (t) async {
      final p = await phone(t, plan: manyDays(3));
      await p.open();
      await openDay(t);
      expect([for (final id in orderIds(t)) orderName(t, id)], ['DAY 1', 'DAY 2', 'DAY 3']);
      await orderAction(t, 'd1', t_('today.moveDown'));
      expect(orderIds(t), ['d2', 'd1', 'd3']);
      expect([for (final id in orderIds(t)) orderName(t, id)], ['DAY 1', 'DAY 2', 'DAY 3']);
    });

    testWidgets('screen reader: Move up, Move down, Remove; TODAY stays on its place (D620)', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await openDay(t);
      final today = todayRow(t);
      final place = orderIds(t).indexOf(today);
      expect(await orderAction(t, 'd1', t_('today.moveUp')), isFalse);
      expect(await orderAction(t, 'd3', t_('today.moveDown')), isFalse);
      expect(await orderAction(t, 'd1', t_('today.moveDown')), isTrue);
      expect(p.store.plan!.days.map((d) => d.id), ['d2', 'd1', 'd3']);
      expect(orderIds(t), ['d2', 'd1', 'd3']);
      expect(orderIds(t).indexOf(todayRow(t)), place);
      expect(todayRow(t), p.store.nextPlanDay!.id);
      expect(await orderAction(t, 'd3', t_('today.moveUp')), isTrue);
      expect(p.store.plan!.days.map((d) => d.id), ['d2', 'd3', 'd1']);
      final handle = t.ensureSemantics();
      expect(t.getSemantics(k('order-row-d3')).label, contains(dayName(p, 'd3')));
      handle.dispose();
    });

    testWidgets('the trash asks REMOVE THIS DAY?; KEEP keeps, REMOVE removes', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await openDay(t);
      await tapKey(t, 'order-trash-d2');
      expect(find.text(t_('plan.removeDay')), findsOneWidget);
      await tapKey(t, 'day-remove-cancel');
      expect(p.store.plan!.days.length, 3);
      await tapKey(t, 'order-trash-d2');
      await tapKey(t, 'day-remove-confirm');
      expect(p.store.plan!.days.map((d) => d.id), ['d1', 'd3']);
      expect(k('day-sheet'), findsOneWidget);
      expect(orderIds(t), ['d1', 'd3']);
      await orderAction(t, 'd3', t_('today.removeYes'));
      expect(find.text(t_('plan.removeDay')), findsOneWidget);
    });

    testWidgets('1 plan day: one row with its trash and no move', (t) async {
      final p = await phone(t, plan: manyDays(1));
      await p.open();
      await openDay(t);
      expect(orderIds(t), ['d1']);
      expect(k('order-trash-d1'), findsOneWidget);
      expect(await orderAction(t, 'd1', t_('today.moveUp')), isFalse);
      expect(await orderAction(t, 'd1', t_('today.moveDown')), isFalse);
    });

    testWidgets('after the first set there is no ORDER', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await logSet(t);
      expect(p.store.started, isTrue);
      await openDay(t);
      expect(k('day-sheet'), findsOneWidget);
      expect(k('day-order'), findsNothing);
      expect(kPrefix('order-row-'), findsNothing);
    });

    testWidgets('15 days: the sheet scrolls to the last row and DONE', (t) async {
      final p = await phone(t, plan: manyDays(15));
      await p.open();
      await openDay(t);
      expect(orderIds(t).length, 15);
      await t.ensureVisible(k('order-row-d15'));
      await frames(t);
      expect((Offset.zero & const Size(360, 780)).contains(t.getRect(k('order-trash-d15')).center), isTrue);
      await t.ensureVisible(k('day-done'));
      await frames(t);
      expect((Offset.zero & const Size(360, 780)).contains(t.getRect(k('day-done')).center), isTrue);
      expect(t.takeException(), isNull);
    });
  });

  group('BUILD A PLAN (D389, D432)', () {
    testWidgets('days with exercises, day 1 open; the CHALK focus ARMS is in each day', (t) async {
      final p = await phone(t);
      p.store.setPlanFocus({'arms'});
      await p.open();
      await tapKey(t, 'today-build-plan');
      final days = p.store.plan!.days;
      expect(days.length, greaterThanOrEqualTo(2));
      for (final d in days) {
        final arms = d.exercises!.where((id) => bodyPartOf(exerciseCatalog.byId[id]!.muscle)?.id == 'arms');
        expect(arms, isNotEmpty, reason: '${d.kind}: ${d.exercises}');
      }
      expect(p.store.cardKey, days.first.id);
      expect(k('day-title'), findsOneWidget);
    });

    testWidgets('with no plan but a past workout it is at the end of the list', (t) async {
      final p = await phone(t);
      pastWorkout(p, {curl: 1});
      await p.open();
      // Under the LAST TIME exercise, in the end block.
      expect(t.getRect(k('today-build-plan')).top, greaterThanOrEqualTo(t.getRect(section(curl)).bottom));
      await tapKey(t, 'today-build-plan');
      expect(p.store.plan, isNotNull);
      expect(p.store.cardKey, p.store.plan!.days.first.id);
    });

    testWidgets('with no gear the rack opens first; a tool and its BUILD A PLAN build', (t) async {
      final p = await phone(t, extra: noGear);
      await p.open();
      await tapKey(t, 'today-build-plan');
      expect(k('chalk-gear-rack'), findsOneWidget);
      expect(off(t, 'gear-build'), isTrue);
      await tapKey(t, 'chalk-tool.dumbbell');
      await tapKey(t, 'gear-build');
      expect(k('chalk-gear-rack'), findsNothing);
      expect(p.store.plan, isNotNull);
    });

    testWidgets('the rack closed with no BUILD A PLAN builds nothing', (t) async {
      final p = await phone(t, extra: noGear);
      await p.open();
      await tapKey(t, 'today-build-plan');
      await phoneBack(t);
      expect(p.store.plan, isNull);
    });
  });

  group('360 x 780 dp at text scale 1.6 in Romanian', () {
    testWidgets('the DAY sheet of a plan day and its keyboard fit', (t) async {
      bigRomanian(t);
      final p = await phone(t, plan: threeDays());
      await p.open();
      await openDay(t);
      expect(t.takeException(), isNull);
      await t.ensureVisible(k('day-done'));
      await frames(t);
      expect((Offset.zero & const Size(360, 780)).contains(t.getRect(k('day-done')).center), isTrue);
      await tapKey(t, 'day-name');
      expect(t.takeException(), isNull);
    });

    testWidgets('ORDER with 15 days and long names fits', (t) async {
      bigRomanian(t);
      final p = await phone(t, plan: manyDays(15));
      p.store.renameDay('d3', 'PICIOARE GREU');
      await p.open();
      await openDay(t);
      expect(t.takeException(), isNull);
      await t.ensureVisible(k('order-row-d15'));
      await frames(t);
      expect(t.takeException(), isNull);
      expect((Offset.zero & const Size(360, 780)).contains(t.getRect(k('order-trash-d15')).center), isTrue);
    });

    testWidgets('SAVE AS PLAN DAY, the list end with no plan and the gear rack fit', (t) async {
      bigRomanian(t);
      final p = await phone(t, extra: noGear);
      pastWorkout(p, {curl: 1});
      await p.open();
      await openDay(t);
      expect(t.takeException(), isNull);
      await phoneBack(t);
      await tapKey(t, 'today-build-plan');
      expect(t.takeException(), isNull);
      await t.ensureVisible(k('gear-build'));
      await frames(t);
      expect((Offset.zero & const Size(360, 780)).contains(t.getRect(k('gear-build')).center), isTrue);
    });
  });
}
