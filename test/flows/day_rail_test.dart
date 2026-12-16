// The Day grid (day rail ticket 02; D528, D535, D622, D655, D656, D657): a
// long press on the day name lifts a narrow cut page (one cell), the grid of
// all plan days slides up under the title row in rows of 3, it scrolls by
// pixels while the finger is in the 56 dp zone at its top or bottom edge
// (faster nearer the edge), and the drop puts the day in the spot. Expected
// values come from the rules (D622, D655 to D657), not from the code.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/plan.dart';
import 'package:gym_app/views/day_title.dart' show DayTitleRow;
import 'package:gym_app/views/lift.dart' show edgeZone, railHome, railRowStep;

import 'rail_grid.dart';
import 'support.dart';

/// [n] plan days d1..dn.
Plan days(int n) => Plan([
      for (var i = 1; i <= n; i++)
        PlanDay(id: 'd$i', kind: const ['push', 'pull', 'legs'][i % 3], exercises: [[squat, bench, row, curl, deadlift][(i - 1) % 5]]),
    ]);

Future<Phone> open(WidgetTester t, {int n = 7, double height = 780, bool ro = false}) async {
  if (ro) bigRomanian(t);
  final p = await phone(t, plan: days(n));
  t.view.physicalSize = Size(1080, height * 3);
  t.view.padding = const FakeViewPadding(top: 108, bottom: 72);
  t.view.viewPadding = const FakeViewPadding(top: 108, bottom: 72);
  await p.open();
  return p;
}

List<String> order(Phone p) => [for (final d in p.store.plan!.days) d.id];

List<String> inOrder(int n) => [for (var i = 1; i <= n; i++) 'd$i'];

/// A point [fromEdge] dp from the grid's bottom (top) edge, in column 1.
Offset bottomAt(WidgetTester t, [double fromEdge = 10]) => Offset(gridRect(t).center.dx, gridRect(t).bottom - fromEdge);
Offset topAt(WidgetTester t, [double fromEdge = 10]) => Offset(gridRect(t).center.dx, gridRect(t).top + fromEdge);

/// Lifts the open day and moves the thumb in one jump to [to] (the finger
/// enters the grid there; no edge has been left yet).
Future<TestGesture> liftJump(WidgetTester t, Offset Function() to) async {
  final thumb = await longPress(t, k('day-edit'));
  await thumb.moveTo(to());
  await t.pump();
  return thumb;
}

/// Lifts the open day and walks the thumb over the middle of the grid to [to]:
/// the edges it has left are armed.
Future<TestGesture> liftWalk(WidgetTester t, Offset Function() to) async {
  final thumb = await longPress(t, k('day-edit'));
  await thumb.moveTo(gridRect(t).center);
  await t.pump();
  await thumb.moveTo(to());
  await t.pump();
  return thumb;
}

/// Opens the page of day [id] (the squares show 7 at most).
Future<void> openDay(WidgetTester t, Phone p, String id) async {
  p.store.openCard(id);
  await frames(t);
  expect(p.store.cardKey, id);
}

void expectSize(Size s, double w) {
  expect(s.width, closeTo(w, 0.01));
  expect(s.height, closeTo(140, 0.01));
}

Future<void> wait(WidgetTester t, int ms) => t.pump(Duration(milliseconds: ms));

void main() {
  flowSetUp();

  for (final height in [780.0, 791.0]) {
    for (final ro in [false, true]) {
      final where = '${ro ? 'RO at 1.6' : 'EN'}, 360 x ${height.round()}';
      group(where, () {
        for (final n in [5, 7, 12]) {
          testWidgets('$n days: a lifted day shows the grid: rows of 3 under the title row, the spot at its own place, cells a third wide (D528, D535, D655, D656)', (t) async {
            final p = await open(t, n: n, height: height, ro: ro);
            final from = t.getCenter(k('day-edit'));
            final thumb = await longPress(t, k('day-edit'));
            await frames(t);
            expect(k('lift-float'), findsOneWidget);
            expect(k('day-rail'), findsOneWidget);
            expect(k('lift-row'), findsNothing, reason: 'no row of pages at 80 %');
            // The grid takes the whole cards area under the title row (D655).
            final part = t.getRect(k('exercise-part'));
            final grid = gridRect(t);
            expect(grid.bottom, closeTo(part.bottom, 1));
            expect(grid.top, closeTo(t.getBottomLeft(find.byType(DayTitleRow)).dy, 1.5));
            expect(grid.height, greaterThan(part.height / 2 + 20), reason: 'the whole cards area, not the lower half');
            expect(grid.width, 360);
            expect((t.getRect(k('rail-cover')).topLeft - grid.topLeft).distance, lessThan(0.01), reason: 'the grid is as big as the cover of the cards');
            expect(t.getRect(k('rail-cover')).size.height, closeTo(grid.height, 0.01));
            // The held day: one cell, a third of the width less the margins, 140 high.
            final w = (360 - 16 - 12) / 3;
            expectSize(t.getSize(k('lifted-cut')), w);
            expectSize(t.getSize(k('rail-spot')), w);
            // Centred under the finger, but never past the left edge (ticket 04).
            final f = k('lifted-cut');
            final left = [t.getTopLeft(f).dx, t.getBottomLeft(f).dx, t.getTopRight(f).dx, t.getBottomRight(f).dx].reduce((a, b) => a < b ? a : b);
            expect(left, greaterThanOrEqualTo(0));
            expect((t.getCenter(f).dx - from.dx).abs() < 6 || left < 4, isTrue, reason: 'centred, unless the screen edge holds it');
            // The title row stays; its name is dimmed; the cards are covered (D535).
            expect(find.byType(DayTitleRow), findsOneWidget);
            expect(k('day-name-dim'), findsOneWidget);
            expect(k('lift-trash'), findsOneWidget);
            // The first day is lifted: its spot is place 0, the other days
            // stand at their places, each cell a third wide, inside the screen.
            expect(scrolled(t), 0);
            expect((t.getTopLeft(k('rail-spot')) - cellTopLeft(t, 0)).distance, lessThan(0.01));
            expect(k('rail-day-0'), findsNothing, reason: 'the held day is the spot');
            var built = 0;
            for (var i = 1; i < n; i++) {
              if (find.byKey(ValueKey('rail-day-$i')).evaluate().isEmpty) continue;
              built++;
              final r = t.getRect(k('rail-day-$i'));
              expect((r.topLeft - cellTopLeft(t, i)).distance, lessThan(0.01), reason: 'd${i + 1} stands at place $i: row ${i ~/ 3}, column ${i % 3}');
              expectSize(r.size, w);
              expect(r.left, greaterThanOrEqualTo(0));
              expect(r.right, lessThanOrEqualTo(360));
            }
            expect(built, greaterThanOrEqualTo(n < 6 ? n - 1 : 5), reason: 'at least the first two rows stand there');
            for (final i in [1, 2, 3]) {
              expect(find.descendant(of: k('rail-day-$i'), matching: find.text(dayName(p, 'd${i + 1}'))), findsOneWidget);
            }
            await release(t, thumb);
          });
        }

        testWidgets('7 days: the drop lands in the row and column under the finger (D655)', (t) async {
          final p = await open(t, n: 7, height: height, ro: ro);
          // Place 4: the second row, the middle column.
          final thumb = await liftJump(t, () => cellAt(t, 4));
          await frames(t, 4);
          expect((t.getTopLeft(k('rail-spot')) - cellTopLeft(t, 4)).distance, lessThan(0.01));
          await release(t, thumb);
          expect(k('day-rail'), findsNothing);
          expect(order(p), ['d2', 'd3', 'd4', 'd5', 'd1', 'd6', 'd7']);
          expect(p.store.cardKey, 'd1', reason: 'the moved day is the open day');
        });

        testWidgets('12 days: a push to the bottom edge scrolls the grid by pixels; the drop goes to the place under the finger (D657)', (t) async {
          final p = await open(t, n: 12, height: height, ro: ro);
          final thumb = await liftWalk(t, () => bottomAt(t));
          expect(scrolled(t), 0);
          await run(t, 96);
          final part = scrolled(t);
          expect(part, greaterThan(0), reason: 'the grid scrolls at once');
          expect(part % railRowStep, greaterThan(1), reason: 'by pixels, not by whole rows');
          await run(t, 2000);
          expect(scrolled(t), closeTo(maxScroll(t, 12), 0.01), reason: 'it stops with the last row in view');
          await release(t, thumb);
          expect(k('lift-float'), findsNothing);
          expect(k('day-rail'), findsNothing);
          // Column 1 of the last row is place 10.
          expect(order(p), ['d2', 'd3', 'd4', 'd5', 'd6', 'd7', 'd8', 'd9', 'd10', 'd11', 'd1', 'd12']);
          expect(p.store.cardKey, 'd1');
        });
      });
    }
  }

  group('EN, 360 x 780', () {
    testWidgets('12 days: a finger that rests over a day, away from the edge zones, scrolls nothing and moves no day (D622, D657)', (t) async {
      await open(t, n: 12);
      final thumb = await liftJump(t, () => cellAt(t, 4));
      await frames(t, 4);
      final before = t.getTopLeft(k('rail-day-3'));
      final spot = t.getTopLeft(k('rail-spot'));
      await run(t, 2000);
      expect(scrolled(t), 0);
      expect(t.getTopLeft(k('rail-day-3')), before, reason: 'nothing moves under a still finger');
      expect(t.getTopLeft(k('rail-spot')), spot);
      await release(t, thumb);
    });

    testWidgets('12 days: the grid scrolls only in the 56 dp zone at its edge, faster nearer the edge (D657)', (t) async {
      await open(t, n: 12);
      final thumb = await liftWalk(t, () => bottomAt(t, edgeZone + 4));
      await run(t, 500);
      expect(scrolled(t), 0, reason: 'no scroll 60 dp from the edge');
      await thumb.moveTo(bottomAt(t, 40));
      await run(t, 96);
      final slow = scrolled(t);
      expect(slow, greaterThan(0), reason: 'a scroll 40 dp from the edge');
      await thumb.moveTo(bottomAt(t, 5));
      await run(t, 96);
      final fast = scrolled(t) - slow;
      expect(fast, greaterThan(2 * slow), reason: 'faster near the edge');
      await thumb.moveTo(bottomAt(t, 70));
      await run(t, 32);
      final stopped = scrolled(t);
      await run(t, 500);
      expect(scrolled(t), stopped, reason: 'out of the zone the grid stops');
      await release(t, thumb);
    });

    testWidgets('12 days: the top edge scrolls the grid back up, and stops at the first row (D657)', (t) async {
      final p = await open(t, n: 12);
      await openDay(t, p, 'd12');
      final thumb = await longPress(t, k('day-edit'));
      await frames(t);
      expect(scrolled(t), closeTo(railHome(11, 12, gridRect(t).height), 0.01), reason: 'the own row is in view at the lift (D656)');
      expect(scrolled(t), closeTo(maxScroll(t, 12), 0.01));
      await thumb.moveTo(gridRect(t).center);
      await frames(t, 4);
      await thumb.moveTo(topAt(t));
      await run(t, 3000);
      expect(scrolled(t), 0, reason: 'no scroll past the first row');
      await run(t, 300);
      expect(scrolled(t), 0);
      await release(t, thumb);
      expect(order(p).indexOf('d12'), 1, reason: 'held at the top edge in column 1, the day goes to the first row');
    });

    testWidgets('12 days: the spot stops at the last place (D657)', (t) async {
      final p = await open(t, n: 12);
      final thumb = await liftWalk(t, () => Offset(gridRect(t).right - 10, gridRect(t).bottom - 10));
      await run(t, 3000);
      expect(scrolled(t), closeTo(maxScroll(t, 12), 0.01));
      expect(spotPlace(t, 12), 11, reason: 'the spot is the last place, under the finger');
      await run(t, 500);
      expect(scrolled(t), closeTo(maxScroll(t, 12), 0.01), reason: 'no scroll past the last row');
      await release(t, thumb);
      expect(order(p), [for (var i = 2; i <= 12; i++) 'd$i', 'd1']);
    });

    testWidgets('12 days: an edge scrolls only after the finger has been outside its zone (D657)', (t) async {
      await open(t, n: 12);
      // In one jump from the title row into the bottom zone: not armed.
      final thumb = await liftJump(t, () => bottomAt(t));
      await run(t, 800);
      expect(scrolled(t), 0, reason: 'the finger has not been out of the bottom zone yet');
      await thumb.moveTo(gridRect(t).center);
      await frames(t, 3);
      await thumb.moveTo(bottomAt(t));
      await run(t, 96);
      expect(scrolled(t), greaterThan(0), reason: 'armed: it scrolls now');
      await release(t, thumb);
    });

    testWidgets('12 days: the top edge does not scroll at the lift of the last day until the finger has left it (D657)', (t) async {
      final p = await open(t, n: 12);
      await openDay(t, p, 'd12');
      final thumb = await liftJump(t, () => topAt(t));
      await run(t, 800);
      expect(scrolled(t), closeTo(maxScroll(t, 12), 0.01), reason: 'not armed yet');
      await release(t, thumb);
    });

    testWidgets('a drop above the grid changes nothing; the zone is left only 60 dp over the grid top and the grid comes back (D622, D655)', (t) async {
      final p = await open(t, n: 12);
      final thumb = await liftWalk(t, () => bottomAt(t));
      await run(t, 300);
      final part = scrolled(t);
      expect(part, greaterThan(0));
      final x = gridRect(t).right - 10;
      // 59 dp over the grid: still in the zone; the grid does not come back.
      await thumb.moveTo(Offset(x, gridRect(t).top - 59));
      await run(t, 48);
      expect(scrolled(t), greaterThan(0));
      expect(spotPlace(t, 12), isNot(0), reason: 'still aiming');
      // 61 dp over the grid: out of the zone, the own place and the first rows.
      await thumb.moveTo(Offset(x, gridRect(t).top - 61));
      await run(t, 300);
      expect(scrolled(t), 0, reason: 'out of the zone the grid is back where it was at the lift');
      expect(spotPlace(t, 12), 0);
      expect((t.getTopLeft(k('rail-day-1')) - cellTopLeft(t, 1)).distance, lessThan(0.01));
      await release(t, thumb);
      expect(k('lift-float'), findsNothing);
      expect(order(p), inOrder(12));
    });

    testWidgets('a finger that has not entered the grid has the own place; 1 dp inside it aims (D655)', (t) async {
      await open(t, n: 7);
      final thumb = await longPress(t, k('day-edit'));
      await frames(t);
      await thumb.moveTo(Offset(gridRect(t).right - 10, gridRect(t).top - 1));
      await frames(t, 3);
      expect(spotPlace(t, 7), 0, reason: 'the zone starts at the grid top');
      await thumb.moveTo(Offset(gridRect(t).right - 10, gridRect(t).top + 1));
      await frames(t, 3);
      expect(spotPlace(t, 7), 2, reason: 'the cell under the finger: row 0, column 2');
      await release(t, thumb);
    });

    testWidgets('a drop on the trash asks REMOVE THIS DAY?; REMOVE takes the day (D480)', (t) async {
      final p = await open(t, n: 7);
      final from = t.getCenter(k('day-edit'));
      final thumb = await longPress(t, k('day-edit'));
      await dragTo(t, thumb, t.getCenter(k('lift-trash-place')), from: from);
      await release(t, thumb);
      expect(k('day-remove-confirm'), findsOneWidget);
      expect(order(p), inOrder(7));
      await tapKey(t, 'day-remove-confirm');
      expect(order(p), ['d2', 'd3', 'd4', 'd5', 'd6', 'd7']);
    });

    testWidgets('back puts the day down and leaves no scroll running', (t) async {
      final p = await open(t, n: 12);
      final thumb = await liftWalk(t, () => bottomAt(t));
      await wait(t, 250);
      final top = scrolled(t);
      expect(top, greaterThan(0));
      await phoneBack(t);
      expect(k('lift-float'), findsNothing);
      expect(k('day-rail'), findsNothing);
      await thumb.up();
      await frames(t);
      expect(order(p), inOrder(12));
      expect(t.takeException(), isNull);
    });

    testWidgets('the app going to the background stops the scroll (D657)', (t) async {
      await open(t, n: 12);
      final thumb = await liftWalk(t, () => bottomAt(t));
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
      await run(t, 200);
      expect(scrolled(t), greaterThan(paused), reason: 'back in the app the scroll goes on');
      await phoneBack(t);
      await thumb.up();
      await frames(t);
    });
  });
}

