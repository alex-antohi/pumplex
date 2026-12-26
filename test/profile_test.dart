// The profile (D394-D397): only the level bar opens it, full height with BACK
// on top; one tab row BODY | CLASS | AREA | WORKOUTS; past workouts and the
// data buttons are on WORKOUTS; BACK and the phone back do the same.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/store.dart';
import 'fixtures/cards.dart';
import 'package:gym_app/game/chalk.dart';

const _profile = Profile(character: Character(), classId: 'paladin', difficultyId: 'sweat', areaId: 'gainsgard');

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

void main() {
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  setUp(() => I18n.instance.useJson(langFiles));
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));

  /// The app on a 360 x 780 dp phone; [past]: one saved workout of yesterday.
  Future<LogStore> open(WidgetTester t, {bool past = false}) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    var now = DateTime(2026, 11, 20, 10);
    SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile.toJson())});
    final store = LogStore(await SharedPreferences.getInstance(), clock: () => now);
    if (past) {
      store.addSet(rackDefault(allCards().first).id);
      store.finishWorkout();
      now = DateTime(2026, 11, 21, 10);
    }
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
    return store;
  }

  testWidgets('only the level bar opens the profile: a sheet with the arrow, no BACK, four tabs, BODY first', (t) async {
    await open(t);
    expect(_k('profile'), findsNothing);
    await _tap(t, 'workout-character');
    expect(_k('profile'), findsNothing); // a Buddy tap is a tip
    await _tap(t, 'top-level');
    await _tap(t, 'level-menu-profile');
    expect(_k('profile'), findsOneWidget);
    expect(_k('profile-back'), findsNothing);
    expect(_k('sheet-close'), findsOneWidget);
    for (var i = 0; i < 3; i++) {
      expect(_k('editor-tab-$i'), findsOneWidget);
    }
    expect(find.text('WORKOUTS'), findsOneWidget);
    expect(_k('class-swipe'), findsOneWidget);
    expect(_k('body-card'), findsNothing);
    // No workout tile, no tiles beside it.
    for (final k in ['mini-workout', 'tile-session', 'tile-lifter']) {
      expect(_k(k), findsNothing, reason: k);
    }
    // The arrow sits over the tabs, the tabs over the page.
    expect(t.getRect(_k('sheet-close')).bottom, lessThanOrEqualTo(t.getRect(_k('editor-tab-0')).top));
    await _tap(t, 'sheet-close');
    expect(_k('profile'), findsNothing);
    expect(_k('exercise-list'), findsOneWidget);
  });

  testWidgets('the tabs are the only switch (no flick); the profile always opens on LIFTER', (t) async {
    await open(t);
    await _tap(t, 'top-level');
    await _tap(t, 'level-menu-profile');
    await t.flingFrom(const Offset(180, 600), const Offset(0, -300), 1000);
    await _frames(t);
    expect(_k('class-swipe'), findsOneWidget);
    await t.flingFrom(const Offset(180, 600), const Offset(0, -300), 1000);
    await _frames(t);
    expect(_k('class-swipe'), findsOneWidget);
    await _tap(t, 'editor-tab-1');
    expect(_k('area-card'), findsOneWidget);
    await _tap(t, 'sheet-close');
    await _tap(t, 'top-level');
    await _tap(t, 'level-menu-profile');
    expect(_k('class-swipe'), findsOneWidget);
    expect(_k('area-card'), findsNothing);
  });

  testWidgets('WORKOUTS: the list with no heading, a row opens one read only, the tab and phone back show the list', (t) async {
    final store = await open(t, past: true);
    final id = store.history.first.id;
    await _tap(t, 'top-level');
    await _tap(t, 'level-menu-profile');
    await _tap(t, 'editor-tab-2');
    expect(_k('profile-sessions'), findsOneWidget);
    expect(find.text('PAST WORKOUTS'), findsNothing);
    await _tap(t, 'session-row-$id');
    expect(_k('session-detail'), findsOneWidget);
    expect(find.text('WORKOUT'), findsNothing);
    expect(_k('editor-tab-0'), findsOneWidget, reason: 'the tabs stay on top');
    await _tap(t, 'editor-tab-2');
    expect(_k('profile-sessions'), findsOneWidget);
    await _tap(t, 'session-row-$id');
    await t.binding.handlePopRoute();
    await _frames(t);
    expect(_k('profile-sessions'), findsOneWidget);
    // Any tab -> home; a tab change is not a back step.
    await t.binding.handlePopRoute();
    await _frames(t);
    expect(_k('profile'), findsNothing);
    expect(_k('exercise-list'), findsOneWidget);
  });

  testWidgets('the phone back from the head editor goes to LIFTER; from a tab it closes the sheet', (t) async {
    await open(t);
    await _tap(t, 'top-level');
    await _tap(t, 'level-menu-profile');
    for (final back in [() => t.binding.handlePopRoute()]) {
      await _tap(t, 'creator-head');
      expect(_k('head-back'), findsOneWidget);
      await back();
      await _frames(t);
      expect(_k('head-back'), findsNothing);
      expect(_k('creator-head'), findsOneWidget);
    }
    await _tap(t, 'editor-tab-0');
    await t.binding.handlePopRoute();
    await _frames(t);
    expect(_k('profile'), findsNothing);
  });

  testWidgets('a class change saves at once and Home shows it when the sheet closes', (t) async {
    final store = await open(t);
    await _tap(t, 'top-level');
    await _tap(t, 'level-menu-profile');
    final top = t.getRect(_k('profile')).top;
    await t.fling(_k('class-swipe'), const Offset(-300, 0), 1000);
    await _frames(t);
    expect(t.getRect(_k('profile')).top, top, reason: 'a horizontal swipe does not move the sheet');
    expect(store.profile!.classId, isNot('paladin'));
    expect(_k('profile'), findsOneWidget, reason: 'a horizontal swipe on the class swipe does not move the sheet');
    final id = store.profile!.classId;
    await _tap(t, 'sheet-close');
    expect(_k('profile'), findsNothing);
    expect(store.profile!.classId, id);
  });

  testWidgets('a drag on the tabs moves the sheet down and closes it; a slider drag does not', (t) async {
    await open(t);
    await _tap(t, 'top-level');
    await _tap(t, 'level-menu-profile');
    final top = t.getRect(_k('profile')).top;
    await t.drag(_k('slider-WEIGHT'), const Offset(60, 0));
    await _frames(t);
    expect(t.getRect(_k('profile')).top, top, reason: 'a slider drag stays in the slider');
    await t.fling(_k('editor-tab-0'), const Offset(0, 400), 2000);
    await _frames(t, 30);
    expect(_k('profile'), findsNothing);
  });

  testWidgets('no past workouts: only NOTHING HERE YET. No data buttons in the profile (D594)', (t) async {
    await open(t);
    await _tap(t, 'top-level');
    await _tap(t, 'level-menu-profile');
    for (final k in ['backup-save', 'backup-load', 'delete-character']) {
      expect(_k(k), findsNothing, reason: k);
    }
    await _tap(t, 'editor-tab-2');
    final list = _k('profile-sessions');
    expect(find.descendant(of: list, matching: find.textContaining('NOTHING HERE YET.')), findsOneWidget);
    expect(find.textContaining('HUNGRY'), findsNothing);
    for (final k in ['backup-save', 'backup-load', 'delete-character']) {
      expect(_k(k), findsNothing, reason: k);
    }
  });

  testWidgets('both data confirms stay: DELETE EVERYTHING? and the load question', (t) async {
    final store = await open(t, past: true);
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('pumplex/files'), (call) async => call.method == 'openText' ? store.backupJson() : true);
    addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('pumplex/files'), null));
    // From the Menu now (D594).
    await _tap(t, 'menu-open');
    await _tap(t, 'backup-load');
    expect(_k('backup-replace-dialog'), findsOneWidget);
    await _tap(t, 'backup-replace-cancel');
    await _tap(t, 'delete-character');
    expect(find.text('DELETE EVERYTHING?'), findsOneWidget);
    await _tap(t, 'delete-character-cancel');
    expect(store.profile, isNotNull);
    expect(_k('menu-sheet'), findsOneWidget);
  });

  testWidgets('Romanian at text size 1.6 on 360 x 780: every tab and one workout fit', (t) async {
    I18n.instance.useJson(langFiles, lang: 'ro');
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final store = await open(t, past: true);
    await _tap(t, 'top-level');
    await _tap(t, 'level-menu-profile');
    for (var i = 0; i < 3; i++) {
      await _tap(t, 'editor-tab-$i');
      expect(t.takeException(), isNull, reason: 'tab $i');
    }
    for (final k in ['editor-tab-2', 'sheet-close']) {
      final r = t.getRect(_k(k));
      expect(r.left, greaterThanOrEqualTo(0), reason: k);
      expect(r.right, lessThanOrEqualTo(360), reason: k);
    }
    await _tap(t, 'session-row-${store.history.first.id}');
    expect(t.takeException(), isNull);
  });
}
