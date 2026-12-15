// Lift and remove a day on the Home (home cards ticket 08; D480, D481, D484,
// D485): a long press on the day name lifts the whole day page, the drop sets
// the plan order, the trash asks every time. The DAY sheet keeps only the name.

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/plan.dart';
import 'package:gym_app/store.dart';
import 'package:gym_app/views/day_title.dart' show DayTitleRow;
import 'package:gym_app/views/lift.dart' show LiftViewport;

import 'support.dart';

/// The app on a 360 x [height] dp phone with real insets. No set is logged.
Future<Phone> open(WidgetTester t, {double height = 780, bool ro = false, Plan? plan, bool noPlan = false}) async {
  if (ro) bigRomanian(t);
  final p = await phone(t, plan: noPlan ? null : (plan ?? threeDays()));
  t.view.physicalSize = Size(1080, height * 3);
  t.view.padding = const FakeViewPadding(top: 108, bottom: 72);
  t.view.viewPadding = const FakeViewPadding(top: 108, bottom: 72);
  await p.open();
  return p;
}

Future<void> yes(WidgetTester t) => tapKey(t, 'day-remove-confirm');

List<String> order(Phone p) => [for (final d in p.store.plan!.days) d.id];

/// Lifts the open day by its name and moves the thumb [dx] to the right.
Future<void> liftDay(WidgetTester t, Offset to) async {
  final from = t.getCenter(k('day-edit'));
  final thumb = await longPress(t, k('day-edit'));
  expect(k('lift-float'), findsOneWidget);
  await dragTo(t, thumb, to, from: from);
  await release(t, thumb);
}

/// Lifts the open day and lets go on the trash.
Future<void> liftDayToTrash(WidgetTester t) async {
  final from = t.getCenter(k('day-edit'));
  final thumb = await longPress(t, k('day-edit'));
  expect(k('lift-trash-place'), findsOneWidget);
  await dragTo(t, thumb, t.getCenter(k('lift-trash-place')), from: from);
  await release(t, thumb);
}

/// The screen-reader action [label] of the day name; false: it has none.
Future<bool> dayAction(WidgetTester t, String label) async {
  final handle = t.ensureSemantics();
  final node = t.getSemantics(k('day-edit'));
  final action = CustomSemanticsAction.getIdentifier(CustomSemanticsAction(label: label));
  final has = node.getSemanticsData().customSemanticsActionIds?.contains(action) ?? false;
  if (has) node.owner!.performAction(node.id, SemanticsAction.customAction, action);
  handle.dispose();
  await frames(t);
  return has;
}

// A held day makes room for the next page when its centre has moved 0.75 step
// from its own place (D511): a drag of 0.77 step (80 % of 360 dp, 10 dp apart).
const _toNext = Offset(0.77 * (0.8 * 360 + 10), 0);
const _rightEdge = Offset(352, 330);

void main() {
  flowSetUp();

  for (final height in [780.0, 791.0]) {
    for (final ro in [false, true]) {
      final where = '${ro ? 'RO at 1.6' : 'EN'}, 360 x ${height.round()}';
      final earlier = ro ? 'Mută mai devreme' : 'Move earlier';
      final later = ro ? 'Mută mai târziu' : 'Move later';
      final remove = ro ? 'SCOATE' : 'REMOVE';

      group(where, () {
        testWidgets('a lifted day shows the row; the drop sets the order; the squares follow (D480)', (t) async {
          final p = await open(t, height: height, ro: ro);
          final from = t.getCenter(k('day-edit'));
          final thumb = await longPress(t, k('day-edit'));
          expect(k('lift-float'), findsOneWidget);
          expect(k('lift-row'), findsOneWidget);
          expect(k('lift-trash'), findsOneWidget);
          await dragTo(t, thumb, from + _toNext, from: from);
          await release(t, thumb);
          expect(k('lift-float'), findsNothing);
          expect(order(p), ['d2', 'd1', 'd3']);
          expect(p.store.cardKey, 'd1', reason: 'the open day stays open');
          expect(t.getCenter(k('day-sq-d2')).dx, lessThan(t.getCenter(k('day-sq-d1')).dx));
          expect(t.getCenter(k('day-sq-d1')).dx, lessThan(t.getCenter(k('day-sq-d3')).dx));
        });

        testWidgets('a held day keeps its look: about half the page is left, with its first card, and the drop grows it back (D508)', (t) async {
          await open(t, height: height, ro: ro);
          final page = t.getSize(find.byType(LiftViewport)).height;
          final thumb = await longPress(t, k('day-edit'));
          final cut = t.getSize(k('lifted-cut'));
          expect(cut.height, closeTo(page / 2, 1), reason: 'page $page, cut $cut');
          expect(find.descendant(of: k('lifted-cut'), matching: find.byType(DayTitleRow)), findsNothing);
          expect(find.descendant(of: k('lifted-cut'), matching: k('exercise-title')), findsWidgets, reason: 'the first card of the day');
          expect(find.descendant(of: k('lift-float'), matching: find.byType(ShaderMask)), findsNothing, reason: 'opaque: nothing shows through (D510)');
          expect(find.descendant(of: k('lift-float'), matching: k('lifted-fade')), findsOneWidget);
          await release(t, thumb);
          expect(k('lifted-cut'), findsNothing);
          expect(k('lift-float'), findsNothing);
        });

        testWidgets('unnamed days take their name from their place (D485)', (t) async {
          final p = await open(t, height: height, ro: ro);
          expect(dayTitle(t), dayName(p, 'd1'));
          await liftDay(t, t.getCenter(k('day-edit')) + _toNext);
          expect(p.store.plan!.dayById('d1')!.name, isNull);
          expect(dayName(p, 'd1'), isNot(equals(dayName(p, 'd2'))));
          expect(dayTitle(t), dayName(p, 'd1'));
          expect(p.store.plan!.days.indexWhere((d) => d.id == 'd1'), 1);
        });

        testWidgets('a drop on the trash asks every time; REMOVE takes the day', (t) async {
          final p = await open(t, height: height, ro: ro);
          await liftDayToTrash(t);
          expect(k('day-remove-confirm'), findsOneWidget);
          expect(order(p), ['d1', 'd2', 'd3'], reason: 'nothing goes before the answer');
          await yes(t);
          expect(order(p), ['d2', 'd3']);
          expect(p.store.cardKey, 'd2');
        });

        testWidgets('the last plan day ends the plan', (t) async {
          final p = await open(t, height: height, ro: ro, plan: Plan([const PlanDay(id: 'd1', kind: 'push', exercises: [squat, bench])]));
          await liftDayToTrash(t);
          expect(k('day-remove-confirm'), findsOneWidget);
          await yes(t);
          expect(p.store.plan, isNull);
        });

        testWidgets('screen readers: Move earlier, Move later and REMOVE on the day name (D484)', (t) async {
          final p = await open(t, height: height, ro: ro);
          expect(await dayAction(t, earlier), isFalse, reason: 'first day');
          expect(await dayAction(t, later), isTrue);
          expect(order(p), ['d2', 'd1', 'd3']);
          expect(await dayAction(t, earlier), isTrue);
          expect(order(p), ['d1', 'd2', 'd3']);
          p.store.openCard('d3');
          await frames(t);
          expect(await dayAction(t, later), isFalse, reason: 'last day');
          expect(await dayAction(t, remove), isTrue);
          expect(k('day-remove-confirm'), findsOneWidget);
          await yes(t);
          expect(order(p), ['d1', 'd2']);
        });
      });
    }
  }

  group('EN, 360 x 780', () {
    testWidgets('the day goes to the end with a drag to the right edge', (t) async {
      final p = await open(t);
      final from = t.getCenter(k('day-edit'));
      final thumb = await longPress(t, k('day-edit'));
      await dragTo(t, thumb, const Offset(352, 330), from: from);
      await frames(t, 100);
      await release(t, thumb);
      expect(order(p), ['d2', 'd3', 'd1']);
    });

    testWidgets('a drop where it was changes nothing; back puts it down', (t) async {
      final p = await open(t);
      await liftDay(t, t.getCenter(k('day-edit')) + const Offset(4, 0));
      expect(order(p), ['d1', 'd2', 'd3']);
      final thumb = await longPress(t, k('day-edit'));
      expect(k('lift-float'), findsOneWidget);
      await phoneBack(t);
      expect(k('lift-float'), findsNothing);
      await thumb.up();
      await frames(t);
      expect(order(p), ['d1', 'd2', 'd3']);
    });

    testWidgets('KEEP keeps the day', (t) async {
      final p = await open(t);
      await liftDayToTrash(t);
      await tapText(t, 'KEEP');
      expect(order(p), ['d1', 'd2', 'd3']);
    });

    testWidgets('a tap on the name still opens the DAY sheet', (t) async {
      await open(t);
      await tapKey(t, 'day-edit');
      expect(k('day-sheet'), findsOneWidget);
    });

    testWidgets('after the first set the day cannot be lifted and has no actions', (t) async {
      final p = await open(t);
      await logSet(t);
      expect(p.store.started, isTrue);
      final thumb = await longPress(t, k('day-edit'));
      expect(k('lift-float'), findsNothing);
      await thumb.up();
      await frames(t);
      expect(await dayAction(t, 'Move later'), isFalse);
      expect(await dayAction(t, 'REMOVE'), isFalse);
    });

    testWidgets('LAST TIME and + NEW WORKOUT cannot be lifted', (t) async {
      final p = await open(t, noPlan: true);
      pastWorkout(p, {curl: 1});
      await p.show();
      expect(dayTitle(t), 'LAST TIME');
      var thumb = await longPress(t, k('day-edit'));
      expect(k('lift-float'), findsNothing);
      await thumb.up();
      await frames(t);
      expect(await dayAction(t, 'REMOVE'), isFalse);
      expect(await dayAction(t, 'Move later'), isFalse);

      p.store.setPlan(threeDays());
      p.store.openCard(LogStore.newKey);
      await p.show();
      thumb = await longPress(t, k('day-edit'));
      expect(k('lift-float'), findsNothing);
      await thumb.up();
      await frames(t);
      expect(await dayAction(t, 'REMOVE'), isFalse);
    });

    testWidgets('the DAY sheet keeps only the name; a one-off keeps SAVE AS PLAN DAY (D481)', (t) async {
      await open(t);
      await tapKey(t, 'day-edit');
      expect(k('day-name'), findsOneWidget);
      expect(k('day-earlier'), findsNothing);
      expect(k('day-later'), findsNothing);
      expect(k('day-remove'), findsNothing);
      expect(find.text('MOVE EARLIER'), findsNothing);
      expect(find.text('REMOVE DAY'), findsNothing);
    });
  });
}
