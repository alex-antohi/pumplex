// HOME's day ladder (D272, D274, ticket 07): the open day is a full quest
// card, today (the plan pointer) has the TODAY tag and a lime frame, every
// other day is a thin row; a tap opens a row in place.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/game/plan.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/store.dart';

import 'fixtures/started.dart';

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

/// The texts under [key].
List<String> _texts(WidgetTester t, String key) =>
    [for (final w in t.widgetList<Text>(find.descendant(of: _k(key), matching: find.byType(Text)))) w.data ?? ''];

String _title(WidgetTester t) => (t.widget<Text>(_k('quest-title'))).data!;

void main() {
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  setUp(() => I18n.instance.useJson(langFiles));
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));

  Future<LogStore> open(WidgetTester t, {bool plan = true, bool past = false, Size size = const Size(1080, 2340), double ratio = 3}) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = ratio;
    addTearDown(t.view.reset);
    var now = DateTime(2026, 11, 21, 10);
    SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile.toJson()), LogStore.planAskedKey: true});
    final prefs = await SharedPreferences.getInstance();
    var store = LogStore(prefs, clock: () => now);
    if (plan) {
      store.setPlan(Plan([
        for (final (i, kind) in ['push', 'pull', 'legs'].indexed)
          PlanDay(id: 'd${i + 1}', kind: kind, exercises: buildDay(kind, difficulty: store.difficulty, fits: store.fitsMyGear)),
      ]));
    }
    if (past) {
      // Day 1 trained on 21 Nov: today is day 2.
      if (plan) store.acceptQuest('d1');
      logSet(store, plan ? store.todayIds.first : store.sideQuest.first);
      store.finishWorkout();
      now = DateTime(2026, 11, 23, 10);
      store = LogStore(prefs, clock: () => now);
    }
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
    if (_k('intro-card').evaluate().isNotEmpty) {
      await t.pump(const Duration(milliseconds: 4100));
      await _frames(t, 4);
    }
    return store;
  }

  testWidgets('HOME opens on today with the TODAY tag and lime frame; the other days are thin rows', (t) async {
    final store = await open(t, past: true);
    expect(store.nextPlanDay!.id, 'd2');
    expect(_title(t), 'DAY 2');
    expect(_texts(t, 'quest-kicker'), ['TODAY']);
    expect(_k('today-frame'), findsOneWidget);
    expect(_k('day-row-d2'), findsNothing);
    final n = store.questTemplate(store.plan!.days[2]).length;
    expect(_texts(t, 'day-row-d3'), ['DAY 3', '$n MOVES']); // never done: no date
    expect(_texts(t, 'day-row-d1').last, endsWith('SAT 21 NOV'));
    expect(_texts(t, 'day-row-last'), ['LAST TIME', 'DAY 1 · 1 MOVE · SAT 21 NOV']);
    expect(_k('today-dot-0'), findsNothing);
    expect(_k('exercise-counter'), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('on a 360 x 780 dp phone the open card shows its moves over START WORKOUT', (t) async {
    final store = await open(t, past: true);
    final button = t.getRect(_k('quest-accept'));
    for (final id in store.questTemplate(store.nextPlanDay!)) {
      final move = find.text('▪ ${displayName(exerciseCatalog.byId[id]!).toUpperCase()}');
      expect(t.getRect(move).bottom, lessThanOrEqualTo(button.top), reason: id);
    }
  });

  testWidgets('a tap on a row opens that day; today folds and keeps its tag; START WORKOUT starts it', (t) async {
    final store = await open(t, past: true);
    await _tap(t, 'day-row-d3');
    expect(_title(t), 'DAY 3');
    expect(_k('quest-kicker'), findsNothing);
    expect(_k('today-frame'), findsNothing);
    expect(_texts(t, 'day-row-d2').take(2), ['DAY 2', 'TODAY']);
    await _tap(t, 'quest-accept');
    expect(store.questToday?.id, 'd3');
    // CANCEL: HOME opens on today again.
    await _tap(t, 'cancel-workout');
    await _tap(t, 'cancel-confirm');
    expect(_title(t), 'DAY 2');
    expect(_texts(t, 'quest-kicker'), ['TODAY']);
    expect(t.takeException(), isNull);
  });

  testWidgets('LAST TIME opens in place and repeats the last workout', (t) async {
    final store = await open(t, past: true);
    await _tap(t, 'day-row-last');
    expect(_texts(t, 'quest-kicker'), ['LAST TIME']);
    expect(_title(t), 'DAY 1 AGAIN?');
    await _tap(t, 'quest-accept');
    expect(store.openSession?.from?.kind, 'last');
  });

  testWidgets('a move picked while NO PLAN is open (CHALK, FORGE) stays on that card', (t) async {
    final store = await open(t);
    await _tap(t, 'day-row-free');
    store.addToToday(store.sideQuest.first);
    await _frames(t);
    expect(_texts(t, 'quest-kicker'), ['NO PLAN']);
    expect(_k('quest-accept'), findsOneWidget);
    await _tap(t, 'quest-accept');
    expect(store.openSession?.from?.kind, 'picked');
  });

  testWidgets('EDIT PLAN opens the PLAN sheet on the open day', (t) async {
    await open(t);
    await _tap(t, 'day-row-d3');
    await _tap(t, 'quest-edit-plan');
    expect(_k('plan-add-move-2'), findsOneWidget);
    expect(_k('plan-add-move-0'), findsNothing);
  });

  testWidgets('no plan, no workouts: the NO PLAN card with MAKE A PLAN and JUST TODAY, no rows', (t) async {
    await open(t, plan: false);
    expect(_texts(t, 'quest-kicker'), ['NO PLAN']);
    expect(find.descendant(of: _k('quest-make-plan'), matching: find.text('MAKE A PLAN')), findsOneWidget);
    expect(find.descendant(of: _k('today-open-chalk'), matching: find.text('JUST TODAY')), findsOneWidget);
    expect(_k('day-row-last'), findsNothing);
    expect(_k('today-frame'), findsNothing);
    expect(find.text('TODAY'), findsNothing);
    expect(_k('today-pick-title'), findsOneWidget);
    await _tap(t, 'today-open-chalk');
    expect(_k('chalk-sheet'), findsOneWidget);
  });

  testWidgets('no plan, a past workout: NO PLAN is open, LAST TIME is a row', (t) async {
    await open(t, plan: false, past: true);
    expect(_texts(t, 'quest-kicker'), ['NO PLAN']);
    expect(_k('day-row-last'), findsOneWidget);
  });

  testWidgets('360 x 780 dp, text scale 1.6, Romanian: the ladder fits', (t) async {
    I18n.instance.useJson(langFiles, lang: 'ro');
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await open(t, past: true);
    expect(_texts(t, 'quest-kicker'), ['AZI']);
    expect(t.getRect(_k('quest-kicker')).bottom, lessThanOrEqualTo(t.getRect(_k('quest-title')).top + 1));
    final part = t.getRect(_k('exercise-part'));
    final accept = t.getRect(_k('quest-accept'));
    expect(accept.height, greaterThanOrEqualTo(44));
    expect(accept.bottom, lessThanOrEqualTo(part.bottom + 0.5));
    expect(accept.top, greaterThanOrEqualTo(part.top));
    // The last day: its card comes into view.
    await _tap(t, 'day-row-last');
    expect(t.getRect(_k('quest-accept')).bottom, lessThanOrEqualTo(part.bottom + 0.5));
    expect(t.takeException(), isNull);
  });
}
