// Home changes of the train "a" ticket (D690-D693): no x/x beside the day
// name, a wide TODAY square, FINISH shown and greyed before the first set,
// and the cards that grow in.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/pumplex.dart' show BrutalButton;
import 'package:gym_app/views/grow_in.dart';

import 'support.dart';

Opacity _fade(WidgetTester t, Finder of) => t.widget<Opacity>(find.descendant(of: of, matching: find.byType(Opacity)).first);

void main() {
  flowSetUp();

  group('today square (D691)', () {
    testWidgets('today is a wider rectangle with the word TODAY; the others are squares', (t) async {
      await phone(t, plan: threeDays()).then((p) => p.open());
      final today = t.getSize(find.descendant(of: k('day-sq-d1'), matching: k('square-today')));
      final other = t.getSize(k('day-sq-d2'));
      expect(today.width, greaterThan(40));
      expect(other.width, lessThan(today.width));
      expect(find.descendant(of: k('day-sq-d1'), matching: find.text('TODAY')), findsWidgets);
      expect(find.descendant(of: k('day-sq-d2'), matching: find.text('TODAY')), findsNothing);
    });

    testWidgets('a tap on TODAY goes back to today; a tap on another square opens that day', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await tapKey(t, 'day-sq-d3');
      expect(p.store.cardKey, 'd3');
      await tapKey(t, 'day-sq-d2');
      expect(p.store.cardKey, 'd2');
      await tapKey(t, 'day-sq-d1');
      expect(p.store.cardKey, 'd1', reason: 'the TODAY square');
      expect(find.text('TODAY'), findsWidgets);
    });

    testWidgets('in a workout the day page is not shown: a tap on a square does nothing (D448, D457)', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await logSet(t);
      await tapKey(t, 'day-sq-d3');
      expect(p.store.cardKey, 'd1');
    });
  });

  group('FINISH before the first set (D692)', () {
    testWidgets('it shows greyed and takes no tap; after the first set it is the normal FINISH', (t) async {
      await phone(t, plan: threeDays()).then((p) => p.open());
      await t.ensureVisible(k('complete-quest'));
      final off = t.widget<BrutalButton>(k('complete-quest'));
      expect(off.onTap, isNull);
      expect(t.getSemantics(k('complete-quest')).flagsCollection.isEnabled.toString(), contains('false'));
      await t.tap(k('complete-quest'), warnIfMissed: false);
      await frames(t);
      expect(k('finish-dialog'), findsNothing);
      await logSet(t);
      await t.ensureVisible(k('complete-quest'));
      expect(t.widget<BrutalButton>(k('complete-quest')).onTap, isNotNull);
    });

    testWidgets('+ NEW WORKOUT and the empty card have no FINISH', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await tapKey(t, 'day-sq-new');
      expect(k('complete-quest'), findsNothing);
    });
  });

  group('grow in (D693)', () {
    testWidgets('GrowIn: from 95% and transparent to full in 200 ms', (t) async {
      await t.pumpWidget(const MaterialApp(home: GrowIn(child: SizedBox(key: ValueKey('c'), width: 100, height: 100))));
      expect(_fade(t, find.byType(GrowIn)).opacity, 0);
      await t.pump(const Duration(milliseconds: 100));
      expect(_fade(t, find.byType(GrowIn)).opacity, inExclusiveRange(0, 1));
      await t.pump(const Duration(milliseconds: 120));
      expect(_fade(t, find.byType(GrowIn)).opacity, 1);
    });

    testWidgets('GrowIn: at once with reduced motion', (t) async {
      await t.pumpWidget(const MaterialApp(
        home: MediaQuery(data: MediaQueryData(disableAnimations: true), child: GrowIn(child: SizedBox(width: 100, height: 100))),
      ));
      expect(_fade(t, find.byType(GrowIn)).opacity, 1);
    });

    testWidgets('an exercise added from CHALK grows in; the cards of the day do not', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      expect(kPrefix('grow-'), findsNothing, reason: 'the cards that were there are not animated');
      await tapKey(t, 'today-open-chalk');
      await tapOn(t, kPrefix('chalk-result-add-').first);
      await phoneBack(t);
      await t.pump();
      expect(kPrefix('grow-'), findsOneWidget);
      await frames(t);
    });
  });
}
