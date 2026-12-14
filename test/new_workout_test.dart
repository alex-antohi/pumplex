// + NEW WORKOUT and the rows under the card (D375, D388): the phone back on
// the chooser, and the card and rows on a 360 x 780 dp phone (the two bugs of
// the OPPO test, BUGS-phone.md 1 and 2).

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/plan.dart';

import 'flows/support.dart';

Plan twoDays() => Plan(threeDays().days.take(2).toList());

/// Every row of [keys] comes after the end of the day's list and scrolls into
/// view whole, over the bar (D441).
Future<void> expectRowsShown(WidgetTester t, List<String> keys) async {
  for (final key in keys) {
    expect(t.getRect(k(key)).top, greaterThanOrEqualTo(t.getRect(k('today-open-chalk')).bottom), reason: '$key under the list');
    await t.ensureVisible(k(key));
    await frames(t, 2);
    final view = t.getRect(k('exercise-list'));
    final r = t.getRect(k(key));
    expect(r.top, greaterThanOrEqualTo(view.top - 0.5), reason: '$key is whole');
    expect(r.bottom, lessThanOrEqualTo(view.bottom + 0.5), reason: '$key over the bar');
    expect(r.height, greaterThanOrEqualTo(34), reason: '$key is a tap target');
  }
}

void main() {
  flowSetUp();

  testWidgets('the phone back on PLAN DAY | JUST TODAY | BACK is BACK and keeps the app open (bug 1)', (t) async {
    var closed = 0;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemNavigator.pop') closed++;
      return null;
    });
    addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    final p = await phone(t, plan: threeDays());
    await p.open();
    await tapKey(t, 'day-row-new');
    expect(k('dialogue-plan-day'), findsOneWidget);
    await phoneBack(t);
    expect(closed, 0);
    expect(k('dialogue-plan-day'), findsNothing);
    expect(k('dialogue-done'), findsOneWidget);
    // With no chooser the phone back leaves the app, as before.
    await phoneBack(t);
    expect(closed, 1);
  });

  group('the exercises and the rows on 360 x 780 dp (bug 2)', () {
    testWidgets('two plan days and LAST TIME: the title has its room and every row shows', (t) async {
      final p = await phone(t, plan: twoDays());
      pastWorkout(p, {squat: 1}, day: 'd1');
      await p.open();
      expect(t.getRect(inOpen('exercise-title-area')).height, greaterThanOrEqualTo(30));
      await expectRowsShown(t, ['day-row-d1', 'day-row-last', 'day-row-new']);
    });

    testWidgets('an empty JUST TODAY card: every row shows under it', (t) async {
      final p = await phone(t, plan: twoDays());
      pastWorkout(p, {squat: 1}, day: 'd1');
      await p.open();
      await tapKey(t, 'day-row-new');
      await tapKey(t, 'dialogue-just-today');
      await phoneBack(t); // CHALK
      expect(k('today-open-chalk'), findsOneWidget);
      await expectRowsShown(t, ['day-row-d1', 'day-row-d2', 'day-row-last', 'day-row-new']);
    });

    testWidgets('three plan days: + NEW WORKOUT and LAST TIME are reached by a scroll', (t) async {
      final p = await phone(t, plan: threeDays());
      pastWorkout(p, {squat: 1}, day: 'd1');
      await p.open();
      expect(t.getRect(inOpen('exercise-title-area')).height, greaterThanOrEqualTo(30));
      await expectRowsShown(t, ['day-row-d3', 'day-row-last', 'day-row-new']);
    });
  });
}
