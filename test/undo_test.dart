// The UNDO chip (D155, Q45: on every card with sets, no timer, takes that card's last set) and the set-count dot.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/i18n.dart';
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
Finder get _count => find.byKey(const ValueKey('card-set-count'));
double _chipOpacity(WidgetTester t) => t.widget<Opacity>(find.descendant(of: _chip, matching: find.byType(Opacity))).opacity;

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
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  setUp(() => I18n.instance.useJson(langFiles));
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));

  Future<void> toCard(WidgetTester t, int i) async {
    await t.tap(find.byKey(ValueKey('today-dot-$i')));
    await _wait(t, 0);
  }

  testWidgets('the chip stays (no timer, D155) on a card with sets; a tap undoes the last set of that card', (t) async {
    final (store, id) = await _open(t);
    expect(_chip, findsOneWidget);
    await _hit(t);
    expect(store.setsToday(id), 4);
    await t.pump(const Duration(seconds: 30));
    await _wait(t, 0);
    expect(_chip, findsOneWidget);
    await t.tap(_chip);
    await _wait(t, 0);
    expect(store.setsToday(id), 3);
    expect(_chip, findsOneWidget);
  });

  testWidgets('the plate is live on every card with sets, off (35 %, no tap) on a card with 0 sets; each undoes its own card (Q45, D164)', (t) async {
    final (store, id) = await _open(t);
    final other = store.todayIds[1];
    final third = store.todayIds[2];
    store.addSet(other);
    store.addSet(other);
    await _wait(t, 0);
    final xp0 = store.totalXp;
    // First card (3 sets, not the newest) has the chip, and so has the second.
    expect(_chip, findsOneWidget);
    await toCard(t, 1);
    expect(_chip, findsOneWidget);
    expect(_chipOpacity(t), 1);
    // The third card has 0 sets: the plate is there, dimmed, and a tap does nothing.
    await toCard(t, 2);
    expect(store.setsToday(third), 0);
    expect(_chip, findsOneWidget);
    expect(_chipOpacity(t), 0.35);
    expect(_count, findsNothing);
    final xpOff = store.totalXp;
    await t.tap(_chip, warnIfMissed: false);
    await _wait(t, 0);
    expect((store.setsToday(third), store.totalXp), (0, xpOff));
    await toCard(t, 1);
    await t.tap(_chip);
    await _wait(t, 0);
    expect((store.setsToday(other), store.setsToday(id)), (1, 3));
    expect(store.totalXp, lessThan(xp0));
    final xp1 = store.totalXp;
    await toCard(t, 0);
    await t.tap(_chip); // the first card's own last set, though the second has a newer one
    await _wait(t, 0);
    expect((store.setsToday(other), store.setsToday(id)), (1, 2));
    expect(store.totalXp, lessThan(xp1));
  });

  testWidgets('the set count plate shows the card sets and is not a button; the UNDO plate takes a set back', (t) async {
    final (store, id) = await _open(t);
    await _hit(t);
    await _hit(t);
    expect(store.setsToday(id), 5);
    expect(find.descendant(of: _count, matching: find.text('5 SETS')), findsOneWidget);
    expect(t.getSize(_chip).height, greaterThanOrEqualTo(44)); // a 44 dp target
    await t.tap(_count, warnIfMissed: false); // the count is not a button
    await _wait(t, 0);
    expect(store.setsToday(id), 5);
    await t.tap(_chip);
    await _wait(t, 0);
    expect(store.setsToday(id), 4);
    expect(find.descendant(of: _count, matching: find.text('4 SETS')), findsOneWidget);
    await t.tap(_chip);
    await _wait(t, 0);
    expect(store.setsToday(id), 3);
  });

  testWidgets('the HOLD on the object still undoes; the hint stays the area hint', (t) async {
    final (store, id) = await _open(t);
    await _hit(t);
    await t.longPress(_obj);
    await _wait(t, 0);
    expect(store.setsToday(id), 3);
    expect(_chip, findsOneWidget);
    expect(find.text('HOLD = UNDO'), findsNothing);
  });

  testWidgets('320 dp: the chip moves neither the dots nor + CHALK', (t) async {
    final (store, _) = await _open(t, width: 320);
    t.takeException(); // an old 14 dp overflow at 320 dp (card, not the dots row) is there before the chip
    store.addSet(store.todayIds[1]);
    await _wait(t, 0);
    expect(_chip, findsOneWidget);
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
  });

  testWidgets('with animations off the chip still works', (t) async {
    final (store, id) = await _open(t, still: true);
    await _hit(t);
    expect(_chip, findsOneWidget);
    await t.tap(_chip);
    await t.pump();
    expect(store.setsToday(id), 3);
  });

}
