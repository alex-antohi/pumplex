// The day title row and the exercise cards (home cards, D474-D476): the day's
// name and progress and one square per day under the scene, and each exercise
// on its own bordered card.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/plan.dart';
import 'package:gym_app/views/coach_bubble.dart';

import 'other_days_test.dart' show loadRealFonts;
import 'support.dart';

/// The app on a 360 x [height] dp phone with real insets.
Future<Phone> open(WidgetTester t, {double height = 780, Plan? plan, bool noPlan = false, bool past = false}) async {
  final p = await phone(t, plan: noPlan ? null : (plan ?? threeDays()));
  if (past) pastWorkout(p, {squat: 1, bench: 1}, day: noPlan ? null : 'd1');
  t.view.physicalSize = Size(1080, height * 3);
  t.view.padding = const FakeViewPadding(top: 108, bottom: 72); // 36 and 24 dp
  t.view.viewPadding = const FakeViewPadding(top: 108, bottom: 72);
  await p.open();
  return p;
}

Plan daysOf(int n) => Plan([for (var i = 1; i <= n; i++) PlanDay(id: 'd$i', kind: 'push', exercises: const [squat, bench])]);

/// The ids of the squares, left to right.
List<String> squares(WidgetTester t) {
  final found = kPrefix('day-sq-').evaluate().toList()
    ..sort((a, b) {
      double x(Element e) => (e.renderObject! as RenderBox).localToGlobal(Offset.zero).dx;
      return x(a).compareTo(x(b));
    });
  return [for (final e in found) (e.widget.key! as ValueKey<String>).value.substring('day-sq-'.length)];
}

/// The squares that show whole in the row (all of their box inside the window).
List<String> wholeSquares(WidgetTester t) {
  final win = t.getRect(k('square-window'));
  return [for (final id in squares(t)) if (win.inflate(0.01).contains(t.getRect(k('day-sq-$id')).topLeft) && t.getRect(k('day-sq-$id')).right <= win.right + 0.01) id];
}

/// How many squares show whole with more than 7 squares: 6, as the wide TODAY square takes the room of one (D691).
int wholeCount(WidgetTester t) {
  expect(k('today-button'), findsNothing);
  return 6;
}

/// The least room the name keeps: what 6 squares, the wide TODAY one and two halves leave it.
double minName(WidgetTester t) => 360 - 10 - 4 - 6 - (7 * 28 + 32 + 28);

/// The squares cut by the window's edge: a half square shows.
List<String> cutSquares(WidgetTester t) {
  final win = t.getRect(k('square-window'));
  return [
    for (final id in squares(t))
      if (t.getRect(k('day-sq-$id')).overlaps(win) && !wholeSquares(t).contains(id)) id
  ];
}

/// A tap on the visible part of square [id], going through the cut squares
/// at the edge until it is built (a finger cannot reach a square outside).
Future<void> tapSquare(WidgetTester t, String id) async {
  for (var i = 0; i < 20; i++) {
    final win = t.getRect(k('square-window'));
    if (k('day-sq-$id').evaluate().isNotEmpty && t.getRect(k('day-sq-$id')).overlaps(win)) {
      await t.tapAt(t.getRect(k('day-sq-$id')).intersect(win).center);
      await frames(t);
      return;
    }
    final seen = [for (final s in squares(t)) if (t.getRect(k('day-sq-$s')).overlaps(win)) s];
    int place(String s) => s == 'new' ? 99 : int.parse(s.substring(1));
    final edge = place(id) < place(squares(t).first) ? seen.first : seen.last;
    await t.tapAt(t.getRect(k('day-sq-$edge')).intersect(win).center);
    await frames(t);
  }
}

Finder inSquare(String id, String key) => find.descendant(of: k('day-sq-$id'), matching: k(key));

/// The one square that is filled; null: none.
String? filled(WidgetTester t) {
  final on = squares(t).where((id) => inSquare(id, 'square-on').evaluate().isNotEmpty).toList();
  expect(on.length, lessThan(2), reason: 'one page shows at a time');
  return on.firstOrNull;
}

/// The squares with today's outline.
List<String> outlined(WidgetTester t) => [for (final id in squares(t)) if (inSquare(id, 'square-today').evaluate().isNotEmpty) id];

/// Title row, name and squares stand whole on the screen, clear of each other.
void expectRow(WidgetTester t, double height) {
  final row = t.getRect(k('day-title-row')), list = t.getRect(k('exercise-list'));
  expect(row.height, 44);
  expect(row.left, 0);
  expect(row.width, 360);
  expect(row.bottom, lessThanOrEqualTo(list.top + 0.01), reason: 'over the list');
  expect(row.top, greaterThanOrEqualTo(t.getRect(k('exercise-part')).top - 0.01), reason: 'under the scene');
  expect(row.bottom, lessThanOrEqualTo(height * 0.55), reason: 'near the middle');
  final name = t.getRect(k('day-title'));
  var left = 360.0;
  for (final id in squares(t)) {
    final win = k('square-window').evaluate().isEmpty ? null : t.getRect(k('square-window'));
    var sq = t.getRect(k('day-sq-$id'));
    if (win != null) {
      if (!sq.overlaps(win)) continue;
      sq = sq.intersect(win);
    }
    expect(row.contains(sq.topLeft) && sq.right <= 360.01 && sq.bottom <= row.bottom + 0.01, isTrue, reason: '$id: $sq in $row');
    if (sq.left < left) left = sq.left;
  }
  expect(name.right, lessThanOrEqualTo(left + 0.01), reason: 'the name stays clear of the squares');
  expect(name.left, greaterThanOrEqualTo(0));
}

void main() {
  flowSetUp();

  group('the title row (D474)', () {
    for (final ro in [false, true]) {
      for (final height in [780.0, 791.0]) {
        testWidgets('${ro ? 'RO at 1.6' : 'EN'}, 360 x ${height.round()}: the name left of the squares, between scene and list', (t) async {
          if (ro) bigRomanian(t);
          await loadRealFonts(); // the test font is much wider than Anton; no TODAY button (D657)
          final p = await open(t, height: height);
          expect(dayTitle(t), dayName(p, 'd1'));
          expect(k('day-progress'), findsNothing, reason: 'no x/x beside the name (D690)');
          expectRow(t, height);
          expect(t.takeException(), isNull);
        });
      }
    }

    testWidgets('no x/x and no tick beside the name, before and after sets (D690)', (t) async {
      await open(t);
      expect(k('day-progress'), findsNothing);
      await logSet(t);
      expect(k('day-progress'), findsNothing);
      await tapOn(t, inSection(bench, 'set-row-0'));
      await logSet(t);
      expect(k('day-progress'), findsNothing);
      expect(find.byKey(const ValueKey('day-progress-check')), findsNothing);
    });

    testWidgets('a tap on the name opens the app keyboard', (t) async {
      await open(t);
      await tapKey(t, 'day-title');
      expect(k('arcade-keyboard'), findsOneWidget);
      expect(k('day-sheet'), findsNothing);
    });

    testWidgets('no sign, no dots, no TODAY tag: the scene is only the scene', (t) async {
      await open(t);
      expect(kPrefix('day-dot-'), findsNothing);
      expect(k('day-today'), findsNothing);
      final part = t.getRect(k('exercise-part'));
      expect(t.getRect(k('day-title')).top, greaterThanOrEqualTo(part.top));
      expect(t.getRect(find.byType(CoachBubble)).bottom, lessThanOrEqualTo(part.top));
    });
  });

  group('the day squares (D475)', () {
    testWidgets('one for each plan day in plan order, then +; the shown page filled, today outlined', (t) async {
      final p = await open(t, past: true); // d1 is trained: today is d2
      expect(squares(t), ['d1', 'd2', 'd3', 'new']);
      expect(dayTitle(t), dayName(p, 'd2'));
      expect(filled(t), 'd2');
      expect(outlined(t), ['d2']);
      await tapKey(t, 'day-sq-d3');
      expect(dayTitle(t), dayName(p, 'd3'));
      // Another day opens no row (D501): its card is there, closed.
      expect(find.text(nameOf(deadlift)), findsWidgets);
      expect(openExercise(t), isNull);
      expect(filled(t), 'd3');
      expect(outlined(t), ['d2'], reason: 'today stays where the rotation is');
      await tapKey(t, 'day-sq-new');
      expect(dayTitle(t), 'REORDER DAYS');
      expect(filled(t), 'new');
      expect(k('day-reorder-list'), findsOneWidget);
      expect(p.savedWorkoutOpen, isFalse, reason: 'looking saves nothing');
    });

    testWidgets('a swipe moves the filled square', (t) async {
      await open(t);
      await t.dragFrom(dayPoint(t), const Offset(-220, 0));
      await frames(t);
      expect(filled(t), 'd2');
    });

    testWidgets('7 plan days: 8 squares, whole ones and a half at the cut edge; the + square is reached at the end (D531)', (t) async {
      await open(t, plan: daysOf(7));
      final whole = wholeCount(t);
      expect(wholeSquares(t), [for (var i = 1; i <= whole; i++) 'd$i']);
      expect(cutSquares(t), ['d7'], reason: 'the wide TODAY square takes the room of one: half of the 7th shows');
      await tapSquare(t, 'new');
      expect(filled(t), 'new');
      expect(wholeSquares(t).last, 'new');
    });

    // 7 days and + would be 8 squares: the row overflows until ticket 06.
    for (final days in [6]) {
      for (final height in [780.0, 791.0]) {
        testWidgets('RO at 1.6, 360 x ${height.round()}, $days plan days: the row fits', (t) async {
          bigRomanian(t);
          await open(t, height: height, plan: daysOf(days));
          expect(squares(t), hasLength(7));
          expectRow(t, height);
          await tapKey(t, 'day-sq-d$days');
          expectRow(t, height);
          expect(filled(t), 'd$days');
          await tapKey(t, 'day-sq-new');
          expectRow(t, height);
          expect(t.takeException(), isNull);
        });
      }
    }

    group('more squares than fit (D532, D537)', () {
      for (final ro in [false, true]) {
        for (final height in [780.0, 791.0]) {
          testWidgets('${ro ? 'RO at 1.6' : 'EN'}, 360 x ${height.round()}, 12 days: whole squares, the open one in view, the name keeps its width', (t) async {
            if (ro) bigRomanian(t);
            await loadRealFonts();
            await open(t, height: height, plan: daysOf(12), past: true); // d1 trained: today is d2
            final whole = wholeCount(t);
            expect(whole, lessThanOrEqualTo(7));
            expectRow(t, height);
            expect(wholeSquares(t).length, inInclusiveRange(6, 7));
            expect(wholeSquares(t).first, 'd1');
            expect(cutSquares(t), isNotEmpty, reason: 'half of the next square at the right edge');
            // The first, a middle and the last day, and NEW WORKOUT: pages that are not today's.
            for (final id in ['d1', 'd6', 'd9', 'd12', 'new', 'd7', 'd1']) {
              await tapSquare(t, id);
              await frames(t);
              expect(wholeSquares(t), contains(id), reason: '$id in view');
              expect(wholeSquares(t).length, inInclusiveRange(6, 7), reason: id);
              expect(filled(t), id);
              expectRow(t, height);
              // The name is never crushed (D532): its room stays as wide as the room 7 squares leave.
              expect(t.getRect(k('day-edit')).width, greaterThanOrEqualTo(minName(t)), reason: '$id: ${t.getRect(k('day-edit'))}');
              expect(t.takeException(), isNull, reason: id);
            }
          });
        }
      }

      testWidgets('the window moves only when the open square would leave it, and just enough', (t) async {
        await open(t, plan: daysOf(12));
        final whole = wholeCount(t);
        expect(wholeSquares(t), [for (var i = 1; i <= whole; i++) 'd$i']);
        await tapSquare(t, 'd$whole');
        await frames(t);
        expect(wholeSquares(t).first, 'd1', reason: 'the open square is still in the window');
        await tapSquare(t, 'd${whole + 1}');
        await frames(t);
        expect(wholeSquares(t).first, 'd2');
        expect(cutSquares(t), contains('d1'));
        await tapSquare(t, 'd3');
        await frames(t);
        expect(wholeSquares(t).first, 'd2', reason: 'no move back while d3 is in view');
        await tapSquare(t, 'd2');
        await tapSquare(t, 'd1');
        await frames(t);
        expect(wholeSquares(t).first, 'd1');
        expect(cutSquares(t), ['d${whole + 1}']);
      });

      testWidgets('a swipe slides the fill and the window together', (t) async {
        await open(t, plan: daysOf(12));
        for (var i = 0; i < 8; i++) {
          await t.dragFrom(dayPoint(t), const Offset(-300, 0));
          await frames(t);
        }
        expect(filled(t), 'd9');
        expect(wholeSquares(t), contains('d9'));
        expect(t.takeException(), isNull);
      });

      testWidgets('today keeps its outline in the window; a workout makes the taps do nothing', (t) async {
        final p = await open(t, plan: daysOf(12), past: true); // d1 trained: today is d2
        expect(outlined(t), ['d2']);
        await logSet(t);
        await tapSquare(t, 'd7');
        expect(dayTitle(t), dayName(p, 'd2'));
        expect(filled(t), 'd2');
      });
    });

    testWidgets('after the first set the squares stay and take no tap; after SAVE they do again', (t) async {
      final p = await open(t);
      await logSet(t);
      expect(squares(t), ['d1', 'd2', 'd3', 'new']);
      await tapKey(t, 'day-sq-d3');
      expect(dayTitle(t), dayName(p, 'd1'));
      expect(filled(t), 'd1');
      await finishAndSave(t);
      await tapKey(t, 'day-sq-d3');
      expect(dayTitle(t), dayName(p, 'd3'));
    });

    testWidgets('no plan and a past workout: LAST TIME and +', (t) async {
      await open(t, noPlan: true, past: true);
      expect(squares(t), ['last', 'new']);
      expect(filled(t), 'last');
      expect(outlined(t), isEmpty);
    });

    testWidgets('no plan and no history: no squares', (t) async {
      await open(t, noPlan: true);
      expect(squares(t), isEmpty);
      expect(dayTitle(t), 'NO PLAN');
    });
  });

  group('the exercise cards (D476)', () {
    for (final ro in [false, true]) {
      for (final height in [780.0, 791.0]) {
        testWidgets('${ro ? 'RO at 1.6' : 'EN'}, 360 x ${height.round()}: one bordered card with a shadow for each exercise', (t) async {
          if (ro) bigRomanian(t);
          await open(t, height: height);
          await logSet(t);
          await logSet(t); // ONE MORE SET shows on the last planned row
          for (final id in [squat, bench]) {
            final card = inSection(id, 'exercise-card');
            expect(card, findsOneWidget, reason: id);
            final box = t.widget<Container>(card).decoration! as BoxDecoration;
            expect(box.border, isNotNull);
            expect(box.boxShadow, isNotEmpty);
            final r = t.getRect(card);
            for (final key in ['exercise-title', 'set-row-0', if (id == squat) 'set-more']) {
              final inner = t.getRect(find.descendant(of: card, matching: k(key)));
              expect(inner.left, greaterThanOrEqualTo(r.left + 3), reason: '$id $key');
              expect(inner.right, lessThanOrEqualTo(r.right - 3), reason: '$id $key');
              expect(inner.bottom, lessThanOrEqualTo(r.bottom - 3), reason: '$id $key');
            }
            expect(r.left, greaterThanOrEqualTo(6), reason: 'off the screen edge');
            expect(r.right + box.boxShadow!.first.offset.dx, lessThanOrEqualTo(354), reason: 'the shadow shows');
          }
          expect(t.getRect(inSection(bench, 'exercise-card')).top - t.getRect(inSection(squat, 'exercise-card')).bottom,
              greaterThanOrEqualTo(10), reason: 'the cards read apart');
          expect(t.takeException(), isNull);
        });
      }
    }
  });

  group('after DISCARD the open card shows with its title', () {
    for (final height in [780.0, 791.0]) {
      testWidgets('360 x ${height.round()}: from the bottom of the list', (t) async {
        final p = await open(t, height: height, plan: Plan([const PlanDay(id: 'd1', kind: 'push', exercises: [squat, bench, row, curl])]));
        pastWorkout(p, {squat: 3}, day: 'd1');
        await p.open();
        await logSet(t);
        await t.ensureVisible(k('complete-quest'));
        await frames(t);
        await finishAndDiscard(t);
        expect(openExercise(t), squat);
        final list = t.getRect(k('exercise-list'));
        final title = t.getRect(inSection(squat, 'exercise-title'));
        expect(title.top, greaterThanOrEqualTo(list.top - 0.01), reason: '$title in $list');
        expect(title.bottom, lessThanOrEqualTo(list.bottom));
      });
    }
  });
}
