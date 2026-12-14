// The DAY sheet (D390) and BUILD A PLAN (D389, D432): what the PLAN sheet did
// for a day and for the plan, on the card now. Plus the app keyboard of the
// day name (D173, D197).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/plan.dart';
import 'package:gym_app/pumplex.dart';
import 'package:gym_app/store.dart';
import 'package:gym_app/views/area_signs.dart' show DaySign;
import 'package:gym_app/views/forge.dart' show ArcadeKeyboard;

import 'flows/support.dart';

Plan twoDays() => Plan(threeDays().days.take(2).toList());

String nameText(WidgetTester t) => t.widget<Text>(k('day-name-text')).data!;

Future<void> openDay(WidgetTester t) => tapKey(t, 'day-edit');

bool off(WidgetTester t, String key) => t.widget<BrutalButton>(k(key)).onTap == null;

/// The rack with none of the class tools.
const noGear = {LogStore.myGearKey: '{"added":[],"removed":["barbell","ezbar","dumbbell","kettlebell","bodyweight"]}'};

void main() {
  flowSetUp();

  group('the DAY sheet (D390)', () {
    testWidgets('the name: the app keyboard; OK saves; empty goes back to DAY n', (t) async {
      final p = await phone(t, plan: twoDays());
      await p.open();
      await openDay(t);
      expect(nameText(t), 'DAY 1');
      await tapKey(t, 'day-name');
      expect(find.byType(ArcadeKeyboard), findsOneWidget);
      await tapKey(t, 'key-A');
      await tapKey(t, 'key-B');
      await tapKey(t, 'key-ok');
      expect(find.byType(ArcadeKeyboard), findsNothing);
      expect(nameText(t), 'AB');
      expect(dayTitle(t), 'AB');
      await tapKey(t, 'day-name');
      await tapKey(t, 'key-del');
      await tapKey(t, 'key-del');
      await tapKey(t, 'key-ok');
      expect(nameText(t), 'DAY 1');
      expect(p.store.plan!.days.first.name, isNull);
    });

    testWidgets('MOVE EARLIER / LATER: off at the ends; the card stays on its day', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await openDay(t);
      expect(off(t, 'day-earlier'), isTrue);
      await tapKey(t, 'day-later');
      await tapKey(t, 'day-later');
      expect(off(t, 'day-later'), isTrue);
      expect(p.store.plan!.days.map((d) => d.id), ['d2', 'd3', 'd1']);
      await tapKey(t, 'day-done');
      expect(p.store.cardKey, 'd1');
      expect(cardName(t), nameOf(squat));
    });

    testWidgets('REMOVE DAY asks: KEEP keeps it, REMOVE takes it out', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await openDay(t);
      await tapKey(t, 'day-remove');
      expect(find.text('REMOVE THIS DAY?'), findsOneWidget);
      await tapKey(t, 'day-remove-cancel');
      expect(p.store.plan!.days.length, 3);
      await tapKey(t, 'day-remove');
      await tapKey(t, 'day-remove-confirm');
      expect(k('day-sheet'), findsNothing);
      expect(p.store.plan!.days.map((d) => d.id), ['d2', 'd3']);
      expect(p.store.cardKey, 'd2');
    });

    testWidgets('a LAST TIME card: the sign opens the sheet; SAVE AS PLAN DAY opens the new day', (t) async {
      final p = await phone(t, plan: twoDays());
      pastWorkout(p, {curl: 1});
      await p.open();
      await t.ensureVisible(k('day-row-last'));
      await tapKey(t, 'day-row-last');
      await openDay(t);
      expect(k('day-remove'), findsNothing);
      await tapKey(t, 'day-save');
      expect(k('day-sheet'), findsNothing);
      expect(p.store.plan!.days.length, 3);
      expect(p.store.plan!.days.last.exercises, [curl]);
      expect(p.store.cardKey, p.store.plan!.days.last.id);
      expect(p.savedWorkoutOpen, isFalse);
    });

    testWidgets('a one-off card with no exercise: the sign takes no tap', (t) async {
      final p = await phone(t, plan: twoDays());
      p.store.openCard(LogStore.freeKey);
      await p.show();
      expect(t.widget<DaySign>(k('day-edit')).onTap, isNull);
      await openDay(t);
      expect(k('day-sheet'), findsNothing);
    });

    testWidgets('JUST TODAY starts empty: the earlier picks go', (t) async {
      final p = await phone(t, plan: twoDays());
      p.store.openCard(LogStore.freeKey);
      p.store.addToToday(curl);
      await p.open();
      await tapKey(t, 'day-row-new');
      await tapKey(t, 'dialogue-just-today');
      await phoneBack(t);
      expect(p.store.todayIds, isEmpty);
      expect(p.store.pickedMoves, isEmpty);
    });
  });

  group('BUILD A PLAN (D389, D432)', () {
    testWidgets('days with exercises, day 1 open; the CHALK focus ARMS is in each day', (t) async {
      final p = await phone(t);
      p.store.setPlanFocus({'arms'});
      await p.open();
      await tapKey(t, 'today-build-plan');
      final days = p.store.plan!.days;
      expect(days.length, greaterThanOrEqualTo(2));
      for (final d in days) {
        final arms = d.exercises!.where((id) => bodyPartOf(exerciseCatalog.byId[id]!.muscle)?.id == 'arms');
        expect(arms, isNotEmpty, reason: '${d.kind}: ${d.exercises}');
      }
      expect(p.store.cardKey, days.first.id);
      expect(k('day-title'), findsOneWidget);
    });

    testWidgets('with no plan but a past workout it is at the end of the list', (t) async {
      final p = await phone(t);
      pastWorkout(p, {curl: 1});
      await p.open();
      // Under the LAST TIME exercise, in the end block.
      expect(t.getRect(k('today-build-plan')).top, greaterThanOrEqualTo(t.getRect(section(curl)).bottom));
      await tapKey(t, 'today-build-plan');
      expect(p.store.plan, isNotNull);
      expect(p.store.cardKey, p.store.plan!.days.first.id);
    });

    testWidgets('with no gear the rack opens first; a tool and its BUILD A PLAN build', (t) async {
      final p = await phone(t, extra: noGear);
      await p.open();
      await tapKey(t, 'today-build-plan');
      expect(k('chalk-gear-rack'), findsOneWidget);
      expect(off(t, 'gear-build'), isTrue);
      await tapKey(t, 'chalk-tool.dumbbell');
      await tapKey(t, 'gear-build');
      expect(k('chalk-gear-rack'), findsNothing);
      expect(p.store.plan, isNotNull);
    });

    testWidgets('the rack closed with no BUILD A PLAN builds nothing', (t) async {
      final p = await phone(t, extra: noGear);
      await p.open();
      await tapKey(t, 'today-build-plan');
      await phoneBack(t);
      expect(p.store.plan, isNull);
    });
  });

  group('360 x 780 dp at text scale 1.6 in Romanian', () {
    testWidgets('the DAY sheet of a plan day and its keyboard fit', (t) async {
      bigRomanian(t);
      final p = await phone(t, plan: threeDays());
      await p.open();
      await openDay(t);
      expect(t.takeException(), isNull);
      await t.ensureVisible(k('day-done'));
      await frames(t);
      expect((Offset.zero & const Size(360, 780)).contains(t.getRect(k('day-done')).center), isTrue);
      await tapKey(t, 'day-name');
      expect(t.takeException(), isNull);
    });

    testWidgets('SAVE AS PLAN DAY, the list end with no plan and the gear rack fit', (t) async {
      bigRomanian(t);
      final p = await phone(t, extra: noGear);
      pastWorkout(p, {curl: 1});
      await p.open();
      await openDay(t);
      expect(t.takeException(), isNull);
      await phoneBack(t);
      await tapKey(t, 'today-build-plan');
      expect(t.takeException(), isNull);
      await t.ensureVisible(k('gear-build'));
      await frames(t);
      expect((Offset.zero & const Size(360, 780)).contains(t.getRect(k('gear-build')).center), isTrue);
    });
  });
}
