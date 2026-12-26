// The trash on an open logged set (D446) on a narrow phone and with
// animations off. It took over from the UNDO plate.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/i18n.dart';
import 'fixtures/started.dart';
import 'flows/support.dart' show inSection, deleteSet;
import 'package:gym_app/game/model.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/store.dart';
import 'fixtures/cards.dart';
import 'package:gym_app/game/chalk.dart';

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
  final ids = allCards().take(3).map((g) => rackDefault(g).id).toList();
  if (ids.isNotEmpty) startWorkout(store, ids);
  for (var i = 0; i < 3; i++) {
    logSet(store, ids.first); // the level-ups (and their intro cards) happen here
  }
  store.addToToday(ids.first);
  if (still) {
    t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }
  await t.pumpWidget(GymApp(store: store));
  await t.pump(const Duration(seconds: 1));
  return (store, ids.first);
}


Future<void> _wait(WidgetTester t) async {
  await t.pump(const Duration(milliseconds: 400));
  await t.pump(const Duration(milliseconds: 400));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  setUp(() => I18n.instance.useJson(langFiles));
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));

  testWidgets('320 dp: a logged set opened and deleted moves neither the title nor the set ladder', (t) async {
    final (store, id) = await _open(t, width: 320);
    t.takeException(); // an old 14 dp overflow at 320 dp (card) is there before the trash
    store.addPlannedSet(store.todayIds[1]); // a new exercise plans one row (D505)
    store.addPlannedSet(store.todayIds[1]); // three rows, as the ladder test counts on
    store.addSet(store.todayIds[1]);
    await _wait(t);
    // The open row is in this exercise's section; the list follows the open
    // row, so read the places after it has.
    final open = store.openSet!.id;
    expect(open, isNot(id));
    Rect rect(String k) => t.getRect(inSection(open, k));
    Rect part() => t.getRect(find.byKey(const ValueKey('exercise-part')));
    final title = rect('exercise-title-area'), rows = rect('set-rows');
    final list = part();
    await deleteSet(t, 0, id: open);
    expect(store.setsToday(open), 0);
    // The list may scroll to the open row (D444): the title and the rows keep
    // their size and their places to each other, the list its place.
    expect((rect('exercise-title-area').size, rect('set-rows').size, rect('set-rows').topLeft - rect('exercise-title-area').topLeft, part()),
        (title.size, rows.size, rows.topLeft - title.topLeft, list));
    expect(t.takeException(), isNull); // no new overflow
  });

  testWidgets('with animations off the trash still works', (t) async {
    final (store, id) = await _open(t, still: true);
    await deleteSet(t, 2, id: id);
    expect(store.setsToday(id), 2);
  });
}
