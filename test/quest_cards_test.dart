// QUEST cards on an empty Today: with a plan, one card per plan day (NEXT UP
// first, then the others in cycle order), then SIDE QUEST, COPY A PAST DAY
// and OPEN CHALK. No plan: LAST TIME (a past day), then SIDE QUEST. ACCEPT
// QUEST fills Today and shows its first card.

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

  testWidgets('with a plan and past days: NEXT UP first, the other days, NO PLAN; no COPY A PAST DAY card (D148)', (t) async {
    final store = await open(t, past: true);
    expect(store.questOptions.map((d) => d.id), ['d1', 'd2', 'd3']);
    expect(_kicker(t), 'NEXT UP');
    expect(find.text('DAY 1'), findsWidgets);
    expect(find.byKey(const ValueKey('quest-accept')), findsOneWidget);
    expect(t.getSize(find.byKey(const ValueKey('quest-accept'))).height, greaterThanOrEqualTo(44));
    await _next(t);
    expect(_kicker(t), 'OR');
    await _next(t);
    expect(_kicker(t), 'OR');
    await _next(t);
    expect(_kicker(t), 'NO PLAN');
    expect(find.byKey(const ValueKey('today-open-chalk')), findsOneWidget);
    // After NO PLAN the carousel goes round to NEXT UP: no COPY card (D148).
    await _next(t);
    expect(_kicker(t), 'NEXT UP');
    for (var i = 0; i < 5; i++) {
      expect(find.byKey(const ValueKey('copy-day-card')), findsNothing);
      expect(find.textContaining('COPY'), findsNothing);
      await _next(t);
    }
    expect(find.byKey(const ValueKey('today-empty-card')), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('NO PLAN and a plan day: the title has the same size on screen', (t) async {
    await open(t, past: true);
    // No navigation bar (the phone's bars are hidden, D81): with it, the
    // card (64 dp shorter since the sign strip and the stage front, D163,
    // D164) has little room, so the plan day's
    // texts shrink a little.
    t.view.padding = const FakeViewPadding(top: 110);
    await _frames(t);
    Offset titleSize() {
      final f = find.byKey(const ValueKey('quest-title'));
      return t.getBottomRight(f) - t.getTopLeft(f);
    }

    final day = titleSize();
    await _next(t);
    await _next(t);
    await _next(t);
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
    expect(find.textContaining('MORE', skipOffstage: false), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('START WORKOUT fills Today and shows card 1', (t) async {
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

  testWidgets('EDIT PLAN on NEXT UP and on an OR card opens with that card\'s day expanded (D149)', (t) async {
    await open(t);
    expect(_kicker(t), 'NEXT UP');
    await t.tap(find.byKey(const ValueKey('quest-edit-plan')));
    await _frames(t, 20);
    expect(find.byKey(const ValueKey('plan-add-move-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('plan-add-move-1')), findsNothing);
    expect(find.byKey(const ValueKey('plan-add-move-2')), findsNothing);
    Navigator.of(t.element(find.byKey(const ValueKey('plan-sheet')))).pop();
    await _frames(t, 20);
    expect(find.byKey(const ValueKey('plan-sheet')), findsNothing);
    await _next(t);
    expect(_kicker(t), 'OR');
    await t.tap(find.byKey(const ValueKey('quest-edit-plan')));
    await _frames(t, 20);
    expect(find.byKey(const ValueKey('plan-add-move-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('plan-add-move-0')), findsNothing);
    expect(find.byKey(const ValueKey('plan-add-move-2')), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('no plan and a past day: LAST TIME first; START WORKOUT opens its moves', (t) async {
    final store = await open(t, plan: false, past: true);
    expect(_kicker(t), 'LAST TIME');
    expect(find.textContaining('AGAIN?'), findsOneWidget);
    // No plan: the link is MAKE A PLAN (a lifter from before plans, D123).
    expect(find.text('MAKE A PLAN'), findsOneWidget);
    await _next(t);
    expect(_kicker(t), 'NO PLAN');
    await t.fling(find.byKey(const ValueKey('exercise-card')), const Offset(300, 0), 1000);
    await _frames(t, 10);
    await t.tap(find.byKey(const ValueKey('quest-accept')));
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
    expect(_kicker(t), 'URMEAZĂ');
    expect(find.byKey(const ValueKey('quest-edit-plan')), findsOneWidget); // main.dart wires EDIT PLAN
    final card = t.getRect(find.byKey(const ValueKey('exercise-card')));
    final accept = t.getRect(find.byKey(const ValueKey('quest-accept')));
    expect(accept.bottom, lessThanOrEqualTo(card.bottom + 0.5));
    expect(accept.height, greaterThanOrEqualTo(44));
    await t.tap(find.byKey(const ValueKey('quest-accept')));
    await _frames(t, 20);
    expect(store.todayIds, isNotEmpty);
    expect(t.takeException(), isNull);
  });

  double dotsCentre(WidgetTester t) => t.getCenter(find.byKey(const ValueKey('exercise-counter'))).dx;
  double screenCentre(WidgetTester t) => t.view.physicalSize.width / t.view.devicePixelRatio / 2;

  testWidgets('lead pages: one dot per page, no swipe text, tap jumps, no remark lines', (t) async {
    final store = await open(t, past: true);
    final pages = store.questOptions.length + 1 /* NO PLAN */;
    expect(find.byKey(const ValueKey('today-dot-0')), findsOneWidget);
    for (var i = 0; i < pages; i++) {
      expect(find.byKey(ValueKey('today-dot-$i')), findsOneWidget);
    }
    expect(find.byKey(ValueKey('today-dot-$pages')), findsNothing);
    expect(find.textContaining('SWIPE'), findsNothing);
    expect(find.textContaining('EVERYTHING'), findsNothing);
    expect(_kicker(t), 'NEXT UP');
    await t.tap(find.byKey(const ValueKey('today-dot-1')));
    await _frames(t, 20);
    expect(_kicker(t), 'OR');
    expect((dotsCentre(t) - screenCentre(t)).abs(), lessThan(1));
  });

  testWidgets('dots are centred: picking, workout with 0 sets, set count and FINISH shown (now in the world, D163, D164)', (t) async {
    final store = await open(t);
    expect((dotsCentre(t) - screenCentre(t)).abs(), lessThan(1));
    await t.tap(find.byKey(const ValueKey('quest-accept')));
    await _frames(t, 20);
    expect((dotsCentre(t) - screenCentre(t)).abs(), lessThan(1));
    logSet(store, store.todayIds.first);
    await _frames(t, 10);
    expect(find.byKey(const ValueKey('card-set-count')), findsOneWidget);
    expect(find.byKey(const ValueKey('complete-quest')), findsOneWidget);
    expect((dotsCentre(t) - screenCentre(t)).abs(), lessThan(1));
    // The set count and FINISH are no longer in the dots row: both are above it.
    final dots = t.getRect(find.byKey(const ValueKey('exercise-counter')));
    expect(t.getRect(find.byKey(const ValueKey('card-set-count'))).bottom, lessThan(dots.top));
    expect(t.getRect(find.byKey(const ValueKey('complete-quest'))).bottom, lessThan(dots.top));
    expect(t.takeException(), isNull);
  });

  testWidgets('360 dp, text scale 1.6, Romanian: centred dots, count and FINISH, no overflow', (t) async {
    I18n.instance.useJson(langFiles, lang: 'ro');
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final store = await open(t, past: true);
    t.view.physicalSize = const Size(990, 2172);
    await _frames(t);
    expect((dotsCentre(t) - screenCentre(t)).abs(), lessThan(1));
    await t.tap(find.byKey(const ValueKey('quest-accept')));
    await _frames(t, 20);
    logSet(store, store.todayIds.first);
    await _frames(t, 10);
    expect((dotsCentre(t) - screenCentre(t)).abs(), lessThan(1));
    expect(t.takeException(), isNull);
  });
}
