// Aiming in the Day rail (D622, D623, D624): the days under a still finger
// stay still, the rail steps only on a push to the screen edge, a finger that
// drifts a little above the rail keeps its spot, and the drop lands where the
// finger is. Expected values come from the owner's words (OPPO, build 4015),
// not from the code.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/plan.dart';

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

/// Where each rail day is going to stand (its AnimatedPositioned left).
Map<int, double> lefts(WidgetTester t, int n) => {
      for (var i = 0; i < n; i++)
        if (find.byKey(ValueKey('rail-day-$i')).evaluate().isNotEmpty) i: t.widget<AnimatedPositioned>(k('rail-day-$i')).left!,
    };

/// A point on the rail's middle line at [frac] of its width.
Offset across(WidgetTester t, double frac) {
  final rail = t.getRect(k('day-rail'));
  return Offset(rail.left + rail.width * frac, rail.center.dy);
}

Future<TestGesture> liftTo(WidgetTester t, Offset Function() to) async {
  final from = t.getCenter(k('day-edit'));
  final thumb = await longPress(t, k('day-edit'));
  await dragTo(t, thumb, to(), from: from);
  return thumb;
}

void main() {
  flowSetUp();

  for (final n in [5, 7, 9]) {
    testWidgets('$n days: a finger that rests on a day keeps the days still (D622)', (t) async {
      await open(t, n);
      // Over the last third of the rail, on a day, away from the screen edge.
      final thumb = await liftTo(t, () => across(t, 0.72));
      await t.pump(const Duration(milliseconds: 200));
      final before = lefts(t, n);
      final spotBefore = t.getRect(k('rail-spot'));
      await t.pump(const Duration(milliseconds: 2500));
      expect(lefts(t, n), before, reason: 'no day moves under a still finger');
      expect(t.getRect(k('rail-spot')), spotBefore);
      await release(t, thumb);
    });

    testWidgets('$n days: a finger that drifts 40 dp above the rail keeps its spot (D622)', (t) async {
      final p = await open(t, n);
      final thumb = await liftTo(t, () => across(t, 0.5));
      await t.pump(const Duration(milliseconds: 200));
      final aimed = lefts(t, n);
      final rail = t.getRect(k('day-rail'));
      await thumb.moveTo(Offset(rail.center.dx, rail.top - 40));
      await t.pump(const Duration(milliseconds: 300));
      expect(lefts(t, n), aimed, reason: 'the days do not snap back');
      await release(t, thumb);
      expect(order(p).first, isNot('d1'), reason: 'the drop goes to the aimed place');
    });

    testWidgets('$n days: a small wobble at the drop keeps the aimed place (D622)', (t) async {
      final p = await open(t, n);
      final thumb = await liftTo(t, () => across(t, 0.5));
      final at = across(t, 0.5);
      await t.pump(const Duration(milliseconds: 200));
      final aimed = lefts(t, n);
      for (final dx in [14.0, -14.0, 10.0]) {
        await thumb.moveTo(at + Offset(dx, 0));
        await t.pump(const Duration(milliseconds: 30));
      }
      expect(lefts(t, n), aimed);
      await release(t, thumb);
      expect(order(p).indexOf('d1'), 1, reason: 'the middle slot, one after the first place');
    });
  }

  testWidgets('7 days: a push to the right screen edge steps the window, one place each 450 ms (D622)', (t) async {
    final p = await open(t, 7);
    final thumb = await liftTo(t, () => across(t, 0.5));
    final rail = t.getRect(k('day-rail'));
    await thumb.moveTo(Offset(rail.right - 10, rail.center.dy));
    await t.pump(const Duration(milliseconds: 300));
    final first = lefts(t, 7);
    expect(first[1], isNotNull, reason: 'no step before one full period');
    await t.pump(const Duration(milliseconds: 200));
    expect(lefts(t, 7), isNot(first), reason: 'a step after 450 ms');
    await t.pump(const Duration(milliseconds: 2000));
    await release(t, thumb);
    expect(order(p).last, 'd1', reason: 'held at the edge, the day goes to the last place');
  });

  testWidgets('7 days: a push to the left edge with the first place in view does nothing (D622)', (t) async {
    final p = await open(t, 7);
    final thumb = await liftTo(t, () => across(t, 0.5));
    final rail = t.getRect(k('day-rail'));
    await thumb.moveTo(Offset(rail.left + 10, rail.center.dy));
    await t.pump(const Duration(milliseconds: 1500));
    await release(t, thumb);
    expect(order(p), ['d1', 'd2', 'd3', 'd4', 'd5', 'd6', 'd7']);
  });

  for (final n in [2, 3, 5, 9]) {
    testWidgets('$n days: the rail shows ${n < 3 ? n : 3} slots that fill it; the held day is one slot wide (D623)', (t) async {
      await open(t, n);
      final thumb = await longPress(t, k('day-edit'));
      final slots = n < 3 ? n : 3;
      final w = (360 - 16 - 6 * (slots - 1)) / slots;
      expect(t.getSize(k('rail-spot')).width, closeTo(w, 0.01));
      expect(t.getSize(k('lifted-cut')).width, closeTo(w, 0.01));
      final shown = lefts(t, n).values.where((x) => x >= 0 && x < 352).length;
      expect(shown, slots - 1, reason: 'the spot and ${slots - 1} days show');
      await release(t, thumb);
    });
  }

  for (final (n, day, slot) in [(7, 1, 0), (7, 4, 1), (6, 6, 2), (6, 5, 1), (5, 3, 1), (5, 5, 2), (3, 2, 1), (3, 3, 2)]) {
    testWidgets('$n days: day $day lifted, its spot is in slot $slot (D624)', (t) async {
      await open(t, n);
      if (day > 1) {
        await tapKey(t, 'day-sq-d$day');
      }
      final thumb = await longPress(t, k('day-edit'));
      final rail = t.getRect(k('day-rail'));
      final w = (360 - 16 - 12) / 3;
      expect(t.getRect(k('rail-spot')).left - rail.left, closeTo(8 + slot * (w + 6), 1));
      await release(t, thumb);
    });
  }
}
