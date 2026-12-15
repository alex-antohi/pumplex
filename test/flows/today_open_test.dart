// Today's open set stays open (D525): when the pages slide back to today's,
// the incoming page already shows its open row, and it does not open again
// when the swipe settles.

import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/plan.dart';

import 'support.dart';

Plan fiveDays() => Plan([
      const PlanDay(id: 'd1', kind: 'push', exercises: [squat, bench]),
      const PlanDay(id: 'd2', kind: 'pull', exercises: [row, curl]),
      const PlanDay(id: 'd3', kind: 'legs', exercises: [deadlift]),
    ]);

void main() {
  flowSetUp();

  testWidgets('swiping back to today: the incoming page shows its open row, and it stays still when settled (D525)', (t) async {
    final p = await phone(t, plan: fiveDays());
    pastWorkout(p, {row: 1}, day: 'd2');
    await p.open();
    expect(p.store.cardKey, 'd3');
    expect(k('open-set'), findsOneWidget);

    await t.drag(k('day-swipe'), const Offset(300, 0)); // to d2, greyed
    await frames(t);
    expect(p.store.cardKey, 'd2');
    expect(k('open-set'), findsNothing);

    // Back to today, a finger down: stop part of the way.
    final g = await t.startGesture(t.getCenter(k('day-swipe')));
    await g.moveBy(const Offset(-120, 0));
    await t.pump();
    await g.moveBy(const Offset(-60, 0));
    await t.pump(const Duration(milliseconds: 16));
    expect(k('open-set'), findsOneWidget, reason: 'today slides in with its open row');
    await g.moveBy(const Offset(-200, 0));
    await g.up();
    for (var i = 0; i < 3; i++) {
      await t.pump(const Duration(milliseconds: 16));
    }
    final mid = t.getSize(k('open-set')).height;
    await frames(t);
    expect(p.store.cardKey, 'd3');
    expect(k('open-set'), findsOneWidget);
    expect(t.getSize(k('open-set')).height, mid, reason: 'no open animation after the swipe');
  });
}
