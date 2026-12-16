// Aiming in the Day grid (D622, D655, D656, D657): the days under a still
// finger stay still, the grid scrolls only at its top and bottom edge, a
// finger that drifts a little above the grid keeps its spot, the dead zone
// holds on both axes, and the drop lands where the finger is. Expected values
// come from the owner's words (OPPO, build 4015) and the rules, not from the
// code.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/plan.dart';
import 'package:gym_app/views/lift.dart' show railHome, railRowStep;

import 'rail_grid.dart';
import 'support.dart';

Plan days(int n) => Plan([
      for (var i = 1; i <= n; i++)
        PlanDay(id: 'd$i', kind: const ['push', 'pull', 'legs'][i % 3], exercises: [[squat, bench, row, curl, deadlift][(i - 1) % 5]]),
    ]);

Future<Phone> open(WidgetTester t, int n) async {
  final p = await phone(t, plan: days(n));
  t.view.physicalSize = const Size(1080, 791 * 3);
  t.view.padding = const FakeViewPadding(top: 108, bottom: 72);
  t.view.viewPadding = const FakeViewPadding(top: 108, bottom: 72);
  await p.open();
  return p;
}

List<String> order(Phone p) => [for (final d in p.store.plan!.days) d.id];

/// Where each grid day stands (the top-left of its cell).
Map<int, Offset> corners(WidgetTester t, int n) => {
      for (var i = 0; i < n; i++)
        if (find.byKey(ValueKey('rail-day-$i')).evaluate().isNotEmpty) i: t.getTopLeft(k('rail-day-$i')),
    };

/// Lifts the open day and walks the finger to [to] (through the grid).
Future<TestGesture> liftTo(WidgetTester t, Offset Function() to) async {
  final from = t.getCenter(k('day-edit'));
  final thumb = await longPress(t, k('day-edit'));
  await dragTo(t, thumb, to(), from: from);
  return thumb;
}

Future<void> openDay(WidgetTester t, Phone p, String id) async {
  p.store.openCard(id);
  await frames(t);
}

void main() {
  flowSetUp();

  for (final n in [5, 7, 12]) {
    testWidgets('$n days: a finger that rests on a day keeps the days still (D622)', (t) async {
      await open(t, n);
      final thumb = await liftTo(t, () => cellAt(t, 4));
      await t.pump(const Duration(milliseconds: 200));
      final before = corners(t, n);
      final spotBefore = t.getRect(k('rail-spot'));
      final scroll = scrolled(t);
      await t.pump(const Duration(milliseconds: 2500));
      expect(corners(t, n), before, reason: 'no day moves under a still finger');
      expect(t.getRect(k('rail-spot')), spotBefore);
      expect(scrolled(t), scroll);
      await release(t, thumb);
    });

    testWidgets('$n days: a finger that drifts 40 dp above the grid keeps its spot (D622, D655)', (t) async {
      final p = await open(t, n);
      // Place 1 (row 0, the middle column), then up and out of the grid.
      final thumb = await liftTo(t, () => cellAt(t, 1));
      await t.pump(const Duration(milliseconds: 200));
      final aimed = corners(t, n);
      final grid = gridRect(t);
      await thumb.moveTo(Offset(grid.center.dx, grid.top - 40));
      await t.pump(const Duration(milliseconds: 300));
      expect(corners(t, n), aimed, reason: 'the days do not snap back');
      await release(t, thumb);
      expect(order(p).indexOf('d1'), 1, reason: 'the drop goes to the aimed place');
    });

    testWidgets('$n days: a small wobble at the drop keeps the aimed place (D622)', (t) async {
      final p = await open(t, n);
      final thumb = await liftTo(t, () => cellAt(t, 4));
      final at = cellAt(t, 4);
      await t.pump(const Duration(milliseconds: 200));
      final aimed = corners(t, n);
      for (final d in [const Offset(14, 0), const Offset(-14, 10), const Offset(10, -14), const Offset(0, 14)]) {
        await thumb.moveTo(at + d);
        await t.pump(const Duration(milliseconds: 30));
      }
      expect(corners(t, n), aimed);
      await release(t, thumb);
      expect(order(p).indexOf('d1'), 4, reason: 'row 1, middle column: place 4');
    });
  }

  // The drop lands where the finger aims, in another row and column (D655).
  for (final (n, place) in [(7, 1), (7, 3), (7, 5), (7, 4), (5, 2), (12, 5), (12, 2)]) {
    testWidgets('$n days: the finger on place $place (row ${place ~/ 3}, column ${place % 3}) drops the day there (D655)', (t) async {
      final p = await open(t, n);
      final thumb = await liftTo(t, () => cellAt(t, place));
      await frames(t, 4);
      expect(spotPlace(t, n), place);
      await release(t, thumb);
      final expected = [for (var i = 2; i <= n; i++) 'd$i']..insert(place, 'd1');
      expect(order(p), expected);
    });
  }

  testWidgets('5 days: a finger on an empty cell past the last day aims at the last day (D655)', (t) async {
    final p = await open(t, 5);
    // Place 5 (row 1, column 2) holds no day.
    final thumb = await liftTo(t, () => cellAt(t, 5));
    await frames(t, 4);
    expect(spotPlace(t, 5), 4);
    await release(t, thumb);
    expect(order(p), ['d2', 'd3', 'd4', 'd5', 'd1']);
  });

  testWidgets('7 days: the day lifted from the middle moves to another row and back up (D655)', (t) async {
    final p = await open(t, 7);
    await openDay(t, p, 'd5');
    final thumb = await longPress(t, k('day-edit'));
    await frames(t);
    expect(spotPlace(t, 7), 4, reason: 'the own place: row 1, column 1');
    await thumb.moveTo(cellAt(t, 2));
    await frames(t, 4);
    expect(spotPlace(t, 7), 2);
    await release(t, thumb);
    expect(order(p), ['d1', 'd2', 'd5', 'd3', 'd4', 'd6', 'd7']);
  });

  // The dead zone on each axis (D622): a finger on the line between two
  // cells does not flip the spot; railHold (a fifth of the cell, 12 dp at
  // least) past it does; back, the same distance the other way.
  testWidgets('7 days: a finger on the line between two columns does not flip the spot; past the dead zone it does (D622)', (t) async {
    await open(t, 7);
    final thumb = await liftTo(t, () => cellAt(t, 0));
    final x = colLine(t, 0), h = holdX(t), y = cellAt(t, 0).dy;
    await thumb.moveTo(Offset(x, y));
    await frames(t, 4);
    expect(spotPlace(t, 7), 0, reason: 'on the line: still place 0');
    await thumb.moveTo(Offset(x + h - 2, y));
    await frames(t, 4);
    expect(spotPlace(t, 7), 0, reason: 'inside the dead zone');
    await thumb.moveTo(Offset(x + h + 2, y));
    await frames(t, 4);
    expect(spotPlace(t, 7), 1, reason: 'past the dead zone: place 1');
    await thumb.moveTo(Offset(x - h + 2, y));
    await frames(t, 4);
    expect(spotPlace(t, 7), 1, reason: 'back inside the dead zone: stays');
    await thumb.moveTo(Offset(x - h - 2, y));
    await frames(t, 4);
    expect(spotPlace(t, 7), 0);
    await thumb.up();
    await frames(t);
  });

  testWidgets('7 days: a finger on the line between two rows does not flip the spot; past the dead zone it does (D622)', (t) async {
    await open(t, 7);
    final thumb = await liftTo(t, () => cellAt(t, 0));
    final y = rowLine(t, 0), h = holdY(), x = cellAt(t, 0).dx;
    await thumb.moveTo(Offset(x, y));
    await frames(t, 4);
    expect(spotPlace(t, 7), 0, reason: 'on the line: still row 0');
    await thumb.moveTo(Offset(x, y + h - 2));
    await frames(t, 4);
    expect(spotPlace(t, 7), 0, reason: 'inside the dead zone');
    await thumb.moveTo(Offset(x, y + h + 2));
    await frames(t, 4);
    expect(spotPlace(t, 7), 3, reason: 'past the dead zone: row 1, column 0');
    await thumb.moveTo(Offset(x, y - h + 2));
    await frames(t, 4);
    expect(spotPlace(t, 7), 3, reason: 'back inside the dead zone: stays');
    await thumb.moveTo(Offset(x, y - h - 2));
    await frames(t, 4);
    expect(spotPlace(t, 7), 0);
    await thumb.up();
    await frames(t);
  });

  testWidgets('7 days: at the crossing of two lines both dead zones hold; past both the spot goes diagonally (D622)', (t) async {
    await open(t, 7);
    final thumb = await liftTo(t, () => cellAt(t, 0));
    final x = colLine(t, 0), y = rowLine(t, 0), hx = holdX(t), hy = holdY();
    await thumb.moveTo(Offset(x + hx - 2, y + hy - 2));
    await frames(t, 4);
    expect(spotPlace(t, 7), 0);
    await thumb.moveTo(Offset(x + hx + 2, y + hy - 2));
    await frames(t, 4);
    expect(spotPlace(t, 7), 1, reason: 'only the column is past its line');
    await thumb.moveTo(Offset(x + hx + 2, y + hy + 2));
    await frames(t, 4);
    expect(spotPlace(t, 7), 4, reason: 'row 1, column 1');
    await thumb.up();
    await frames(t);
  });

  testWidgets('12 days: the dead zone holds after the grid scrolled; the days under a still finger never move (D622, D657)', (t) async {
    await open(t, 12);
    final thumb = await longPress(t, k('day-edit'));
    await thumb.moveTo(gridRect(t).center);
    await frames(t, 3);
    await thumb.moveTo(Offset(gridRect(t).center.dx, gridRect(t).bottom - 10));
    await run(t, 400);
    await thumb.moveTo(gridRect(t).center);
    await frames(t, 4);
    final stood = scrolled(t);
    expect(stood, greaterThan(0));
    final spot = spotPlace(t, 12);
    final at = corners(t, 12);
    await run(t, 2000);
    expect(scrolled(t), stood);
    expect(spotPlace(t, 12), spot);
    expect(corners(t, 12), at);
    await release(t, thumb);
  });

  testWidgets('7 days: a finger at the left or right screen edge scrolls nothing and aims at the cell there (D657)', (t) async {
    final p = await open(t, 7);
    Rect grid() => gridRect(t);
    final thumb = await liftTo(t, () => Offset(grid().left + 3, cellAt(t, 3).dy));
    await run(t, 1000);
    expect(scrolled(t), 0, reason: 'no sideways scroll, and the edge is not the grid top or bottom');
    expect(spotPlace(t, 7), 3);
    await thumb.moveTo(Offset(grid().right - 3, cellAt(t, 3).dy));
    await run(t, 1000);
    expect(scrolled(t), 0);
    expect(spotPlace(t, 7), 5);
    await release(t, thumb);
    expect(order(p).indexOf('d1'), 5);
  });

  testWidgets('12 days: a finger held at the bottom edge takes the day to the last row (D657)', (t) async {
    final p = await open(t, 12);
    final thumb = await liftTo(t, () => cellAt(t, 4));
    final bottom = Offset(gridRect(t).left + 10, gridRect(t).bottom - 10);
    final first = corners(t, 12);
    await thumb.moveTo(bottom);
    await run(t, 240);
    expect(corners(t, 12), isNot(first), reason: 'the spot moves on as the grid scrolls');
    await run(t, 2500);
    expect(scrolled(t), closeTo(maxScroll(t, 12), 0.01));
    await release(t, thumb);
    // Column 0 of the last row: place 9.
    expect(order(p).indexOf('d1'), 9);
  });

  testWidgets('12 days: a push to the top edge with the first row in view does nothing (D657)', (t) async {
    final p = await open(t, 12);
    final thumb = await liftTo(t, () => cellAt(t, 4));
    await thumb.moveTo(Offset(gridRect(t).center.dx, gridRect(t).top + 10));
    await t.pump(const Duration(milliseconds: 1500));
    expect(scrolled(t), 0);
    await release(t, thumb);
    expect(order(p).indexOf('d1'), 1, reason: 'row 0, the middle column');
  });

  for (final n in [1, 2, 3, 5, 9]) {
    testWidgets('$n days: the cells are always a third of the width; the held day is one cell (D655)', (t) async {
      await open(t, n);
      final thumb = await longPress(t, k('day-edit'));
      await frames(t);
      final w = (360 - 16 - 12) / 3;
      expect(t.getSize(k('rail-spot')).width, closeTo(w, 0.01));
      expect(t.getSize(k('rail-spot')).height, closeTo(140, 0.01));
      expect(t.getSize(k('lifted-cut')).width, closeTo(w, 0.01));
      final built = corners(t, n);
      expect(built.length, n - 1, reason: 'the spot and the other days show (up to the rows in view)');
      for (final e in built.entries) {
        expect(t.getSize(k('rail-day-${e.key}')).width, closeTo(w, 0.01));
      }
      await release(t, thumb);
    });
  }

  // The own place at the lift (D656): the spot stands where the day was, and
  // the grid is scrolled the least that shows its row whole.
  for (final (n, day) in [(7, 1), (7, 4), (6, 6), (6, 5), (5, 3), (5, 5), (3, 2), (3, 3), (12, 10), (12, 12), (9, 7)]) {
    testWidgets('$n days: day $day lifted, its spot is its own place, row ${(day - 1) ~/ 3}, column ${(day - 1) % 3}, in view (D656)', (t) async {
      final p = await open(t, n);
      await openDay(t, p, 'd$day');
      final thumb = await longPress(t, k('day-edit'));
      await frames(t);
      final grid = gridRect(t);
      expect(scrolled(t), closeTo(railHome(day - 1, n, grid.height), 0.01));
      expect((t.getTopLeft(k('rail-spot')) - cellTopLeft(t, day - 1)).distance, lessThan(0.01));
      final spot = t.getRect(k('rail-spot'));
      expect(spot.top, greaterThanOrEqualTo(grid.top - 0.01), reason: 'the own row is whole in view');
      expect(spot.bottom, lessThanOrEqualTo(grid.bottom + 0.01));
      expect(spotPlace(t, n), day - 1);
      await release(t, thumb);
      expect(order(p), [for (var i = 1; i <= n; i++) 'd$i'], reason: 'a drop on the own place changes nothing');
    });
  }

  // The grid scrolls like the card list at its edges (D657): by pixels,
  // faster nearer the edge, and it stops when the finger leaves the edge.
  testWidgets('12 days: at the bottom edge the grid scrolls by pixels at once, not in steps (D657)', (t) async {
    await open(t, 12);
    final thumb = await liftTo(t, () => cellAt(t, 4));
    await t.pump(const Duration(milliseconds: 200));
    final y0 = scrolled(t);
    await thumb.moveTo(Offset(gridRect(t).right - 10, gridRect(t).bottom - 10));
    final ys = <double>[];
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 16));
      ys.add(scrolled(t));
    }
    expect(ys.last - y0, greaterThan(20), reason: 'moving within 100 ms');
    for (var i = 1; i < ys.length; i++) {
      final d = ys[i] - ys[i - 1];
      expect(d, greaterThan(0), reason: 'it moves each frame');
      expect(d, lessThan(railRowStep / 4), reason: 'by pixels, not a jump of a row');
    }
    await release(t, thumb);
  });

  testWidgets('12 days: the grid scrolls faster nearer the edge (D657)', (t) async {
    Future<double> moved(double fromEdge) async {
      final thumb = await liftTo(t, () => cellAt(t, 4));
      await t.pump(const Duration(milliseconds: 200));
      final y0 = scrolled(t);
      await thumb.moveTo(Offset(gridRect(t).center.dx, gridRect(t).bottom - fromEdge));
      for (var i = 0; i < 5; i++) {
        await t.pump(const Duration(milliseconds: 16));
      }
      final d = scrolled(t) - y0;
      await thumb.moveTo(t.getCenter(k('day-edit')));
      await release(t, thumb);
      await t.pump(const Duration(milliseconds: 600));
      return d;
    }

    await open(t, 12);
    final slow = await moved(45);
    final fast = await moved(5);
    expect(slow, greaterThan(0));
    expect(fast, greaterThan(slow * 1.5));
  });

  testWidgets('12 days: off the edge the grid stops and the days under the finger stay still (D657, D622)', (t) async {
    final p = await open(t, 12);
    final thumb = await liftTo(t, () => cellAt(t, 4));
    await t.pump(const Duration(milliseconds: 200));
    await thumb.moveTo(Offset(gridRect(t).center.dx, gridRect(t).bottom - 10));
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 16));
    }
    await thumb.moveTo(gridRect(t).center);
    await t.pump(const Duration(milliseconds: 100));
    await t.pump(const Duration(milliseconds: 300));
    final at = corners(t, 12);
    final scroll = scrolled(t);
    await t.pump(const Duration(milliseconds: 1500));
    expect(corners(t, 12), at);
    expect(scrolled(t), scroll);
    // The drop goes to the place under the finger.
    final spot = t.getRect(k('rail-spot'));
    expect(spot.contains(gridRect(t).center), isTrue);
    await release(t, thumb);
    expect(order(p).indexOf('d1'), isNot(0));
  });

  testWidgets('12 days: a lift that starts at the top edge does not scroll until the finger has left that edge (D657)', (t) async {
    final p = await open(t, 12);
    await openDay(t, p, 'd12');
    final thumb = await longPress(t, k('day-edit'));
    await frames(t);
    final grid = gridRect(t);
    final scroll = scrolled(t);
    expect(scroll, greaterThan(0));
    await thumb.moveTo(Offset(grid.center.dx, grid.top + 15));
    await run(t, 160);
    expect(scrolled(t), scroll, reason: 'not armed yet');
    await release(t, thumb);
  });
}
