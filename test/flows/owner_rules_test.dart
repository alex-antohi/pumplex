// Owner rules of 14 Dec 2026 on the Home list: TERMINĂ for FINISH in
// Romanian (D467), no LOG SET without reps (D468), and one colour each for the
// weight and the reps inputs (D469).

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/plan.dart';
import 'package:gym_app/store.dart';
import 'package:gym_app/pumplex.dart';

import 'support.dart';

Future<void> _loadFonts() async {
  Future<ByteData> font(String file) async => ByteData.sublistView(File('assets/fonts/$file').readAsBytesSync());
  await (FontLoader('Anton')..addFont(font('Anton-Regular.ttf'))).load();
  await (FontLoader('Space Mono')
        ..addFont(font('SpaceMono-Regular.ttf'))
        ..addFont(font('SpaceMono-Bold.ttf')))
      .load();
}

String text(WidgetTester t, String key) => t.widget<Text>(k(key)).data!;

/// The fill of the step button or number box [key].
Color fill(WidgetTester t, String key) {
  final boxes = find.descendant(of: k(key), matching: find.byType(Container));
  return t.widgetList<Container>(boxes).map((c) => c.decoration).whereType<BoxDecoration>().map((d) => d.color).nonNulls.first;
}

void main() {
  flowSetUp();
  setUpAll(_loadFonts);

  group('TERMINĂ (D467)', () {
    testWidgets('the list end says TERMINĂ and the open logged set GATA, at 1.6', (t) async {
      final p = await phone(t, plan: threeDays());
      pastWorkout(p, {squat: 3}, day: 'd3'); // so today is day 1
      bigRomanian(t);
      await p.open();
      await logSet(t);
      await t.ensureVisible(k('complete-quest'));
      await frames(t);
      final label = find.descendant(of: k('complete-quest'), matching: find.byType(Text));
      expect(t.widget<Text>(label).data, 'TERMINĂ');
      final button = t.getRect(k('complete-quest')), words = t.getRect(label);
      expect(words.left, greaterThanOrEqualTo(button.left));
      expect(words.right, lessThanOrEqualTo(button.right));
      expect(words.top, greaterThanOrEqualTo(button.top));
      expect(words.bottom, lessThanOrEqualTo(button.bottom));
      expect(t.takeException(), isNull);
      await tapOn(t, inSection(squat, 'set-row-0'));
      expect(inOpen('log-strip'), findsOneWidget, reason: 'a logged set is open for edit');
    });
  });

  group('reps start at 8 (D471), no LOG SET without reps (D468)', () {
    testWidgets('with no history the reps are 8 and a set logs in one swipe', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      expect(text(t, 'log-reps-number'), '8');
      await logSet(t);
      expect(p.store.setLogs(squat).single.reps, 8);
    });

    testWidgets('a move with no load starts at 8 reps too', (t) async {
      final p = await phone(t, plan: Plan([const PlanDay(id: 'd1', kind: 'push', exercises: ['Pushups'])]));
      await p.open();
      expect(text(t, 'log-reps-number'), '8');
    });

    testWidgets('with history the reps start at the last logged value', (t) async {
      final p = await phone(t, plan: threeDays());
      p.store.openCard('d3');
      p.store.addToToday(squat);
      p.store.setNextSetLog(squat, kg: 40, reps: 5);
      p.store.addSet(squat);
      p.store.finishWorkout(); // so today is day 1
      p.now = p.now.add(const Duration(days: 1));
      await p.open();
      expect(text(t, 'log-reps-number'), '5');
    });

    testWidgets('an old set with no reps keeps LOG SET off when its trash brings it back', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await tapKey(t, 'kg-up-big');
      await logSet(t);
      // A set saved by a build from before D468: no reps.
      final saved = p.prefs.getString(LogStore.openSessionKey)!;
      final old = jsonEncode(jsonDecode(saved, reviver: (key, value) {
        if (value is Map) value.remove('reps');
        return value;
      }));
      expect(old, isNot(saved));
      await p.prefs.setString(LogStore.openSessionKey, old);
      await p.open();
      await deleteSet(t, 0, id: squat);
      // The only planned row was logged, so the open row went to the next card (D505).
      await tapOn(t, inSection(squat, 'set-row-0'));
      expect(text(t, 'log-reps-number'), '—');
      await t.tap(openSwipe, warnIfMissed: false);
      await frames(t);
      expect(p.store.started, isFalse, reason: 'no log without reps');
      expect(text(t, 'log-reps-number'), '—');
      expect(p.store.setsToday(squat), 0, reason: 'no set was logged');
    });

    testWidgets('an exercise with no reps input (cardio) logs as before, with no reps', (t) async {
      const run = 'Running_Treadmill';
      final p = await phone(t, plan: threeDays());
      p.store.addToToday(run);
      p.store.setPickedCard(run);
      await p.open();
      await tapOn(t, inSection(run, 'set-row-0'));
      await logSet(t);
      expect(p.store.setsToday(run), 1);
      expect(p.store.setLogs(run).single.reps, isNull);
    });
  });

  group('one colour for each input (D469)', () {
    const weight = ['kg-down-big', 'kg-down', 'log-kg-value', 'kg-up', 'kg-up-big'];
    const reps = ['reps-down', 'log-reps-value', 'reps-up'];

    testWidgets('the weight group is sky, the reps group orange, the words night ink', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      final pal = Pal.of(t.element(k('log-strip')));
      for (final key in weight) {
        expect(fill(t, key), pal.sky, reason: key);
      }
      for (final key in reps) {
        expect(fill(t, key), pal.orange, reason: key);
      }
      for (final key in ['log-kg-number', 'log-reps-number']) {
        expect(t.widget<Text>(k(key)).style!.color!.withValues(alpha: 1), pal.on, reason: key);
      }
    });
  });
}
