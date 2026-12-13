// The live hub bar and the buddy's facts on HOME (D271, D273, D279, ticket
// 08): START WORKOUT starts the open day; NEW WORKOUT asks plan day or just
// today in the bar; the bubble says facts about the open day.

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
import 'package:gym_app/views/plan_sheet.dart' show forgetPlanOpenDay;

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

/// The app's mono font: the test font is twice as wide, so a line that fits
/// on a phone would be cut here.
Future<void> _loadMono() async {
  Future<ByteData> font(String file) async => ByteData.sublistView(File('assets/fonts/$file').readAsBytesSync());
  await (FontLoader('Space Mono')
        ..addFont(font('SpaceMono-Regular.ttf'))
        ..addFont(font('SpaceMono-Bold.ttf')))
      .load();
}

Future<void> _tap(WidgetTester t, String key) async {
  await t.ensureVisible(_k(key));
  await t.tap(_k(key));
  await _frames(t);
}

String _line(WidgetTester t) => t.widget<Text>(_k('coach-line')).data!;

bool _on(WidgetTester t, String key) =>
    t.widget<Semantics>(find.descendant(of: _k(key), matching: find.byType(Semantics)).first).properties.enabled!;

void main() {
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  setUp(() {
    I18n.instance.useJson(langFiles);
    forgetPlanOpenDay();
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
      if (plan) store.acceptQuest('d1');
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

  testWidgets('HOME bar: START WORKOUT big and lowest; NEW WORKOUT, EDIT PLAN, HISTORY; no LAST TIME button, no buttons on the card', (t) async {
    await open(t, past: true);
    final start = t.getRect(_k('dialogue-start'));
    for (final k in ['dialogue-new', 'dialogue-edit', 'dialogue-history']) {
      final r = t.getRect(_k(k));
      expect(r.height, greaterThanOrEqualTo(48), reason: k);
      expect(r.bottom, lessThan(start.top), reason: k);
      expect(_on(t, k), isTrue, reason: k);
    }
    expect(start.width, greaterThan(300));
    // The world is grey while picking (D132); the bar is live, so it is not.
    expect(find.ancestor(of: _k('dialogue-start'), matching: _k('scene-dim')), findsNothing);
    expect(_k('scene-dim'), findsWidgets);
    expect(_on(t, 'dialogue-start'), isTrue);
    for (final k in ['dialogue-done', 'dialogue-undo', 'dialogue-next', 'quest-accept', 'quest-edit-plan', 'day-row-free']) {
      expect(_k(k), findsNothing, reason: k);
    }
    expect(find.descendant(of: _k('stage-front'), matching: find.text('LAST TIME')), findsNothing);
  });

  testWidgets('the bubble says today, then another day; a Buddy tap steps through the facts of the open day', (t) async {
    final store = await open(t, past: true);
    final n2 = store.questTemplate(store.plan!.dayById('d2')!).length;
    final n1 = store.questTemplate(store.plan!.dayById('d1')!).length;
    expect(_line(t), 'Today: DAY 2. $n2 moves.');

    await _tap(t, 'day-row-d1');
    expect(_line(t), 'Today is DAY 2. DAY 1 instead: tap START WORKOUT.');
    await _tap(t, 'workout-character');
    expect(_line(t), 'DAY 1: $n1 moves. Last DAY 1: 2 days ago.');
    await _tap(t, 'workout-character');
    expect(_line(t), 'Last DAY 1: 1 set.');
    await _tap(t, 'workout-character');
    expect(_line(t), startsWith('Last time on '));
    await _tap(t, 'workout-character');
    expect(_line(t), 'Today is DAY 2. DAY 1 instead: tap START WORKOUT.', reason: 'round again');
    expect(store.started, isFalse);
    expect(_k('lifter-profile'), findsNothing);

    // Another row: its first line again.
    await _tap(t, 'day-row-d2');
    expect(_line(t), 'Today: DAY 2. $n2 moves.');
  });

  testWidgets('LAST TIME is named by its workout in the facts, by its row when it is not today', (t) async {
    await open(t, past: true);
    await _tap(t, 'day-row-last');
    expect(_line(t), 'Today is DAY 2. LAST TIME instead: tap START WORKOUT.');
    await _tap(t, 'workout-character');
    expect(_line(t), 'DAY 1: 1 move. Last DAY 1: 2 days ago.');
    await _tap(t, 'workout-character');
    expect(_line(t), 'Last DAY 1: 1 set.');
  });

  testWidgets('no plan: LAST TIME says its moves and when; no "Today is"', (t) async {
    await open(t, plan: false, past: true);
    await _tap(t, 'day-row-last');
    expect(_line(t), matches(RegExp(r'^[A-Z ]+: 1 move\. Last [A-Z ]+: 2 days ago\.$')));
  });

  testWidgets('HISTORY puts the history of the open day in the bubble', (t) async {
    await open(t, past: true);
    await _tap(t, 'dialogue-history');
    expect(_line(t), 'No DAY 2 workouts yet.');
    await _tap(t, 'day-row-d1');
    await _tap(t, 'dialogue-history');
    expect(_line(t), startsWith('DAY 1: 1 workout. Last: '));
    expect(_line(t), endsWith(', 1 set.'));
    await _tap(t, 'day-row-last');
    await _tap(t, 'dialogue-history');
    expect(_line(t), startsWith('1 workout so far. Last: '));
    // A tap on the Buddy goes back to the facts.
    await _tap(t, 'workout-character');
    expect(_line(t), isNot(startsWith('1 workout so far')));
  });

  testWidgets('START WORKOUT starts the open day; the workout bar comes', (t) async {
    final store = await open(t, past: true);
    await _tap(t, 'day-row-d3');
    await _tap(t, 'dialogue-start');
    expect(store.questToday!.id, 'd3');
    expect(_k('dialogue-done'), findsOneWidget);
    expect(_k('dialogue-start'), findsNothing);
    expect(_line(t), startsWith('Set 1.'));
  });

  testWidgets('EDIT PLAN opens the PLAN sheet on the open day', (t) async {
    await open(t, past: true);
    await _tap(t, 'day-row-d3');
    await _tap(t, 'dialogue-edit');
    expect(_k('plan-sheet'), findsOneWidget);
    expect(_k('plan-move-2-0'), findsOneWidget);
  });

  testWidgets('NEW WORKOUT asks in the bar; BACK restores it', (t) async {
    await open(t);
    final first = _line(t);
    await _tap(t, 'dialogue-new');
    expect(_line(t), 'A new plan day, or just today?');
    final back = t.getRect(_k('dialogue-back'));
    for (final k in ['dialogue-plan-day', 'dialogue-just-today']) {
      expect(t.getRect(_k(k)).bottom, lessThan(back.top), reason: k);
    }
    expect(_k('dialogue-start'), findsNothing);
    // A tap on the Buddy does not change the question.
    await _tap(t, 'workout-character');
    expect(_line(t), 'A new plan day, or just today?');
    await _tap(t, 'dialogue-back');
    expect(_k('dialogue-start'), findsOneWidget);
    expect(_line(t), first);
  });

  testWidgets('PLAN DAY opens the PLAN sheet with a new open day; closed with no change, nothing is saved', (t) async {
    final store = await open(t);
    await _tap(t, 'dialogue-new');
    await _tap(t, 'dialogue-plan-day');
    expect(_k('plan-sheet'), findsOneWidget);
    expect(_k('plan-day-3'), findsOneWidget, reason: 'a fourth, new day');
    await t.tapAt(const Offset(180, 10)); // outside the sheet
    await _frames(t);
    expect(_k('plan-sheet'), findsNothing);
    expect(store.plan!.days.length, 3);
    expect(_k('dialogue-start'), findsOneWidget, reason: 'the hub bar is back');
  });

  testWidgets('JUST TODAY opens CHALK; the picked moves show as the open card and START WORKOUT starts them, the plan stays', (t) async {
    final store = await open(t);
    await _tap(t, 'dialogue-new');
    await _tap(t, 'dialogue-just-today');
    expect(_k('chalk-sheet'), findsOneWidget);
    final id = exerciseCatalog.all.first.id;
    store.addToToday(id); // what CHALK "+" does on HOME (D152)
    await _frames(t);
    await _tap(t, 'chalk-back-today');
    expect(_k('quest-card'), findsOneWidget);
    expect(_k('day-row-free'), findsNothing, reason: 'it is the open card');
    expect(_line(t), 'Today is DAY 1. FREE WORKOUT instead: tap START WORKOUT.');
    await _tap(t, 'dialogue-start');
    expect(store.todayIds, [id]);
    expect(store.questToday, isNull);
    expect(store.plan!.days.length, 3);
  });

  testWidgets('no plan: the no-plan line; START WORKOUT off until a move is picked; EDIT PLAN opens the sheet', (t) async {
    final store = await open(t, plan: false);
    expect(_line(t), 'No plan yet. Make one, or pick moves for today.');
    expect(_on(t, 'dialogue-start'), isFalse);
    await t.tap(_k('dialogue-start'), warnIfMissed: false);
    await _frames(t);
    expect(store.started, isFalse);
    store.addToToday(exerciseCatalog.all.first.id);
    await _frames(t);
    expect(_line(t), 'Picked for today: 1 move.');
    expect(_on(t, 'dialogue-start'), isTrue);
    await _tap(t, 'dialogue-edit');
    expect(_k('plan-sheet'), findsOneWidget);
  });

  testWidgets('360 x 780 dp, text scale 1.6, Romanian: the hub bar fits and no line of the bubble is cut', (t) async {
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

    whole('today');
    await _tap(t, 'day-row-d1');
    for (var i = 0; i < 4; i++) {
      whole('fact $i of day 1');
      await _tap(t, 'workout-character');
    }
    await _tap(t, 'dialogue-history');
    whole('history');
    await _tap(t, 'dialogue-new');
    whole('the question');
    for (final k in ['dialogue-back', 'dialogue-plan-day', 'dialogue-just-today']) {
      expect(t.getRect(_k(k)).bottom, lessThanOrEqualTo(780), reason: k);
    }
  });
}
