// HOME's day ladder (D272, D375, D422): the open day is a draft card with its
// name in the sign strip (TODAY on the plan pointer's day); every other day is
// a thin row under the card; a tap swaps the draft.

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

String _title(WidgetTester t) => t.widget<Text>(_k('day-title')).data!;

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
      if (plan) store.openCard('d1');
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

  testWidgets('HOME opens on today with the TODAY tag; the other days are thin rows under the card', (t) async {
    final store = await open(t, past: true);
    expect(store.nextPlanDay!.id, 'd2');
    expect(_title(t), 'DAY 2');
    expect(_texts(t, 'day-today'), ['TODAY']);
    expect(_k('day-row-d2'), findsNothing);
    final n = store.questTemplate(store.plan!.days[2]).length;
    expect(_texts(t, 'day-row-d3'), ['DAY 3', '$n EXERCISES']); // never done: no date
    expect(_texts(t, 'day-row-d1').last, endsWith('SAT 21 NOV'));
    expect(_texts(t, 'day-row-last'), ['LAST TIME', 'DAY 1 · 1 EXERCISE · SAT 21 NOV']);
    expect(_k('today-dot-0'), findsNothing);
    expect(_k('exercise-counter'), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('on a 360 x 780 dp phone the open title and row show over LOG SET; the day rows end the list', (t) async {
    await open(t, past: true);
    final button = t.getRect(_k('dialogue-done'));
    final view = t.getRect(_k('exercise-list'));
    expect(view.bottom, lessThanOrEqualTo(button.top));
    // With no scroll: the first title and its open row.
    expect(t.getRect(_k('exercise-title').first).top, greaterThanOrEqualTo(view.top - 0.5));
    expect(t.getRect(_k('open-set')).bottom, lessThanOrEqualTo(view.bottom + 0.5));
    // The rows follow the last exercise and scroll into view whole.
    expect(t.getRect(_k('day-row-d3')).top, greaterThanOrEqualTo(t.getRect(_k('set-rows').last).bottom));
    await t.ensureVisible(_k('day-row-d3'));
    await _frames(t, 2);
    final row = t.getRect(_k('day-row-d3'));
    expect(row.top, greaterThanOrEqualTo(view.top - 0.5));
    expect(row.bottom, lessThanOrEqualTo(view.bottom + 0.5));
  });

  testWidgets('a tap on a row opens that day; today folds and keeps its tag; LOG SET starts it', (t) async {
    final store = await open(t, past: true);
    await _tap(t, 'day-row-d3');
    expect(_title(t), 'DAY 3');
    expect(_k('day-today'), findsNothing);
    expect(_texts(t, 'day-row-d2').take(2), ['DAY 2', 'TODAY']);
    await _tap(t, 'dialogue-done');
    expect(store.questToday?.id, 'd3');
    // DISCARD: HOME opens on today again.
    await _tap(t, 'complete-quest');
    await _tap(t, 'finish-discard');
    expect(_title(t), 'DAY 2');
    expect(_texts(t, 'day-today'), ['TODAY']);
    expect(t.takeException(), isNull);
  });

  testWidgets('LAST TIME opens in place and repeats the last workout', (t) async {
    final store = await open(t, past: true);
    final last = [for (final m in store.lastDayQuest!.moves) m.id];
    await _tap(t, 'day-row-last');
    expect(_title(t), 'LAST TIME');
    expect(_k('day-today'), findsNothing);
    expect(store.todayIds, last);
    await _tap(t, 'dialogue-done');
    expect(store.openSession?.from?.kind, 'last');
  });

  testWidgets('a move picked while NO PLAN is open (CHALK, FORGE) stays on that card', (t) async {
    final store = await open(t, plan: false);
    final id = store.sideQuest.first;
    store.addToToday(id);
    await _frames(t);
    expect(_title(t), 'FREE WORKOUT');
    expect(store.todayIds, [id]);
    await _tap(t, 'dialogue-done');
    expect(store.openSession?.from?.kind, 'picked');
  });

  testWidgets('no plan, no workouts: the NO PLAN card with BUILD A PLAN and ADD EXERCISE, no rows', (t) async {
    await open(t, plan: false);
    expect(_title(t), 'NO PLAN');
    expect(find.descendant(of: _k('today-build-plan'), matching: find.text('BUILD A PLAN')), findsOneWidget);
    expect(_k('today-open-chalk'), findsOneWidget);
    expect(_k('day-row-last'), findsNothing);
    expect(_k('day-row-new'), findsNothing);
    expect(_k('day-today'), findsNothing);
    expect(find.text('TODAY'), findsNothing);
    await _tap(t, 'today-open-chalk');
    expect(_k('chalk-sheet'), findsOneWidget);
  });

  testWidgets('no plan, a past workout: LAST TIME is open, not a row', (t) async {
    await open(t, plan: false, past: true);
    expect(_title(t), 'LAST TIME');
    expect(_k('day-row-last'), findsNothing);
    expect(_k('day-row-new'), findsOneWidget);
  });

  testWidgets('360 x 780 dp, text scale 1.6, Romanian: the ladder fits', (t) async {
    I18n.instance.useJson(langFiles, lang: 'ro');
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await open(t, past: true);
    expect(_texts(t, 'day-today'), ['AZI']);
    expect(t.getRect(_k('day-title')).left, greaterThanOrEqualTo(0));
    expect(t.getRect(_k('day-today')).right, lessThanOrEqualTo(360));
    final part = t.getRect(_k('exercise-part'));
    final button = t.getRect(_k('dialogue-done'));
    expect(button.height, greaterThanOrEqualTo(44));
    expect(button.top, greaterThanOrEqualTo(part.bottom - 0.5), reason: 'on the bar, under the ladder');
    // The last row: it scrolls into view and opens.
    await _tap(t, 'day-row-last');
    // The list starts at its top again, its open row whole.
    final openRow = t.getRect(_k('open-set'));
    expect(openRow.top, greaterThanOrEqualTo(part.top - 0.5));
    expect(openRow.bottom, lessThanOrEqualTo(part.bottom + 0.5));
    expect(t.takeException(), isNull);
  });
}
