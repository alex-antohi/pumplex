// HOME's bar and the buddy's facts (D279, D375, D379, D388, D441): the bar is
// LOG SET before the first set too; + NEW WORKOUT asks plan day or just today
// in the bar; a Buddy tap says facts about the open day.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/game/plan.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/store.dart';

import 'fixtures/started.dart';
import 'flows/support.dart' show inSection, tapOn;
import 'swipe_log.dart';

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

/// The app's mono font: the test font is twice as wide, so a line that fits
/// on a phone would be cut here.
Future<void> _loadMono() async {
  Future<ByteData> font(String file) async => ByteData.sublistView(File('assets/fonts/$file').readAsBytesSync());
  await (FontLoader('Space Mono')
        ..addFont(font('SpaceMono-Regular.ttf'))
        ..addFont(font('SpaceMono-Bold.ttf')))
      .load();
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

String _line(WidgetTester t) => t.widget<Text>(_k('coach-line')).data!;

/// A tap on the Buddy, then the line it says.
Future<String> _fact(WidgetTester t) async {
  await _tap(t, 'workout-character');
  return _line(t);
}

bool _on(WidgetTester t, String key) =>
    t.widget<Semantics>(find.descendant(of: _k(key), matching: find.byType(Semantics)).first).properties.enabled!;

void main() {
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  setUp(() {
    I18n.instance.useJson(langFiles);
  });
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));

  /// The app on a 360 x 780 dp phone, on HOME. [plan]: push, pull, legs;
  /// [past]: day 1 trained two days ago (one set), so today is day 2.
  Future<LogStore> open(WidgetTester t, {bool plan = true, bool past = false}) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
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
      if (plan) store.openCard('d1');
      final id = plan ? store.todayIds.first : store.sideQuest.first;
      store.setNextSetLog(id, kg: 40, reps: 8);
      logSet(store, id);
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

  testWidgets('HOME bar: a wide LOG SET; no NEXT, no hub buttons; the world is not grey; no LAST TIME button in the bar', (t) async {
    await open(t, past: true);
    final log = t.getRect(_k('dialogue-done'));
    expect(log.width, greaterThan(360 - 24), reason: 'the whole bar');
    expect(log.height, greaterThanOrEqualTo(48));
    // Day 2 has no history: the reps are 8, so it is on (D471).
    expect(_on(t, 'dialogue-done'), isTrue);
    for (final k in ['dialogue-next', 'dialogue-start', 'dialogue-new', 'dialogue-edit', 'dialogue-history', 'dialogue-undo', 'quest-accept', 'quest-edit-plan', 'day-new', 'scene-dim']) {
      expect(_k(k), findsNothing, reason: k);
    }
    expect(find.descendant(of: _k('stage-front'), matching: find.text('LAST TIME')), findsNothing);
  });

  testWidgets('the bubble says the set plan; a Buddy tap steps through the facts of the open day, today and another one', (t) async {
    final store = await open(t, past: true);
    final n2 = store.questTemplate(store.plan!.dayById('d2')!).length;
    final n1 = store.questTemplate(store.plan!.dayById('d1')!).length;
    expect(_line(t), startsWith('Set 1.'));
    expect(await _fact(t), 'Today: DAY 2. $n2 exercises.');

    await _tap(t, 'day-sq-d1');
    expect(_line(t), startsWith('Set 1.'), reason: 'another row: the card speaks again');
    expect(await _fact(t), 'Today is DAY 2. DAY 1 instead: tap LOG SET.');
    expect(await _fact(t), 'DAY 1: $n1 exercises. Last DAY 1: 2 days ago.');
    expect(await _fact(t), 'Last DAY 1: 1 set.');
    expect(await _fact(t), startsWith('Last time on '));
    expect(await _fact(t), startsWith('DAY 1: 1 workout. Last: '));
    expect(await _fact(t), 'Today is DAY 2. DAY 1 instead: tap LOG SET.', reason: 'round again');
    expect(store.started, isFalse);
    expect(_k('lifter-profile'), findsNothing);

    // Back on today: its first fact again.
    await _tap(t, 'day-sq-d2');
    expect(await _fact(t), 'Today: DAY 2. $n2 exercises.');
  });

  testWidgets('no plan: LAST TIME says its exercises and when; no "Today is"', (t) async {
    await open(t, plan: false, past: true);
    expect(await _fact(t), matches(RegExp(r'^[A-Z ]+: 1 exercise\. Last [A-Z ]+: 2 days ago\.$')));
  });

  testWidgets('the history of the open day is the last fact; the next tap goes back to the first', (t) async {
    await open(t, past: true);
    await _fact(t);
    expect(await _fact(t), 'No DAY 2 workouts yet.');
    await _tap(t, 'day-sq-d1');
    for (var i = 0; i < 4; i++) {
      await _fact(t);
    }
    final day = await _fact(t);
    expect(day, startsWith('DAY 1: 1 workout. Last: '));
    expect(day, endsWith(', 1 set.'));
  });

  testWidgets('LOG SET starts the open day', (t) async {
    final store = await open(t, past: true);
    await _tap(t, 'day-sq-d3');
    expect(_line(t), startsWith('Set 1.'));
    // A greyed page has no open row until a tap on a row (D501).
    await tapOn(t, inSection(store.plan!.dayById('d3')!.exercises!.first, 'set-row-0'));
    await _log(t);
    expect(store.questToday!.id, 'd3');
    expect(_k('dialogue-done'), findsOneWidget);
    expect(_k('complete-quest'), findsOneWidget);
    await _tap(t, 'day-sq-d1');
    expect(store.questToday!.id, 'd3', reason: 'the squares take no tap in a workout');
  });

  testWidgets('+ NEW WORKOUT opens CHALK and makes no empty day (D455, D483)', (t) async {
    final store = await open(t);
    await _tap(t, 'day-sq-new');
    expect(_line(t), 'A new plan day.');
    // A tap on the Buddy says the same.
    expect(await _fact(t), 'A new plan day.');
    await _tap(t, 'day-new');
    expect(_k('chalk-sheet'), findsOneWidget);
    expect(store.plan!.days.length, 3);
    await _tap(t, 'chalk-back-today');
    expect(store.plan!.days.length, 3);
    expect(_k('day-new'), findsOneWidget); // still on the + NEW WORKOUT page
  });

  testWidgets('no plan: the no-plan line; LOG SET off until a move is picked; BUILD A PLAN builds (D389)', (t) async {
    final store = await open(t, plan: false);
    expect(_line(t), 'No plan yet. Build one, or add an exercise.');
    expect(_on(t, 'dialogue-done'), isFalse);
    await t.tap(_k('dialogue-done'), warnIfMissed: false);
    await _frames(t);
    expect(store.started, isFalse);
    store.addToToday(exerciseCatalog.all.first.id);
    await _frames(t);
    // A picked move with no history starts at 8 reps (D471).
    expect(_on(t, 'dialogue-done'), isTrue);
    await _tap(t, 'today-build-plan'); // at the end of the list
    expect(store.plan, isNotNull);
    // The open row is now a move of the new plan day.
    expect(t.widget<Text>(_k('log-reps-number')).data, '8');
    expect(_on(t, 'dialogue-done'), isTrue);
  });

  testWidgets('360 x 780 dp, text scale 1.6, Romanian: the bar fits and no line of the bubble is cut', (t) async {
    I18n.instance.useJson(langFiles, lang: 'ro');
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await t.runAsync(_loadMono);
    await open(t, past: true);
    void whole(String why) {
      final p = t.renderObject<RenderParagraph>(find.descendant(of: _k('coach-line'), matching: find.byType(RichText)));
      expect(p.didExceedMaxLines, isFalse, reason: '$why: ${_line(t)}');
      expect(t.takeException(), isNull, reason: why);
    }

    whole('the set plan');
    await _tap(t, 'day-sq-d1');
    for (var i = 0; i < 5; i++) {
      await _tap(t, 'workout-character');
      whole('fact $i of day 1');
    }
    await _tap(t, 'day-sq-new');
    whole('the + NEW WORKOUT line');
    expect(t.getRect(_k('day-new')).bottom, lessThanOrEqualTo(780));
  });
}
