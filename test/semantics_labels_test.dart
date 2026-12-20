// Screen reader labels on the main controls: the level bar, the exercise
// list, the set tap target and the setup cards. Labels only: no visual
// and no behaviour change.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/content.dart';
import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/store.dart';
import 'fixtures/started.dart';
import 'flows/support.dart' show openSection, openSwipe;
import 'level_door.dart';

const _profile = Profile(
  character: Character(sex: 'female', height: 80, muscle: 100, fat: 0),
  classId: 'paladin',
  difficultyId: 'sweat',
  areaId: 'gainsgard',
);

Future<void> _frames(WidgetTester t, [int n = 20]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

void _phone(WidgetTester t) {
  t.view.physicalSize = const Size(1080, 2340);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
}

void main() {
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  setUp(() => I18n.instance.useJson(langFiles));
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));

  test('every language has the a11y keys', () {
    for (final l in I18n.languages) {
      final json = jsonDecode(langFiles[l]!) as Map<String, dynamic>;
      for (final k in ['a11y.levelBar', 'a11y.classCard', 'a11y.areaCard', 'a11y.exerciseList', 'a11y.headOpen']) {
        expect(json.containsKey(k), isTrue, reason: '$l has $k');
      }
    }
  });

  testWidgets('workout: the level button, the exercise list and the Buddy have labels', (t) async {
    final handle = t.ensureSemantics();
    _phone(t);
    SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile.toJson())});
    final store = LogStore(await SharedPreferences.getInstance(), clock: () => DateTime(2026, 11, 21, 10));
    final ids = store.chalkCards(const {}).take(3).map((g) => store.variantFor(g).id).toList();
    // TIP needs a set; with 2 of 3 the open row is the last planned one, so
    // ONE MORE SET shows (D447).
    startWorkout(store, ids, {ids.first: 2});
    while (store.plannedSets(ids.first) < 3) {
    store.addPlannedSet(ids.first);
  } // a new exercise plans one row (D505)
    store.addToToday(ids.first);
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
    if (find.byKey(const ValueKey('intro-card')).evaluate().isNotEmpty) {
      await t.pump(const Duration(milliseconds: 4100));
      await _frames(t, 4);
    }
    expect(find.bySemanticsLabel(RegExp(r'^Level \d+, [A-Z ]+, \d+ of \d+ XP\. Opens the level menu\.')), findsOneWidget);
    expect(find.bySemanticsLabel(tr('a11y.exerciseList')), findsOneWidget);
    // TIP is the Buddy; the world object is no button. There is no LOG SET bar (D508).
    for (final k in ['dialogue.tip']) {
      expect(find.bySemanticsLabel(tr(k)), findsOneWidget, reason: k);
    }
    // ONE MORE SET is one per section: the open one's has the label.
    expect(find.descendant(of: openSection, matching: find.bySemanticsLabel(tr('card.oneMore'))), findsOneWidget);
    // The check is a button "Log set" / "Unlog set"; a screen reader's tap logs at once.
    final log = t.getSemantics(openSwipe);
    expect(log.label, tr('a11y.logSet'));
    expect(log.flagsCollection.isButton, isTrue);
    expect(log.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
    // A logged set (owner, 20 Dec 2026): its row reads "logged", its check "Unlog set"; no DONE, no trash.
    final lit = find.descendant(of: openSection, matching: find.byKey(const ValueKey('set-check-0')));
    expect(t.getSemantics(lit).label, tr('a11y.unlogSet'));
    expect(t.getSemantics(lit).flagsCollection.isButton, isTrue);
    expect(find.descendant(of: openSection, matching: find.bySemanticsLabel(RegExp(r'^Set 1, .* kg, .* reps?, logged$'))), findsOneWidget);
    for (final k in ['swipe.done', 'a11y.removeSet']) {
      expect(find.descendant(of: openSection, matching: find.bySemanticsLabel(tr(k))), findsNothing, reason: k);
    }
    expect(t.takeException(), isNull);
    handle.dispose();
  });

  testWidgets('the setup class card and the profile area card have labels', (t) async {
    final handle = t.ensureSemantics();
    _phone(t);
    SharedPreferences.setMockInitialValues({});
    final store = LogStore(await SharedPreferences.getInstance(), clock: () => DateTime(2026, 11, 21, 10));
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
    await t.tap(find.text('NEXT: CLASS'));
    await _frames(t, 30);
    final cls = gameClasses.first;
    expect(find.bySemanticsLabel(tr('a11y.classCard', {'name': cls.name})), findsOneWidget);
    await t.tap(find.text("LET'S GO!!!"));
    await t.pump(); await t.pump(const Duration(milliseconds: 400)); await t.tap(find.byKey(const ValueKey('plan-message'))); await t.pump(const Duration(milliseconds: 400));
    await _frames(t, 80);
    await openProfileDoor(t);
    await _frames(t, 20);
    await t.tap(find.byKey(const ValueKey('editor-tab-2')));
    await _frames(t, 30);
    final area = areas.firstWhere((a) => find.bySemanticsLabel(tr('a11y.areaCard', {'name': a.name})).evaluate().isNotEmpty);
    expect(find.bySemanticsLabel(tr('a11y.areaCard', {'name': area.name})), findsOneWidget);
    expect(t.takeException(), isNull);
    handle.dispose();
  });

  testWidgets('setup: the head tap target has a label; it opens the head editor', (t) async {
    final handle = t.ensureSemantics();
    _phone(t);
    SharedPreferences.setMockInitialValues({});
    final store = LogStore(await SharedPreferences.getInstance(), clock: () => DateTime(2026, 11, 21, 10));
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
    expect(find.bySemanticsLabel(tr('a11y.headOpen')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('creator-head')));
    await _frames(t, 30);
    expect(find.byKey(const ValueKey('head-back')), findsOneWidget);
    expect(t.takeException(), isNull);
    handle.dispose();
  });
}

String tr(String key, [Map<String, Object?> params = const {}]) => t(key, params);
