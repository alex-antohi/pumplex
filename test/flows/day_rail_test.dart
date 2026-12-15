// The sliding Day rail with 6 or more plan days (day rail ticket 02; D528,
// D534, D535): a long press on the day name lifts a narrow cut page, the rail
// slides up, the spot steps while the finger holds over a side day, and the
// drop puts the day in the spot. Expected values come from the spec
// (docs/tickets/day-rail/SPEC.md), not from the code.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/plan.dart';
import 'package:gym_app/views/day_title.dart' show DayTitleRow;
import 'package:gym_app/views/lift.dart' show railSlots;

import 'support.dart';

/// Six plan days d1..d6: the least that gives the sliding rail (7 squares fit the title row; 8 wait for ticket 06).
Plan sixDays() => Plan([
      const PlanDay(id: 'd1', kind: 'push', exercises: [squat]),
      const PlanDay(id: 'd2', kind: 'pull', exercises: [bench]),
      const PlanDay(id: 'd3', kind: 'legs', exercises: [row]),
      const PlanDay(id: 'd4', kind: 'push', exercises: [curl]),
      const PlanDay(id: 'd5', kind: 'pull', exercises: [deadlift]),
      const PlanDay(id: 'd6', kind: 'legs', exercises: [squat, bench]),
    ]);

Future<Phone> open(WidgetTester t, {double height = 780, bool ro = false, Plan? plan}) async {
  if (ro) bigRomanian(t);
  final p = await phone(t, plan: plan ?? sixDays());
  t.view.physicalSize = Size(1080, height * 3);
  t.view.padding = const FakeViewPadding(top: 108, bottom: 72);
  t.view.viewPadding = const FakeViewPadding(top: 108, bottom: 72);
  await p.open();
  return p;
}

List<String> order(Phone p) => [for (final d in p.store.plan!.days) d.id];

/// The middle of slot [slot] (0..4) of the rail, on the rail's middle line.
Offset slotAt(WidgetTester t, int slot) {
  final rail = t.getRect(k('day-rail'));
  final xs = railSlots(6, rail.width).xs;
  return Offset(rail.left + xs[slot] + 32, rail.center.dy);
}

/// The slot (0..4, or beyond) that the rail's day number [index] (its place
/// in the order at the lift) is sliding to.
int slotOf(WidgetTester t, int index) {
  final left = t.widget<AnimatedPositioned>(k('rail-day-$index')).left!;
  final xs = railSlots(6, t.getSize(k('day-rail')).width).xs;
  return ((left - xs.first) / (xs[1] - xs[0])).round();
}

/// Lifts the open day and moves the thumb to the point [to].
Future<TestGesture> liftTo(WidgetTester t, Offset to) async {
  final from = t.getCenter(k('day-edit'));
  final thumb = await longPress(t, k('day-edit'));
  await moveThumb(t, thumb, from, to);
  return thumb;
}

Future<void> moveThumb(WidgetTester t, TestGesture thumb, Offset from, Offset to) async {
  for (var i = 1; i <= 10; i++) {
    await thumb.moveTo(Offset.lerp(from, to, i / 10)!);
    await t.pump(const Duration(milliseconds: 10));
  }
}

/// Lifts the open day and moves the thumb to the middle of rail slot [slot].
Future<TestGesture> lift(WidgetTester t, int slot) async {
  final thumb = await longPress(t, k('day-edit'));
  await thumb.moveTo(slotAt(t, slot));
  await t.pump();
  return thumb;
}

Future<void> wait(WidgetTester t, int ms) => t.pump(Duration(milliseconds: ms));

void main() {
  flowSetUp();

  for (final height in [780.0, 791.0]) {
    for (final ro in [false, true]) {
      final where = '${ro ? 'RO at 1.6' : 'EN'}, 360 x ${height.round()}';
      group(where, () {
        testWidgets('a lifted day shows the rail: a narrow cut page, the spot in the middle, 2 days each side (D528, D534, D535)', (t) async {
          final p = await open(t, height: height, ro: ro);
          final from = t.getCenter(k('day-edit'));
          final thumb = await longPress(t, k('day-edit'));
          expect(k('lift-float'), findsOneWidget);
          expect(k('day-rail'), findsOneWidget);
          expect(k('lift-row'), findsNothing, reason: 'no row of pages at 80 %');
          // The rail: the lower half of the exercise part, full width.
          final part = t.getRect(k('exercise-part'));
          final rail = t.getRect(k('day-rail'));
          expect(rail.bottom, closeTo(part.bottom, 1));
          expect(rail.height, closeTo(part.height / 2, 1.5));
          expect(rail.width, 360);
          // The held day: 64 x 140, the finger at its top edge, centred (D534).
          expect(t.getSize(k('lifted-cut')), const Size(64, 140));
          // Centred under the finger, but never past the left edge (ticket 04).
          final f = k('lifted-cut');
          final left = [t.getTopLeft(f).dx, t.getBottomLeft(f).dx, t.getTopRight(f).dx, t.getBottomRight(f).dx].reduce((a, b) => a < b ? a : b);
          expect(left, greaterThanOrEqualTo(0));
          expect((t.getCenter(f).dx - from.dx).abs() < 6 || left < 4, isTrue, reason: 'centred, unless the screen edge holds it');
          expect((t.getTopLeft(k('lifted-cut')).dy - from.dy).abs(), lessThan(8));
          // The title row stays; its name is dimmed; the cards are covered (D535).
          expect(find.byType(DayTitleRow), findsOneWidget);
          expect(k('day-name-dim'), findsOneWidget);
          expect(t.getRect(k('day-name-dim')).overlaps(t.getRect(k('day-edit'))), isTrue);
          expect(t.getTopLeft(k('rail-cover')).dy, closeTo(t.getBottomLeft(find.byType(DayTitleRow)).dy, 1.5));
          expect(k('lift-trash'), findsOneWidget);
          // The spot is in the middle, d2 and d3 stand on its right, d1's own
          // place is the spot, and the other days are outside the screen or not built.
          expect(t.getCenter(k('rail-spot')).dx, closeTo(slotAt(t, 2).dx, 1));
          expect(t.getCenter(k('rail-day-1')).dx, closeTo(slotAt(t, 3).dx, 1));
          expect(t.getCenter(k('rail-day-2')).dx, closeTo(slotAt(t, 4).dx, 1));
          expect(k('rail-day-0'), findsNothing);
          expect(t.getCenter(k('rail-day-3')).dx, greaterThan(360), reason: 'd4 waits outside the screen');
          expect(k('rail-day-4'), findsNothing);
          expect(find.descendant(of: k('rail-day-1'), matching: find.text(dayName(p, 'd2'))), findsOneWidget);
          await release(t, thumb);
        });

        testWidgets('hold over the outer day: the first step waits 200 ms, then one place each 200 ms; the drop moves the day (D534)', (t) async {
          final p = await open(t, height: height, ro: ro);
          final thumb = await lift(t, 4);
          expect(slotOf(t, 1), 3);
          await wait(t, 170);
          expect(slotOf(t, 1), 3, reason: 'the first step comes after a full period');
          await wait(t, 45);
          expect(slotOf(t, 1), 1, reason: 'one step: d2 is left of the spot');
          await wait(t, 200);
          expect(slotOf(t, 1), 0);
          // Back to the middle: the spot rests at place 2.
          await thumb.moveTo(slotAt(t, 2));
          await frames(t);
          expect(slotOf(t, 1), 0);
          await release(t, thumb);
          expect(k('lift-float'), findsNothing);
          expect(k('day-rail'), findsNothing);
          expect(order(p), ['d2', 'd3', 'd1', 'd4', 'd5', 'd6']);
          expect(p.store.cardKey, 'd1', reason: 'the moved day is the open day');
          expect(t.getCenter(k('day-sq-d3')).dx, lessThan(t.getCenter(k('day-sq-d1')).dx));
          expect(t.getCenter(k('day-sq-d1')).dx, lessThan(t.getCenter(k('day-sq-d4')).dx));
        });
      });
    }
  }

  group('EN, 360 x 780', () {
    testWidgets('over an inner day the spot steps each 380 ms; inner to outer starts the period again (D534)', (t) async {
      await open(t);
      final thumb = await lift(t, 3);
      await wait(t, 370);
      expect(slotOf(t, 1), 3, reason: 'not yet');
      await wait(t, 30);
      expect(slotOf(t, 1), 1, reason: 'one step at 380 ms');
      await wait(t, 150);
      // Inner to outer: the period starts again.
      await thumb.moveTo(slotAt(t, 4));
      await wait(t, 190);
      expect(slotOf(t, 2), 3, reason: 'd3 stands right of the spot');
      final before = slotOf(t, 1);
      await wait(t, 30);
      expect(slotOf(t, 1), before - 1, reason: 'the outer step came 200 ms after the change');
      await thumb.up();
      await frames(t);
    });

    testWidgets('the spot stops at the last place', (t) async {
      final p = await open(t);
      final thumb = await lift(t, 4);
      await wait(t, 200 * 6);
      await wait(t, 300);
      expect(slotOf(t, 5), 1, reason: 'd6 stands left of the spot');
      await release(t, thumb);
      expect(order(p), ['d2', 'd3', 'd4', 'd5', 'd6', 'd1']);
    });

    testWidgets('a drop above the rail changes nothing, and leaving the zone brings the spot back', (t) async {
      final p = await open(t);
      final thumb = await lift(t, 3);
      await wait(t, 400);
      expect(slotOf(t, 1), 1);
      final rail = t.getRect(k('day-rail'));
      await thumb.moveTo(Offset(slotAt(t, 3).dx, rail.top - 31));
      await wait(t, 60);
      await wait(t, 300);
      expect(slotOf(t, 1), 3, reason: 'out of the zone the spot is the own place again');
      await release(t, thumb);
      expect(k('lift-float'), findsNothing);
      expect(order(p), ['d1', 'd2', 'd3', 'd4', 'd5', 'd6']);
    });

    testWidgets('a drop on the trash asks REMOVE THIS DAY?; REMOVE takes the day (D480)', (t) async {
      final p = await open(t);
      final thumb = await liftTo(t, t.getCenter(k('lift-trash-place')));
      await release(t, thumb);
      expect(k('day-remove-confirm'), findsOneWidget);
      expect(order(p), ['d1', 'd2', 'd3', 'd4', 'd5', 'd6']);
      await tapKey(t, 'day-remove-confirm');
      expect(order(p), ['d2', 'd3', 'd4', 'd5', 'd6']);
    });

    testWidgets('back puts the day down and leaves no step timer', (t) async {
      final p = await open(t);
      final thumb = await lift(t, 4);
      await wait(t, 250);
      await phoneBack(t);
      expect(k('lift-float'), findsNothing);
      expect(k('day-rail'), findsNothing);
      await thumb.up();
      await frames(t);
      expect(order(p), ['d1', 'd2', 'd3', 'd4', 'd5', 'd6']);
    });

    testWidgets('the app going to the background stops the step timer', (t) async {
      await open(t);
      final thumb = await lift(t, 4);
      await wait(t, 100);
      for (final s in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]) {
        t.binding.handleAppLifecycleStateChanged(s);
      }
      await wait(t, 500);
      expect(slotOf(t, 1), 3, reason: 'no step while paused');
      for (final s in [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
        t.binding.handleAppLifecycleStateChanged(s);
      }
      await phoneBack(t);
      await thumb.up();
      await frames(t);
    });

  });
}
