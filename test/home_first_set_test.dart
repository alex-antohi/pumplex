// HOME is one state (D374, D375, D380, D422, D426, D434): the open card is a
// draft workout. The first LOG SET starts the workout; before it nothing is
// saved; the trash on the only set goes back to the draft (D446, D457).

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/game/plan.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/labels.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/store.dart';
import 'flows/support.dart' show trashSet;

const _profile = Profile(
  character: Character(sex: 'female', height: 80, muscle: 100, fat: 0),
  classId: 'paladin',
  difficultyId: 'sweat',
  areaId: 'gainsgard',
);

Finder _k(String key) => find.byKey(ValueKey(key));

Future<void> _frames(WidgetTester t, [int n = 20]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _tap(WidgetTester t, String key) async {
  await t.ensureVisible(_k(key));
  await t.tap(_k(key));
  await _frames(t);
}

String _text(WidgetTester t, String key) => t.widget<Text>(_k(key)).data!;

/// The texts under [key].
List<String> _texts(WidgetTester t, String key) =>
    [for (final w in t.widgetList<Text>(find.descendant(of: _k(key), matching: find.byType(Text)))) w.data ?? ''];

void main() {
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  setUp(() => I18n.instance.useJson(langFiles));
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));

  var now = DateTime(2026, 11, 21, 10);
  late SharedPreferences prefs;

  /// A store on a 360 x 780 dp phone. [plan]: push, pull, legs; [past]: one
  /// workout of day 1 (or of one move, with no plan) two days ago.
  Future<LogStore> newStore(WidgetTester t, {bool plan = true, bool past = false}) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    now = DateTime(2026, 11, 21, 10);
    SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile.toJson()), LogStore.planAskedKey: true});
    prefs = await SharedPreferences.getInstance();
    var store = LogStore(prefs, clock: () => now);
    if (plan) {
      store.setPlan(Plan([
        for (final (i, kind) in ['push', 'pull', 'legs'].indexed)
          PlanDay(id: 'd${i + 1}', kind: kind, exercises: buildDay(kind, difficulty: store.difficulty, fits: store.fitsMyGear)),
      ]));
    }
    if (past) {
      if (plan) store.openCard('d1');
      final id = plan ? store.todayIds.first : store.sideQuest.first;
      if (!plan) store.addToToday(id);
      store.setNextSetLog(id, kg: 40, reps: 8);
      store.addSet(id);
      store.finishWorkout();
      now = DateTime(2026, 11, 23, 10);
      store = LogStore(prefs, clock: () => now);
    }
    return store;
  }

  Future<void> pump(WidgetTester t, LogStore store) async {
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
  }

  Future<LogStore> open(WidgetTester t, {bool plan = true, bool past = false}) async {
    final store = await newStore(t, plan: plan, past: past);
    await pump(t, store);
    return store;
  }

  testWidgets('with a plan: today opens with the list and LOG SET; nothing is saved before the set; 1 tap logs it', (t) async {
    final store = await open(t, past: true);
    expect(_text(t, 'day-title'), 'DAY 2');
    expect(_k('day-today'), findsOneWidget);
    final first = _k('section-${store.todayIds.first}');
    expect(find.descendant(of: first, matching: _k('set-rows')), findsOneWidget);
    expect(find.descendant(of: first, matching: _k('open-set')), findsOneWidget);
    expect(_k('open-set'), findsOneWidget, reason: 'one open row in the list');
    expect(_k('dialogue-next'), findsNothing);
    expect(_k('dialogue-start'), findsNothing);
    expect(_k('complete-quest'), findsNothing);
    expect(store.started, isFalse);
    expect(prefs.containsKey(LogStore.openSessionKey), isFalse);

    // Closed and opened again: still no workout.
    await t.pumpWidget(const SizedBox());
    final again = LogStore(prefs, clock: () => now);
    await pump(t, again);
    expect(again.started, isFalse);

    await _tap(t, 'dialogue-done');
    expect(again.started, isTrue);
    expect(again.openSession!.totalSets, 1);
    expect(again.openSession!.from?.planDayId, 'd2');
    expect(prefs.containsKey(LogStore.openSessionKey), isTrue);
    expect(_k('complete-quest'), findsOneWidget);
  });

  testWidgets('no plan, a past workout: LAST TIME opens with its values; 1 tap logs it', (t) async {
    final store = await open(t, plan: false, past: true);
    expect(_text(t, 'day-title'), 'LAST TIME');
    final id = store.todayIds.single;
    expect(store.nextSetLog(id).kg, 40);
    await _tap(t, 'dialogue-done');
    expect(store.openSession!.from?.kind, 'last');
    expect(store.setLogs(id).single.kg, 40);
  });

  testWidgets('no plan, no workouts: an empty card with ADD EXERCISE and BUILD A PLAN, no rows', (t) async {
    final store = await open(t, plan: false);
    expect(_text(t, 'day-title'), 'NO PLAN');
    expect(_k('today-open-chalk'), findsOneWidget);
    expect(_k('today-build-plan'), findsOneWidget);
    expect(_k('day-row-new'), findsNothing);
    expect(store.started, isFalse);
  });

  testWidgets('an open workout opens first', (t) async {
    final store = await newStore(t, past: true);
    store.openCard('d3');
    store.addSet(store.todayIds.first);
    await pump(t, LogStore(prefs, clock: () => now));
    expect(_k('complete-quest'), findsOneWidget);
    expect(_text(t, 'day-title'), 'DAY 3');
    expect(_k('day-row-d1'), findsNothing);
  });

  testWidgets('the other days are rows, LAST TIME stays with a plan; a tap swaps the card; rows fold after the first set', (t) async {
    final store = await open(t, past: true);
    for (final k in ['day-row-d3', 'day-row-d1', 'day-row-last', 'day-row-new']) {
      expect(_k(k), findsOneWidget, reason: k);
    }
    expect(_k('day-row-d2'), findsNothing);
    await _tap(t, 'day-row-d3');
    expect(_text(t, 'day-title'), 'DAY 3');
    expect(_k('day-today'), findsNothing);
    expect(_k('day-row-d2'), findsOneWidget);
    expect(store.todayIds, store.questTemplate(store.plan!.dayById('d3')!));
    expect(store.started, isFalse);

    await _tap(t, 'dialogue-done');
    expect(store.openSession!.from?.planDayId, 'd3');
    for (final k in ['day-row-d1', 'day-row-d2', 'day-row-last', 'day-row-new']) {
      expect(_k(k), findsNothing, reason: k);
    }
  });

  for (final (lang, scale) in [('en', 1.0), ('ro', 1.6)]) {
    testWidgets('at 360 x 780 ($lang, text $scale), LAST TIME and + NEW WORKOUT both show in full', (t) async {
      I18n.instance.useJson(langFiles, lang: lang);
      addTearDown(() => I18n.instance.useJson(langFiles, lang: 'en'));
      t.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final store = await newStore(t, past: true);
      store.setPlan(Plan([store.plan!.days.first]));
      await pump(t, store);
      expect(t.takeException(), isNull);
      final part = t.getRect(_k('exercise-list'));
      // The rows end the list: each shows whole when scrolled to.
      for (final k in ['day-row-last', 'day-row-new']) {
        await t.ensureVisible(_k(k));
        await t.pump();
        expect(t.getRect(_k(k)).top, greaterThanOrEqualTo(part.top - 0.01), reason: k);
        expect(t.getRect(_k(k)).bottom, lessThanOrEqualTo(part.bottom + 0.01), reason: k);
      }
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('an empty plan day shows as an EMPTY row and opens with ADD EXERCISE', (t) async {
    final store = await newStore(t);
    store.setPlan(Plan([...store.plan!.days, const PlanDay(id: 'd4', kind: 'full', exercises: [])]));
    await pump(t, store);
    expect(_texts(t, 'day-row-d4'), [planDayLabel(store.plan!.dayById('d4')!, store.plan).toUpperCase(), 'EMPTY']);
    await _tap(t, 'day-row-d4');
    expect(_k('today-open-chalk'), findsOneWidget);
    expect(store.todayIds, isEmpty);
  });

  testWidgets('the trash on the only set leaves no workout, gives the XP back, and the rows come back', (t) async {
    final store = await open(t, past: true);
    final xp = store.totalXp;
    await _tap(t, 'dialogue-done');
    expect(store.totalXp, greaterThan(xp));
    await trashSet(t, 0, id: store.todayIds.first);
    expect(store.started, isFalse);
    expect(store.totalXp, xp);
    expect(prefs.containsKey(LogStore.openSessionKey), isFalse);
    expect(_text(t, 'day-title'), 'DAY 2');
    expect(_k('day-row-d3'), findsOneWidget);
    expect(_k('complete-quest'), findsNothing);
  });

  testWidgets('the trash, then LOG SET again: the same critical roll (no re-roll)', (t) async {
    final store = await open(t, past: true);
    await _tap(t, 'dialogue-done');
    final id = store.openSession!.id;
    await trashSet(t, 0, id: store.todayIds.first);
    expect(store.started, isFalse);
    now = DateTime(2026, 11, 23, 10, 5);
    await _tap(t, 'dialogue-done');
    expect(store.openSession!.id, id);
  });

  testWidgets('+ NEW WORKOUT: JUST TODAY opens CHALK on a one-off card; its picks stay after a restart', (t) async {
    final store = await open(t);
    await _tap(t, 'day-row-new');
    await _tap(t, 'dialogue-just-today');
    expect(_k('chalk-sheet'), findsOneWidget);
    final id = exerciseCatalog.all.first.id;
    store.addToToday(id); // what CHALK "+" does
    await _frames(t);
    await _tap(t, 'chalk-back-today');
    expect(_text(t, 'day-title'), 'FREE WORKOUT');
    expect(store.todayIds, [id]);
    expect(store.started, isFalse);
    expect(LogStore(prefs, clock: () => now).pickedMoves, [id]);
    await _tap(t, 'dialogue-done');
    expect(store.openSession!.from?.kind, 'picked');
    expect(store.plan!.days.length, 3);
  });

  testWidgets('the Buddy says the set plan; a tap gives facts about the day, HISTORY one of them', (t) async {
    final store = await open(t, past: true);
    expect(_text(t, 'coach-line'), startsWith('Set 1.'));
    await _tap(t, 'workout-character');
    final n = store.todayIds.length;
    expect(_text(t, 'coach-line'), 'Today: DAY 2. $n exercises.');
    await _tap(t, 'workout-character');
    expect(_text(t, 'coach-line'), 'No DAY 2 workouts yet.');
    expect(store.started, isFalse);
    await _tap(t, 'day-row-d1');
    expect(_text(t, 'coach-line'), startsWith('Set 1.'));
  });
}
