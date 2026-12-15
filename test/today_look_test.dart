// HOME has one look (D374, D375): the world is in full colour; the sign names
// the day and its progress ("DAY 1", "1/5") before and after the first set
// (D449), and FINISH comes at the list end after it (D451).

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
import 'flows/support.dart' show setReps;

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

String _text(WidgetTester t, String key) => t.widget<Text>(find.byKey(ValueKey(key))).data!;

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

  testWidgets('the sign: day name and progress; FINISH only with a set; the sets gone: a draft again', (t) async {
    final store = await open(t);
    void draft() {
      expect(_text(t, 'day-title'), 'DAY 1');
      expect(_text(t, 'day-progress'), '0/${store.todayIds.length}');
      expect(find.ancestor(of: find.byKey(const ValueKey('square-on')), matching: find.byKey(const ValueKey('square-today'))), findsOneWidget);
      expect(find.byKey(const ValueKey('complete-quest')), findsNothing);
      expect(find.byKey(const ValueKey('scene-dim')), findsNothing);
      expect(find.text("WHAT'S TODAY?"), findsNothing);
    }

    draft();
    await setReps(t);
    await t.tap(find.byKey(const ValueKey('dialogue-done')));
    await _frames(t);
    final n = store.todayIds.length;
    expect(n, greaterThan(1));
    expect(_text(t, 'day-title'), 'DAY 1');
    expect(_text(t, 'day-progress'), '1/$n');
    expect(find.ancestor(of: find.byKey(const ValueKey('square-on')), matching: find.byKey(const ValueKey('square-today'))), findsOneWidget);
    expect(find.byKey(const ValueKey('complete-quest')), findsOneWidget);
    expect(find.byKey(const ValueKey('scene-dim')), findsNothing);

    logSet(store, store.todayIds[1]);
    await _frames(t, 4);
    expect(_text(t, 'day-progress'), '2/$n');

    for (final id in store.todayIds) {
      while (store.setsToday(id) > 0) {
        store.removeSet(id);
      }
    }
    await _frames(t);
    expect(store.started, isFalse);
    draft();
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
    expect(t.getRect(find.byKey(const ValueKey('square-today'))).right, lessThanOrEqualTo(360));
    expect(t.takeException(), isNull);
    await setReps(t);
    await t.tap(find.byKey(const ValueKey('dialogue-done')));
    await _frames(t);
    expect(store.started, isTrue);
    for (final key in ['day-edit', 'day-title', 'day-progress']) {
      final r = t.getRect(find.byKey(ValueKey(key)));
      expect(r.right, lessThanOrEqualTo(360), reason: key);
      expect(r.left, greaterThanOrEqualTo(0), reason: key);
    }
    expect(t.takeException(), isNull);
  });
}
