// The DAY sheet (D390) and BUILD A PLAN (D389, D432): what the PLAN sheet did
// for a day and for the plan, on the card now. Plus the app keyboard of the
// day name (D173, D197).

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/plan.dart';
import 'package:gym_app/i18n.dart' as i18n;
import 'package:gym_app/pumplex.dart';
import 'package:gym_app/store.dart';

import 'flows/support.dart';

Plan twoDays() => Plan(threeDays().days.take(2).toList());

Future<void> openDay(WidgetTester t) => tapKey(t, 'day-edit');

/// A tap on a plan day's name opens the app keyboard at once: type [text] on
/// it (letters of the keyboard), then OK.
Future<void> typeName(WidgetTester t, String text, {int deletes = 0}) async {
  await tapKey(t, 'day-edit');
  await frames(t);
  expect(k('arcade-keyboard'), findsOneWidget);
  for (var i = 0; i < deletes; i++) {
    await tapKey(t, 'key-del');
  }
  for (final c in text.toUpperCase().split('')) {
    await tapKey(t, 'key-$c');
  }
  await tapKey(t, 'key-ok');
  await frames(t);
}

bool off(WidgetTester t, String key) => t.widget<BrutalButton>(k(key)).onTap == null;

/// The app text of [key] (the tests name their tester `t`).
String t_(String key) => i18n.t(key);

/// A plan of [n] days, DAY 1 to DAY n, each with a squat.
Plan manyDays(int n) => Plan([for (var i = 1; i <= n; i++) PlanDay(id: 'd$i', kind: 'push', exercises: const [squat])]);

/// The rack with none of the class tools.
const noGear = {LogStore.myGearKey: '{"added":[],"removed":["barbell","ezbar","dumbbell","kettlebell","bodyweight"]}'};

/// BUILD A PLAN FOR ME: the burger, then the first Menu row.
Future<void> buildFromMenu(WidgetTester t) async {
  await tapKey(t, 'menu-open');
  await tapKey(t, 'menu-build-plan');
}

void main() {
  flowSetUp();

  group('the DAY sheet (D390)', () {
    testWidgets('a tap on the name opens the app keyboard: OK saves; empty goes back to DAY n', (t) async {
      final p = await phone(t, plan: twoDays());
      await p.open();
      expect(dayTitle(t), 'DAY 1');
      await typeName(t, 'ab');
      expect(k('arcade-keyboard'), findsNothing);
      expect(k('day-sheet'), findsNothing);
      expect(dayTitle(t), 'AB');
      expect(p.store.plan!.days.first.name, 'AB');
      await typeName(t, '', deletes: 2);
      expect(dayTitle(t), 'DAY 1');
      expect(p.store.plan!.days.first.name, isNull);
    });

    testWidgets('the name is 16 letters at most', (t) async {
      final p = await phone(t, plan: twoDays());
      await p.open();
      await typeName(t, 'abcdefghijklmnopqr');
      expect(p.store.plan!.days.first.name, 'ABCDEFGHIJKLMNOP');
    });

    testWidgets('no MOVE EARLIER, MOVE LATER, REMOVE DAY or ORDER: the Home drag does them (D481)', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await openDay(t);
      await frames(t);
      expect(k('arcade-keyboard'), findsOneWidget);
      expect(k('day-sheet'), findsNothing);
      expect(k('day-order'), findsNothing);
      expect(kPrefix('order-row-'), findsNothing);
      expect(k('day-save'), findsNothing, reason: 'a plan day has no SAVE AS PLAN DAY');
      expect(k('day-earlier'), findsNothing);
      expect(k('day-later'), findsNothing);
      expect(k('day-remove'), findsNothing);
    });

    testWidgets('a tap on a plan day\'s name opens the app keyboard: no DAY sheet, no ORDER', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await openDay(t);
      await frames(t);
      expect(k('arcade-keyboard'), findsOneWidget);
      expect(k('day-sheet'), findsNothing);
      expect(k('day-order'), findsNothing);
      expect(kPrefix('order-row-'), findsNothing);
      expect(p.store.plan!.days.map((d) => d.id), ['d1', 'd2', 'd3']);
    });

    testWidgets('the day name has a tap action and the move and remove actions of the Home drag', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      final handle = t.ensureSemantics();
      final data = t.getSemantics(k('day-edit')).getSemanticsData();
      for (final label in [t_('day.moveEarlier'), t_('day.moveLater'), t_('today.removeYes')]) {
        final id = CustomSemanticsAction.getIdentifier(CustomSemanticsAction(label: label));
        // d1 is the first day: it has no Move earlier.
        expect(data.customSemanticsActionIds?.contains(id) ?? false, label != t_('day.moveEarlier'), reason: label);
      }
      expect(data.hasAction(SemanticsAction.tap), isTrue);
      handle.dispose();
    });

    testWidgets('after the first set a long press on the day name edits it, nothing lifts', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await logSet(t);
      final thumb = await longPress(t, k('day-edit'));
      expect(k('lift-float'), findsNothing);
      await release(t, thumb);
      await frames(t);
      expect(k('arcade-keyboard'), findsOneWidget);
      expect(k('day-sheet'), findsNothing);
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

  group('the day order and TODAY in the store (D620, D662)', () {
    testWidgets('12 days, today at place 10: Move up twice on it, TODAY stays at 10 (OPPO)', (t) async {
      final p = await phone(t, plan: manyDays(12));
      pastWorkout(p, {squat: 1}, day: 'd9');
      await p.open();
      expect(p.store.nextPlanDay!.id, 'd10');
      p.store.moveDayTo('d10', 8);
      p.store.moveDayTo('d10', 7);
      expect(p.store.plan!.days[9].id, 'd9');
      expect(p.store.nextPlanDay!.id, 'd9', reason: 'place 10 is today');
      p.store.moveDayTo('d1', 11);
      expect(p.store.plan!.days[9].id, 'd11');
      expect(p.store.nextPlanDay!.id, 'd11');
    });

    testWidgets('the next workout counts again: after a workout on today the day after it is next', (t) async {
      final p = await phone(t, plan: manyDays(4));
      pastWorkout(p, {squat: 1}, day: 'd2');
      p.store.moveDayTo('d3', 0); // d3 d1 d2 d4: today is d2 (place 3)
      expect(p.store.nextPlanDay!.id, 'd2');
      pastWorkout(p, {squat: 1}, day: 'd2');
      expect(p.store.nextPlanDay!.id, 'd4');
    });

    testWidgets('TODAY stays on its place after the app restarts', (t) async {
      final p = await phone(t, plan: manyDays(4));
      pastWorkout(p, {squat: 1}, day: 'd2');
      p.store.moveDayTo('d3', 0);
      expect(p.store.nextPlanDay!.id, 'd2');
      final again = LogStore(p.prefs, clock: () => p.now);
      expect(again.nextPlanDay!.id, 'd2');
    });
  });

  group('BUILD A PLAN (D389, D432)', () {
    testWidgets('days with exercises, day 1 open; a focus saved by an older version is not read', (t) async {
      final plain = await phone(t);
      await plain.open();
      await buildFromMenu(t);
      final want = [for (final d in plain.store.plan!.days) d.exercises];
      // The same lifter with ARMS saved as the focus: the same plan.
      final p = await phone(t, extra: {'plan_focus_v1': jsonEncode(['arms'])});
      await p.open();
      await buildFromMenu(t);
      final days = p.store.plan!.days;
      expect(days.length, greaterThanOrEqualTo(2));
      expect([for (final d in days) d.exercises], want);
      expect(p.store.cardKey, days.first.id);
      expect(k('day-title'), findsOneWidget);
    });

    testWidgets('with no plan but a past workout it is in the Menu, not at the end of the list', (t) async {
      final p = await phone(t);
      pastWorkout(p, {curl: 1});
      await p.open();
      expect(k('today-build-plan'), findsNothing);
      expect(k('menu-build-plan'), findsNothing); // the Menu is closed
      await buildFromMenu(t);
      expect(p.store.plan, isNotNull);
      expect(p.store.cardKey, p.store.plan!.days.first.id);
    });

    testWidgets('with no gear the rack opens first; a tool and its BUILD A PLAN build', (t) async {
      final p = await phone(t, extra: noGear);
      await p.open();
      await buildFromMenu(t);
      expect(k('chalk-gear-rack'), findsOneWidget);
      expect(off(t, 'gear-build'), isTrue);
      await tapKey(t, 'chalk-tool.dumbbell');
      await tapKey(t, 'gear-build');
      expect(k('chalk-gear-rack'), findsNothing);
      expect(p.store.plan, isNotNull);
    });

    testWidgets('with a plan the Menu row asks REPLACE YOUR PLAN? first; KEEP keeps it, REPLACE builds a new one', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      final before = p.store.plan!.days.map((d) => d.id).toList();
      await tapKey(t, 'menu-open');
      await tapKey(t, 'menu-build-plan');
      expect(k('menu-sheet'), findsNothing); // the Menu closed first
      expect(find.text('REPLACE YOUR PLAN?'), findsOneWidget);
      await tapKey(t, 'plan-replace-cancel');
      expect(p.store.plan!.days.map((d) => d.id).toList(), before);
      await tapKey(t, 'menu-open');
      await tapKey(t, 'menu-build-plan');
      await tapKey(t, 'plan-replace-confirm');
      expect(p.store.plan!.days.map((d) => d.id).toList(), isNot(before));
      expect(p.store.cardKey, p.store.plan!.days.first.id);
    });

    testWidgets('after the first set the Menu row is greyed and off', (t) async {
      final handle = t.ensureSemantics();
      final p = await phone(t, plan: threeDays());
      await p.open();
      p.store.openCard('d1');
      p.store.setNextSetLog(squat, kg: 40, reps: 8);
      p.store.addSet(squat);
      await frames(t);
      expect(p.store.started, isTrue);
      await tapKey(t, 'menu-open');
      final node = t.getSemantics(find.bySemanticsLabel('BUILD A PLAN FOR ME'));
      expect(node.flagsCollection.hasEnabledState && !node.flagsCollection.isEnabled, isTrue);
      await tapKey(t, 'menu-build-plan');
      expect(k('menu-sheet'), findsOneWidget);
      expect(find.text('REPLACE YOUR PLAN?'), findsNothing);
      handle.dispose();
    });

    testWidgets('the rack closed with no BUILD A PLAN builds nothing', (t) async {
      final p = await phone(t, extra: noGear);
      await p.open();
      await buildFromMenu(t);
      await phoneBack(t);
      expect(p.store.plan, isNull);
    });
  });

  group('360 x 780 dp at text scale 1.6 in Romanian', () {
    testWidgets('the day name field of a plan day fits', (t) async {
      bigRomanian(t);
      final p = await phone(t, plan: threeDays());
      await p.open();
      await openDay(t);
      await frames(t);
      expect(t.takeException(), isNull);
      expect((Offset.zero & const Size(360, 780)).contains(t.getRect(k('day-name-field')).center), isTrue);
      expect((Offset.zero & const Size(360, 780)).contains(t.getRect(k('arcade-keyboard')).center), isTrue);
    });

    testWidgets('SAVE AS PLAN DAY, the list end with no plan and the gear rack fit', (t) async {
      bigRomanian(t);
      final p = await phone(t, extra: noGear);
      pastWorkout(p, {curl: 1});
      await p.open();
      await openDay(t);
      expect(t.takeException(), isNull);
      await phoneBack(t);
      await buildFromMenu(t);
      expect(t.takeException(), isNull);
      await t.ensureVisible(k('gear-build'));
      await frames(t);
      expect((Offset.zero & const Size(360, 780)).contains(t.getRect(k('gear-build')).center), isTrue);
    });
  });
}
