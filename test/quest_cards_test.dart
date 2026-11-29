// QUEST cards on an empty Today: with a plan, one card per plan day (NEXT UP
// first, then the others in cycle order), then SIDE QUEST, COPY A PAST DAY
// and OPEN CHALK. No plan: LAST TIME (a past day), then SIDE QUEST. ACCEPT
// QUEST fills Today and shows its first card. REROLL (the dice) on a Today
// card with no sets today.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/i18n.dart';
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

Future<void> _next(WidgetTester t) async {
  await t.fling(find.byKey(const ValueKey('exercise-card')), const Offset(-300, 0), 1000);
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
      store.setPlan(Plan(const [PlanDay(id: 'd1', kind: 'push'), PlanDay(id: 'd2', kind: 'pull'), PlanDay(id: 'd3', kind: 'legs')]));
    }
    if (past) {
      store.addSet(store.sideQuest.first);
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

  testWidgets('with a plan: NEXT UP first, the other days, SIDE QUEST, COPY, CHALK', (t) async {
    final store = await open(t, past: true);
    expect(store.questOptions.map((d) => d.id), ['d1', 'd2', 'd3']);
    expect(_kicker(t), 'NEXT UP');
    expect(find.text('PUSH DAY'), findsWidgets);
    expect(find.byKey(const ValueKey('quest-accept')), findsOneWidget);
    expect(t.getSize(find.byKey(const ValueKey('quest-accept'))).height, greaterThanOrEqualTo(44));
    await _next(t);
    expect(_kicker(t), 'OR');
    await _next(t);
    expect(_kicker(t), 'OR');
    await _next(t);
    expect(_kicker(t), 'SIDE QUEST');
    await _next(t);
    expect(find.byKey(const ValueKey('copy-day-card')), findsOneWidget);
    await _next(t);
    expect(find.byKey(const ValueKey('today-empty-card')), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('ACCEPT QUEST fills Today and shows card 1', (t) async {
    final store = await open(t);
    final ids = store.questTemplate(store.plan!.days.first);
    await t.tap(find.byKey(const ValueKey('quest-accept')));
    await _frames(t, 20);
    expect(store.todayIds, ids);
    expect(store.questToday?.id, 'd1');
    expect(find.byKey(const ValueKey('quest-card')), findsNothing);
    expect(find.byKey(const ValueKey('exercise-title')), findsOneWidget);
    expect(store.pickedCard, ids.first);
    expect(find.byKey(const ValueKey('today-dot-0')), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('no plan and a past day: LAST TIME first; ACCEPT copies the day', (t) async {
    final store = await open(t, plan: false, past: true);
    expect(_kicker(t), 'LAST TIME');
    expect(find.textContaining('AGAIN?'), findsOneWidget);
    // No plan: the link is MAKE A PLAN (a lifter from before plans, D123).
    expect(find.text('MAKE A PLAN'), findsOneWidget);
    await _next(t);
    expect(_kicker(t), 'SIDE QUEST');
    await t.fling(find.byKey(const ValueKey('exercise-card')), const Offset(300, 0), 1000);
    await _frames(t, 10);
    await t.tap(find.byKey(const ValueKey('quest-accept')));
    await _frames(t, 20);
    expect(store.todayIds, hasLength(1));
    expect(t.takeException(), isNull);
  });

  testWidgets('REROLL: shown at 0 sets, changes the card, hidden after a set', (t) async {
    final store = await open(t);
    await t.tap(find.byKey(const ValueKey('quest-accept')));
    await _frames(t, 20);
    final before = store.todayIds.first;
    expect(find.byKey(const ValueKey('today-reroll')), findsOneWidget);
    expect(find.bySemanticsLabel('REROLL'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('today-reroll')));
    await _frames(t, 10);
    expect(store.todayIds.first, isNot(before));
    store.addSet(store.todayIds.first);
    await _frames(t, 10);
    expect(find.byKey(const ValueKey('today-reroll')), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('360 dp, text scale 1.6, Romanian: the quest card and the reroll title row fit', (t) async {
    I18n.instance.useJson(langFiles, lang: 'ro');
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final store = await open(t);
    t.view.physicalSize = const Size(990, 2172); // 360 x 790 dp
    await _frames(t);
    expect(_kicker(t), 'URMEAZĂ');
    expect(find.byKey(const ValueKey('quest-edit-plan')), findsOneWidget); // main.dart wires EDIT PLAN
    final card = t.getRect(find.byKey(const ValueKey('exercise-card')));
    final accept = t.getRect(find.byKey(const ValueKey('quest-accept')));
    expect(accept.bottom, lessThanOrEqualTo(card.bottom + 0.5));
    expect(accept.height, greaterThanOrEqualTo(44));
    await t.tap(find.byKey(const ValueKey('quest-accept')));
    await _frames(t, 20);
    expect(store.todayIds, isNotEmpty);
    expect(find.byKey(const ValueKey('today-reroll')), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
