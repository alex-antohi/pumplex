// The direct Day grid with 3 plan days or fewer (day rail ticket 03; D529,
// D622, D655): every day has a cell a third of the width wide (never wider),
// all in the first row, the spot is the cell under the finger with a dead zone
// of railHold past the line between two cells, the grid never scrolls. With 1
// day only the spot shows and the trash works. Expected values come from the
// rules (D622, D655), not from the code.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/plan.dart';
import 'package:gym_app/views/lift.dart' show railCell, railCellHeight, railCellWidth;

import 'rail_grid.dart';
import 'support.dart';

Plan days(int n) => Plan([
      for (var i = 1; i <= n; i++) PlanDay(id: 'd$i', kind: const ['push', 'pull', 'legs'][i % 3], exercises: [[squat, bench, row, curl, deadlift][i - 1]]),
    ]);

Future<Phone> open(WidgetTester t, int n, {double height = 780, bool ro = false}) async {
  if (ro) bigRomanian(t);
  final p = await phone(t, plan: days(n));
  t.view.physicalSize = Size(1080, height * 3);
  t.view.padding = const FakeViewPadding(top: 108, bottom: 72);
  t.view.viewPadding = const FakeViewPadding(top: 108, bottom: 72);
  await p.open();
  return p;
}

List<String> order(Phone p) => [for (final d in p.store.plan!.days) d.id];

/// Lifts the open day, moves to [to] and stays.
Future<TestGesture> liftTo(WidgetTester t, Offset Function() to) async {
  final from = t.getCenter(k('day-edit'));
  final thumb = await longPress(t, k('day-edit'));
  await dragTo(t, thumb, to(), from: from);
  return thumb;
}

void main() {
  flowSetUp();

  for (final height in [780.0, 791.0]) {
    for (final ro in [false, true]) {
      final where = '${ro ? 'RO at 1.6' : 'EN'}, 360 x ${height.round()}';
      group(where, () {
        testWidgets('3 days: one row of 3 cells; the held day is one cell and the spot is its own place (D655)', (t) async {
          await open(t, 3, height: height, ro: ro);
          final thumb = await longPress(t, k('day-edit'));
          await frames(t);
          expect(k('day-rail'), findsOneWidget);
          expect(k('lift-row'), findsNothing);
          final w = (360 - 16 - 12) / 3;
          expect(t.getSize(k('rail-spot')).width, closeTo(w, 0.01));
          expect(t.getCenter(k('rail-spot')).dx, closeTo(cellAt(t, 0).dx, 1));
          expect(t.getSize(k('lifted-cut')).width, closeTo(w, 0.01));
          expect(scrolled(t), 0, reason: 'one row fits: no scroll');
          for (var i = 1; i < 3; i++) {
            expect(t.getCenter(k('rail-day-$i')).dx, closeTo(cellAt(t, i).dx, 1), reason: 'd${i + 1} stays in its place');
            expect(t.getCenter(k('rail-day-$i')).dy, closeTo(cellAt(t, i).dy, 1), reason: 'all in the first row');
            expect(t.getSize(k('rail-day-$i')).width, closeTo(w, 0.01));
          }
          await release(t, thumb);
        });

        testWidgets('2 days: the cells stay a third wide; the grid does not widen them (D655)', (t) async {
          await open(t, 2, height: height, ro: ro);
          final thumb = await longPress(t, k('day-edit'));
          await frames(t);
          final w = t.getSize(k('rail-spot')).width;
          expect(w, closeTo((360 - 16 - 12) / 3, 0.01));
          expect(t.getSize(k('lifted-cut')).width, closeTo(w, 0.01));
          expect(t.getSize(k('rail-day-1')).width, closeTo(w, 0.01));
          expect(t.getCenter(k('rail-day-1')).dx, closeTo(cellAt(t, 1).dx, 1));
          expect(t.getRect(k('rail-day-1')).right, lessThan(360 * 2 / 3 + 1), reason: 'the third cell is empty');
          await release(t, thumb);
        });

        testWidgets('3 days: the spot goes to the cell under the finger at once; the other days make room', (t) async {
          final p = await open(t, 3, height: height, ro: ro);
          final thumb = await liftTo(t, () => cellAt(t, 2));
          await frames(t, 4);
          expect(t.getCenter(k('rail-spot')).dx, closeTo(cellAt(t, 2).dx, 1));
          expect(t.getCenter(k('rail-day-2')).dx, closeTo(cellAt(t, 1).dx, 1), reason: 'd3 moved left of the spot');
          expect(t.getCenter(k('rail-day-1')).dx, closeTo(cellAt(t, 0).dx, 1));
          await frames(t, 20);
          expect(t.getCenter(k('rail-spot')).dx, closeTo(cellAt(t, 2).dx, 1), reason: 'no timer moves it on');
          await thumb.up();
          await frames(t);
          expect(order(p), ['d2', 'd3', 'd1']);
          expect(p.store.cardKey, 'd1');
        });

        testWidgets('a finger on the line does not flip the spot; railHold past it does (D622)', (t) async {
          await open(t, 3, height: height, ro: ro);
          final thumb = await liftTo(t, () => cellAt(t, 0));
          final x = colLine(t, 0);
          final h = holdX(t);
          final y = cellAt(t, 0).dy;
          double spotX() => t.getCenter(k('rail-spot')).dx;
          await thumb.moveTo(Offset(x + h - 2, y));
          await frames(t, 4);
          expect(spotX(), closeTo(cellAt(t, 0).dx, 1), reason: 'inside the dead zone: still place 0');
          await thumb.moveTo(Offset(x + h + 2, y));
          await frames(t, 4);
          expect(spotX(), closeTo(cellAt(t, 1).dx, 1), reason: 'past the dead zone: place 1');
          await thumb.moveTo(Offset(x - h + 2, y));
          await frames(t, 4);
          expect(spotX(), closeTo(cellAt(t, 1).dx, 1), reason: 'back inside the dead zone: stays');
          await thumb.moveTo(Offset(x - h - 2, y));
          await frames(t, 4);
          expect(spotX(), closeTo(cellAt(t, 0).dx, 1));
          await thumb.up();
          await frames(t);
        });

        testWidgets('3 days: the grid never scrolls, not even at its bottom edge (D657)', (t) async {
          final p = await open(t, 3, height: height, ro: ro);
          final thumb = await liftTo(t, () => cellAt(t, 1));
          await thumb.moveTo(Offset(gridRect(t).center.dx, gridRect(t).bottom - 5));
          await run(t, 1000);
          expect(scrolled(t), 0);
          expect(maxScroll(t, 3), 0);
          await thumb.moveTo(Offset(gridRect(t).center.dx, gridRect(t).top + 5));
          await run(t, 1000);
          expect(scrolled(t), 0);
          await release(t, thumb);
          expect(order(p), ['d2', 'd1', 'd3'], reason: 'the finger stayed in column 1');
        });

        testWidgets('a drop at each end: first place and last place', (t) async {
          final p = await open(t, 3, height: height, ro: ro);
          var thumb = await liftTo(t, () => cellAt(t, 2));
          await thumb.up();
          await frames(t);
          expect(order(p), ['d2', 'd3', 'd1']);
          expect(p.store.cardKey, 'd1');
          // d1 is now last: lift it again and drop it first.
          thumb = await liftTo(t, () => cellAt(t, 0));
          await thumb.up();
          await frames(t);
          expect(order(p), ['d1', 'd2', 'd3']);
        });

        testWidgets('a drop above the grid changes nothing', (t) async {
          final p = await open(t, 3, height: height, ro: ro);
          final thumb = await liftTo(t, () => cellAt(t, 2));
          await frames(t, 3);
          await thumb.moveTo(Offset(gridRect(t).center.dx, gridRect(t).top - 61));
          await frames(t, 3);
          expect(t.getCenter(k('rail-spot')).dx, closeTo(cellAt(t, 0).dx, 1), reason: 'out of the zone (61 dp over the grid): the own place');
          await thumb.up();
          await frames(t);
          expect(order(p), ['d1', 'd2', 'd3']);
        });

        testWidgets('1 day: the grid shows only its spot; a drop in the grid changes nothing; the trash works (D529)', (t) async {
          final p = await open(t, 1, height: height, ro: ro);
          var thumb = await liftTo(t, () => cellAt(t, 0));
          expect(k('lift-float'), findsOneWidget);
          expect(k('day-rail'), findsOneWidget);
          expect(k('rail-spot'), findsOneWidget);
          expect(find.byWidgetPredicate((w) => w.key is ValueKey && '${(w.key as ValueKey).value}'.startsWith('rail-day-')), findsNothing);
          expect(t.getSize(k('rail-spot')).width, closeTo(railCellWidth(360), 0.01));
          expect(t.getSize(k('rail-spot')).height, railCellHeight);
          await thumb.moveTo(cellAt(t, 0, dx: 60, dy: 60));
          await frames(t, 3);
          expect((t.getTopLeft(k('rail-spot')) - (gridRect(t).topLeft + railCell(0, 360))).distance, lessThan(0.01), reason: 'the only place');
          await thumb.up();
          await frames(t);
          expect(order(p), ['d1']);
          expect(k('lift-float'), findsNothing);
          // The trash.
          final from = t.getCenter(k('day-edit'));
          thumb = await longPress(t, k('day-edit'));
          await dragTo(t, thumb, t.getCenter(k('lift-trash-place')), from: from);
          await release(t, thumb);
          expect(k('day-remove-confirm'), findsOneWidget);
        });
      });
    }
  }
}
