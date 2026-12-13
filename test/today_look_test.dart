// HOME has one look (D374, D375): the world is in full colour; before the
// first set the sign strip names the day; after it, the day bar ("DAY 1  1/5")
// is on the FINISH sign.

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

  testWidgets('before the first set: the day name; after it: the day bar; the sets gone: the day name again', (t) async {
    final store = await open(t);
    void draft() {
      expect(find.byKey(const ValueKey('day-title')), findsOneWidget);
      expect(find.byKey(const ValueKey('today-day-bar')), findsNothing);
      expect(find.byKey(const ValueKey('scene-dim')), findsNothing);
      expect(find.text("WHAT'S TODAY?"), findsNothing);
    }

    draft();
    await t.tap(find.byKey(const ValueKey('dialogue-done')));
    await _frames(t);
    final n = store.todayIds.length;
    expect(n, greaterThan(1));
    expect(find.byKey(const ValueKey('day-title')), findsNothing);
    expect(find.byKey(const ValueKey('scene-dim')), findsNothing);
    expect(_bar(t), 'DAY 1  1/$n');

    logSet(store, store.todayIds[1]);
    await _frames(t, 4);
    expect(_bar(t), 'DAY 1  2/$n');

    for (final id in [...store.todayIds]) {
      store.removeFromToday(id);
    }
    await _frames(t);
    expect(store.started, isFalse);
    draft();
    expect(find.byKey(const ValueKey('today-open-chalk')), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('360 dp, text scale 1.6, Romanian: both states fit', (t) async {
    I18n.instance.useJson(langFiles, lang: 'ro');
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final store = await open(t);
    t.view.physicalSize = const Size(990, 2172); // 360 x 790 dp
    await _frames(t);
    expect(t.getRect(find.byKey(const ValueKey('day-title'))).left, greaterThanOrEqualTo(0));
    expect(t.getRect(find.byKey(const ValueKey('day-today'))).right, lessThanOrEqualTo(360));
    expect(t.takeException(), isNull);
    await t.tap(find.byKey(const ValueKey('dialogue-done')));
    await _frames(t);
    expect(store.started, isTrue);
    final bar = t.getRect(find.byKey(const ValueKey('today-day-bar')));
    expect(bar.right, lessThanOrEqualTo(360));
    expect(bar.left, greaterThanOrEqualTo(0));
    expect(t.takeException(), isNull);
  });
}
