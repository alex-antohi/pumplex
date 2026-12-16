// The day title row and the exercise cards (home cards, D474-D476): the day's
// name and progress, the day grid (3 wide, D655-D659) and each exercise on its
// own bordered card.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/plan.dart';
import 'package:gym_app/views/coach_bubble.dart';

import 'other_days_test.dart' show loadRealFonts;
import 'support.dart';

/// The app on a 360 x [height] dp phone with real insets.
Future<Phone> open(WidgetTester t, {double height = 780, Plan? plan, bool noPlan = false, bool past = false, String? trained}) async {
  final p = await phone(t, plan: noPlan ? null : (plan ?? threeDays()));
  if (past) pastWorkout(p, {squat: 1, bench: 1}, day: noPlan ? null : (trained ?? 'd1'));
  t.view.physicalSize = Size(1080, height * 3);
  t.view.padding = const FakeViewPadding(top: 108, bottom: 72); // 36 and 24 dp
  t.view.viewPadding = const FakeViewPadding(top: 108, bottom: 72);
  await p.open();
  return p;
}

Plan daysOf(int n) => Plan([for (var i = 1; i <= n; i++) PlanDay(id: 'd$i', kind: 'push', exercises: const [squat, bench])]);

/// The ids of the squares in reading order: by row, then left to right.
List<String> squares(WidgetTester t) {
  Offset at(Element e) => (e.renderObject! as RenderBox).localToGlobal(Offset.zero);
  final found = kPrefix('day-sq-').evaluate().toList()
    ..sort((a, b) {
      final dy = at(a).dy.round().compareTo(at(b).dy.round());
      return dy != 0 ? dy : at(a).dx.compareTo(at(b).dx);
    });
  return [for (final e in found) (e.widget.key! as ValueKey<String>).value.substring('day-sq-'.length)];
}

/// The squares by grid row, top to bottom, each row left to right.
List<List<String>> gridRows(WidgetTester t) {
  final rows = <double, List<String>>{};
  for (final id in squares(t)) {
    rows.putIfAbsent(t.getRect(k('day-sq-$id')).top.roundToDouble(), () => []).add(id);
  }
  return [for (final y in rows.keys.toList()..sort()) rows[y]!];
}

Finder inSquare(String id, String key) => find.descendant(of: k('day-sq-$id'), matching: k(key));

/// The one square that is filled; null: none.
String? filled(WidgetTester t) {
  final on = squares(t).where((id) => inSquare(id, 'square-on').evaluate().isNotEmpty).toList();
  expect(on.length, lessThan(2), reason: 'one page shows at a time');
  return on.firstOrNull;
}

/// The squares with today's mark.
List<String> outlined(WidgetTester t) => [for (final id in squares(t)) if (inSquare(id, 'square-today').evaluate().isNotEmpty) id];

String progress(WidgetTester t) => t.widget<Text>(k('day-progress')).data!;

/// The visible part of square [id]: inside the grid's box.
Rect shown(WidgetTester t, String id) => t.getRect(k('day-sq-$id')).intersect(t.getRect(k('day-grid')));

/// Title row, name and grid stand whole on the screen, clear of each other;
/// the grid sits at the right end of the row and grows up into the scene,
/// never over the list, never above the scene (D655, D656).
void expectRow(WidgetTester t, double height) {
  final row = t.getRect(k('day-title-row')), list = t.getRect(k('exercise-list'));
  expect(row.height, 44);
  expect(row.left, 0);
  expect(row.width, 360);
  expect(row.bottom, lessThanOrEqualTo(list.top + 0.01), reason: 'over the list');
  expect(row.top, greaterThanOrEqualTo(t.getRect(k('exercise-part')).top - 0.01), reason: 'under the scene');
  expect(row.bottom, lessThanOrEqualTo(height * 0.55), reason: 'near the middle');
  final name = t.getRect(k('day-title'));
  expect(name.left, greaterThanOrEqualTo(0));
  if (squares(t).isEmpty) return;
  final grid = t.getRect(k('day-grid'));
  expect(grid.right, lessThanOrEqualTo(360.01));
  expect(grid.bottom, lessThanOrEqualTo(row.bottom + 0.01), reason: 'the grid ends on the row: the cards stay where they are');
  // The scene's top in view: where the lift trash sits, 6 dp under it.
  final sceneTop = t.getRect(k('lift-trash-place')).top - 6;
  expect(grid.top, greaterThanOrEqualTo(sceneTop - 0.01), reason: 'inside the scene, under the header');
  for (final id in squares(t)) {
    final sq = t.getRect(k('day-sq-$id'));
    if (!sq.overlaps(grid)) continue; // scrolled out of a very tall grid
    expect(sq.right, lessThanOrEqualTo(360.01), reason: id);
    expect(sq.bottom, lessThanOrEqualTo(row.bottom + 0.01), reason: id);
  }
  expect(name.right, lessThanOrEqualTo(grid.left + 0.01), reason: 'the name stays clear of the grid');
  expect(t.getRect(k('day-progress')).right, lessThanOrEqualTo(grid.left + 0.01));
}

void main() {
  flowSetUp();

  group('the title row (D474)', () {
    for (final ro in [false, true]) {
      for (final height in [780.0, 791.0]) {
        testWidgets('${ro ? 'RO at 1.6' : 'EN'}, 360 x ${height.round()}: name and progress left of the squares, between scene and list', (t) async {
          if (ro) bigRomanian(t);
          await loadRealFonts(); // the test font is much wider than Anton; no TODAY button (D657)
          final p = await open(t, height: height);
          expect(dayTitle(t), dayName(p, 'd1'));
          expect(progress(t), '0/2');
          expectRow(t, height);
          expect(t.takeException(), isNull);
        });
      }
    }

    testWidgets('the progress counts the exercises with a set and ticks when all have one', (t) async {
      await open(t);
      await logSet(t);
      expect(progress(t), '1/2');
      await tapOn(t, inSection(bench, 'set-row-0'));
      await logSet(t);
      expect(progress(t), '2/2 ✓');
    });

    testWidgets('a tap on the name opens the DAY sheet', (t) async {
      await open(t);
      await tapKey(t, 'day-title');
      expect(k('day-sheet'), findsOneWidget);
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

  group('the day grid (D475, D655-D659)', () {
    testWidgets('one square for each plan day in plan order, then +, 3 wide; the shown page filled, today marked', (t) async {
      final p = await open(t, past: true); // d1 is trained: today is d2
      expect(gridRows(t), [
        ['d1', 'd2', 'd3'],
        ['new'],
      ]);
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
      expect(dayTitle(t), 'NEW WORKOUT');
      expect(filled(t), 'new');
      expect(k('day-new'), findsOneWidget);
      expect(p.savedWorkoutOpen, isFalse, reason: 'looking saves nothing');
    });

    testWidgets('a swipe moves the filled square', (t) async {
      await open(t);
      await t.drag(k('day-swipe'), const Offset(-220, 0));
      await frames(t);
      expect(filled(t), 'd2');
    });

    testWidgets('7 plan days: rows of 3, + after the last day; every square whole on the screen (D655)', (t) async {
      await open(t, plan: daysOf(7));
      expect(gridRows(t), [
        ['d1', 'd2', 'd3'],
        ['d4', 'd5', 'd6'],
        ['d7', 'new'],
      ]);
      expectRow(t, 780);
      for (final id in squares(t)) {
        expect(shown(t, id), t.getRect(k('day-sq-$id')), reason: '$id whole, no half square');
      }
      await tapKey(t, 'day-sq-new');
      expect(filled(t), 'new');
    });

    for (final days in [3, 12]) {
      testWidgets('$days days: the grid grows up into the scene; the row stays 44 dp, the cards stay put (D656)', (t) async {
        await open(t, plan: daysOf(days));
        final part = t.getRect(k('exercise-part')), row = t.getRect(k('day-title-row'));
        expect(row.top - part.top, 3, reason: 'right under the panel border');
        expect(row.height, 44);
        expect(t.getRect(k('exercise-list')).top - row.bottom, lessThan(12));
        if (days == 12) {
          expect(gridRows(t), hasLength(5));
          expect(t.getRect(k('day-grid')).top, lessThan(part.top), reason: 'above the card panel, over the scene');
        } else {
          expect(t.getRect(k('day-grid')).top, greaterThanOrEqualTo(row.top), reason: '2 rows fit in the row');
        }
      });
    }

    for (final ro in [false, true]) {
      for (final height in [780.0, 791.0]) {
        for (final days in [3, 7, 12]) {
          testWidgets('${ro ? 'RO at 1.6' : 'EN'}, 360 x ${height.round()}, $days days: every square fits and opens its page', (t) async {
            if (ro) bigRomanian(t);
            await loadRealFonts();
            await open(t, height: height, plan: daysOf(days), past: true); // d1 trained: today is d2
            expectRow(t, height);
            expect(squares(t), hasLength(days + 1));
            for (final id in [...squares(t).reversed, 'd1']) {
              await tapKey(t, 'day-sq-$id');
              expect(filled(t), id);
              expectRow(t, height);
              // The name keeps a readable width (D532): more than the old 7 squares and TODAY left it.
              expect(t.getRect(k('day-edit')).width, greaterThanOrEqualTo(200), reason: '$id: ${t.getRect(k('day-edit'))}');
              expect(t.takeException(), isNull, reason: id);
            }
          });
        }
      }
    }

    testWidgets('50 days: the grid stops under the header and scrolls; today\'s square is in view (D656)', (t) async {
      final p = await open(t, plan: daysOf(50), past: true, trained: 'd49'); // today is d50
      expect(p.store.cardKey, 'd50');
      expectRow(t, 780);
      final grid = t.getRect(k('day-grid'));
      expect(grid.contains(t.getRect(k('day-sq-d50')).center), isTrue, reason: 'the open square shows');
      await tapKey(t, 'day-sq-new');
      expect(filled(t), 'new');
      expect(t.takeException(), isNull);
    });

    testWidgets('a swipe slides the fill to the next row', (t) async {
      await open(t, plan: daysOf(12));
      for (var i = 0; i < 4; i++) {
        await t.drag(k('day-swipe'), const Offset(-300, 0));
        await frames(t);
      }
      expect(filled(t), 'd5');
      expect(t.getRect(k('square-fill')).center, offsetMoreOrLessEquals(t.getRect(inSquare('d5', 'square-on')).center, epsilon: 0.6));
      expect(t.takeException(), isNull);
    });

    testWidgets('today keeps its mark; a workout makes the taps do nothing', (t) async {
      final p = await open(t, plan: daysOf(12), past: true); // d1 trained: today is d2
      expect(outlined(t), ['d2']);
      await logSet(t);
      await tapKey(t, 'day-sq-d7');
      expect(dayTitle(t), dayName(p, 'd2'));
      expect(filled(t), 'd2');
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
