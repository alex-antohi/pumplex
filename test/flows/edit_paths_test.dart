// The old edit paths are gone (docs/tickets/home-cards/04-remove-edit-paths.md,
// D483, D487-D493): no SWAP, no variant chips, no pencil, no EDIT sheet, no
// NOT IN THE PLAN, no XP cap; several variants a day; no empty day.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/plan.dart';
import 'package:gym_app/store.dart';
import 'package:gym_app/views/forge.dart' show forgeShown;

import '../fixtures/fonts.dart' show loadFonts;
import 'support.dart';

const inclineBarbell = 'Barbell_Incline_Bench_Press_-_Medium_Grip';
const inclineDumbbell = 'Incline_Dumbbell_Press';

/// The two phone sizes, with their insets.
const sizes = [Size(360, 780), Size(360, 791)];

void phoneSize(WidgetTester t, Size size) {
  t.view.physicalSize = size * 3;
  t.view.padding = const FakeViewPadding(top: 108, bottom: 144);
  t.view.viewPadding = const FakeViewPadding(top: 108, bottom: 144);
}

String chalkKey(String id) => exerciseCatalog.groupKeyOf(id);

List<String> exercisesOf(Phone p, String day) => p.store.questTemplate(p.store.plan!.dayById(day)!);

void main() {
  // FORGE is hidden in the app (launch cut); these tests bring its entries back.
  setUp(() => forgeShown = true);
  tearDown(() => forgeShown = false);
  flowSetUp();

  group('no pencil, no SWAP, no chips, no NOT IN THE PLAN (D487-D489)', () {
    testWidgets('a card has its title and its rows only (no counter, D527)', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      expect(inSection(squat, 'exercise-title'), findsOneWidget);
      expect(inSection(squat, 'card-counter'), findsNothing);
      expect(k('today-edit'), findsNothing);
      await tapOn(t, inSection(squat, 'exercise-title'));
      expect(find.byType(BottomSheet), findsNothing, reason: 'a tap on the title opens nothing');
    });
  });

  group('REMOVE for a screen reader (D479, D484)', () {
    testWidgets('no logged set: the exercise goes at once, from the day too', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      expect(await titleAction(t, squat, 'REMOVE'), isTrue);
      expect(k('today-remove-confirm'), findsNothing);
      expect(section(squat), findsNothing);
      expect(exercisesOf(p, 'd1'), [bench]);
    });

    testWidgets('with logged sets: one question; KEEP keeps, REMOVE takes the sets and their XP', (t) async {
      final p = await phone(t, plan: threeDays(), at: plainXpTime([squat, bench]));
      await p.open();
      p.store.addPlannedSet(squat); // a new exercise plans one row (D505)
      await frames(t);
      await logSet(t);
      await logSet(t);
      await titleAction(t, squat, 'REMOVE');
      expect(find.text('REMOVE ${nameOf(squat)}?'), findsOneWidget);
      expect(find.text('ITS 2 SETS GO TOO.'), findsOneWidget);
      await tapKey(t, 'today-remove-cancel');
      expect(p.store.setsToday(squat), 2);

      await titleAction(t, squat, 'REMOVE');
      await tapKey(t, 'today-remove-confirm');
      expect(section(squat), findsNothing);
      expect(exercisesOf(p, 'd1'), [bench]);
      expect(p.store.started, isFalse, reason: 'no set left: a draft again (D457)');
      expect(p.store.totalXp, 0);
    });

    testWidgets('the only exercise: the day goes too, and + NEW WORKOUT shows', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await tapKey(t, 'day-sq-d3');
      final day = dayName(p, 'd3');
      await titleAction(t, deadlift, 'REMOVE');
      expect(find.text('$day GOES TOO.'), findsOneWidget);
      await tapKey(t, 'today-remove-confirm');
      expect(p.store.plan!.dayById('d3'), isNull);
      expect(p.store.cardKey, LogStore.newKey);
      expect(k('day-reorder-list'), findsOneWidget);
    });

    testWidgets('the only exercise with a set: one question for both', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await tapKey(t, 'day-sq-d3');
      final day = dayName(p, 'd3');
      await tapOn(t, inSection(deadlift, 'set-row-0')); // a greyed page has no open row (D501)
      await logSet(t);
      await titleAction(t, deadlift, 'REMOVE');
      expect(find.text('ITS 1 SET AND $day GO TOO.'), findsOneWidget);
      await tapKey(t, 'today-remove-confirm');
      expect(p.store.started, isFalse);
      expect(p.store.plan!.dayById('d3'), isNull);
    });

    testWidgets('the only card of LAST TIME has no REMOVE (D486)', (t) async {
      final p = await phone(t);
      pastWorkout(p, {bench: 1});
      await p.open();
      expect(await titleAction(t, bench, 'REMOVE'), isFalse);
    });

    testWidgets('a removal on LAST TIME makes DAY 1 of what stays (D470)', (t) async {
      final p = await phone(t);
      pastWorkout(p, {bench: 1, curl: 1});
      await p.open();
      await titleAction(t, bench, 'REMOVE');
      expect(exercisesOf(p, p.store.plan!.days.single.id), [curl]);
    });
  });

  group('variants as separate cards (D490, D492)', () {
    testWidgets('two variants of one exercise are two cards with their full names', (t) async {
      expect(chalkKey(inclineBarbell), chalkKey(inclineDumbbell), reason: 'one exercise');
      for (final size in sizes) {
        final p = await phone(t,
            plan: Plan([const PlanDay(id: 'd1', kind: 'push', exercises: [inclineBarbell, inclineDumbbell])]));
        phoneSize(t, size);
        bigRomanian(t);
        await p.open();
        for (final id in [inclineBarbell, inclineDumbbell]) {
          await t.ensureVisible(section(id));
          await frames(t);
          expect(t.widget<Text>(inSection(id, 'exercise-title')).data, nameOf(id));
        }
        expect(t.takeException(), isNull);
      }
    });

    testWidgets('CHALK opens the exercise on its default variant, also when the day holds another', (t) async {
      final p = await phone(t, plan: Plan([const PlanDay(id: 'd1', kind: 'push', exercises: [inclineDumbbell])]));
      await p.open();
      await tapKey(t, 'today-open-chalk');
      final card = k('chalk-card-${chalkKey(inclineDumbbell)}');
      expect(find.descendant(of: card, matching: k('chalk-result-add-$bench')), findsOneWidget);
    });

    testWidgets('the same variant once a day: CHALK shows IN THE DAY', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await tapKey(t, 'today-open-chalk');
      final shown = k('chalk-result-today-$bench');
      expect(find.descendant(of: shown, matching: find.text('IN THE DAY')), findsOneWidget);
      expect(k('chalk-result-add-$bench'), findsNothing);
    });
  });

  testWidgets('every logged set earns XP, past 10 too, and no +1 SET (D491)', (t) async {
    final p = await phone(t, plan: threeDays(), at: plainXpTime([squat]));
    await p.open();
    for (var i = 0; i < 12; i++) {
      // Past the planned rows the open set goes on to the next exercise.
      if (p.store.openSet?.id != squat) await tapOn(t, inSection(squat, 'set-more'));
      await logSet(t);
    }
    expect(p.store.setsToday(squat), 12);
    expect(p.store.totalXp, 12 * 10 + 50);
    expect(find.text('+1 SET'), findsNothing);
  });

  group('a forged exercise is edited in FORGE, from CHALK (D488)', () {
    testWidgets('its CHALK card has the edit icon; SAVE changes it', (t) async {
      final p = await phone(t, plan: threeDays());
      final move = p.store.forge({'move.curl', 'tool.dumbbell'}, 'biceps', null, toToday: false);
      await p.open();
      await tapKey(t, 'today-open-chalk');
      await tapKey(t, 'chalk-forge-edit-${move.id}');
      expect(k('forge-card'), findsOneWidget);
      await tapKey(t, 'forge-it');
      expect(k('forge-card'), findsNothing);
      expect(k('chalk-sheet'), findsOneWidget, reason: 'SAVE returns to CHALK');
      expect(p.store.forged.single.id, move.id);
    });

    testWidgets('a long forged name is one line beside the edit icon', (t) async {
      await loadFonts();
      final p = await phone(t, plan: threeDays());
      final move = p.store.forge({'tool.dumbbell'}, 'shoulders', null, typed: 'overhead raise', toToday: false);
      await p.open();
      await tapKey(t, 'today-open-chalk');
      final name = find.descendant(of: k('chalk-card-${move.id}'), matching: find.text(move.name.toUpperCase()));
      await t.ensureVisible(name);
      await frames(t);
      // One line of the 20 sp title: its height is under two lines.
      expect(t.getSize(name).height, lessThan(40), reason: move.name);
      expect(t.takeException(), isNull);
    });

    testWidgets('an exercise of the list has no edit icon', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await tapKey(t, 'today-open-chalk');
      expect(kPrefix('chalk-forge-edit-'), findsNothing);
    });
  });

  testWidgets('on a one-off card CHALK says IN TODAY, also with a plan', (t) async {
    final p = await phone(t, plan: threeDays());
    p.store.openCard(LogStore.freeKey);
    await p.show();
    await tapKey(t, 'today-open-chalk');
    await tapOn(t, kPrefix('chalk-result-add-').first);
    expect(find.text('IN TODAY'), findsOneWidget);
    expect(find.text('IN THE DAY'), findsNothing);
  });

  group('no empty day (D483)', () {
    testWidgets('+ NEW WORKOUT closed with no pick makes nothing', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await tapKey(t, 'day-sq-new');
      await openNewDay(t);
      expect(k('chalk-sheet'), findsOneWidget);
      expect(p.store.plan!.days.length, 3, reason: 'no day yet');
      await tapKey(t, 'chalk-back-today');
      expect(p.store.plan!.days.length, 3);
      expect(p.store.cardKey, LogStore.newKey);
    });

    testWidgets('the first pick makes the day; the next one joins it', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await tapKey(t, 'day-sq-new');
      await openNewDay(t);
      final picked = <String>[];
      Future<void> pickOne() async {
        final add = kPrefix('chalk-result-add-').first;
        picked.add((t.widget(add).key! as ValueKey<String>).value.substring('chalk-result-add-'.length));
        await tapOn(t, add);
      }

      await pickOne();
      expect(p.store.plan!.days.length, 4);
      await pickOne();
      await tapKey(t, 'chalk-back-today');
      expect(p.store.plan!.days.length, 4);
      expect(exercisesOf(p, p.store.cardKey), picked);
    });

    testWidgets('with no plan, + NEW WORKOUT closed with no pick makes no plan', (t) async {
      final p = await phone(t);
      pastWorkout(p, {bench: 1});
      await p.open();
      await tapKey(t, 'day-sq-new');
      await openNewDay(t);
      await tapKey(t, 'chalk-back-today');
      expect(p.store.plan, isNull);
    });
  });

  group('old data: a NOT IN THE PLAN exercise with sets (D493)', () {
    /// An open workout of d1 with 2 squat sets and 1 curl set, the curl not
    /// in the day, as the old app saved it.
    Future<String> oldWorkout(WidgetTester t) async {
      final p = await phone(t,
          plan: Plan([const PlanDay(id: 'd1', kind: 'push', exercises: [squat, curl, bench])]));
      p.store.openCard('d1');
      for (final id in [squat, squat, curl]) {
        p.store.setNextSetLog(id, kg: 40, reps: 8);
        p.store.addSet(id);
      }
      return p.prefs.getString(LogStore.openSessionKey)!;
    }

    testWidgets('at app open it joins the end of its plan day, once', (t) async {
      final open = await oldWorkout(t);
      final p = await phone(t, extra: {
        LogStore.openSessionKey: open,
        LogStore.planKey: jsonEncode(threeDays().toJson()),
      });
      await p.open();
      expect(exercisesOf(p, 'd1'), [squat, bench, curl]);
      expect(section(curl), findsOneWidget);
      expect(p.store.setsToday(curl), 1);
      await p.open();
      expect(exercisesOf(p, 'd1'), [squat, bench, curl]);
    });

    testWidgets('the same after LOAD BACKUP, with the backup version as before', (t) async {
      final open = await oldWorkout(t);
      final p = await phone(t, plan: threeDays());
      final file = jsonDecode(p.store.backupJson()) as Map<String, dynamic>;
      file[LogStore.openSessionKey] = jsonDecode(open);
      await p.store.importBackup(jsonEncode(file));
      await p.show();
      expect(exercisesOf(p, 'd1'), [squat, bench, curl]);
      expect((jsonDecode(p.store.backupJson()) as Map)['version'], file['version']);
    });
  });
}
