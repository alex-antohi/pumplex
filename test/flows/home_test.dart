// HOME and the workout: opening order, the draft, the first set, the day rows,
// the list of the day, LOG SET, the Buddy (user stories 1-9, 16b-19; D374, D375, D379-D381,
// D422, D426, D434; the list: docs/tickets/home-list, D440-D461).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/pumplex.dart' show BrutalButton;

import 'package:gym_app/game/plan.dart';
import 'package:gym_app/views/set_rows.dart' show setRowHeight;
import 'package:gym_app/views/area_scene.dart';
import 'package:gym_app/views/sprite.dart';

import '../open_chalk_helper.dart';
import 'other_days_test.dart' show loadRealFonts;
import 'support.dart';

void main() {
  flowSetUp();

  /// A new exercise plans one row (D505): this plans [n] rows of [id].
  Future<void> rows(WidgetTester t, Phone p, String id, int n) async {
    while (p.store.plannedSets(id) < n) {
      p.store.addPlannedSet(id);
    }
    await frames(t);
  }

  group('the 4 opening cases (D375)', () {
    testWidgets('an open workout wins over the next plan day', (t) async {
      final p = await phone(t, plan: threeDays());
      p.store.openCard('d3');
      p.store.addSet(deadlift);
      await p.open();
      await rows(t, p, deadlift, 2); // its only planned row is logged
      expect(k('complete-quest'), findsOneWidget, reason: 'FINISH: a workout is open');
      expect(cardName(t), nameOf(deadlift));
      expect(inSection(deadlift, 'set-row-0'), findsOneWidget);
    });

    testWidgets("with a plan and no open workout: today's plan day, with its set ladder", (t) async {
      final p = await phone(t, plan: threeDays());
      pastWorkout(p, {squat: 2}, day: 'd1');
      await p.open();
      expect(dayTitle(t), dayName(p, 'd2'));
      expect(todayShown, findsOneWidget);
      expect(cardName(t), nameOf(row));
      expect(inSection(row, 'set-row-0'), findsOneWidget);
      expect(k('open-set'), findsOneWidget);
      expect(k('dialogue-done'), findsNothing);
      expect(t.widget<BrutalButton>(k('complete-quest')).onTap, isNull, reason: 'FINISH is greyed and off before the first set (D692)');
    });

    testWidgets('with no plan but a past workout: LAST TIME with its exercises and last values', (t) async {
      final p = await phone(t);
      pastWorkout(p, {bench: 1, curl: 1}, kg: 47.5);
      await p.open();
      expect(dayTitle(t), 'LAST TIME');
      expect(cardName(t), nameOf(bench));
      expect(find.textContaining('47.5'), findsWidgets);
      await logSet(t);
      expect(p.store.started, isTrue, reason: '1 swipe (D375, D506)');
      expect(p.store.openSession!.exercises.single.log.first.kg, 47.5);
    });

    testWidgets('with no plan and no history: an empty card with ADD EXERCISE', (t) async {
      final p = await phone(t);
      await p.open();
      expect(k('today-empty-card'), findsOneWidget);
      expect(find.text('TAP FOR NEW EXERCISE'), findsOneWidget);
      expect(k('complete-quest'), findsNothing, reason: 'an empty card has no FINISH');
      expect(p.savedWorkoutOpen, isFalse);
    });

    testWidgets('with no plan and no history BUILD A PLAN FOR ME is in the Menu, not on the empty card (D389, ticket 11)', (t) async {
      final p = await phone(t);
      await p.open();
      expect(k('today-build-plan'), findsNothing);
      expect(find.text('BUILD A PLAN FOR ME'), findsNothing);
      await tapKey(t, 'menu-open');
      expect(k('menu-build-plan'), findsOneWidget);
      expect(find.text('BUILD A PLAN FOR ME'), findsOneWidget);
    });
  });

  group('the first LOG SET starts the workout (D374)', () {
    testWidgets('a returning player logs a set in 1 swipe from app open', (t) async {
      final p = await phone(t, plan: threeDays());
      pastWorkout(p, {squat: 2}, day: 'd3'); // history gives the reps (D468)
      await p.open();
      expect(find.text('START WORKOUT'), findsNothing);
      await logSet(t);
      expect(p.store.started, isTrue);
      expect(p.store.openSession!.totalSets, 1);
      expect(k('complete-quest'), findsOneWidget);
    });

    testWidgets('looking around saves nothing: no workout after a day change and an app restart', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await tapKey(t, 'day-sq-d3');
      await tapKey(t, 'workout-character');
      expect(p.savedWorkoutOpen, isFalse);
      await p.open();
      expect(p.store.started, isFalse);
      expect(p.store.history, isEmpty);
      expect(dayTitle(t), dayName(p, 'd1'), reason: 'today again: looking moves no plan pointer');
    });
  });

  group('the day pages (D448, D450, D455)', () {
    testWidgets('a page opens that day with its ladder, also when the days share an exercise (D374, D448)',
        (t) async {
      final p = await phone(t,
          plan: Plan([
            const PlanDay(id: 'd1', kind: 'push', exercises: [squat, bench]),
            const PlanDay(id: 'd2', kind: 'pull', exercises: [bench, row]),
          ]));
      await p.open();
      await tapKey(t, 'day-sq-d2');
      expect(dayTitle(t), dayName(p, 'd2'));
      expect(inSection(bench, 'set-row-0'), findsOneWidget, reason: 'the open day shows its set ladder');
      expect(k('open-set'), findsNothing, reason: 'not today: no row is open (D501)');
      await tapOn(t, inSection(bench, 'set-row-0'));
      expect(cardName(t), nameOf(bench));
    });

    testWidgets('the other plan days are dots; a tap opens one', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      for (final id in ['d1', 'd2', 'd3', 'new']) {
        expect(k('day-sq-$id'), findsOneWidget, reason: id);
      }
      await tapKey(t, 'day-sq-d3');
      expect(dayTitle(t), dayName(p, 'd3'));
      await tapOn(t, inSection(deadlift, 'set-row-0')); // not today: a tap opens the row (D501)
      expect(cardName(t), nameOf(deadlift));
      await logSet(t);
      expect(p.store.openSession!.exercises.single.exerciseId, deadlift);
    });

    testWidgets('the squares take no tap after the first set and do again after SAVE', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await logSet(t);
      await tapKey(t, 'day-sq-d3');
      expect(dayTitle(t), dayName(p, 'd1'));
      await finishAndSave(t);
      await tapKey(t, 'day-sq-d3');
      expect(dayTitle(t), dayName(p, 'd3'));
    });

    testWidgets('an empty plan day is a page that opens and can be filled', (t) async {
      final p = await phone(t, plan: Plan([...threeDays().days, const PlanDay(id: 'd4', kind: 'full', exercises: [])]));
      await p.open();
      await tapKey(t, 'day-sq-d4');
      expect(k('today-empty-card'), findsOneWidget);
      expect(find.text('TAP FOR NEW EXERCISE'), findsOneWidget);
    });

    testWidgets('the next plan day can be an empty one: it opens with ADD EXERCISE', (t) async {
      final p = await phone(t,
          plan: Plan([threeDays().days.first, const PlanDay(id: 'd2', kind: 'pull', exercises: [])]));
      pastWorkout(p, {squat: 1}, day: 'd1');
      await p.open();
      expect(dayTitle(t), dayName(p, 'd2'));
      expect(k('today-empty-card'), findsOneWidget);
    });

    testWidgets('with a plan there is no LAST TIME page (D450)', (t) async {
      final p = await phone(t, plan: threeDays());
      pastWorkout(p, {curl: 1}, day: 'd1');
      await p.open();
      expect(dayTitle(t), dayName(p, 'd2'));
      expect(k('day-sq-last'), findsNothing);
      expect(find.text('LAST TIME'), findsNothing);
    });

    testWidgets('+ NEW WORKOUT is a page with REORDER DAYS; no PLAN DAY, JUST TODAY or BACK (D455)', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await tapKey(t, 'day-sq-new');
      expect(find.text('REORDER DAYS'), findsOneWidget);
      for (final gone in ['PLAN DAY', 'JUST TODAY', 'BACK']) {
        expect(find.text(gone), findsNothing, reason: gone);
      }
      expect(k('exercise-part'), findsOneWidget);
      expect(k('dialogue-done'), findsNothing);
      await tapKey(t, 'day-sq-d1');
      expect(dayTitle(t), dayName(p, 'd1'));
      expect(p.savedWorkoutOpen, isFalse);
    });

    testWidgets('no + NEW WORKOUT page during a workout (D448)', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await logSet(t);
      await tapKey(t, 'day-sq-new'); // the square stays and takes no tap (D475)
      expect(dayTitle(t), dayName(p, 'd1'));
      expect(k('day-new'), findsNothing);
    });
  });

  group('there is no bar (D508)', () {
    testWidgets('before and during a workout: no LOG SET, no NEXT', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      for (final when in ['before', 'during']) {
        expect(find.text('NEXT'), findsNothing, reason: when);
        expect(k('dialogue-next'), findsNothing, reason: when);
        expect(find.text('LOG SET'), findsNothing, reason: when);
        expect(find.text('HISTORY'), findsNothing, reason: when);
        expect(find.text('EDIT PLAN'), findsNothing, reason: when);
        if (when == 'before') await logSet(t);
      }
    });
  });

  group('the trash on the only set (D457, D422)', () {
    testWidgets('no workout is left, the XP goes back and the draft stays', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await tapKey(t, 'day-sq-d2');
      await tapOn(t, inSection(row, 'set-row-0')); // not today: a tap opens the row (D501)
      await logSet(t);
      expect(p.store.started, isTrue);
      await deleteSet(t, 0, id: row);
      expect(p.store.started, isFalse);
      expect(p.savedWorkoutOpen, isFalse);
      expect(p.store.totalXp, 0);
      expect(shownXp(t), barFor(0));
      expect(t.widget<BrutalButton>(k('complete-quest')).onTap, isNull, reason: 'FINISH is greyed and off before the first set (D692)');
      expect(dayTitle(t), dayName(p, 'd2'), reason: 'back on the same draft');
      expect(k('day-sq-d1'), findsOneWidget, reason: 'the dots come back');
      await p.open();
      expect(p.store.history, isEmpty);
      expect(p.store.started, isFalse);
    });

    testWidgets('the trash of the only set ends the workout on the first day too', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await logSet(t);
      await deleteSet(t, 0, id: squat); // its only row: the open row moved on (D505)
      expect(p.store.started, isFalse);
      expect(p.savedWorkoutOpen, isFalse);
      expect(p.store.totalXp, 0);
      expect(t.widget<BrutalButton>(k('complete-quest')).onTap, isNull, reason: 'FINISH is greyed and off before the first set (D692)');
    });

  });

  group('the Buddy and the bursts (D379, D381, D408)', () {
    testWidgets('a tap on the Buddy cycles facts before the first set, HISTORY one of them', (t) async {
      final p = await phone(t, plan: threeDays());
      pastWorkout(p, {squat: 3}, day: 'd1');
      pastWorkout(p, {row: 1}, day: 'd2');
      pastWorkout(p, {deadlift: 1}, day: 'd3');
      await p.open();
      final said = <String>{};
      for (var i = 0; i < 8; i++) {
        await tapKey(t, 'workout-character');
        said.add(bubble(t));
      }
      expect(said.length, greaterThan(1));
      expect(said.where((s) => s.contains(': 1 workout.')), isNotEmpty, reason: 'the HISTORY fact of $said');
      expect(p.store.started, isFalse, reason: 'a Buddy tap logs nothing (D229)');
      expect(p.savedWorkoutOpen, isFalse);
    });

    testWidgets('in a workout a Buddy tap cycles to HISTORY too (D379)', (t) async {
      final p = await phone(t, plan: threeDays());
      pastWorkout(p, {squat: 2}, day: 'd1');
      await p.open();
      await tapKey(t, 'day-sq-d1');
      await tapOn(t, inSection(squat, 'set-row-0')); // not today: a tap opens the row (D501)
      await logSet(t);
      final said = <String>{};
      for (var i = 0; i < 6; i++) {
        await tapKey(t, 'workout-character');
        said.add(bubble(t));
      }
      expect(said.length, greaterThan(1));
      expect(said.where((s) => s.startsWith('Last time: ')), isNotEmpty, reason: '$said');
      expect(p.store.openSession!.totalSets, 1);
    });

    testWidgets('the first set shows only its own burst: no WORKOUT STARTED!', (t) async {
      final at = plainXpTime([squat]);
      final p = await phone(t, plan: threeDays(), at: at);
      await p.open();
      await logSet(t, settle: 4);
      expect(burst(t), startsWith('FIRST SET!'));
      expect(find.textContaining('WORKOUT STARTED'), findsNothing);
      expect(find.textContaining('WORKOUT\nSTARTED'), findsNothing);
    });
  });

  group('one list of the day (D441, D442, D443)', () {
    testWidgets('all exercises show under the scene, the next directly below, with no NEXT', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      expect(k('dialogue-next'), findsNothing);
      expect(find.text('NEXT'), findsNothing);
      expect(section(squat), findsOneWidget);
      expect(section(bench), findsOneWidget);
      expect(t.getRect(section(bench)).top, moreOrLessEquals(t.getRect(section(squat)).bottom, epsilon: 1));
      expect(k('open-set'), findsOneWidget);
      expect(openExercise(t), squat);
      expect(k('card-counter'), findsNothing); // no "n / m" (D527)
    });

    testWidgets('set rows are 54 dp high, as in the photo', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await rows(t, p, squat, 2);
      expect(t.getRect(inSection(bench, 'set-row-0')).height, setRowHeight);
      expect(t.getRect(inSection(squat, 'set-row-1')).height, setRowHeight);
    });

    testWidgets('LOG SET logs the open row, then the next set, then the next exercise', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await rows(t, p, squat, 3);
      for (var i = 0; i < 3; i++) {
        expect(openExercise(t), squat, reason: 'set $i');
        await logSet(t);
      }
      expect(p.store.setsToday(squat), 3);
      expect(openExercise(t), bench, reason: 'D443: no NEXT');
      await logSet(t);
      expect(p.store.setsToday(bench), 1);
    });
  });

  group('the open row (D453, D454, D458)', () {
    testWidgets('a tap on a later unlogged row opens its exercise and copies nothing; each row keeps its own value; sets log in order', (t) async {
      final p = await phone(t, plan: threeDays());
      p.store.openCard('d1');
      for (final kg in [40.0, 45.0, 50.0]) {
        p.store.setNextSetLog(bench, kg: kg, reps: 8);
        p.store.addSet(bench);
      }
      p.store.finishWorkout();
      p.store.openCard('d1');
      await p.show();
      expect(openExercise(t), isNull, reason: 'not today: no row is open (D501)');
      await tapOn(t, inSection(bench, 'set-row-2'));
      expect(openExercise(t), bench, reason: 'a row of another exercise opens it (D443)');
      expect(p.store.started, isFalse, reason: 'a tap logs nothing');
      await logSet(t);
      expect(p.store.openSession!.exercises.single.log.single.kg, 40, reason: 'the first row has its own load: a tap on row 3 copied nothing');
      expect(p.store.plannedSetLog(bench, 2).kg, 50, reason: 'row 3 keeps its own');
    });

    testWidgets('+ ONE MORE SET adds a row under its exercise and opens it', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await rows(t, p, squat, 3);
      expect(inSection(squat, 'set-row-3'), findsNothing);
      await logSet(t);
      await logSet(t); // the open row is the last planned set (D447)
      await tapOn(t, inSection(squat, 'set-more'));
      expect(inSection(squat, 'set-row-3'), findsOneWidget);
      expect(openExercise(t), squat);
    });

    testWidgets('after the last unlogged set the open row goes to the next below, then from the top; with none there is no open row', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await rows(t, p, bench, 3);
      await rows(t, p, squat, 3);
      await tapOn(t, inSection(bench, 'set-row-0'));
      for (var i = 0; i < 3; i++) {
        await logSet(t);
      }
      expect(openExercise(t), squat, reason: 'from the top (D454)');
      for (var i = 0; i < 3; i++) {
        await logSet(t);
      }
      expect(k('open-set'), findsNothing);
      expect(k('complete-quest'), findsOneWidget);
      expect(k('dialogue-done'), findsNothing, reason: 'no LOG SET (D508)');
      expect(p.store.openSession!.totalSets, 6);
    });

    testWidgets('after an app restart the open exercise is kept, its first unlogged row open', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await rows(t, p, bench, 2);
      await tapOn(t, inSection(bench, 'set-row-0'));
      await logSet(t);
      await p.open();
      await rows(t, p, bench, 2); // the added rows are not kept
      expect(openExercise(t), bench);
      expect(find.descendant(of: k('open-set'), matching: find.text('2')), findsOneWidget);
    });
  });

  group('the end of the list (D449, D451, D460)', () {
    testWidgets('+ ADD EXERCISE is last; FINISH joins it after the first set, and is not on the sign', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await t.ensureVisible(k('today-open-chalk'));
      expect(find.text('TAP FOR NEW EXERCISE'), findsOneWidget);
      expect(t.widget<BrutalButton>(k('complete-quest')).onTap, isNull, reason: 'FINISH is greyed and off before the first set (D692)');
      await logSet(t);
      await t.ensureVisible(k('complete-quest'));
      expect(t.getRect(k('complete-quest')).top, greaterThan(t.getRect(section(bench)).bottom));
    });

    testWidgets('a CHALK pick joins the list end and goes to the plan day; the first card keeps the open row (D500)', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await openChalkSheet(t);
      // picked through the store, as CHALK's + does
      p.store.addToToday(curl);
      await phoneBack(t);
      expect(openExercise(t), squat);
      expect(p.store.plan!.dayById('d1')!.exercises, [squat, bench, curl]);
    });

    testWidgets('the sign names the day; a tap opens the app keyboard', (t) async {
      await loadRealFonts(); // the test font is much wider than Anton; the TODAY button stays on today (D503)
      final p = await phone(t, plan: threeDays());
      await p.open();
      expect(dayTitle(t), dayName(p, 'd1'));
      expect(k('day-progress'), findsNothing, reason: 'no x/x (D690)');
      await tapKey(t, 'day-edit');
      expect(k('arcade-keyboard'), findsOneWidget);
      await tapKey(t, 'key-ok');
      await frames(t);
      await logSet(t);
      expect(k('day-progress'), findsNothing);
      await tapKey(t, 'day-edit');
      expect(k('arcade-keyboard'), findsOneWidget);
    });

    testWidgets('a plan day removed in a workout keeps every exercise of the list', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      p.store.addToToday(curl);
      await frames(t);
      await logSet(t);
      expect(p.store.started, isTrue);
      p.store.removePlanDay('d1'); // the lift is off in a workout; the store rule stays
      await frames(t);
      expect(p.store.plan!.dayById('d1'), isNull);
      expect(p.store.todayIds, [squat, bench, curl]);
      for (final id in [squat, bench, curl]) {
        expect(section(id), findsOneWidget, reason: id);
      }
      expect(p.store.openSession!.totalSets, 1);
    });
  });

  group('the list moves only when the open row is hidden (D444, D459)', () {
    Plan long() => Plan([
          const PlanDay(id: 'd1', kind: 'full', exercises: [squat, bench, row, curl, deadlift]),
        ]);

    double offset(WidgetTester t) =>
        t.state<ScrollableState>(find.descendant(of: k('exercise-list'), matching: find.byType(Scrollable)).first).position.pixels;

    testWidgets('no jump while the open row is in view', (t) async {
      final p = await phone(t, plan: long());
      await p.open();
      await logSet(t);
      expect(offset(t), 0);
    });

    testWidgets('an open row scrolled out of view comes back to be swiped (D506), then the list shows the next open row', (t) async {
      final p = await phone(t, plan: long());
      await p.open();
      await setReps(t);
      await t.drag(k('exercise-list'), const Offset(0, -900));
      await frames(t);
      expect(openSwipe.hitTestable(), findsNothing, reason: 'out of view');
      await logSet(t);
      expect(p.store.setsToday(squat), 1);
      final view = t.getRect(k('exercise-list'));
      final open = t.getRect(k('open-set'));
      expect(open.top, greaterThanOrEqualTo(view.top - 0.5));
      expect(open.bottom, lessThanOrEqualTo(view.bottom + 0.5));
    });

    testWidgets('a drag on the open row scrolls the list, like any other row (D463)', (t) async {
      final p = await phone(t, plan: long());
      await p.open();
      final open = t.getRect(k('open-set'));
      await t.dragFrom(Offset(open.left + 20, open.top + 10), const Offset(0, -300));
      await frames(t);
      expect(offset(t), greaterThan(0));
    });
  });

  group('the scene keeps one height (D440) and follows the open row (D461)', () {
    testWidgets('the scene and the lifter never move, with any number of sets', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      final scene = t.getRect(find.byType(AreaScene));
      final lifter = t.getRect(find.byType(CharacterSprite));
      expect(await logEveryOpenSet(t), 2, reason: 'squat and bench: one planned set each');
      expect(p.store.openSession!.totalSets, 2);
      for (var i = 0; i < 3; i++) {
        await tapOn(t, inSection(squat, 'set-more'));
        await logSet(t);
      }
      expect(t.getRect(find.byType(AreaScene)), scene);
      expect(t.getRect(find.byType(CharacterSprite)), lifter);
    });

    testWidgets('the marks are the open exercise sets', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await logSet(t);
      expect(t.widget<AreaScene>(find.byType(AreaScene)).count, 1);
      await tapOn(t, inSection(bench, 'set-row-0'));
      expect(t.widget<AreaScene>(find.byType(AreaScene)).count, 0);
    });
  });

  testWidgets('HOME uses one word for one thing: no REMOVE word on a set row, no DELETE, session or move nouns (D413-D415, D635)', (t) async {
    final p = await phone(t, plan: threeDays());
    await p.open();
    await logSet(t);
    for (final word in ['SESSION', 'DELETE', 'NEXT MOVE', 'DIFFICULTY', 'Sweat Rookie']) {
      expect(find.textContaining(word), findsNothing, reason: word);
    }
    expect(find.textContaining('REMOVE'), findsNothing, reason: 'a set row has no trash');
    expect(find.textContaining('DELETE'), findsNothing, reason: 'DELETE is only for the character (D414)');
    expect(find.text('DONE'), findsNothing, reason: 'a set row has no DONE');
    expect(inSection(squat, 'set-check-0'), findsOneWidget, reason: 'the logged set keeps its check');
    expect(p.store.openSession!.totalSets, 1);
  });

  testWidgets('HOME fits 360 x 780 dp in Romanian at text scale 1.6, before and in a workout', (t) async {
    bigRomanian(t);
    final p = await phone(t, plan: threeDays());
    pastWorkout(p, {squat: 2}, day: 'd1');
    await p.open();
    expect(t.takeException(), isNull);
    final screen = Offset.zero & const Size(360, 780);
    for (final key in ['exercise-part']) {
      final r = t.getRect(k(key));
      expect(screen.contains(r.topLeft) && screen.contains(r.bottomRight - const Offset(0.5, 0.5)), isTrue, reason: key);
    }
    await logSet(t);
    expect(t.takeException(), isNull);
    await t.ensureVisible(k('complete-quest'));
    await frames(t);
    expect(screen.contains(t.getRect(k('complete-quest')).center), isTrue);
    await deleteSet(t, 0, id: row);
    await tapKey(t, 'day-sq-new');
    expect(t.takeException(), isNull);
  });
}
