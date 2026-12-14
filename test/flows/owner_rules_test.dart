// Owner rules of 14 Dec 2026 on the Home list: TERMINĂ for FINISH in
// Romanian (D467), no LOG SET without reps (D468), and one colour each for the
// weight and the reps inputs (D469).

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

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
      expect(find.descendant(of: k('dialogue-done'), matching: find.text('GATA')), findsOneWidget);
    });
  });

  group('no LOG SET without reps (D468)', () {
    testWidgets('with no history the reps are empty and LOG SET is off until they are set', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      expect(text(t, 'log-reps-number'), '—');
      await tapKey(t, 'dialogue-done');
      expect(p.store.started, isFalse, reason: 'LOG SET is off');
      await tapKey(t, 'reps-up');
      await tapKey(t, 'dialogue-done');
      expect(p.store.openSession!.totalSets, 1);
      expect(p.store.setLogs(squat).single.reps, greaterThanOrEqualTo(1));
      // The next set carries the reps, so LOG SET stays on.
      await tapKey(t, 'dialogue-done');
      expect(p.store.openSession!.totalSets, 2);
    });

    testWidgets('a weight alone does not switch LOG SET on', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await tapKey(t, 'kg-up-big');
      await tapKey(t, 'dialogue-done');
      expect(p.store.started, isFalse);
    });

    testWidgets('with history the reps start at last time and LOG SET is on', (t) async {
      final p = await phone(t, plan: threeDays());
      pastWorkout(p, {squat: 3}, day: 'd3'); // so today is day 1
      await p.open();
      expect(text(t, 'log-reps-number'), '8');
      await tapKey(t, 'dialogue-done');
      expect(p.store.openSession!.totalSets, 1);
    });

    testWidgets('an exercise with no reps input (cardio) logs as before', (t) async {
      const run = 'Running_Treadmill';
      final p = await phone(t, plan: threeDays());
      p.store.addToToday(run);
      p.store.setPickedCard(run);
      await p.open();
      await tapOn(t, inSection(run, 'set-row-0'));
      await tapKey(t, 'dialogue-done');
      expect(p.store.setsToday(run), 1);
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
      for (final key in ['log-kg-number', 'log-reps-number', 'log-kg-last', 'log-reps-last']) {
        expect(t.widget<Text>(k(key)).style!.color!.withValues(alpha: 1), pal.on, reason: key);
      }
    });
  });
}
