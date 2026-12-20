// Lift and remove an exercise on the Home (home cards ticket 07; D477-D479,
// D484, D486): a long press on a card title lifts it, the drop writes the
// order to the plan day, the trash removes the exercise with the D479 question.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/plan.dart';
import 'package:gym_app/store.dart';
import 'package:gym_app/views/exercise_card.dart' show ExerciseCard;
import 'package:gym_app/views/workout.dart' show WorkoutView;

import 'support.dart';

/// The app on a 360 x [height] dp phone with real insets. No set is logged.
Future<Phone> open(WidgetTester t, {double height = 780, bool ro = false, Plan? plan, bool noPlan = false}) async {
  if (ro) bigRomanian(t);
  final p = await phone(t, plan: noPlan ? null : (plan ?? threeDays()));
  t.view.physicalSize = Size(1080, height * 3);
  t.view.padding = const FakeViewPadding(top: 108, bottom: 72);
  t.view.viewPadding = const FakeViewPadding(top: 108, bottom: 72);
  await p.open();
  // A new exercise plans one row (D505): plan three, as these tests count on.
  for (final id in p.store.todayIds) {
    while (p.store.plannedSets(id) < 3) {
      p.store.addPlannedSet(id);
    }
  }
  await frames(t);
  return p;
}

Finder titleOf(String id) => inSection(id, 'exercise-title-area');

/// Lifts the card of [id], moves the thumb to the middle of the title of [over]
/// (a little lower: below it) and lets go.
Future<void> liftOver(WidgetTester t, String id, String over, {double dy = 30}) async {
  final from = t.getCenter(titleOf(id));
  final to = t.getCenter(titleOf(over)) + Offset(0, dy);
  final thumb = await longPress(t, titleOf(id));
  await dragTo(t, thumb, to, from: from);
  await release(t, thumb);
}

/// Lifts the card of [id] and lets go on the trash.
Future<void> liftToTrash(WidgetTester t, String id) async {
  final from = t.getCenter(titleOf(id));
  final thumb = await longPress(t, titleOf(id));
  expect(k('lift-trash-place'), findsOneWidget);
  await dragTo(t, thumb, t.getCenter(k('lift-trash-place')), from: from);
  await release(t, thumb);
}

Future<void> yes(WidgetTester t) => tapKey(t, 'today-remove-confirm');

void main() {
  flowSetUp();

  for (final height in [780.0, 791.0]) {
    for (final ro in [false, true]) {
      final where = '${ro ? 'RO at 1.6' : 'EN'}, 360 x ${height.round()}';

      group(where, () {
        // B6: the trash covers no part of the header while a card is held.
        testWidgets('the trash place covers neither the level bar nor the XP text nor the profile arrow', (t) async {
          await open(t, height: height, ro: ro);
          final thumb = await longPress(t, titleOf(squat));
          final trash = t.getRect(k('lift-trash-place')), header = t.getRect(k('top-level'));
          expect(trash.overlaps(header), isFalse, reason: 'trash $trash, level bar $header');
          expect(trash.top, greaterThanOrEqualTo(t.getRect(find.byType(WorkoutView)).top), reason: 'in the scene, not the header');
          await release(t, thumb);
        });

        testWidgets('a lifted card moves; the drop writes the plan day; the set stays open (D477)', (t) async {
          final p = await open(t, height: height, ro: ro);
          await liftOver(t, squat, bench);
          expect(p.store.todayIds, [bench, squat]);
          expect(p.store.plan!.dayById('d1')!.exercises, [bench, squat]);
          expect(k('lift-float'), findsNothing);
          expect(find.byKey(const ValueKey('exercise-card')), findsNWidgets(2));
          await p.open();
          expect(p.store.todayIds, [bench, squat], reason: 'the plan day is saved');
        });

        testWidgets('a held card keeps its look: its open dials show, cut to 160 dp with a fade, and the drop brings it back (D518)', (t) async {
          await open(t, height: height, ro: ro);
          final full = t.getRect(section(squat)).height;
          expect(full, greaterThan(160), reason: 'the open card is taller than the cut');
          final thumb = await longPress(t, titleOf(squat));
          final cut = t.getSize(k('lifted-cut'));
          expect(cut.height, lessThanOrEqualTo(160), reason: 'cut: $cut');
          expect(find.descendant(of: k('lifted-cut'), matching: k('open-set')), findsOneWidget, reason: 'the dials of the open set');
          expect(find.descendant(of: k('lifted-cut'), matching: k('exercise-title')), findsOneWidget);
          expect(find.descendant(of: k('lift-float'), matching: find.byType(ShaderMask)), findsNothing, reason: 'opaque: nothing shows through (D522)');
          expect(find.descendant(of: k('lift-float'), matching: k('lifted-fade')), findsOneWidget);
          await release(t, thumb);
          expect(k('lifted-cut'), findsNothing);
          expect(find.byKey(const ValueKey('exercise-card')), findsNWidgets(2));
        });

        testWidgets('nothing moves when a card is lifted: the card below stays put (D519)', (t) async {
          await open(t, height: height, ro: ro);
          final bench0 = t.getRect(section(bench));
          final thumb = await longPress(t, titleOf(squat));
          await t.pump(const Duration(milliseconds: 300));
          expect(t.getRect(section(bench)), bench0);
          await release(t, thumb);
          expect(t.getRect(section(bench)), bench0);
        });

        testWidgets('a drop past the middle of the next card swaps, short of it keeps the order (D519)', (t) async {
          final p = await open(t, height: height, ro: ro);
          // The slot of the next card: its card and the spacing around it.
          final half = (t.getRect(section(bench)).height + ExerciseCard.spacing.vertical) / 2;
          for (final (dy, order) in [(half - 14, [squat, bench]), (half + 14, [bench, squat])]) {
            final from = t.getCenter(titleOf(squat));
            final thumb = await longPress(t, titleOf(squat));
            await dragTo(t, thumb, from + Offset(0, dy), from: from);
            await release(t, thumb);
            expect(p.store.todayIds, order, reason: 'moved by $dy of $half');
            if (order.first == bench) break;
          }
        });

        testWidgets('during a workout it works and the open set stays on its exercise', (t) async {
          final p = await open(t, height: height, ro: ro);
          await logSet(t);
          expect(openExercise(t), squat);
          await liftOver(t, squat, bench);
          expect(p.store.todayIds, [bench, squat]);
          expect(p.store.plan!.dayById('d1')!.exercises, [bench, squat]);
          expect(p.store.started, isTrue);
          expect(openExercise(t), squat);
          expect(p.store.setsToday(squat), 1);
        });

        testWidgets('the trash shows only while lifted, at the top right over the scene', (t) async {
          await open(t, height: height, ro: ro);
          expect(k('lift-trash'), findsNothing);
          final thumb = await longPress(t, titleOf(squat));
          expect(k('lift-trash'), findsOneWidget);
          final r = t.getRect(k('lift-trash'));
          expect(r.right, greaterThan(300));
          expect(r.top, lessThan(200));
          expect(find.text(ro ? 'SCOATE' : 'REMOVE'), findsWidgets);
          await release(t, thumb);
          expect(k('lift-trash'), findsNothing);
        });

        testWidgets('a drop on the trash with sets asks; REMOVE takes the sets, XP and the exercise (D479)', (t) async {
          final p = await open(t, height: height, ro: ro);
          await logSet(t);
          await logSet(t);
          expect(p.store.setsToday(squat), 2);
          await liftToTrash(t, squat);
          expect(k('today-remove-confirm'), findsOneWidget);
          if (!ro) expect(find.textContaining('2 SETS'), findsWidgets);
          expect(p.store.todayIds, [squat, bench], reason: 'nothing goes before the answer');
          await yes(t);
          expect(p.store.todayIds, [bench]);
          expect(p.store.plan!.dayById('d1')!.exercises, [bench]);
          expect(p.store.setsToday(squat), 0);
          expect(section(squat), findsNothing);
        });

        testWidgets('the only exercise takes its day; + NEW WORKOUT opens (D479)', (t) async {
          final p = await open(t, height: height, ro: ro, plan: Plan([const PlanDay(id: 'd1', kind: 'push', exercises: [squat, bench]), const PlanDay(id: 'd2', kind: 'legs', exercises: [deadlift])]));
          p.store.openCard('d2');
          await frames(t);
          await liftToTrash(t, deadlift);
          expect(k('today-remove-confirm'), findsOneWidget, reason: 'the day goes too: one question');
          await yes(t);
          expect([for (final d in p.store.plan!.days) d.id], ['d1']);
          expect(p.store.cardKey, LogStore.newKey);
        });
      });
    }
  }

  group('EN, 360 x 780', () {
    testWidgets('a drop on the trash with no set and more cards asks nothing', (t) async {
      final p = await open(t);
      await liftToTrash(t, squat);
      expect(k('today-remove-confirm'), findsNothing);
      expect(p.store.todayIds, [bench]);
      expect(p.store.plan!.dayById('d1')!.exercises, [bench]);
    });

    testWidgets('KEEP leaves the exercise and its sets', (t) async {
      final p = await open(t);
      await logSet(t);
      await liftToTrash(t, squat);
      expect(k('lift-float'), findsNothing, reason: 'the card stays gone while the question shows');
      expect(section(squat), findsNothing);
      expect(section(bench), findsOneWidget);
      await tapText(t, 'KEEP');
      await frames(t);
      expect(k('lift-float'), findsNothing);
      expect(section(squat), findsOneWidget, reason: 'KEEP: back at its old place');
      expect(t.getTopLeft(section(squat)).dy, lessThan(t.getTopLeft(section(bench)).dy));
      expect(p.store.todayIds, [squat, bench]);
      expect(p.store.setsToday(squat), 1);
    });

    testWidgets('a drop elsewhere deletes nothing', (t) async {
      final p = await open(t);
      await liftOver(t, squat, squat, dy: 4);
      expect(p.store.todayIds, [squat, bench]);
      expect(k('today-remove-confirm'), findsNothing);
    });

    testWidgets('the last logged set removed: the workout is a draft again and the swipe unlocks', (t) async {
      final p = await open(t);
      await logSet(t);
      expect(p.store.started, isTrue);
      await liftToTrash(t, squat);
      await yes(t);
      expect(p.store.started, isFalse);
      expect(p.store.totalXp, 0);
      expect(p.store.todayIds, [bench]);
    });

    testWidgets('the last plan day ends the plan', (t) async {
      final p = await open(t, plan: Plan([const PlanDay(id: 'd1', kind: 'push', exercises: [squat])]));
      await liftToTrash(t, squat);
      await yes(t);
      expect(p.store.plan, isNull);
    });

    testWidgets('LAST TIME: a move makes DAY 1 with the new order (D470)', (t) async {
      final p = await open(t, noPlan: true);
      p.store.addToToday(squat);
      p.store.addToToday(bench);
      p.store.addSet(squat);
      p.store.addSet(bench);
      p.store.finishWorkout();
      await p.show();
      expect(dayTitle(t), 'LAST TIME');
      expect(p.store.plan, isNull);
      await liftOver(t, squat, bench);
      expect(p.store.plan, isNotNull);
      expect(p.store.plan!.days.first.exercises, [bench, squat]);
      expect(p.store.todayIds, [bench, squat]);
    });

    testWidgets('LAST TIME: the only card has no trash (D486)', (t) async {
      final p = await open(t, noPlan: true);
      p.store.addToToday(squat);
      p.store.addSet(squat);
      p.store.finishWorkout();
      await p.show();
      expect(dayTitle(t), 'LAST TIME');
      final thumb = await longPress(t, titleOf(squat));
      expect(k('lift-float'), findsOneWidget);
      expect(k('lift-trash'), findsNothing);
      await dragTo(t, thumb, t.getCenter(k('lift-trash-place')));
      await release(t, thumb);
      expect(k('today-remove-confirm'), findsNothing);
      expect(p.store.todayIds, [squat]);
    });

    testWidgets('a long press on a set row lifts nothing (story 26)', (t) async {
      await open(t);
      final thumb = await t.startGesture(t.getCenter(inSection(squat, 'set-row-0')));
      await frames(t, 12);
      expect(k('lift-float'), findsNothing);
      await thumb.up();
      await frames(t);
    });

    testWidgets('screen readers: Move up, Move down and Remove on the title (D484)', (t) async {
      final p = await open(t);
      expect(await titleAction(t, squat, 'Move up'), isFalse, reason: 'the first card cannot go up');
      expect(await titleAction(t, squat, 'Move down'), isTrue);
      expect(p.store.todayIds, [bench, squat]);
      expect(await titleAction(t, squat, 'Move down'), isFalse, reason: 'the last card cannot go down');
      expect(await titleAction(t, squat, 'Move up'), isTrue);
      expect(p.store.todayIds, [squat, bench]);
      expect(await titleAction(t, bench, 'REMOVE'), isTrue);
      expect(p.store.todayIds, [squat]);
    });

    testWidgets('screen readers: a Move on LAST TIME makes DAY 1 (D470)', (t) async {
      final p = await open(t, noPlan: true);
      p.store.addToToday(squat);
      p.store.addToToday(bench);
      p.store.addSet(squat);
      p.store.addSet(bench);
      p.store.finishWorkout();
      await p.show();
      expect(await titleAction(t, squat, 'Move down'), isTrue);
      expect(p.store.plan!.days.first.exercises, [bench, squat]);
    });
  });
}
