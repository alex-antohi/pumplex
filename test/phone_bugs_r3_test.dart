// Round 3 of the OPPO test (BUGS-phone.md): the day rows never cut the
// exercises of the list (R3-1), and the words of the question buttons (R3-2).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/plan.dart';

import 'flows/support.dart';

Plan fiveDays() => Plan([
      for (var i = 1; i <= 5; i++) PlanDay(id: 'd$i', kind: 'full', exercises: const [squat, bench]),
    ]);

/// The OPPO CPH2781: 360 x 791 dp.
void oppo(WidgetTester t, {double height = 2372}) {
  t.view.physicalSize = Size(1080, height);
  t.view.devicePixelRatio = 3;
}

/// The part of the list that shows.
Rect listView(WidgetTester t) => t.getRect(k('exercise-list'));

/// [f] lies whole in the list after a scroll to it.
Future<void> expectWhole(WidgetTester t, Finder f, String what) async {
  await t.ensureVisible(f);
  await frames(t, 2);
  final view = listView(t), r = t.getRect(f);
  expect(r.top, greaterThanOrEqualTo(view.top - 0.5), reason: '$what $r is cut by $view');
  expect(r.bottom, lessThanOrEqualTo(view.bottom + 0.5), reason: '$what $r is cut by $view');
}

/// The open row is all in view at once; every row of every exercise scrolls
/// into view whole.
Future<void> expectWholeRows(WidgetTester t) async {
  expect(t.getRect(k('set-last')).bottom, lessThanOrEqualTo(listView(t).bottom + 0.5), reason: 'the open row is all in view');
  expect(t.getRect(k('open-set')).top, greaterThanOrEqualTo(listView(t).top - 0.5), reason: 'the open row is all in view');
  for (final id in [squat, bench]) {
    for (var i = 0; i < 6; i++) {
      final row = inSection(id, 'set-row-$i');
      if (row.evaluate().isEmpty) continue;
      await expectWhole(t, row, '$id set-row-$i');
    }
    if (inSection(id, 'set-more').evaluate().isNotEmpty) await expectWhole(t, inSection(id, 'set-more'), '$id set-more');
  }
}

/// The words of question button [key] sit in its middle.
void expectCentred(WidgetTester t, String key) {
  final button = t.getRect(k(key));
  final words = t.getRect(find.descendant(of: k(key), matching: find.byType(RichText)).first);
  expect(words.center.dx, closeTo(button.center.dx, 4), reason: key);
}

void main() {
  flowSetUp();

  group('R3-2: the words of the question buttons are centred', () {
    testWidgets('REMOVE DAY', (t) async {
      final p = await phone(t, plan: fiveDays());
      await p.open();
      await tapKey(t, 'day-edit');
      await tapKey(t, 'day-remove');
      expectCentred(t, 'day-remove-cancel');
      expectCentred(t, 'day-remove-confirm');
    });

    testWidgets('REMOVE an exercise', (t) async {
      final p = await phone(t, plan: fiveDays());
      await p.open();
      await tapOn(t, inOpen('today-edit'));
      await tapKey(t, 'edit-remove');
      expectCentred(t, 'today-remove-cancel');
      expectCentred(t, 'today-remove-confirm');
    });
  });

  group('R3-1: the day rows never cut the exercises', () {
    for (final ro in [false, true]) {
      testWidgets('${ro ? 'RO at 1.6' : 'EN'}: only whole rows', (t) async {
        if (ro) bigRomanian(t);
        final p = await phone(t, plan: fiveDays());
        oppo(t);
        await p.open();
        await expectWholeRows(t);
        // The open row on the last planned set: ONE MORE SET too (D447).
        p.store.addSet(squat);
        p.store.addSet(squat);
        await frames(t);
        expect(inSection(squat, 'set-more'), findsOneWidget);
        await expectWholeRows(t);
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('813 dp high: the open row and every other row show whole', (t) async {
      final p = await phone(t, plan: fiveDays());
      oppo(t, height: 2440);
      await p.open();
      await expectWholeRows(t);
    });

    testWidgets('a tall phone: the first exercise shows whole, the rows follow the list', (t) async {
      final p = await phone(t, plan: fiveDays());
      oppo(t, height: 2700);
      await p.open();
      expect(t.getRect(section(squat)).bottom, lessThanOrEqualTo(listView(t).bottom + 0.5), reason: 'all of the squat shows');
      expect(k('day-row-new'), findsOneWidget);
      expect(k('day-row-d2'), findsOneWidget);
      await expectWholeRows(t);
    });

    testWidgets('every day row scrolls into view whole', (t) async {
      final p = await phone(t, plan: fiveDays());
      oppo(t, height: 2700);
      await p.open();
      for (var i = 2; i <= 5; i++) {
        await expectWhole(t, k('day-row-d$i'), 'day-row-d$i');
      }
      await expectWhole(t, k('day-row-new'), 'day-row-new');
    });
  });
}
