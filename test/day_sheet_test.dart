// The DAY sheet (D390): what the PLAN sheet did for a day, on the card now.
// Plus the app keyboard of the day name (D173, D197).

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/plan.dart';
import 'package:gym_app/i18n.dart' as i18n;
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

/// The app text of [key] (the tests name their tester `t`).
String t_(String key) => i18n.t(key);

/// A plan of [n] days, DAY 1 to DAY n, each with a squat.
Plan manyDays(int n) => Plan([for (var i = 1; i <= n; i++) PlanDay(id: 'd$i', kind: 'push', exercises: const [squat])]);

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

    testWidgets('a one-off card with no exercise: the day name takes no tap', (t) async {
      final p = await phone(t, plan: twoDays());
      p.store.openCard(LogStore.freeKey);
      await p.show();
      expect(t.widget<Semantics>(k('day-edit')).properties.onTap, isNull);
      await openDay(t);
      expect(k('arcade-keyboard'), findsNothing);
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

  });
}
