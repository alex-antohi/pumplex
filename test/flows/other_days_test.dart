// Other plan days greyed and the TODAY button (home cards ticket 09; D496,
// D497): a plan day that is not today's shows its cards at 60% but still takes
// taps; the title row has a TODAY button off today's page; the pages stay in
// plan order (D485).

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/plan.dart';

import 'support.dart';

/// The real fonts: the test font is much wider than Anton.
Future<void> loadRealFonts() async {
  ByteData font(String file) => ByteData.sublistView(File('assets/fonts/$file').readAsBytesSync());
  await (FontLoader('Anton')..addFont(Future.value(font('Anton-Regular.ttf')))).load();
  await (FontLoader('Space Mono')
        ..addFont(Future.value(font('SpaceMono-Regular.ttf')))
        ..addFont(Future.value(font('SpaceMono-Bold.ttf'))))
      .load();
}

/// Five plan days. d2 was trained, so today is d3.
Plan fiveDays() => Plan([
      const PlanDay(id: 'd1', kind: 'push', exercises: [squat, bench]),
      const PlanDay(id: 'd2', kind: 'pull', exercises: [row, curl]),
      const PlanDay(id: 'd3', kind: 'legs', exercises: [deadlift]),
      const PlanDay(id: 'd4', kind: 'push', exercises: [bench]),
      const PlanDay(id: 'd5', kind: 'pull', exercises: [row]),
    ]);

Future<Phone> open(WidgetTester t, {double height = 780, bool ro = false}) async {
  if (ro) bigRomanian(t);
  final p = await phone(t, plan: fiveDays());
  pastWorkout(p, {row: 1}, day: 'd2');
  t.view.physicalSize = Size(1080, height * 3);
  t.view.padding = const FakeViewPadding(top: 108, bottom: 72);
  t.view.viewPadding = const FakeViewPadding(top: 108, bottom: 72);
  await p.open();
  return p;
}

/// The opacity the open page's first card is drawn with (1 when none).
double cardOpacity(WidgetTester t) {
  final o = find.ancestor(of: k('exercise-card').first, matching: find.byType(Opacity));
  if (o.evaluate().isEmpty) return 1;
  return t.widget<Opacity>(o.first).opacity;
}

Future<void> swipeRight(WidgetTester t) async {
  await t.drag(k('day-swipe'), const Offset(260, 0));
  await frames(t);
}

void main() {
  flowSetUp();

  for (final height in [780.0, 791.0]) {
    for (final ro in [false, true]) {
      final where = '${ro ? 'RO at 1.6' : 'EN'}, 360 x ${height.round()}';
      final label = ro ? 'AZI' : 'TODAY';
      final spoken = ro ? 'Mergi la azi' : 'Go to today';

      group(where, () {
        testWidgets('today shows in full colour, with no TODAY button (D496, D497)', (t) async {
          final p = await open(t, height: height, ro: ro);
          expect(p.store.cardKey, 'd3');
          expect(cardOpacity(t), 1);
          expect(k('today-button'), findsNothing);
        });

        testWidgets('the pages stay in plan order: a swipe right shows day 2, then day 1 (D485)', (t) async {
          final p = await open(t, height: height, ro: ro);
          expect(p.store.dayPages.take(5), ['d1', 'd2', 'd3', 'd4', 'd5']);
          await swipeRight(t);
          expect(dayTitle(t), dayName(p, 'd2'));
          await swipeRight(t);
          expect(dayTitle(t), dayName(p, 'd1'));
        });

        testWidgets('another day is greyed at 60%, with the TODAY button; the button goes back (D496, D497)', (t) async {
          final p = await open(t, height: height, ro: ro);
          await swipeRight(t);
          expect(cardOpacity(t), 0.6);
          expect(find.descendant(of: k('today-button'), matching: find.text(label)), findsOneWidget);
          expect(k('today-button').hitTestable(), findsOneWidget);
          await tapKey(t, 'today-button');
          await frames(t);
          expect(p.store.cardKey, 'd3');
          expect(cardOpacity(t), 1);
          expect(k('today-button'), findsNothing);
        });

        // B5: the progress goes only when the row lacks room, not at a square count.
        if (!ro) {
          testWidgets('with 5 squares and the TODAY button the progress shows when it fits', (t) async {
            await loadRealFonts(); // the test font is much wider than Anton
            await open(t, height: height);
            await swipeRight(t);
            expect(k('today-button'), findsOneWidget);
            expect(find.text('0/2'), findsOneWidget);
            expect(k('day-progress').hitTestable(), findsOneWidget);
          });
        }

        testWidgets('a greyed card takes a tap; the first set makes the day the workout in full colour', (t) async {
          final p = await open(t, height: height, ro: ro);
          await swipeRight(t);
          expect(cardOpacity(t), 0.6);
          await tapOn(t, k('set-row-0').first); // a tap opens the row (D501)
          await logSet(t);
          expect(p.store.started, isTrue);
          expect(p.store.cardKey, 'd2');
          expect(cardOpacity(t), 1);
          expect(k('today-button'), findsNothing, reason: 'no TODAY button in a workout');
        });

        testWidgets('another day opens no row until a tap; LOG SET is off; today keeps its open row (D501)', (t) async {
          final p = await open(t, height: height, ro: ro);
          expect(k('open-set'), findsOneWidget, reason: 'today: the first row is open');
          await swipeRight(t);
          expect(p.store.cardKey, 'd2');
          expect(k('open-set'), findsNothing);
          await tapKey(t, 'dialogue-done');
          expect(p.store.started, isFalse, reason: 'LOG SET is off');
          await tapOn(t, k('set-row-0').first);
          expect(k('open-set'), findsOneWidget);
          await swipeRight(t);
          expect(p.store.cardKey, 'd1');
          expect(k('open-set'), findsNothing, reason: 'another page: nothing open again');
          await tapKey(t, 'today-button');
          await frames(t);
          expect(p.store.cardKey, 'd3');
          expect(k('open-set'), findsOneWidget);
        });

        testWidgets('+ NEW WORKOUT is not greyed (D496)', (t) async {
          final p = await open(t, height: height, ro: ro);
          for (var i = 0; i < 2; i++) {
            await t.drag(k('day-swipe'), const Offset(-260, 0));
            await frames(t);
          }
          expect(p.store.cardKey, 'd5');
          await t.drag(k('day-swipe'), const Offset(-260, 0));
          await frames(t);
          expect(p.store.cardKey, 'new');
          expect(find.byWidgetPredicate((w) => w is Opacity && w.opacity == 0.6), findsNothing);
          expect(k('today-button'), findsOneWidget, reason: '+ NEW WORKOUT is not today\'s page');
        });

        testWidgets('the peek of another day is greyed while the pages move', (t) async {
          await open(t, height: height, ro: ro);
          final g = await t.startGesture(t.getCenter(k('day-swipe')));
          for (var i = 0; i < 10; i++) {
            await g.moveBy(const Offset(14, 0));
            await t.pump(const Duration(milliseconds: 16));
          }
          final greyed = find.byWidgetPredicate((w) => w is Opacity && w.opacity == 0.6);
          expect(greyed, findsWidgets);
          await g.up();
          await frames(t);
        });

        testWidgets('the TODAY button has a screen-reader label', (t) async {
          await open(t, height: height, ro: ro);
          await swipeRight(t);
          final handle = t.ensureSemantics();
          expect(t.getSemantics(k('today-button')).label, contains(spoken));
          handle.dispose();
        });
      });
    }
  }
}
