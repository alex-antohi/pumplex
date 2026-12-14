// UNDO (D155: no timer, takes the newest set of the workout), a plate under the
// scene (D280). On the one list (D441) there is no card in front: it is not
// tied to the open exercise (ticket H2 takes the plate out, D446).
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/i18n.dart';
import 'fixtures/started.dart';
import 'flows/support.dart' show inSection;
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
Finder get _chip => find.byKey(const ValueKey('undo-plate'));
Finder get _count => find.byKey(const ValueKey('card-set-count'));
double _chipOpacity(WidgetTester t) => t.widget<Opacity>(find.descendant(of: _chip, matching: find.byType(Opacity))).opacity;

/// Time passes in frames (an animation needs a frame to start and one to end).
Future<void> _wait(WidgetTester t, int seconds) async {
  await t.pump(Duration(seconds: seconds));
  await t.pump(const Duration(milliseconds: 400));
  await t.pump(const Duration(milliseconds: 400));
}

/// LOG SET on exercise [id]: with its planned rows all logged the open row is
/// elsewhere (D454), so ONE MORE SET first.
Future<void> _hit(WidgetTester t, LogStore store, String id) async {
  if (store.openSet?.id != id) {
    await t.ensureVisible(inSection(id, 'set-more'));
    await t.pump();
    await t.tap(inSection(id, 'set-more'));
    await _wait(t, 0);
  }
  await t.tap(find.byKey(const ValueKey('dialogue-done')));
  await _wait(t, 0);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  setUp(() => I18n.instance.useJson(langFiles));
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));

  /// Exercise [i] of Today, picked as a CHALK row does (no dots, D277).
  Future<void> toCard(WidgetTester t, LogStore store, int i) async {
    store.selectExercise(store.todayIds[i]);
    await _wait(t, 0);
  }

  testWidgets('the chip stays (no timer, D155) in a workout; a tap undoes the last set', (t) async {
    final (store, id) = await _open(t);
    expect(_chip, findsOneWidget);
    await _hit(t, store, id);
    expect(store.setsToday(id), 4);
    await t.pump(const Duration(seconds: 30));
    await _wait(t, 0);
    expect(_chip, findsOneWidget);
    await t.tap(_chip);
    await _wait(t, 0);
    expect(store.setsToday(id), 3);
    expect(_chip, findsOneWidget);
  });

  testWidgets('the plate is live in a workout whatever exercise is open, and takes the newest set each time (D155)', (t) async {
    final (store, id) = await _open(t);
    final other = store.todayIds[1];
    final third = store.todayIds[2];
    store.addSet(other);
    store.addSet(other);
    await _wait(t, 0);
    final xp0 = store.totalXp;
    // The third exercise has 0 sets, and the plate is live on it too.
    await toCard(t, store, 2);
    expect(store.setsToday(third), 0);
    expect(_chip, findsOneWidget);
    expect(_chipOpacity(t), 1);
    expect(_count, findsNothing);
    await t.tap(_chip); // the newest set, the second exercise's
    await _wait(t, 0);
    expect((store.setsToday(other), store.setsToday(id), store.setsToday(third)), (1, 3, 0));
    expect(store.totalXp, lessThan(xp0));
    final xp1 = store.totalXp;
    await toCard(t, store, 0);
    await t.tap(_chip);
    await _wait(t, 0);
    expect((store.setsToday(other), store.setsToday(id)), (0, 3));
    expect(store.totalXp, lessThan(xp1));
  });

  testWidgets('before the first set the plate is off (35 %, no tap) (D164)', (t) async {
    final (store, id) = await _open(t);
    for (var i = 0; i < 3; i++) {
      await t.tap(_chip);
      await _wait(t, 0);
    }
    expect(store.started, isFalse);
    expect(_chip, findsOneWidget);
    expect(_chipOpacity(t), 0.35);
    final xpOff = store.totalXp;
    await t.tap(_chip, warnIfMissed: false);
    await _wait(t, 0);
    expect((store.setsToday(id), store.totalXp), (0, xpOff));
  });

  testWidgets('no set count plate any more (D229); the UNDO plate takes a set back', (t) async {
    final (store, id) = await _open(t);
    await _hit(t, store, id);
    await _hit(t, store, id);
    expect(store.setsToday(id), 5);
    expect(_count, findsNothing);
    expect(t.getSize(_chip).height, greaterThanOrEqualTo(44)); // a 44 dp target (D100)
    await t.tap(_chip);
    await _wait(t, 0);
    expect(store.setsToday(id), 4);
    await t.tap(_chip);
    await _wait(t, 0);
    expect(store.setsToday(id), 3);
  });

  testWidgets('a HOLD on the object undoes nothing (D229)', (t) async {
    final (store, id) = await _open(t);
    await _hit(t, store, id);
    await t.longPress(_obj, warnIfMissed: false);
    await _wait(t, 0);
    expect(store.setsToday(id), 4);
    expect(_chip, findsOneWidget);
    expect(find.text('HOLD = UNDO'), findsNothing);
  });

  testWidgets('320 dp: the chip moves neither the title nor the set ladder', (t) async {
    final (store, id) = await _open(t, width: 320);
    t.takeException(); // an old 14 dp overflow at 320 dp (card) is there before the chip
    store.addSet(store.todayIds[1]);
    await _wait(t, 0);
    expect(_chip, findsOneWidget);
    // The open row is in this exercise's section; the list follows the open
    // row, so read the places after it has.
    final open = store.openSet!.id;
    expect(open, isNot(id));
    Rect rect(String k) => t.getRect(inSection(open, k));
    final counter = rect('card-counter'), rows = rect('set-rows');
    Rect part() => t.getRect(find.byKey(const ValueKey('exercise-part')));
    final list = part();
    await _hit(t, store, open);
    expect(_chip, findsOneWidget);
    // The list may scroll to the next open row (D444): the title and the rows
    // keep their size and their places to each other, the list its place.
    expect((rect('card-counter').size, rect('set-rows').size, rect('set-rows').topLeft - rect('card-counter').topLeft, part()),
        (counter.size, rows.size, rows.topLeft - counter.topLeft, list));
    final c = t.getRect(_chip);
    expect(c.overlaps(list), isFalse, reason: 'the chip is off the list');
    expect(t.takeException(), isNull); // no new overflow
  });

  testWidgets('with animations off the chip still works', (t) async {
    final (store, id) = await _open(t, still: true);
    await _hit(t, store, id);
    expect(_chip, findsOneWidget);
    await t.tap(_chip);
    await t.pump();
    expect(store.setsToday(id), 3);
  });

}
