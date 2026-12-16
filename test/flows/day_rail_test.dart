// The sliding Day rail with more than 3 plan days (day rail ticket 02; D528,
// D535, D622, D623, D624): a long press on the day name lifts a narrow cut
// page (one slot wide), the rail slides up with 3 slots, it scrolls by pixels
// while the finger is in the 56 dp zone at a screen edge (faster nearer the
// edge, D650), and the drop puts the day in the spot. Expected values come
// from the rules (D622 to D624, D650), not from the code.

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

/// The middle of slot [slot] (0..2) of the rail, on the rail's middle line.
Offset slotAt(WidgetTester t, int slot) {
  final rail = t.getRect(k('day-rail'));
  final s = railSlots(6, rail.width);
  return Offset(rail.left + s.xs[slot] + s.placeWidth / 2, rail.center.dy);
}

/// A point 10 dp from the right (or left) screen edge, on the rail's middle
/// line: inside the 56 dp edge zone, where the rail scrolls (D650).
Offset edgeAt(WidgetTester t, {bool right = true}) {
  final rail = t.getRect(k('day-rail'));
  return Offset(right ? rail.right - 10 : rail.left + 10, rail.center.dy);
}

/// How far the rail is scrolled, in dp (D650).
double scrolled(WidgetTester t) => t.getRect(k('day-rail')).left - t.getRect(k('rail-row')).left;

/// One place of the rail: a slot and a gap.
double placeStep(WidgetTester t) {
  final xs = railSlots(6, t.getSize(k('day-rail')).width).xs;
  return xs[1] - xs[0];
}

/// The slot (-1..3, rounded) that the rail's day number [index] is sliding
/// to on the screen: its place in the row, less the scroll.
int slotOf(WidgetTester t, int index) {
  final left = t.widget<AnimatedPositioned>(k('rail-day-$index')).left!;
  final xs = railSlots(6, t.getSize(k('day-rail')).width).xs;
  return ((left - xs.first - scrolled(t)) / placeStep(t)).round();
}

/// [ms] of frames, 16 ms each: the edge scroll moves on each frame.
Future<void> run(WidgetTester t, int ms) async {
  for (var i = 0; i < ms ~/ 16; i++) {
    await t.pump(const Duration(milliseconds: 16));
  }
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
        testWidgets('a lifted day shows the rail: a narrow cut page, the spot in the first slot, 2 days on its right (D528, D535, D623, D624)', (t) async {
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
          // The held day: one slot wide, 140 high (D623).
          final slotWidth = (360 - 16 - 12) / 3;
          expect(t.getSize(k('lifted-cut')), Size(slotWidth, 140));
          expect(t.getSize(k('rail-spot')).width, closeTo(slotWidth, 0.01));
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
          // The first day is lifted: its spot is in slot 0 (D624), d2 and d3
          // stand in slots 1 and 2, d4 waits outside the screen, d5 is not built.
          expect(t.getCenter(k('rail-spot')).dx, closeTo(slotAt(t, 0).dx, 1));
          expect(t.getCenter(k('rail-day-1')).dx, closeTo(slotAt(t, 1).dx, 1));
          expect(t.getCenter(k('rail-day-2')).dx, closeTo(slotAt(t, 2).dx, 1));
          expect(t.getCenter(k('rail-day-3')).dx, greaterThan(360), reason: 'd4 waits outside the screen');
          expect(k('rail-day-4'), findsNothing);
          expect(k('rail-day-0'), findsNothing, reason: 'the held day is the spot');
          expect(find.descendant(of: k('rail-day-1'), matching: find.text(dayName(p, 'd2'))), findsOneWidget);
          await release(t, thumb);
        });

        testWidgets('a push to the right edge scrolls the rail by pixels; the drop goes to the place under the finger (D650)', (t) async {
          final p = await open(t, height: height, ro: ro);
          final thumb = await lift(t, 2);
          expect(scrolled(t), 0);
          await thumb.moveTo(edgeAt(t));
          await run(t, 96);
          final part = scrolled(t);
          expect(part, greaterThan(0), reason: 'the rail scrolls at once');
          expect(part % placeStep(t), greaterThan(1), reason: 'by pixels, not by whole places');
          await run(t, 1500);
          expect(scrolled(t), closeTo(3 * placeStep(t), 0.01), reason: 'it stops with the last place in the last slot');
          // Back over the middle slot: the rail stays, the spot goes under the finger.
          await thumb.moveTo(slotAt(t, 1));
          await frames(t);
          expect(scrolled(t), closeTo(3 * placeStep(t), 0.01));
          await release(t, thumb);
          expect(k('lift-float'), findsNothing);
          expect(k('day-rail'), findsNothing);
          expect(order(p), ['d2', 'd3', 'd4', 'd5', 'd1', 'd6']);
          expect(p.store.cardKey, 'd1', reason: 'the moved day is the open day');
        });
      });
    }
  }

  group('EN, 360 x 780', () {
    testWidgets('a finger that rests over a day, away from the edge zone, scrolls nothing (D622, D650)', (t) async {
      await open(t);
      final thumb = await lift(t, 2);
      final before = slotOf(t, 3);
      await run(t, 2000);
      expect(scrolled(t), 0);
      expect(slotOf(t, 3), before, reason: 'nothing moves under a still finger');
      await release(t, thumb);
    });

    testWidgets('the rail scrolls only in the 56 dp edge zone, faster nearer the edge (D650)', (t) async {
      await open(t);
      final thumb = await lift(t, 2);
      final rail = t.getRect(k('day-rail'));
      await thumb.moveTo(Offset(rail.right - 60, rail.center.dy));
      await run(t, 500);
      expect(scrolled(t), 0, reason: 'no scroll 60 dp from the edge');
      await thumb.moveTo(Offset(rail.right - 40, rail.center.dy));
      await run(t, 96);
      final slow = scrolled(t);
      expect(slow, greaterThan(0), reason: 'a scroll 40 dp from the edge');
      await thumb.moveTo(Offset(rail.right - 5, rail.center.dy));
      await run(t, 96);
      final fast = scrolled(t) - slow;
      expect(fast, greaterThan(2 * slow), reason: 'faster near the edge');
      await thumb.moveTo(Offset(rail.right - 70, rail.center.dy));
      await run(t, 32);
      final stopped = scrolled(t);
      await run(t, 500);
      expect(scrolled(t), stopped, reason: 'out of the zone the rail stops');
      await release(t, thumb);
    });

    testWidgets('the spot stops at the last place (D650)', (t) async {
      final p = await open(t);
      final thumb = await lift(t, 2);
      await thumb.moveTo(edgeAt(t));
      await run(t, 1500);
      expect(slotOf(t, 3), -1, reason: 'd4 stands left of the spot: the rail starts at place 3');
      expect(t.getCenter(k('rail-spot')).dx, closeTo(slotAt(t, 2).dx, 1), reason: 'the spot is in the last slot');
      await run(t, 500);
      expect(slotOf(t, 3), -1, reason: 'no scroll past the last place');
      await release(t, thumb);
      expect(order(p), ['d2', 'd3', 'd4', 'd5', 'd6', 'd1']);
    });

    testWidgets('the spot stops at the first place: d6 lifted, a push to the left edge (D650, D624)', (t) async {
      final p = await open(t);
      await tapKey(t, 'day-sq-d6');
      final thumb = await longPress(t, k('day-edit'));
      expect(t.getCenter(k('rail-spot')).dx, closeTo(slotAt(t, 2).dx, 1), reason: 'the last day: its spot is in the last slot (D624)');
      // The finger crosses the rail to the left edge.
      await thumb.moveTo(slotAt(t, 1));
      await frames(t);
      await thumb.moveTo(edgeAt(t, right: false));
      await run(t, 1500);
      expect(scrolled(t), 0);
      expect(t.getCenter(k('rail-spot')).dx, closeTo(slotAt(t, 0).dx, 1), reason: 'the spot is the first place, under the finger');
      await release(t, thumb);
      expect(order(p), ['d6', 'd1', 'd2', 'd3', 'd4', 'd5']);
    });

    testWidgets('a drop above the rail changes nothing; the zone is left at 90 dp over the rail and the rail comes back (D622, D650)', (t) async {
      final p = await open(t);
      final thumb = await lift(t, 2);
      final rail = t.getRect(k('day-rail'));
      await thumb.moveTo(edgeAt(t));
      await run(t, 200);
      final part = scrolled(t);
      expect(part, greaterThan(0));
      // 89 dp over the rail: still in the zone; the rail does not come back.
      await thumb.moveTo(Offset(rail.right - 10, rail.top - 89));
      await run(t, 48);
      expect(scrolled(t), greaterThanOrEqualTo(part));
      // 91 dp over the rail: out of the zone, the own place and the first places.
      await thumb.moveTo(Offset(rail.right - 10, rail.top - 91));
      await run(t, 300);
      expect(scrolled(t), 0, reason: 'out of the zone the rail is back where it was at the lift');
      expect(slotOf(t, 1), 1);
      expect(slotOf(t, 3), 3);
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

    testWidgets('back puts the day down and leaves no scroll running', (t) async {
      final p = await open(t);
      final thumb = await lift(t, 2);
      await thumb.moveTo(edgeAt(t));
      await wait(t, 250);
      await phoneBack(t);
      expect(k('lift-float'), findsNothing);
      expect(k('day-rail'), findsNothing);
      await thumb.up();
      await frames(t);
      expect(order(p), ['d1', 'd2', 'd3', 'd4', 'd5', 'd6']);
    });

    testWidgets('the app going to the background stops the scroll (D650)', (t) async {
      await open(t);
      final thumb = await lift(t, 2);
      await thumb.moveTo(edgeAt(t));
      await run(t, 64);
      for (final s in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]) {
        t.binding.handleAppLifecycleStateChanged(s);
      }
      final paused = scrolled(t);
      await run(t, 600);
      expect(scrolled(t), paused, reason: 'no scroll while paused');
      for (final s in [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
        t.binding.handleAppLifecycleStateChanged(s);
      }
      await phoneBack(t);
      await thumb.up();
      await frames(t);
    });
  });
}
