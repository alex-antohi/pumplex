// The direct Day rail with 5 plan days or fewer (day rail ticket 03; D529,
// D533): every day has a place, the spot is the place under the finger with
// 8 dp of hysteresis, no step timer runs. With 1 day only the spot shows and
// the trash works. Expected values come from the spec
// (docs/tickets/day-rail/SPEC.md), not from the code.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/plan.dart';
import 'package:gym_app/views/lift.dart' show railSlots;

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

/// The x of the line between place [i] and [i + 1] of a rail of [n] days.
double line(WidgetTester t, int n, int i) {
  final rail = t.getRect(k('day-rail'));
  final s = railSlots(n, rail.width);
  return rail.left + s.xs[i] + s.placeWidth + 3;
}

Offset placeAt(WidgetTester t, int n, int place, {double dx = 0}) {
  final rail = t.getRect(k('day-rail'));
  final s = railSlots(n, rail.width);
  return Offset(rail.left + s.xs[place] + s.placeWidth / 2 + dx, rail.center.dy);
}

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
        testWidgets('5 days: 5 places of 64 dp; the held day is one place wide and the spot is its own place (D533)', (t) async {
          await open(t, 5, height: height, ro: ro);
          final thumb = await longPress(t, k('day-edit'));
          expect(k('day-rail'), findsOneWidget);
          expect(k('lift-row'), findsNothing);
          expect(t.getSize(k('rail-spot')).width, closeTo(64, 0.01));
          expect(t.getCenter(k('rail-spot')).dx, closeTo(placeAt(t, 5, 0).dx, 1));
          expect(t.getSize(k('lifted-cut')).width, closeTo(64, 0.01));
          for (var i = 1; i < 5; i++) {
            expect(t.getCenter(k('rail-day-$i')).dx, closeTo(placeAt(t, 5, i).dx, 1), reason: 'd${i + 1} stays in its place');
            expect(t.getSize(k('rail-day-$i')).width, closeTo(64, 0.01));
          }
          await release(t, thumb);
        });

        testWidgets('2 days: the places widen to fill the rail (D529)', (t) async {
          await open(t, 2, height: height, ro: ro);
          final thumb = await longPress(t, k('day-edit'));
          final w = t.getSize(k('rail-spot')).width;
          expect(w, closeTo((360 - 16 - 6) / 2, 0.01));
          expect(t.getSize(k('lifted-cut')).width, closeTo(w, 0.01));
          expect(t.getCenter(k('rail-day-1')).dx, closeTo(placeAt(t, 2, 1).dx, 1));
          await release(t, thumb);
        });

        testWidgets('4 days: the spot goes to the place under the finger at once; the other days make room', (t) async {
          final p = await open(t, 4, height: height, ro: ro);
          final thumb = await liftTo(t, () => placeAt(t, 4, 2));
          await frames(t, 4);
          expect(t.getCenter(k('rail-spot')).dx, closeTo(placeAt(t, 4, 2).dx, 1));
          expect(t.getCenter(k('rail-day-2')).dx, closeTo(placeAt(t, 4, 1).dx, 1), reason: 'd3 moved left of the spot');
          expect(t.getCenter(k('rail-day-1')).dx, closeTo(placeAt(t, 4, 0).dx, 1));
          expect(t.getCenter(k('rail-day-3')).dx, closeTo(placeAt(t, 4, 3).dx, 1));
          await frames(t, 20);
          expect(t.getCenter(k('rail-spot')).dx, closeTo(placeAt(t, 4, 2).dx, 1), reason: 'no timer moves it on');
          await thumb.up();
          await frames(t);
          expect(order(p), ['d2', 'd3', 'd1', 'd4']);
          expect(p.store.cardKey, 'd1');
        });

        testWidgets('a finger on the line does not flip the spot; 8 dp past it does (D533)', (t) async {
          await open(t, 5, height: height, ro: ro);
          final thumb = await liftTo(t, () => placeAt(t, 5, 0));
          final x = line(t, 5, 0);
          final y = placeAt(t, 5, 0).dy;
          double spotX() => t.getCenter(k('rail-spot')).dx;
          await thumb.moveTo(Offset(x + 7, y));
          await frames(t, 4);
          expect(spotX(), closeTo(placeAt(t, 5, 0).dx, 1), reason: '7 dp past the line: still place 0');
          await thumb.moveTo(Offset(x + 9, y));
          await frames(t, 4);
          expect(spotX(), closeTo(placeAt(t, 5, 1).dx, 1), reason: '9 dp past the line: place 1');
          await thumb.moveTo(Offset(x - 7, y));
          await frames(t, 4);
          expect(spotX(), closeTo(placeAt(t, 5, 1).dx, 1), reason: 'back on the line: stays');
          await thumb.moveTo(Offset(x - 9, y));
          await frames(t, 4);
          expect(spotX(), closeTo(placeAt(t, 5, 0).dx, 1));
          await thumb.up();
          await frames(t);
        });

        testWidgets('a drop at each end: first place and last place', (t) async {
          final p = await open(t, 5, height: height, ro: ro);
          var thumb = await liftTo(t, () => placeAt(t, 5, 4));
          await thumb.up();
          await frames(t);
          expect(order(p), ['d2', 'd3', 'd4', 'd5', 'd1']);
          expect(p.store.cardKey, 'd1');
          // d1 is now last: lift it again and drop it first.
          thumb = await liftTo(t, () => placeAt(t, 5, 0));
          await thumb.up();
          await frames(t);
          expect(order(p), ['d1', 'd2', 'd3', 'd4', 'd5']);
        });

        testWidgets('a drop above the rail changes nothing', (t) async {
          final p = await open(t, 4, height: height, ro: ro);
          final thumb = await liftTo(t, () => placeAt(t, 4, 3));
          await frames(t, 3);
          await thumb.moveTo(t.getCenter(k('day-edit')) + const Offset(0, 20));
          await frames(t, 3);
          expect(t.getCenter(k('rail-spot')).dx, closeTo(placeAt(t, 4, 0).dx, 1), reason: 'out of the zone: the own place');
          await thumb.up();
          await frames(t);
          expect(order(p), ['d1', 'd2', 'd3', 'd4']);
        });

        testWidgets('1 day: the rail shows only its spot; a drop in the rail changes nothing; the trash works (D529)', (t) async {
          final p = await open(t, 1, height: height, ro: ro);
          var thumb = await liftTo(t, () => placeAt(t, 1, 0));
          expect(k('lift-float'), findsOneWidget);
          expect(k('day-rail'), findsOneWidget);
          expect(k('rail-spot'), findsOneWidget);
          expect(find.byWidgetPredicate((w) => w.key is ValueKey && '${(w.key as ValueKey).value}'.startsWith('rail-day-')), findsNothing);
          await thumb.moveTo(placeAt(t, 1, 0, dx: 60));
          await frames(t, 3);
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
