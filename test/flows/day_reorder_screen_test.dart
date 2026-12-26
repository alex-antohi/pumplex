// REORDER DAYS on the + NEW WORKOUT card, the lime TODAY box on the day rows
// and the boxed day name (owner, 16 Dec 2026, after build 2031).

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/plan.dart';
import 'package:gym_app/i18n.dart' as i18n;
import 'package:gym_app/pumplex.dart';
import 'package:gym_app/store.dart';
import 'package:gym_app/views/chalk.dart' show ChalkSheet;
import 'package:gym_app/views/exercise_card.dart' show CardLayout;
import 'package:gym_app/views/set_rows.dart' show ThinRow;

import 'support.dart';

Plan manyDays(int n) => Plan([for (var i = 1; i <= n; i++) PlanDay(id: 'd$i', kind: 'push', exercises: const [squat])]);

Future<Phone> open(WidgetTester t, {double height = 780, bool ro = false, Plan? plan}) async {
  if (ro) bigRomanian(t);
  final p = await phone(t, plan: plan ?? threeDays());
  t.view.physicalSize = Size(1080, height * 3);
  t.view.padding = const FakeViewPadding(top: 108, bottom: 72);
  t.view.viewPadding = const FakeViewPadding(top: 108, bottom: 72);
  await p.open();
  await frames(t);
  return p;
}

/// The + NEW WORKOUT page: REORDER DAYS shows with it, with no tap.
Future<void> openReorder(WidgetTester t, Phone p) async {
  // With many days the + square is out of the window: open the card itself.
  p.store.openCard(LogStore.newKey);
  await p.show();
  await frames(t, 12);
}

List<String> ids(Phone p) => [for (final d in p.store.plan!.days) d.id];

/// The day ids of the rows on view, top to bottom.
List<String> rowIds(WidgetTester t) {
  final found = kPrefix('day-row-').evaluate().map((e) => (e.widget.key! as ValueKey<String>).value.substring('day-row-'.length)).where((s) => !s.startsWith('name-') && !s.startsWith('move-')).toList();
  found.sort((a, b) => t.getTopLeft(k('day-row-$a')).dy.compareTo(t.getTopLeft(k('day-row-$b')).dy));
  return found;
}

/// A hold on a day card lifts it, as on an exercise card (owner, 17 Dec 2026).
Future<TestGesture> grab(WidgetTester t, Finder f) async {
  final thumb = await longPress(t, f);
  await thumb.moveBy(const Offset(0, 24));
  await frames(t, 4);
  return thumb;
}

/// The height of the title of the card at [place] (from 1).
double titleOf(WidgetTester t, int place) => t.getTopLeft(k('day-row-${rowIds(t)[place - 1]}')).dy + 32;

Future<void> holdRowTo(WidgetTester t, String id, int place) async {
  // The thumb scrolls the day into view first, as on the phone.
  await t.ensureVisible(k('day-row-$id'));
  await frames(t);
  final from = t.getCenter(k('day-row-$id'));
  final to = Offset(from.dx, titleOf(t, place));
  final thumb = await grab(t, k('day-row-$id'));
  await dragTo(t, thumb, to, from: from);
  await release(t, thumb);
}

void main() {
  flowSetUp();

  group('REORDER DAYS', () {
    testWidgets('the + page is REORDER DAYS: its days at once, no button, its title REORDER DAYS', (t) async {
      final p = await open(t);
      expect(k('day-reorder-list'), findsNothing);
      await tapKey(t, 'day-sq-${LogStore.newKey}');
      await frames(t, 12);
      expect(k('day-reorder-list'), findsOneWidget, reason: 'the days are the page (owner, 17 Dec 2026)');
      expect(k('day-reorder'), findsNothing, reason: 'no button');
      expect(dayTitle(t), 'REORDER DAYS');
      expect(p.store.cardKey, LogStore.newKey);
      expect(k('day-row-d1'), findsOneWidget);
      expect(k('day-new'), findsOneWidget, reason: 'NEW DAY is on the REORDER DAYS screen');
      expect(k('day-reorder-done'), findsNothing, reason: 'no DONE: it is a page');
    });

    testWidgets('no place numbers: each day card is as wide as an exercise card', (t) async {
      final p = await open(t);
      final exercise = t.getRect(k('exercise-card').first);
      await openReorder(t, p);
      expect(kPrefix('day-place-'), findsNothing);
      for (final id in ['d1', 'd2', 'd3']) {
        final day = t.getRect(k('day-row-$id'));
        expect(day.left, exercise.left);
        expect(day.right, exercise.right);
      }
      final add = t.getRect(k('day-new'));
      expect(add.left, exercise.left);
      expect(add.right, exercise.right);
    });

    testWidgets('a square of a day leaves it: that day opens and the screen goes', (t) async {
      final p = await open(t);
      await tapKey(t, 'day-sq-${LogStore.newKey}');
      await frames(t, 12);
      await tapKey(t, 'day-sq-d2');
      await frames(t, 12);
      expect(p.store.cardKey, 'd2');
      expect(k('day-reorder-list'), findsNothing);
    });

    testWidgets('Romanian: ORDINEA ZILELOR', (t) async {
      await open(t, ro: true);
      await tapKey(t, 'day-sq-${LogStore.newKey}');
      await frames(t, 12);
      expect(dayTitle(t), 'ORDINEA ZILELOR');
    });

    testWidgets('it shows the day rows: every day, in its current order, with the TODAY box and no DONE', (t) async {
      final p = await open(t);
      p.store.moveDayTo('d3', 0);
      await frames(t);
      await openReorder(t, p);
      expect(k('day-reorder-list'), findsOneWidget);
      expect(rowIds(t), ['d3', 'd1', 'd2']);
      expect(k('day-today-box'), findsOneWidget);
      expect(k('day-reorder-done'), findsNothing);
      expect(k('lift-float'), findsNothing);
    });

    testWidgets('a hold on a row lifts it; a drop on another place moves it', (t) async {
      final p = await open(t);
      await openReorder(t, p);
      await holdRowTo(t, 'd1', 3);
      expect(ids(p), ['d2', 'd3', 'd1']);
      expect(k('day-reorder-list'), findsOneWidget, reason: 'the screen stays');
      expect(rowIds(t), ['d2', 'd3', 'd1']);
      await holdRowTo(t, 'd1', 1);
      expect(ids(p), ['d1', 'd2', 'd3']);
    });

    testWidgets('a still hold moves nothing', (t) async {
      final p = await open(t);
      await openReorder(t, p);
      final thumb = await grab(t, k('day-row-d2'));
      expect(k('lift-float'), findsOneWidget);
      await release(t, thumb);
      expect(ids(p), ['d1', 'd2', 'd3']);
    });

    testWidgets('a drop on the trash asks REMOVE THIS DAY?; REMOVE removes; the screen stays', (t) async {
      final p = await open(t);
      await openReorder(t, p);
      final from = t.getCenter(k('day-row-d2'));
      final thumb = await grab(t, k('day-row-d2'));
      expect(k('lift-trash-place'), findsOneWidget);
      await dragTo(t, thumb, t.getCenter(k('lift-trash-place')), from: from);
      await release(t, thumb);
      expect(k('day-remove-confirm'), findsOneWidget);
      expect(k('lift-float'), findsNothing, reason: 'the row stays gone while the question shows');
      expect(rowIds(t), ['d1', 'd3']);
      await tapKey(t, 'day-remove-confirm');
      await frames(t);
      expect(k('lift-float'), findsNothing);
      expect(ids(p), ['d1', 'd3']);
      expect(k('day-reorder-list'), findsOneWidget);
      expect(rowIds(t), ['d1', 'd3']);
    });

    testWidgets('KEEP keeps the day', (t) async {
      final p = await open(t);
      await openReorder(t, p);
      final from = t.getCenter(k('day-row-d2'));
      final thumb = await grab(t, k('day-row-d2'));
      await dragTo(t, thumb, t.getCenter(k('lift-trash-place')), from: from);
      await release(t, thumb);
      expect(k('lift-float'), findsNothing);
      expect(rowIds(t), ['d1', 'd3'], reason: 'gone while the question shows');
      await tapKey(t, 'day-remove-cancel');
      await frames(t);
      expect(k('lift-float'), findsNothing);
      expect(rowIds(t), ['d1', 'd2', 'd3'], reason: 'back at its old place');
      expect(ids(p), ['d1', 'd2', 'd3']);
    });

    testWidgets('removing the last day ends the plan and closes the screen', (t) async {
      final p = await open(t, plan: manyDays(1));
      await openReorder(t, p);
      final from = t.getCenter(k('day-row-d1'));
      final thumb = await grab(t, k('day-row-d1'));
      await dragTo(t, thumb, t.getCenter(k('lift-trash-place')), from: from);
      await release(t, thumb);
      await tapKey(t, 'day-remove-confirm');
      expect(p.store.plan, isNull);
      expect(k('day-reorder-list'), findsNothing);
      expect(t.takeException(), isNull);
    });

    testWidgets('NEW DAY on the screen opens CHALK', (t) async {
      final p = await open(t);
      await openReorder(t, p);
      expect(find.descendant(of: k('day-new'), matching: find.text('+ NEW DAY')), findsOneWidget);
      expect(k('day-new').evaluate().length, 1);
      await tapKey(t, 'day-new');
      expect(find.byType(ChalkSheet), findsOneWidget);
    });

    testWidgets('a hold lifts a day, as on an exercise card; it tilts; a drop moves the day', (t) async {
      final p = await open(t);
      await openReorder(t, p);
      final from = t.getCenter(k('day-row-d1'));
      final to = Offset(from.dx, titleOf(t, 2));
      final thumb = await longPress(t, k('day-row-d1'));
      expect(k('lift-float'), findsOneWidget, reason: 'the hold lifts it (owner, 17 Dec 2026)');
      final tilt = t.widget<Transform>(k('lift-float')).transform;
      expect(tilt.storage[1].abs(), greaterThan(0), reason: 'the row tilts');
      await dragTo(t, thumb, to, from: from);
      await release(t, thumb);
      expect(ids(p), ['d2', 'd1', 'd3']);
    });

    testWidgets('a quick drag lifts nothing', (t) async {
      final p = await open(t);
      await openReorder(t, p);
      final thumb = await t.startGesture(t.getCenter(k('day-row-d1')));
      await thumb.moveBy(const Offset(0, 40));
      await frames(t, 2);
      expect(k('lift-float'), findsNothing);
      await release(t, thumb);
      expect(ids(p), ['d1', 'd2', 'd3']);
    });

    testWidgets('the back button goes to the page before it; with a row held it only puts the row down', (t) async {
      final p = await open(t);
      await openReorder(t, p);
      final thumb = await grab(t, k('day-row-d2'));
      expect(k('lift-float'), findsOneWidget);
      await phoneBack(t);
      expect(k('lift-float'), findsNothing);
      expect(k('day-reorder-list'), findsOneWidget, reason: 'the screen stays');
      await release(t, thumb);
      await phoneBack(t);
      await frames(t, 12);
      expect(k('day-reorder-list'), findsNothing);
      expect(p.store.cardKey, isNot(LogStore.newKey));
      expect(ids(p), ['d1', 'd2', 'd3']);
    });

    testWidgets('a swipe back leaves it, as on any page', (t) async {
      final p = await open(t);
      await openReorder(t, p);
      // In tests the first swipe after a page opened in code is lost on every
      // page (not only here): swipe until the page moves, at most twice.
      for (var i = 0; i < 2 && p.store.cardKey == LogStore.newKey; i++) {
        await t.dragFrom(dayPoint(t), const Offset(220, 0));
        await frames(t, 12);
      }
      expect(p.store.cardKey, 'd3');
      expect(k('day-reorder-list'), findsNothing);
    });

    testWidgets('screen reader: each row has Move earlier, Move later and Remove', (t) async {
      final p = await open(t);
      await openReorder(t, p);
      final handle = t.ensureSemantics();
      Future<bool> action(String id, String label) async {
        final node = t.getSemantics(find.ancestor(of: k('day-row-$id'), matching: find.byType(Semantics)).first);
        final a = CustomSemanticsAction.getIdentifier(CustomSemanticsAction(label: label));
        final has = node.getSemanticsData().customSemanticsActionIds?.contains(a) ?? false;
        if (has) node.owner!.performAction(node.id, SemanticsAction.customAction, a);
        await frames(t);
        return has;
      }

      expect(await action('d1', i18n.t('day.moveEarlier')), isFalse, reason: 'the first day cannot go earlier');
      expect(await action('d1', i18n.t('day.moveLater')), isTrue);
      expect(ids(p), ['d2', 'd1', 'd3']);
      expect(await action('d1', i18n.t('today.removeYes')), isTrue);
      handle.dispose();
    });

    for (final h in [780.0, 791.0]) {
      for (final ro in [false, true]) {
        for (final n in [1, 7, 15]) {
          testWidgets('360 x ${h.round()}${ro ? ' RO 1.6' : ''}, $n days: the screen fits; the last row can be reached; no DONE', (t) async {
            final p = await open(t, height: h, ro: ro, plan: manyDays(n));
            await openReorder(t, p);
            expect(t.takeException(), isNull);
            expect(k('day-reorder-done'), findsNothing);
            // The lowest row can be lifted and dropped on the first place.
            if (n > 1) {
              await t.ensureVisible(k('day-row-d$n'));
              await frames(t);
              final from = t.getCenter(k('day-row-d$n'));
              final thumb = await grab(t, k('day-row-d$n'));
              final top = t.getRect(k('day-reorder-list')).top;
              await dragTo(t, thumb, Offset(from.dx, top + 60), from: from, steps: 4);
              for (var i = 0; i < 30 && ids(p).first != 'd$n'; i++) {
                await t.pump(const Duration(milliseconds: 100));
                await thumb.moveBy(const Offset(0, -1));
              }
              await release(t, thumb);
              expect(ids(p).toSet(), {for (var i = 1; i <= n; i++) 'd$i'});
            }
            expect(t.takeException(), isNull);
          });
        }
      }
    }
  });

  group('the day card (an exercise card, read only)', () {
    testWidgets('each day is a card: the day name is its title, its exercises are its rows', (t) async {
      final p = await open(t);
      await openReorder(t, p);
      for (final id in ['d1', 'd2', 'd3']) {
        final card = k('day-row-$id');
        expect(find.ancestor(of: card, matching: find.byType(CardLayout)), findsOneWidget, reason: 'the card of an exercise');
        expect(t.widget<Text>(k('day-row-name-$id')).data, dayName(p, id));
      }
      expect(find.descendant(of: k('day-row-d1'), matching: find.byType(ThinRow)), findsNWidgets(2));
      expect(find.descendant(of: k('day-row-d3'), matching: find.byType(ThinRow)), findsNWidgets(1));
      expect(find.descendant(of: k('day-row-d1'), matching: find.text(nameOf(squat))), findsOneWidget);
      expect(find.descendant(of: k('day-row-d1'), matching: find.text(nameOf(bench))), findsOneWidget);
      // The same frame as an exercise card: 3 dp violet border.
      final box = t.widget<Container>(k('day-row-d1')).decoration as BoxDecoration;
      expect(box.border!.top.width, 3);
    });

    testWidgets('read only: a tap on an exercise row does nothing', (t) async {
      final p = await open(t);
      await openReorder(t, p);
      await tapOn(t, k('day-row-move-d1-0'));
      await frames(t);
      expect(k('day-reorder-list'), findsOneWidget);
      expect(ids(p), ['d1', 'd2', 'd3']);
      expect(k('lift-float'), findsNothing);
    });

    testWidgets('a lifted day is the day card; it tilts', (t) async {
      final p = await open(t);
      await openReorder(t, p);
      final thumb = await grab(t, k('day-row-d1'));
      expect(k('day-held-name'), findsOneWidget);
      expect(find.descendant(of: k('lift-float'), matching: find.byType(CardLayout)), findsOneWidget);
      expect(t.widget<Transform>(k('lift-float')).transform.storage[1].abs(), greaterThan(0));
      await release(t, thumb);
    });
  });

  group('the TODAY box on the day rows', () {
    testWidgets('no tag: a lime box around today\'s day card, the word TODAY (AZI) breaks its top line at the right', (t) async {
      final p = await open(t);
      await openReorder(t, p);
      expect(find.descendant(of: k('day-reorder-list'), matching: find.byType(Tag)), findsNothing);
      final box = t.getRect(k('day-today-box'));
      final word = t.getRect(k('day-today-word'));
      final today = p.store.nextPlanDay!.id;
      expect(box.contains(t.getCenter(k('day-row-$today'))), isTrue, reason: 'it holds the card of today');
      expect(k('day-today-box').evaluate().length, 1);
      expect(word.center.dy, closeTo(box.top + 1.5, 6));
      expect(word.left, greaterThan(box.center.dx));
      expect(word.right, lessThan(box.right));
      expect(find.descendant(of: k('day-today-box'), matching: find.text('TODAY')), findsOneWidget);
      final pal = Pal.of(t.element(k('day-today-box')));
      final line = t.widget<DecoratedBox>(find.descendant(of: k('day-today-box'), matching: find.byType(DecoratedBox)).first).decoration as BoxDecoration;
      expect(line.border!.top.color, pal.accentText(pal.lime));
    });

    testWidgets('Romanian: AZI', (t) async {
      final p = await open(t, ro: true);
      await openReorder(t, p);
      expect(find.descendant(of: k('day-today-box'), matching: find.text('AZI')), findsOneWidget);
    });

    testWidgets('the box is on the card of today after a drop', (t) async {
      final p = await open(t);
      await openReorder(t, p);
      await holdRowTo(t, 'd1', 3);
      expect(ids(p).length, 3);
      final today = p.store.nextPlanDay!.id;
      expect(t.getRect(k('day-today-box')).contains(t.getCenter(k('day-row-$today'))), isTrue);
      expect(k('day-today-box').evaluate().length, 1);
    });
  });

  group('the day name in a box', () {
    for (final ro in [false, true]) {
      testWidgets('${ro ? 'RO 1.6: ' : ''}the name sits in a box larger than itself, in the title row', (t) async {
        await open(t, ro: ro);
        final box = t.getRect(k('day-title-box'));
        final name = t.getRect(k('day-title'));
        final row = t.getRect(k('day-title-row'));
        expect(box.left, lessThanOrEqualTo(name.left - 6));
        expect(box.right, greaterThan(name.right + 6));
        expect(box.top, lessThan(name.top));
        expect(box.bottom, greaterThan(name.bottom));
        expect(row.contains(box.topLeft) && row.contains(box.bottomRight), isTrue);
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('a tap on the box opens the app keyboard; a hold lifts the day', (t) async {
      await open(t);
      await tapOn(t, k('day-title-box'));
      expect(k('arcade-keyboard'), findsOneWidget);
      expect(k('day-sheet'), findsNothing);
      await tapKey(t, 'key-ok');
      await frames(t);
      expect(k('arcade-keyboard'), findsNothing);
      final thumb = await longPress(t, k('day-title-box'));
      expect(k('day-rows'), findsOneWidget);
      expect(k('lift-float'), findsOneWidget);
      await release(t, thumb);
    });
  });
}
