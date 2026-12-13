// HOME's quest cards in the day ladder (D272): today (NEXT UP, the plan
// pointer) is open, the other plan days, LAST TIME and NO PLAN are rows. No
// plan: NO PLAN is open, LAST TIME under it. START WORKOUT fills Today and
// shows its first card.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/i18n.dart';
import 'fixtures/started.dart';
import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/game/plan.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/store.dart';

const _profile = Profile(
  character: Character(sex: 'female', height: 80, muscle: 100, fat: 0),
  classId: 'paladin',
  difficultyId: 'sweat',
  areaId: 'gainsgard',
);

Future<void> _frames(WidgetTester t, [int n = 20]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _openDay(WidgetTester t, String day) async {
  await t.ensureVisible(find.byKey(ValueKey('day-row-$day')));
  await t.tap(find.byKey(ValueKey('day-row-$day')));
  await _frames(t, 10);
}

String _kicker(WidgetTester t) =>
    (t.widget<Text>(find.descendant(of: find.byKey(const ValueKey('quest-kicker')), matching: find.byType(Text)))).data!;

void main() {
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  setUp(() => I18n.instance.useJson(langFiles));
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));

  var now = DateTime(2026, 11, 21, 10);

  Future<LogStore> open(WidgetTester t, {bool plan = true, bool past = false}) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 2.75;
    t.view.padding = const FakeViewPadding(top: 110, bottom: 146);
    addTearDown(t.view.reset);
    now = DateTime(2026, 11, 21, 10);
    SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile.toJson()), LogStore.planAskedKey: true});
    final prefs = await SharedPreferences.getInstance();
    var store = LogStore(prefs, clock: () => now);
    if (plan) {
      store.setPlan(Plan([PlanDay(id: 'd1', kind: 'push', exercises: buildDay('push', difficulty: store.difficulty, fits: store.fitsMyGear)), PlanDay(id: 'd2', kind: 'pull', exercises: buildDay('pull', difficulty: store.difficulty, fits: store.fitsMyGear)), PlanDay(id: 'd3', kind: 'legs', exercises: buildDay('legs', difficulty: store.difficulty, fits: store.fitsMyGear))]));
    }
    if (past) {
      logSet(store, store.sideQuest.first);
      store.finishWorkout();
      now = DateTime(2026, 11, 22, 10);
      store = LogStore(prefs, clock: () => now);
    }
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
    if (find.byKey(const ValueKey('intro-card')).evaluate().isNotEmpty) {
      await t.pump(const Duration(milliseconds: 4100));
      await _frames(t, 4);
    }
    return store;
  }

  testWidgets('with a plan and past days: today open, the other days, LAST TIME as rows, no NO PLAN row (D273); no COPY card (D148)', (t) async {
    final store = await open(t, past: true);
    expect(store.questOptions.map((d) => d.id), ['d1', 'd2', 'd3']);
    expect(_kicker(t), 'TODAY');
    expect(find.text('DAY 1'), findsWidgets);
    expect(find.byKey(const ValueKey('dialogue-start')), findsOneWidget);
    expect(t.getSize(find.byKey(const ValueKey('dialogue-start'))).height, greaterThanOrEqualTo(44));
    final tops = [
      for (final k in ['quest-card', 'day-row-d2', 'day-row-d3', 'day-row-last']) t.getTopLeft(find.byKey(ValueKey(k))).dy,
    ];
    expect(tops, [...tops]..sort());
    // NEW WORKOUT on the bar is the way to a one-off workout.
    expect(find.byKey(const ValueKey('day-row-free')), findsNothing);
    expect(find.byKey(const ValueKey('today-open-chalk')), findsNothing);
    expect(find.byKey(const ValueKey('quest-make-plan')), findsNothing); // there is a plan
    expect(find.byKey(const ValueKey('copy-day-card')), findsNothing);
    expect(find.textContaining('COPY'), findsNothing);
    expect(find.byKey(const ValueKey('today-empty-card')), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('NO PLAN and a plan day: the title has the same size on screen', (t) async {
    final store = await open(t, past: true);
    store.addToToday(store.sideQuest.first); // the NO PLAN card, with picked moves
    // No navigation bar (the phone's bars are hidden, D81).
    t.view.padding = const FakeViewPadding(top: 110);
    await _frames(t);
    Offset titleSize() {
      final f = find.byKey(const ValueKey('quest-title'));
      return t.getBottomRight(f) - t.getTopLeft(f);
    }

    final day = titleSize();
    await _openDay(t, 'free');
    expect(_kicker(t), 'NO PLAN');
    final noPlan = titleSize();
    expect(noPlan.dy, day.dy);
    expect(t.takeException(), isNull);
  });

  testWidgets('the plan day card lists all its moves, no "+N MORE" (D181)', (t) async {
    final store = await open(t, past: true);
    final n = store.questTemplate(store.questOptions.first).length;
    expect(n, greaterThan(0));
    expect(find.textContaining('▪', skipOffstage: false), findsNWidgets(n));
    expect(find.textContaining(RegExp(r'\+\d+ MORE'), skipOffstage: false), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('START WORKOUT fills Today and shows card 1', (t) async {
    final store = await open(t);
    final ids = store.questTemplate(store.plan!.days.first);
    await t.tap(find.byKey(const ValueKey('dialogue-start')));
    await _frames(t, 20);
    expect(store.todayIds, ids);
    expect(store.questToday?.id, 'd1');
    expect(find.byKey(const ValueKey('quest-card')), findsNothing);
    expect(find.byKey(const ValueKey('exercise-title')), findsOneWidget);
    expect(store.pickedCard, ids.first);
    expect(find.text('1 / ${ids.length}'), findsOneWidget); // no dots in a workout (D277)
    expect(find.byKey(const ValueKey('today-dot-0')), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('EDIT PLAN on today and on another day opens with that card\'s day expanded (D149)', (t) async {
    await open(t);
    expect(_kicker(t), 'TODAY');
    await t.tap(find.byKey(const ValueKey('dialogue-edit')));
    await _frames(t, 20);
    expect(find.byKey(const ValueKey('plan-add-move-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('plan-add-move-1')), findsNothing);
    expect(find.byKey(const ValueKey('plan-add-move-2')), findsNothing);
    Navigator.of(t.element(find.byKey(const ValueKey('plan-sheet')))).pop();
    await _frames(t, 20);
    expect(find.byKey(const ValueKey('plan-sheet')), findsNothing);
    await _openDay(t, 'd2');
    await t.tap(find.byKey(const ValueKey('dialogue-edit')));
    await _frames(t, 20);
    expect(find.byKey(const ValueKey('plan-add-move-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('plan-add-move-0')), findsNothing);
    expect(find.byKey(const ValueKey('plan-add-move-2')), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('no plan and a past day: LAST TIME is a row; START WORKOUT opens its moves', (t) async {
    final store = await open(t, plan: false, past: true);
    expect(_kicker(t), 'NO PLAN');
    await _openDay(t, 'last');
    expect(_kicker(t), 'LAST TIME');
    expect(find.textContaining('AGAIN?'), findsOneWidget);
    // The card has no link of its own: EDIT PLAN is on the bar (D273).
    expect(find.text('MAKE A PLAN'), findsNothing);
    expect(find.byKey(const ValueKey('dialogue-edit')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('dialogue-start')));
    await _frames(t, 20);
    expect(store.todayIds, hasLength(1));
    expect(t.takeException(), isNull);
  });

  testWidgets('360 dp, text scale 1.6, Romanian: the quest card fits', (t) async {
    I18n.instance.useJson(langFiles, lang: 'ro');
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final store = await open(t);
    t.view.physicalSize = const Size(990, 2172); // 360 x 790 dp
    await _frames(t);
    expect(_kicker(t), 'AZI');
    expect(find.byKey(const ValueKey('dialogue-edit')), findsOneWidget); // main.dart wires EDIT PLAN
    final part = t.getRect(find.byKey(const ValueKey('exercise-part')));
    final accept = t.getRect(find.byKey(const ValueKey('dialogue-start')));
    expect(t.getRect(find.byKey(const ValueKey('quest-card'))).bottom, lessThanOrEqualTo(part.bottom + 0.5));
    expect(accept.top, greaterThanOrEqualTo(part.bottom - 0.5), reason: 'START WORKOUT is on the bar, under the card'); 
    expect(accept.height, greaterThanOrEqualTo(44));
    await t.tap(find.byKey(const ValueKey('dialogue-start')));
    await _frames(t, 20);
    expect(store.todayIds, isNotEmpty);
    expect(t.takeException(), isNull);
  });

  testWidgets('HOME: a row per other day, no dots, no swipe text, no remark lines', (t) async {
    final store = await open(t, past: true);
    for (final d in store.questOptions.skip(1)) {
      expect(find.byKey(ValueKey('day-row-${d.id}')), findsOneWidget);
    }
    expect(find.byKey(const ValueKey('today-dot-0')), findsNothing);
    expect(find.byKey(const ValueKey('exercise-counter')), findsNothing);
    expect(find.textContaining('SWIPE'), findsNothing);
    expect(find.textContaining('EVERYTHING'), findsNothing);
  });

  testWidgets('no dots on HOME or in a workout; the title says "n / m" (D277)', (t) async {
    final store = await open(t);
    expect(find.byKey(const ValueKey('exercise-counter')), findsNothing);
    await t.tap(find.byKey(const ValueKey('dialogue-start')));
    await _frames(t, 20);
    expect(find.byKey(const ValueKey('exercise-counter')), findsNothing);
    expect(find.text('1 / ${store.todayIds.length}'), findsOneWidget);
    logSet(store, store.todayIds.first);
    await _frames(t, 10);
    expect(find.byKey(const ValueKey('complete-quest')), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('360 dp, text scale 1.6, Romanian: the ladder, then count and FINISH, no overflow', (t) async {
    I18n.instance.useJson(langFiles, lang: 'ro');
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final store = await open(t, past: true);
    t.view.physicalSize = const Size(990, 2172);
    await _frames(t);
    expect(t.takeException(), isNull);
    await t.tap(find.byKey(const ValueKey('dialogue-start')));
    await _frames(t, 20);
    logSet(store, store.todayIds.first);
    await _frames(t, 10);
    expect(find.text('1 / ${store.todayIds.length}'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
