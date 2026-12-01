// Today's two looks: PICKING (no moves) has a grey, dim world and WHAT'S
// TODAY?; WORKOUT ON has the full-colour world and a day bar ("PUSH DAY 1/5").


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

String _bar(WidgetTester t) => t.widget<Text>(find.byKey(const ValueKey('today-day-bar-text'))).data!;

void main() {
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  setUp(() => I18n.instance.useJson(langFiles));
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));

  Future<LogStore> open(WidgetTester t) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 2.75;
    t.view.padding = const FakeViewPadding(top: 110, bottom: 146);
    addTearDown(t.view.reset);
    final now = DateTime(2026, 11, 21, 10);
    SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile.toJson()), LogStore.planAskedKey: true});
    final prefs = await SharedPreferences.getInstance();
    final store = LogStore(prefs, clock: () => now);
    store.setPlan(Plan([PlanDay(id: 'd1', kind: 'push', exercises: buildDay('push', difficulty: store.difficulty, fits: store.fitsMyGear)), PlanDay(id: 'd2', kind: 'pull', exercises: buildDay('pull', difficulty: store.difficulty, fits: store.fitsMyGear))]));
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
    if (find.byKey(const ValueKey('intro-card')).evaluate().isNotEmpty) {
      await t.pump(const Duration(milliseconds: 4100));
      await _frames(t, 4);
    }
    return store;
  }

  Finder dim() => find.descendant(of: find.byKey(const ValueKey('scene-lights')), matching: find.byKey(const ValueKey('scene-dim')));

  testWidgets('picking: grey scene and the title; workout on: day bar; empty again: picking', (t) async {
    final store = await open(t);
    expect(find.text("WHAT'S TODAY?"), findsOneWidget);
    expect(dim(), findsOneWidget);
    expect(find.byKey(const ValueKey('today-day-bar')), findsNothing);

    await t.tap(find.byKey(const ValueKey('quest-accept')));
    await _frames(t);
    final n = store.todayIds.length;
    expect(n, greaterThan(0));
    expect(find.text("WHAT'S TODAY?"), findsNothing);
    expect(dim(), findsNothing);
    expect(_bar(t), 'PUSH DAY  0/$n');

    logSet(store, store.todayIds.first);
    await _frames(t, 4);
    expect(_bar(t), 'PUSH DAY  1/$n');

    for (final id in [...store.todayIds]) {
      store.removeFromToday(id);
    }
    await _frames(t);
    expect(find.byKey(const ValueKey('today-day-bar')), findsNothing);
    expect(find.text("WHAT'S TODAY?"), findsOneWidget);
    expect(dim(), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('360 dp, text scale 1.6, Romanian: both states fit', (t) async {
    I18n.instance.useJson(langFiles, lang: 'ro');
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final store = await open(t);
    t.view.physicalSize = const Size(990, 2172); // 360 x 790 dp
    await _frames(t);
    expect(find.text('CE FACEM AZI?'), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.tap(find.byKey(const ValueKey('quest-accept')));
    await _frames(t);
    expect(store.todayIds, isNotEmpty);
    final bar = t.getRect(find.byKey(const ValueKey('today-day-bar')));
    expect(bar.right, lessThanOrEqualTo(360));
    expect(bar.left, greaterThanOrEqualTo(0));
    expect(t.takeException(), isNull);
  });
}
