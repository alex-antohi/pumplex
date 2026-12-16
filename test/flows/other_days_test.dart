// Other plan days greyed and today's square (home cards ticket 09; D496;
// D657, D658): a plan day that is not today's shows its cards at 60% but still
// takes taps; today's square carries a quiet lime mark and a tap on it goes
// back to today's page (the TODAY button is gone); the pages stay in plan
// order (D485).

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/plan.dart';
import 'package:gym_app/pumplex.dart' show BrutalButton, Pal;
import 'package:gym_app/views/day_title.dart' show dayPageName;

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

/// The colour of the today outline around square [id]; null: none.
Color? borderOf(WidgetTester t, String id) {
  final mark = find.descendant(of: k('day-sq-$id'), matching: k('square-today'));
  if (mark.evaluate().isEmpty) return null;
  return ((t.widget<Container>(mark).decoration! as BoxDecoration).border! as Border).top.color;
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

      group(where, () {
        testWidgets('today shows in full colour; no TODAY button; today\'s square has a quiet lime outline (D496, D657)', (t) async {
          final p = await open(t, height: height, ro: ro);
          expect(p.store.cardKey, 'd3');
          expect(cardOpacity(t), 1);
          expect(k('today-button'), findsNothing);
          expect(find.text(label), findsNothing, reason: 'no TODAY word on the row');
          expect(find.descendant(of: k('day-sq-d3'), matching: k('square-today')), findsOneWidget);
          expect(find.descendant(of: k('day-sq-d3'), matching: find.byType(BrutalButton)), findsNothing, reason: 'a mark, not a button');
          expect(borderOf(t, 'd3'), Pal.dark.lime);
          expect(borderOf(t, 'd2'), isNull);
          await tapKey(t, 'day-sq-d3');
          expect(p.store.cardKey, 'd3');
          expect(t.takeException(), isNull);
        });

        testWidgets('the pages stay in plan order: a swipe right shows day 2, then day 1 (D485)', (t) async {
          final p = await open(t, height: height, ro: ro);
          expect(p.store.dayPages.take(5), ['d1', 'd2', 'd3', 'd4', 'd5']);
          await swipeRight(t);
          expect(dayTitle(t), dayName(p, 'd2'));
          await swipeRight(t);
          expect(dayTitle(t), dayName(p, 'd1'));
        });

        testWidgets('another day is greyed at 60%; a tap on today\'s square goes back (D496, D658)', (t) async {
          final p = await open(t, height: height, ro: ro);
          await swipeRight(t);
          expect(cardOpacity(t), 0.6);
          expect(k('day-sq-d3').hitTestable(), findsOneWidget);
          await tapKey(t, 'day-sq-d3');
          await frames(t);
          expect(p.store.cardKey, 'd3');
          expect(cardOpacity(t), 1);
          expect(borderOf(t, 'd3'), Pal.dark.lime, reason: 'the mark stays');
        });

        // B5: the progress shows beside the name.
        if (!ro) {
          testWidgets('with 5 days the progress shows', (t) async {
            await loadRealFonts(); // the test font is much wider than Anton
            await open(t, height: height);
            await swipeRight(t);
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
          await tapKey(t, 'day-sq-d3');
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

        testWidgets('today\'s square says TODAY to a screen reader (D657)', (t) async {
          final p = await open(t, height: height, ro: ro);
          await swipeRight(t);
          final handle = t.ensureSemantics();
          expect(t.getSemantics(k('day-sq-d3')).label, '${dayPageName(p.store, 'd3')}, $label');
          expect(t.getSemantics(k('day-sq-d2')).label, isNot(contains(label)));
          handle.dispose();
        });
      });
    }
  }

  // The fill (D502): its left edge against the squares' (a square's own box is
  // 2 dp inside its 3 dp today outline or not; the fill is compared to the
  // square's inner container).
  Finder boxOf(String id) => find.descendant(of: k('day-sq-$id'), matching: find.byType(Container)).last;

  testWidgets('the square fill follows the finger between two squares (D502)', (t) async {
    await open(t);
    double fillLeft() => t.getTopLeft(k('square-fill')).dx;
    final d2 = t.getTopLeft(boxOf('d2')).dx, d3 = t.getTopLeft(boxOf('d3')).dx;
    expect(fillLeft(), closeTo(d3, 0.6), reason: 'at rest: on the open page');
    final g = await t.startGesture(t.getCenter(k('day-swipe')));
    for (var i = 0; i < 9; i++) {
      await g.moveBy(const Offset(20, 0));
      await t.pump(const Duration(milliseconds: 16));
    }
    final frac = (fillLeft() - d2) / (d3 - d2);
    expect(frac, inExclusiveRange(0.1, 0.9), reason: 'between d2 and d3 while the finger is down');
    expect(frac, closeTo(0.5, 0.15), reason: 'half a page dragged: about half way');
    await g.up();
    await frames(t);
    expect(fillLeft(), anyOf(closeTo(d2, 0.6), closeTo(d3, 0.6)), reason: 'settled on a square');
  });

  testWidgets('with reduced motion the fill still follows the finger; a square tap jumps (D486)', (t) async {
    final p = await open(t);
    t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await t.pump();
    final d2 = t.getTopLeft(boxOf('d2')).dx, d3 = t.getTopLeft(boxOf('d3')).dx;
    final g = await t.startGesture(t.getCenter(k('day-swipe')));
    for (var i = 0; i < 9; i++) {
      await g.moveBy(const Offset(20, 0));
      await t.pump(const Duration(milliseconds: 16));
    }
    expect(t.getTopLeft(k('square-fill')).dx, inExclusiveRange(d2 + 1, d3 - 1));
    await g.up();
    await frames(t);
    await tapKey(t, 'day-sq-d1');
    await t.pump();
    await t.pump();
    expect(p.store.cardKey, 'd1');
    expect(t.getTopLeft(k('square-fill')).dx, closeTo(t.getTopLeft(boxOf('d1')).dx, 0.6));
  });
}
