// The dialogue bar at the bottom, under the card (lifting buddy tickets 01, 08; D229, D230, D238):
// DONE – YOUR TURN is the only way to log a set; UNDO takes one back; NEXT
// MOVE goes one card on; a tap on the Buddy gives a TIP (D279), not the bar.
// A tap or a hold on the world object does nothing for sets.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/buddy.dart';
import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/store.dart';
import 'package:gym_app/views/area_life.dart' show LifterFx;
import 'fixtures/started.dart';

const _profile = Profile(
  character: Character(sex: 'female', height: 80, muscle: 100, fat: 0),
  classId: 'paladin',
  difficultyId: 'sweat',
  areaId: 'gainsgard',
);

/// The app on a 360 x 780 dp phone, in a workout with 3 cards; the first
/// card has [sets] sets.
Future<(LogStore, List<String>)> _open(WidgetTester t, {int sets = 3}) async {
  t.view.physicalSize = const Size(360 * 3, 780 * 3);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile.toJson())});
  final prefs = await SharedPreferences.getInstance();
  final store = LogStore(prefs, clock: () => DateTime(2026, 11, 21, 10));
  final ids = store.chalkCards(const {}).take(3).map((g) => store.variantFor(g).id).toList();
  startWorkout(store, ids);
  for (var i = 0; i < sets; i++) {
    logSet(store, ids.first); // the level-ups (and their intro cards) happen here
  }
  store.selectExercise(ids.first);
  await t.pumpWidget(GymApp(store: store));
  await t.pump(const Duration(seconds: 1));
  return (store, ids);
}

Future<void> _settle(WidgetTester t) async {
  await t.pump();
  await t.pump(const Duration(milliseconds: 400));
  await t.pump(const Duration(milliseconds: 400));
}

Finder _k(String k) => find.byKey(ValueKey(k));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  setUp(() => I18n.instance.useJson(langFiles));
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));

  testWidgets('the bar is at the bottom, under the card (D238): HISTORY, NEXT MOVE, ONE MORE SET, UNDO (no TIP, D279), each 48 dp or more; DONE full width, the lowest', (t) async {
    await _open(t);
    final front = t.getRect(_k('stage-front'));
    final card = t.getRect(_k('exercise-part'));
    final done = t.getRect(_k('dialogue-done'));
    expect(front.top, greaterThanOrEqualTo(card.bottom - 0.01), reason: 'the bar is under the card');
    expect(done.top, greaterThanOrEqualTo(front.top));
    expect(done.width, greaterThan(300));
    expect(find.text('DONE – YOUR TURN'), findsOneWidget);
    var x = 0.0;
    expect(_k('dialogue-tip'), findsNothing);
    for (final k in ['dialogue-history', 'dialogue-next', 'dialogue-more', 'dialogue-undo']) {
      final r = t.getRect(_k(k));
      expect(r.height, greaterThanOrEqualTo(48), reason: k);
      expect(r.width, greaterThanOrEqualTo(48), reason: k);
      expect(r.bottom, lessThan(done.top), reason: k);
      expect(r.left, greaterThan(x), reason: k);
      x = r.left;
    }
    expect(done.height, greaterThan(t.getRect(_k('dialogue-history')).height));
    // DONE is the lowest widget that takes a tap: nothing under it but the edge.
    final view = t.getRect(find.byType(MaterialApp));
    expect(view.bottom - done.bottom, lessThan(12));
  });

  testWidgets('DONE adds one set to the card shown', (t) async {
    final (store, ids) = await _open(t);
    await t.tap(_k('dialogue-done'));
    await _settle(t);
    expect(store.setsToday(ids.first), 4);
  });

  testWidgets('DONE fires the buddy\'s lift once; UNDO does not (D232)', (t) async {
    await _open(t);
    final before = LifterFx.lift.value;
    await t.tap(_k('dialogue-done'));
    await _settle(t);
    expect(LifterFx.lift.value, before + 1);
    await t.tap(_k('dialogue-undo'));
    await _settle(t);
    expect(LifterFx.lift.value, before + 1);
  });

  testWidgets('UNDO takes one set back; at 0 sets it does nothing', (t) async {
    final (store, ids) = await _open(t, sets: 1);
    await t.tap(_k('dialogue-undo'));
    await _settle(t);
    expect(store.setsToday(ids.first), 0);
    await t.tap(_k('dialogue-undo'), warnIfMissed: false);
    await _settle(t);
    expect(store.setsToday(ids.first), 0);
  });

  testWidgets('NEXT MOVE shows card 2; on the last card it is off', (t) async {
    final (store, ids) = await _open(t);
    await t.tap(_k('dialogue-next'));
    await _settle(t);
    await t.tap(_k('dialogue-done'));
    await _settle(t);
    expect((store.setsToday(ids.first), store.setsToday(ids[1])), (3, 1));
    // Card 3, then ADD EXERCISE: the last card.
    await t.tap(_k('dialogue-next'));
    await _settle(t);
    await t.tap(_k('dialogue-next'));
    await _settle(t);
    expect(_k('open-chalk'), findsWidgets);
    final next = t.widget<Semantics>(find.descendant(of: _k('dialogue-next'), matching: find.byType(Semantics)).first);
    expect(next.properties.enabled, isFalse);
  });

  testWidgets('a tap and a hold on the world object add and take back nothing', (t) async {
    final (store, ids) = await _open(t);
    await t.tap(_k('world-object'), warnIfMissed: false);
    await _settle(t);
    expect(store.setsToday(ids.first), 3);
    await t.longPress(_k('world-object'), warnIfMissed: false);
    await _settle(t);
    expect(store.setsToday(ids.first), 3);
  });

  testWidgets('a Buddy tap and ONE MORE SET log nothing (D229)', (t) async {
    final (store, ids) = await _open(t);
    final xp = store.totalXp;
    await t.tap(_k('workout-character'));
    await t.longPress(_k('workout-character'));
    await t.tap(_k('dialogue-more'));
    await _settle(t);
    expect((store.setsToday(ids.first), store.totalXp), (3, xp));
  });

  testWidgets('HOME (no workout): the bar is there, every button off', (t) async {
    t.view.physicalSize = const Size(360 * 3, 780 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile.toJson())});
    final store = LogStore(await SharedPreferences.getInstance(), clock: () => DateTime(2026, 11, 21, 10));
    await t.pumpWidget(GymApp(store: store));
    await t.pump(const Duration(seconds: 1));
    expect(store.started, isFalse);
    for (final k in ['dialogue-done', 'dialogue-history', 'dialogue-next', 'dialogue-more', 'dialogue-undo']) {
      final sem = t.widget<Semantics>(find.descendant(of: _k(k), matching: find.byType(Semantics)).first);
      expect(sem.properties.enabled, isFalse, reason: k);
    }
  });

  testWidgets('360 x 780 dp: the bar, the card and the dots fit, no overflow', (t) async {
    await _open(t);
    expect(t.takeException(), isNull);
    expect(t.getRect(_k('dialogue-undo')).bottom, lessThanOrEqualTo(780));
    expect(t.getRect(_k('exercise-counter')).bottom, lessThanOrEqualTo(780));
  });

  testWidgets('the coach bubble says the line for the card, DONE, UNDO, ONE MORE SET, NEXT MOVE and the last move (D231)', (t) async {
    final (store, ids) = await _open(t, sets: 1);
    String line() => t.widget<Text>(_k('coach-line')).data!;
    Future<void> tap(String k) async {
      await t.tap(_k('dialogue-$k'));
      await _settle(t);
      // A level-up card closes by itself; a tap would only close it.
      if (_k('intro-card').evaluate().isNotEmpty) await t.pump(const Duration(seconds: 3));
      await _settle(t);
    }

    expect(_k('coach-bubble'), findsOneWidget);
    expect(line(), startsWith('Set 2.')); // the set plan of the card in front
    await tap('done');
    expect(store.setsToday(ids.first), 2);
    expect(line(), 'Good set. My turn.');
    await t.pump(const Duration(seconds: 30)); // the line stays until the next one
    expect(line(), 'Good set. My turn.');
    await tap('undo');
    expect(store.setsToday(ids.first), 1);
    expect(line(), 'Set 2 taken back.');
    await tap('more');
    expect(line(), 'One more set added.');
    await tap('next');
    expect(line(), 'Next up: ${displayName(exerciseCatalog.byId[ids[1]]!)}.');
    // NEXT MOVE again: the last card. At its target (3 sets, no history) DONE says the last move.
    await tap('next');
    logSet(store, ids[2]);
    logSet(store, ids[2]);
    await _settle(t);
    await tap('done');
    expect(store.setsToday(ids[2]), 3);
    expect(line(), 'Last move. FINISH when you are done.');
    expect(t.takeException(), isNull);
  });

  testWidgets('a Buddy tap puts a cue of the card\'s pattern in the bubble; the next tap shows the next one; no profile (D234, D279)', (t) async {
    final (store, ids) = await _open(t);
    String line() => t.widget<Text>(_k('coach-line')).data!;
    final keys = buddyTipKeys(exerciseCatalog.byId[ids.first]!.pattern);
    await t.tap(_k('workout-character'));
    await _settle(t);
    expect(line(), I18n.instance.t(keys[0]));
    expect(_k('tile-session'), findsNothing); // the profile did not open
    await t.tap(_k('workout-character'));
    await _settle(t);
    expect(line(), I18n.instance.t(keys[1 % keys.length]));
    expect(line(), isNot(I18n.instance.t(keys[0])));
    expect(store.setsToday(ids.first), 3); // TIP logs nothing
    // The level bar still opens the profile.
    await t.tap(_k('top-level'));
    await _settle(t);
    expect(_k('tile-session'), findsOneWidget);
  });

  testWidgets('HISTORY (D239): tap 1 says last time, tap 2 the best, then round again; a move with no history says so; the card has no history box', (t) async {
    t.view.physicalSize = const Size(360 * 3, 780 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile.toJson())});
    var now = DateTime(2026, 11, 20, 10);
    final store = LogStore(await SharedPreferences.getInstance(), clock: () => now);
    final ids = store.chalkCards(const {}).take(2).map((g) => store.variantFor(g).id).toList();
    // Yesterday: three sets of the first move.
    startWorkout(store, [ids.first], {ids.first: 3});
    for (final (i, (kg, reps)) in [(80.0, 8), (80.0, 8), (77.5, 7)].indexed) {
      store.setSetLog(ids.first, i, kg: kg, reps: reps);
    }
    expect(finishWorkout(store), isTrue);
    now = DateTime(2026, 11, 21, 10);
    startWorkout(store, ids);
    store.selectExercise(ids.first);
    await t.pumpWidget(GymApp(store: store));
    await t.pump(const Duration(seconds: 1));
    String line() => t.widget<Text>(_k('coach-line')).data!;
    Future<void> tap(String k) async {
      await t.tap(_k('dialogue-$k'));
      await _settle(t);
    }

    expect(_k('last-best'), findsNothing);
    expect(find.text('LAST TIME'), findsNothing);
    await tap('history');
    expect(line(), 'Last time: 80×8, 80×8, 77.5×7.');
    await tap('history');
    expect(line(), 'Your best: 80 kilos for 8 reps.');
    await tap('history');
    expect(line(), 'Last time: 80×8, 80×8, 77.5×7.');
    // The count is kept per card: the second move has no history.
    await tap('next');
    await tap('history');
    expect(line(), 'No history for this move yet.');
    expect(store.setsToday(ids.first), 0); // HISTORY logs nothing
    expect(t.takeException(), isNull);
  });
}
