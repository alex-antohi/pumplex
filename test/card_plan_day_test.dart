// The card is the plan day (D384, D386, D387, D423): a change on a plan day's
// card changes the plan day at once, also in a workout. An exercise removed or
// swapped out keeps its card, marked NOT IN THE PLAN, with its sets until
// FINISH. EDIT is the only menu for one exercise; CHALK only adds.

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
import 'package:gym_app/views/chalk.dart' show chalkWordsOfExercise;

import 'flows/support.dart' show cardName, inOpen, inSection, tapOn, setReps;
import 'open_chalk_helper.dart';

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
    SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile.toJson()), LogStore.planAskedKey: true});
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
    await setReps(t);
    await _tap(t, 'dialogue-done');
  }

  Future<void> openEdit(WidgetTester t) => tapOn(t, inOpen('today-edit'));

  testWidgets('REMOVE in a workout changes the plan day; the sets stay on a NOT IN THE PLAN card', (t) async {
    final store = await newStore(t);
    await pump(t, store);
    final before = day(store);
    final id = store.todayIds.first;
    await logSet(t);
    await logSet(t);
    final open = prefs.getString(LogStore.openSessionKey);
    await openEdit(t);
    await _tap(t, 'edit-remove');
    expect(find.text('2 SETS STAY IN THIS WORKOUT.'), findsOneWidget);
    await _tap(t, 'today-remove-confirm');

    expect(day(store), before.sublist(1));
    // One write: the plan. The open workout is not written again.
    expect(prefs.getString(LogStore.openSessionKey), open);
    expect(store.todayIds, [...before.sublist(1), id]);
    expect(store.setsToday(id), 2);

    store.setPickedCard(id);
    await t.pump();
    await setReps(t);
    await t.tap(_k('dialogue-done'));
    await _frames(t);
    expect(store.setsToday(id), 3);
    expect(day(store), before.sublist(1)); // LOG SET does not add it back
    expect(_k('card-off-plan'), findsOneWidget);
    expect(find.text('NOT IN THE PLAN'), findsOneWidget);
    expect(inSection(id, 'today-edit'), findsNothing);
  });

  testWidgets('REMOVE with no set takes the card away and writes the plan day, also before the first set', (t) async {
    final store = await newStore(t);
    await pump(t, store);
    final before = day(store);
    await openEdit(t);
    await _tap(t, 'edit-remove');
    await _tap(t, 'today-remove-confirm');
    expect(store.started, isFalse);
    expect(day(store), before.sublist(1));
    expect(store.todayIds, before.sublist(1));
    // The plan keeps it after an app close.
    final again = LogStore(prefs, clock: () => now);
    expect(again.todayIds, before.sublist(1));
  });

  testWidgets('SWAP with sets puts the new exercise in its place in the plan, with no question', (t) async {
    final store = await newStore(t);
    await pump(t, store);
    final before = day(store);
    final old = before.first;
    final next = exerciseCatalog.byId.keys.firstWhere((x) => !before.contains(x));
    await logSet(t);
    await openEdit(t);
    await tapOpeningChalk(t, _k('edit-swap'));
    await _frames(t);
    expect(_k('today-remove-dialog'), findsNothing);
    expect(_k('chalk-sheet'), findsOneWidget);
    store.addToToday(next); // the CHALK +
    await _frames(t);
    expect(day(store), [next, ...before.sublist(1)]);
    expect(store.todayIds, [next, ...before.sublist(1), old]);
    expect(store.setsToday(old), 1);
  });

  testWidgets('MOVE LATER writes the plan day order; a variant chip writes the plan day too', (t) async {
    final store = await newStore(t);
    await pump(t, store);
    final before = day(store);
    await openEdit(t);
    await _tap(t, 'edit-later');
    expect(day(store), [before[1], before[0], ...before.sublist(2)]);
    expect(store.todayIds, day(store));
    await _tap(t, 'edit-done');

    final from = store.pickedCard!;
    final g = exerciseCatalog.byKey[exerciseCatalog.groupKeyOf(from)]!;
    final to = g.variants.firstWhere((v) => !day(store).contains(v.id)).id;
    await logSet(t);
    store.changeVariant(from, to);
    await _frames(t);
    expect(day(store), contains(to));
    expect(day(store), isNot(contains(from)));
    expect(store.todayIds, contains(from)); // its set stays
  });

  testWidgets('UNDO of the sets of a NOT IN THE PLAN card takes its card away', (t) async {
    final store = await newStore(t);
    await pump(t, store);
    final ids = store.todayIds;
    store.addSet(ids[0]);
    store.addSet(ids[1]);
    store.removeFromToday(ids[1]);
    store.setPickedCard(ids[1]);
    await _frames(t);
    store.removeSet(ids[1]);
    await _frames(t);
    expect(store.inToday(ids[1]), isFalse);
    expect(store.todayIds, contains(store.pickedCard));
    expect(store.started, isTrue);
  });

  testWidgets('CHALK only adds: no REMOVE, and an exercise out of the plan can be put back', (t) async {
    final store = await newStore(t);
    await pump(t, store);
    final ids = store.todayIds;
    final id = ids.first;
    store.addSet(id);
    store.removeFromToday(id);
    store.setChalk(chalkWordsOfExercise(id));
    await openChalkSheet(t);
    expect(find.byWidgetPredicate((w) => '${w.key}'.contains('chalk-result-remove')), findsNothing);
    await _tap(t, 'chalk-result-add-$id');
    expect(day(store).last, id);
    expect(store.isOffPlan(id), isFalse);
    expect(store.setsToday(id), 1);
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
    store.removeFromToday(before.first);
    await _frames(t);
    await _tap(t, 'complete-quest');
    await _tap(t, 'finish-discard');
    expect(store.started, isFalse);
    expect(day(store), before.sublist(1));

    await logSet(t);
    store.removeFromToday(before[1]);
    await _frames(t);
    await _tap(t, 'complete-quest');
    await _tap(t, 'finish-save');
    expect(_k('quest-keep'), findsNothing);
    expect(_k('quest-save'), findsNothing);
    expect(store.started, isFalse);
    expect(day(store), before.sublist(2));
    expect(store.history.single.exercises.single.exerciseId, before[1]);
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
    store.removeFromToday(a);
    expect(store.todayIds, [b]);
    expect(store.setsToday(a), 0);
    expect(store.plan!.toJson(), plan);
  });

  testWidgets('a made-up variant picked on a plan card stays in the plan day', (t) async {
    final store = await newStore(t);
    CatalogExercise? made;
    String? from;
    for (final id in store.todayIds) {
      final g = exerciseCatalog.byKey[exerciseCatalog.groupKeyOf(id)]!;
      final v = exerciseCatalog.byId[id]!;
      for (final (axis, values) in g.axesFor(v)) {
        for (final value in values) {
          final c = chipVariant(g, v, axis.id, value, look: I18n.instance.lookup);
          if (made == null && c.made && !exerciseCatalog.byId.containsKey(c.id)) (made, from) = (c, id);
        }
      }
    }
    final to = store.useVariant(made!).id;
    store.changeVariant(from!, to);
    final again = LogStore(prefs, clock: () => now);
    expect(again.todayIds, contains(to));
    expect(again.todayIds, isNot(contains(from)));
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

  testWidgets('NOT IN THE PLAN fits at 360 x 780, text scale 1.6, Romanian', (t) async {
    I18n.instance.useJson(langFiles, lang: 'ro');
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final store = await newStore(t);
    final id = store.todayIds.first;
    store.addSet(id);
    store.removeFromToday(id);
    await pump(t, store);
    store.setPickedCard(id);
    store.addSet(id);
    await _frames(t);
    expect(t.takeException(), isNull);
    final tag = t.getRect(_k('card-off-plan'));
    expect(tag.right, lessThanOrEqualTo(360));
    expect(t.getRect(inSection(id, 'exercise-title-area')).width, greaterThan(150));
    expect(find.text('NU E ÎN PLAN'), findsOneWidget);
  });

  testWidgets('the title follows the card picked after a removal', (t) async {
    final store = await newStore(t);
    await pump(t, store);
    final ids = store.todayIds;
    store.removeFromToday(ids.first);
    await _frames(t);
    expect(cardName(t), displayName(exerciseCatalog.byId[ids[1]]!).toUpperCase());
  });
}
