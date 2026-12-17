// The end of a workout (D376, D377, D378, D427, D430): FINISH asks SAVE,
// DISCARD or KEEP GOING; SAVE opens the next plan day with the result lines
// in the bubble; a workout with no new set for 4 hours is saved by itself.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/pumplex.dart' show BrutalButton;
import 'package:shared_preferences/shared_preferences.dart';
import 'flows/support.dart' show bubble;
import 'swipe_log.dart';

import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/game/plan.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/labels.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/store.dart';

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

/// LOG SET by a swipe on the open set (D506).
Future<void> _log(WidgetTester t) async {
  await swipeLog(t, settle: false);
  await _frames(t);
}

Future<void> _tap(WidgetTester t, String key) async {
  await t.ensureVisible(_k(key));
  await t.tap(_k(key));
  await _frames(t);
}

String _text(WidgetTester t, String key) => t.widget<Text>(_k(key)).data!;
String _bubble(WidgetTester t) => bubble(t);

void main() {
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  setUp(() => I18n.instance.useJson(langFiles));
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));

  var now = DateTime(2026, 11, 21, 10);
  late SharedPreferences prefs;

  /// A 360 x 780 dp phone and a store with a push, pull, legs plan.
  Future<LogStore> newStore(WidgetTester t) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    now = DateTime(2026, 11, 21, 10);
    SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile.toJson()), LogStore.planAskedKey: true});
    prefs = await SharedPreferences.getInstance();
    final store = LogStore(prefs, clock: () => now);
    store.setPlan(Plan([
      for (final (i, kind) in ['push', 'pull', 'legs'].indexed)
        PlanDay(id: 'd${i + 1}', kind: kind, exercises: buildDay(kind, difficulty: store.difficulty, fits: store.fitsMyGear)),
    ]));
    return store;
  }

  Future<void> pump(WidgetTester t, LogStore store) async {
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
  }

  /// The first weighted exercise of the open card, [kg] x 8, [n] sets.
  String logSets(LogStore store, double kg, [int n = 1]) {
    final id = store.todayIds.firstWhere(store.isWeighted);
    for (var i = 0; i < n; i++) {
      store.setNextSetLog(id, kg: kg, reps: 8);
      store.addSet(id);
    }
    return id;
  }

  String day(LogStore store, String id) => planDayLabel(store.plan!.dayById(id)!, store.plan).toUpperCase();

  testWidgets('FINISH shows only in an open workout, with no CANCEL sign, and asks SAVE, DISCARD or KEEP GOING', (t) async {
    final store = await newStore(t);
    await pump(t, store);
    expect(t.widget<BrutalButton>(_k('complete-quest')).onTap, isNull, reason: 'greyed (D692)');
    expect(_k('cancel-workout'), findsNothing);
    await _log(t);
    expect(_k('complete-quest'), findsOneWidget);
    expect(_k('cancel-workout'), findsNothing);
    await _tap(t, 'complete-quest');
    expect(_k('finish-dialog'), findsOneWidget);
    expect(find.text('SAVE'), findsOneWidget);
    expect(find.text('DISCARD'), findsOneWidget);
    expect(find.text('KEEP GOING'), findsOneWidget);
    await _tap(t, 'finish-keep');
    expect(_k('finish-dialog'), findsNothing);
    expect(store.started, isTrue);
    expect(store.openSession!.totalSets, 1);
  });

  testWidgets('DISCARD removes the sets and their XP, keeps the plan, and opens the day again', (t) async {
    final store = await newStore(t);
    await pump(t, store);
    final plan = store.plan!.toJson();
    await _log(t);
    await _log(t);
    expect(store.totalXp, greaterThan(0));
    await _tap(t, 'workout-character'); // a tip in the bubble
    final tip = _bubble(t);
    await _tap(t, 'complete-quest');
    await _tap(t, 'finish-discard');
    expect(_bubble(t), isNot(tip));
    expect(store.started, isFalse);
    expect(store.totalXp, 0);
    expect(store.history, isEmpty);
    expect(store.plan!.toJson(), plan);
    expect(_text(t, 'day-title'), day(store, 'd1'));
    expect(prefs.containsKey(LogStore.openSessionKey), isFalse);
  });

  testWidgets('SAVE goes straight to the next plan day with the result lines; no results state', (t) async {
    final store = await newStore(t);
    logSets(store, 60, 2);
    store.finishWorkout();
    store.openCard('d1');
    final id = logSets(store, 62.5, 3);
    await pump(t, store);
    await _tap(t, 'complete-quest');
    await _tap(t, 'finish-save');
    expect(store.started, isFalse);
    expect(store.history.first.totalSets, 3);
    expect(_text(t, 'day-title'), day(store, 'd2'));
    final name = displayName(exerciseCatalog.byId[id]!);
    final xp = store.xpOfSession(store.history.first);
    expect(
        _bubble(t),
        '${day(store, 'd1')}: 3 sets, 1 more than last time.\n'
        '1 exercise, +$xp XP.\n'
        'New best on $name: 62.5 kg.\n'
        'Next up: ${day(store, 'd2')}.');
    expect(_k('dialogue-done'), findsNothing);
    for (final k in ['dialogue-back-home', 'dialogue-see-session', 'quest-card', 'result-title']) {
      expect(_k(k), findsNothing, reason: k);
    }
  });

  testWidgets('the result lines stay over a row tap, day rows and the profile, until a Buddy tap', (t) async {
    final store = await newStore(t);
    await pump(t, store);
    await _log(t);
    await _tap(t, 'complete-quest');
    await _tap(t, 'finish-save');
    final lines = _bubble(t);
    expect(lines, contains('XP.'));
    // A tap on a row of the next exercise opens it (D443): the lines stay.
    final second = find.descendant(of: _k('section-${store.todayIds[1]}'), matching: _k('set-row-0'));
    await t.ensureVisible(second);
    await t.tap(second);
    await _frames(t);
    expect(store.openSet?.id, store.todayIds[1]);
    expect(_bubble(t), lines);
    await _tap(t, 'day-sq-d3');
    expect(_bubble(t), lines);
    await _tap(t, 'workout-character');
    expect(_bubble(t), isNot(lines));
    await _tap(t, 'day-sq-d2');
    expect(_bubble(t), isNot(lines));
  });

  testWidgets('the next set ends the result lines', (t) async {
    final store = await newStore(t);
    await pump(t, store);
    await _log(t);
    await _tap(t, 'complete-quest');
    await _tap(t, 'finish-save');
    final lines = _bubble(t);
    await _log(t);
    expect(_bubble(t), isNot(lines));
    await _tap(t, 'complete-quest');
    await _tap(t, 'finish-discard');
    expect(_bubble(t), isNot(lines));
  });

  group('auto-save (D377, D427, D430)', () {
    /// A workout with 2 sets at 10:00, an UNDO at 11:00 (not a new set).
    Future<LogStore> openWorkout(WidgetTester t) async {
      final store = await newStore(t);
      final id = logSets(store, 60, 3);
      now = DateTime(2026, 11, 21, 11);
      store.removeSet(id);
      return store;
    }

    testWidgets('at open, 4 h after the last set: saved, ending at that time, with the result lines', (t) async {
      await openWorkout(t);
      now = DateTime(2026, 11, 21, 14);
      final store = LogStore(prefs, clock: () => now);
      await pump(t, store);
      expect(store.started, isFalse);
      expect(store.history.single.totalSets, 2);
      expect(store.history.single.endedAt, '2026-11-21T10:00:00');
      expect(prefs.containsKey(LogStore.openSessionKey), isFalse);
      expect(_bubble(t), contains('2 sets.'));
      expect(t.widget<BrutalButton>(_k('complete-quest')).onTap, isNull, reason: 'greyed (D692)');
      expect(_text(t, 'day-title'), day(store, 'd2'));
      // The line comes once: the app opened again says nothing of it.
      await t.pumpWidget(const SizedBox());
      await pump(t, LogStore(prefs, clock: () => now));
      expect(_k('coach-line').evaluate().isEmpty || !_bubble(t).contains('2 sets.'), isTrue);
    });

    testWidgets('at open, less than 4 h: the workout stays open', (t) async {
      await openWorkout(t);
      now = DateTime(2026, 11, 21, 13, 59);
      final store = LogStore(prefs, clock: () => now);
      await pump(t, store);
      expect(store.started, isTrue);
      expect(store.history, isEmpty);
    });

    testWidgets('on resume: saved when 4 h have passed', (t) async {
      final store = await openWorkout(t);
      await pump(t, store);
      expect(store.started, isTrue);
      now = DateTime(2026, 11, 21, 15);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await _frames(t);
      expect(store.started, isFalse);
      expect(store.history.single.endedAt, '2026-11-21T10:00:00');
      expect(_bubble(t), contains('2 sets.'));
    });
  });

  testWidgets('in a workout a Buddy tap steps through the tips and then HISTORY', (t) async {
    final store = await newStore(t);
    logSets(store, 40);
    store.finishWorkout();
    store.openCard('d1');
    final id = logSets(store, 40);
    store.setPickedCard(id);
    store.addPlannedSet(id); // its row stays the open one (D452: the tap is about it)
    await pump(t, store);
    final said = <String>[];
    for (var i = 0; i < 6; i++) {
      await _tap(t, 'workout-character');
      said.add(_bubble(t));
    }
    expect(said.where((s) => s.startsWith('Last time: ')), isNotEmpty);
    expect(said.where((s) => s.startsWith('Brace before each rep')), isNotEmpty);
  });

  testWidgets("LET'S GO!!! gives way to the first set's own burst (D431)", (t) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    final store = LogStore(await SharedPreferences.getInstance(), clock: () => now);
    await pump(t, store);
    for (var i = 0; i < 5 && find.text("LET'S GO!!!").evaluate().isEmpty; i++) {
      await t.tap(find.textContaining('NEXT').last);
      await _frames(t);
    }
    await t.tap(find.text("LET'S GO!!!"));
    await t.pump(); await t.pump(const Duration(milliseconds: 400)); await t.tap(find.byKey(const ValueKey('plan-message'))); await t.pump(const Duration(milliseconds: 400));
    await _frames(t, 4);
    final welcome = find.text("LET'S\nGO!!!");
    expect(welcome, findsOneWidget);
    if (store.todayIds.isEmpty) store.addToToday(exerciseCatalog.byId.keys.first);
    await _frames(t, 2);
    // Typed reps would outlast the 2.6 s burst (D403): the store gives them.
    store.setNextSetLog(store.openSet!.id, reps: 8);
    await _frames(t, 2);
    expect(welcome, findsOneWidget);
    await _log(t);
    expect(store.started, isTrue);
    expect(welcome, findsNothing);
  });

  testWidgets('the dialog and the result lines fit at 360 x 780, text 1.6, Romanian', (t) async {
    I18n.instance.useJson(langFiles, lang: 'ro');
    addTearDown(() => I18n.instance.useJson(langFiles, lang: 'en'));
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final store = await newStore(t);
    logSets(store, 40);
    store.finishWorkout();
    store.openCard('d1');
    logSets(store, 60);
    await pump(t, store);
    await _tap(t, 'complete-quest');
    expect(t.takeException(), isNull);
    final dialog = t.getRect(_k('finish-dialog'));
    for (final k in ['finish-save', 'finish-discard', 'finish-keep']) {
      expect(dialog.contains(t.getRect(_k(k)).center), isTrue, reason: k);
    }
    await _tap(t, 'finish-save');
    expect(t.takeException(), isNull);
    expect(_bubble(t), contains('Record nou la'));
    final box = t.getRect(_k('coach-bubble'));
    expect(box.bottom, lessThanOrEqualTo(t.getRect(_k('exercise-part')).top));
  });
}
