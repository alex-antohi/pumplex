// Round 3 of the OPPO test (BUGS-phone.md): the day rows and the exercise
// card (R3-1), and the words of the question buttons (R3-2).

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

/// The part of the card's set rows that shows.
Rect ladderView(WidgetTester t) => t.getRect(find.descendant(of: k('set-rows'), matching: find.byType(SingleChildScrollView)).first);

/// No row of the card is cut: each one is all in view, or all out of it.
void expectWholeRows(WidgetTester t) {
  final view = ladderView(t);
  for (final key in [for (var i = 0; i < 6; i++) 'set-row-$i', 'set-more']) {
    if (k(key).evaluate().isEmpty || key == 'set-row-0' && t.getSize(k(key)).width <= 44) continue;
    final r = t.getRect(k(key));
    final out = r.top >= view.bottom - 0.5 || r.bottom <= view.top + 0.5;
    final inside = r.top >= view.top - 0.5 && r.bottom <= view.bottom + 0.5;
    expect(out || inside, isTrue, reason: '$key $r is cut by the view $view');
  }
  expect(t.getRect(k('set-history')).bottom, lessThanOrEqualTo(view.bottom + 0.5), reason: 'the open row is all in view');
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
      await tapKey(t, 'today-edit');
      await tapKey(t, 'edit-remove');
      expectCentred(t, 'today-remove-cancel');
      expectCentred(t, 'today-remove-confirm');
    });
  });

  group('R3-1: the day rows never cut the exercise card', () {
    for (final ro in [false, true]) {
      testWidgets('${ro ? 'RO at 1.6' : 'EN'}: only whole rows', (t) async {
        if (ro) bigRomanian(t);
        final p = await phone(t, plan: fiveDays());
        oppo(t);
        await p.open();
        expectWholeRows(t);
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('a little more room than the open row: no strip of the next row', (t) async {
      final p = await phone(t, plan: fiveDays());
      oppo(t, height: 2440);
      await p.open();
      expectWholeRows(t);
    });

    testWidgets('the card gets its full height first; the rows take what is left', (t) async {
      final p = await phone(t, plan: fiveDays());
      oppo(t, height: 2700); // room for the card and two lines of rows
      await p.open();
      expectWholeRows(t);
      expect(t.getRect(k('set-more')).bottom, lessThanOrEqualTo(ladderView(t).bottom + 0.5), reason: 'all of the card shows');
      expect(k('day-row-new'), findsOneWidget);
      expect(k('day-row-d2'), findsOneWidget);
    });

    testWidgets('the rows area shows whole rows too', (t) async {
      final p = await phone(t, plan: fiveDays());
      oppo(t, height: 2700);
      await p.open();
      final scroll = find.ancestor(of: k('day-row-d2'), matching: find.byType(Scrollable)).first;
      final view = t.getRect(scroll);
      for (var i = 2; i <= 5; i++) {
        if (k('day-row-d$i').evaluate().isEmpty) continue;
        final r = t.getRect(k('day-row-d$i'));
        expect(r.top >= view.bottom - 0.5 || r.bottom <= view.bottom + 0.5, isTrue, reason: 'day-row-d$i $r is cut by $view');
      }
    });
  });
}
