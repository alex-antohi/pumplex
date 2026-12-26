// The card is the plan day (D384, D386, D387): a change on a plan day's card
// changes the plan day at once, also in a workout. A removed exercise goes
// with its sets (D479); CHALK only adds.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/game/plan.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/store.dart';

import 'flows/support.dart' show cardName;
import 'swipe_log.dart';
import 'fixtures/plan_days.dart';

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

Future<void> _tap(WidgetTester t, String key) async {
  await t.ensureVisible(_k(key));
  await t.tap(_k(key));
  await _frames(t);
}

void main() {
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  setUp(() => I18n.instance.useJson(langFiles));
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));

  var now = DateTime(2026, 11, 21, 10);
  late SharedPreferences prefs;

  /// A 360 x 780 dp phone and a store with a push and a pull plan day.
  Future<LogStore> newStore(WidgetTester t) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    now = DateTime(2026, 11, 21, 10);
    SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile.toJson())});
    prefs = await SharedPreferences.getInstance();
    final store = LogStore(prefs, clock: () => now);
    store.setPlan(Plan([
      for (final (i, kind) in ['push', 'pull'].indexed)
        PlanDay(id: 'd${i + 1}', kind: kind, exercises: buildDay(kind, difficulty: store.difficulty, fits: store.fitsMyGear)),
    ]));
    return store;
  }

  Future<void> pump(WidgetTester t, LogStore store) async {
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
  }

  List<String> day(LogStore store) => store.plan!.dayById('d1')!.exercises!;

  /// LOG SET on the card shown: the workout starts on the first one.
  Future<void> logSet(WidgetTester t) async {
    await swipeLog(t, settle: false);
    await _frames(t);
  }


  testWidgets('a removal writes the plan day, also before the first set, and stays after an app close', (t) async {
    final store = await newStore(t);
    await pump(t, store);
    final before = day(store);
    store.removeExercise(before.first);
    await _frames(t);
    expect(store.started, isFalse);
    expect(day(store), before.sublist(1));
    expect(store.todayIds, before.sublist(1));
    final again = LogStore(prefs, clock: () => now);
    expect(again.todayIds, before.sublist(1));
  });

  testWidgets('a move writes the plan day order', (t) async {
    final store = await newStore(t);
    await pump(t, store);
    final before = day(store);
    store.moveInTodayTo(before[0], 1);
    await _frames(t);
    expect(day(store), [before[1], before[0], ...before.sublist(2)]);
    expect(store.todayIds, day(store));
  });

  testWidgets('a full plan day takes no more exercises', (t) async {
    final store = await newStore(t);
    final many = exerciseCatalog.byId.keys.take(maxDayMoves).toList();
    store.setPlan(Plan([PlanDay(id: 'd1', kind: 'push', exercises: many)]));
    store.addToToday(exerciseCatalog.byId.keys.firstWhere((x) => !many.contains(x)));
    expect(day(store), many);
  });

  testWidgets('FINISH SAVE asks nothing about the plan and DISCARD keeps the plan edits', (t) async {
    final store = await newStore(t);
    await pump(t, store);
    final before = day(store);
    await logSet(t);
    store.addSet(before[1]); // the workout stays open after the removal
    store.removeExercise(before.first);
    await _frames(t);
    await _tap(t, 'complete-quest');
    await _tap(t, 'finish-discard');
    expect(store.started, isFalse);
    expect(day(store), before.sublist(1));

    await logSet(t);
    store.addSet(before[2]);
    store.removeExercise(before[1]);
    await _frames(t);
    await _tap(t, 'complete-quest');
    await _tap(t, 'finish-save');
    expect(_k('quest-keep'), findsNothing);
    expect(_k('quest-save'), findsNothing);
    expect(store.started, isFalse);
    expect(day(store), before.sublist(2));
    expect(store.history.single.exercises.single.exerciseId, before[2]);
  });

  testWidgets('a one-off card keeps its own cards: REMOVE takes its sets too', (t) async {
    final store = await newStore(t);
    final plan = store.plan!.toJson();
    store.openCard(LogStore.freeKey);
    final a = exerciseCatalog.byId.keys.first, b = exerciseCatalog.byId.keys.elementAt(1);
    store.addToToday(a);
    store.addToToday(b);
    store.addSet(a);
    store.addSet(b);
    store.removeExercise(a);
    expect(store.todayIds, [b]);
    expect(store.setsToday(a), 0);
    expect(store.plan!.toJson(), plan);
  });

  testWidgets('a made-up variant added to a plan day stays in it', (t) async {
    final store = await newStore(t);
    CatalogExercise? made;
    for (final id in store.todayIds) {
      final g = exerciseCatalog.byKey[exerciseCatalog.groupKeyOf(id)]!;
      final v = exerciseCatalog.byId[id]!;
      for (final (axis, values) in g.axesFor(v)) {
        for (final value in values) {
          final c = chipVariant(g, v, axis.id, value, look: I18n.instance.lookup);
          if (made == null && c.made && !exerciseCatalog.byId.containsKey(c.id)) made = c;
        }
      }
    }
    final to = store.useVariant(made!).id;
    store.addToToday(to);
    final again = LogStore(prefs, clock: () => now);
    expect(again.todayIds, contains(to));
    expect(again.todayIds.length, store.todayIds.length);
  });

  testWidgets('MELT of a forged exercise takes it out of every plan day with its open sets', (t) async {
    final store = await newStore(t);
    final forged = store.forge({'body.chest', 'tool.barbell', 'move.press'}, 'chest', 'Big One', toToday: false);
    final ids = store.plan!.dayById('d1')!.exercises!;
    store.setPlan(Plan([
      PlanDay(id: 'd1', kind: 'push', exercises: [forged.id, ...ids]),
      PlanDay(id: 'd2', kind: 'pull', exercises: [forged.id]),
    ]));
    store.addSet(forged.id);
    store.addSet(ids.first);
    store.meltForged(forged.id);
    expect(store.plan!.dayById('d1')!.exercises, ids);
    expect(store.plan!.dayById('d2')!.exercises, isEmpty);
    expect(store.openSession!.exercises.single.exerciseId, ids.first);
  });

  testWidgets('the title follows the card picked after a removal', (t) async {
    final store = await newStore(t);
    await pump(t, store);
    final ids = store.todayIds;
    store.removeExercise(ids.first);
    await _frames(t);
    expect(cardName(t), displayName(exerciseCatalog.byId[ids[1]]!).toUpperCase());
  });
}
