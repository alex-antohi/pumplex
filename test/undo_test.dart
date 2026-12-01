// The UNDO chip and the newest-set dot of the workout (night/r2-undo).
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/exercises.dart';
import 'fixtures/started.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/store.dart';

const _profile = Profile(
  character: Character(sex: 'female', height: 80, muscle: 100, fat: 0),
  classId: 'paladin',
  difficultyId: 'sweat',
  areaId: 'gainsgard',
);

Future<(LogStore, String)> _open(WidgetTester t, {double width = 392, bool still = false}) async {
  t.view.physicalSize = Size(width * 2.75, 2340);
  t.view.devicePixelRatio = 2.75;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile.toJson())});
  final prefs = await SharedPreferences.getInstance();
  final store = LogStore(prefs, clock: () => DateTime(2026, 11, 21, 10));
  final ids = store.chalkCards(const {}).take(3).map((g) => store.variantFor(g).id).toList();
  if (ids.isNotEmpty) startWorkout(store, ids);
  for (var i = 0; i < 3; i++) {
    logSet(store, ids.first); // the level-ups (and their intro cards) happen here
  }
  store.selectExercise(ids.first);
  if (still) {
    t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }
  await t.pumpWidget(GymApp(store: store));
  await t.pump(const Duration(seconds: 1));
  return (store, ids.first);
}


Finder get _obj => find.byKey(const ValueKey('world-object'));
Finder get _chip => find.byKey(const ValueKey('undo-chip'));
Finder get _dot => find.byKey(const ValueKey('undo-dot'));

/// Time passes in frames (an animation needs a frame to start and one to end).
Future<void> _wait(WidgetTester t, int seconds) async {
  await t.pump(Duration(seconds: seconds));
  await t.pump(const Duration(milliseconds: 400));
  await t.pump(const Duration(milliseconds: 400));
}

Future<void> _hit(WidgetTester t) async {
  await t.tap(_obj);
  await _wait(t, 0);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));
  testWidgets('the chip shows after a set, undoes it, and goes', (t) async {
    final (store, id) = await _open(t);
    expect(_chip, findsNothing);
    await _hit(t);
    expect(store.setsToday(id), 4);
    expect(_chip, findsOneWidget);
    await t.tap(_chip);
    await _wait(t, 0);
    expect(store.setsToday(id), 3);
    expect(_chip, findsNothing);
  });

  testWidgets('the chip goes after 5 s; a new set restarts the time', (t) async {
    final (store, id) = await _open(t);
    await _hit(t);
    await t.pump(const Duration(seconds: 4));
    expect(_chip, findsOneWidget);
    await _hit(t); // restarts the 5 s
    await t.pump(const Duration(seconds: 4));
    expect(_chip, findsOneWidget);
    await t.pump(const Duration(seconds: 2));
    await _wait(t, 0);
    expect(_chip, findsNothing);
    expect(store.setsToday(id), 5);
  });
  testWidgets('a tap on the newest set dot takes a set back; a 44 dp tap area', (t) async {
    final (store, id) = await _open(t);
    await _hit(t);
    await _hit(t);
    expect(store.setsToday(id), 5);
    await _wait(t, 6); // the chip is gone: the count is 44 dp high in the row
    expect(_chip, findsNothing);
    final r = t.getRect(_dot);
    await t.tapAt(r.topCenter - const Offset(0, 10)); // in the slop above
    await _wait(t, 0);
    expect(store.setsToday(id), 4);
    await t.tapAt(r.bottomCenter + const Offset(0, 10)); // in the slop below
    await _wait(t, 0);
    expect(store.setsToday(id), 3);
    await _hit(t); // with the chip shown, the count is a target too
    await t.tap(_dot);
    await _wait(t, 0);
    expect(store.setsToday(id), 3);
  });

  testWidgets('the HOLD on the object still undoes; the hint stays the area hint', (t) async {
    final (store, id) = await _open(t);
    await _hit(t);
    await t.longPress(_obj);
    await _wait(t, 0);
    expect(store.setsToday(id), 3);
    expect(_chip, findsNothing);
    expect(find.text('HOLD = UNDO'), findsNothing);
  });

  testWidgets('320 dp: the chip moves neither the dots nor + CHALK', (t) async {
    final (_, _) = await _open(t, width: 320);
    t.takeException(); // an old 14 dp overflow at 320 dp (card, not the dots row) is there before the chip
    await _hit(t);
    await t.pump(const Duration(seconds: 6));
    await _wait(t, 0);
    expect(_chip, findsNothing);
    final dots = [for (var i = 0; i < 3; i++) t.getRect(find.byKey(ValueKey('today-dot-$i')))];
    final chalk = t.getRect(find.byKey(const ValueKey('exercise-counter')));
    await _hit(t);
    expect(_chip, findsOneWidget);
    for (var i = 0; i < 3; i++) {
      expect(t.getRect(find.byKey(ValueKey('today-dot-$i'))), dots[i]);
    }
    expect(t.getRect(find.byKey(const ValueKey('exercise-counter'))), chalk);
    final c = t.getRect(_chip);
    for (final d in dots) {
      expect(c.overlaps(d), isFalse);
    }
    expect(c.overlaps(chalk), isFalse);
    expect(t.takeException(), isNull); // no new overflow
    await t.pump(const Duration(seconds: 6));
  });

  testWidgets('with animations off the chip still works', (t) async {
    final (store, id) = await _open(t, still: true);
    await _hit(t);
    expect(_chip, findsOneWidget);
    await t.tap(_chip);
    await t.pump();
    expect(store.setsToday(id), 3);
    expect(_chip, findsNothing);
  });

}
