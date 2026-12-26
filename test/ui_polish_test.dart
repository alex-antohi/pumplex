// The UI polish pass (docs/moodboard/ui-polish/REPORT.md): 48 dp tap areas
// for small buttons and CHALK words, the FORGE bottom row, all sheets from
// showBrutalSheet, the drawn check of the day progress, the press pulse
// (D670) and the dialog entry (D671).

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/pumplex.dart';
import 'package:gym_app/store.dart';
import 'package:gym_app/views/forge.dart' show forgeShown;

import 'fixtures/started.dart';
import 'open_chalk_helper.dart';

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

Future<LogStore> _store() async {
  SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile.toJson())});
  return LogStore(await SharedPreferences.getInstance(), clock: () => DateTime(2026, 11, 21, 10));
}

void _phone(WidgetTester t, {bool still = false}) {
  t.view.physicalSize = const Size(1080, 2340);
  t.view.devicePixelRatio = 3;
  t.view.padding = const FakeViewPadding(top: 110, bottom: 146);
  if (still) t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

/// A [child] in the app's theme, in the middle of the screen.
Widget _themed(Widget child) => MaterialApp(theme: pumplexTheme(), home: Scaffold(body: Center(child: child)));

String _firstWith(String equipment) =>
    exerciseCatalog.all.firstWhere((e) => e.equipment == equipment && e.category != 'cardio').id;

void main() {
  // FORGE is hidden in the app (launch cut); these tests bring its entries back.
  setUp(() => forgeShown = true);
  tearDown(() => forgeShown = false);
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  setUp(() => I18n.instance.useJson(langFiles));
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));

  testWidgets('a small button takes a tap up to 48 dp high, the look stays', (t) async {
    _phone(t);
    var taps = 0;
    await t.pumpWidget(_themed(BrutalButton(key: const ValueKey('b'), small: true, onTap: () => taps++, child: const Text('BACK'))));
    final box = t.getRect(find.byKey(const ValueKey('b')));
    expect(box.height, lessThan(48), reason: 'the visual button stays small');
    final pad = (48 - box.height) / 2;
    await t.tapAt(Offset(box.center.dx, box.top - pad + 1));
    await t.pump(const Duration(milliseconds: 300));
    await t.tapAt(Offset(box.center.dx, box.bottom + pad - 1));
    await t.pump(const Duration(milliseconds: 300));
    expect(taps, 2);
    await t.tapAt(Offset(box.center.dx, box.top - pad - 2));
    await t.pump(const Duration(milliseconds: 300));
    expect(taps, 2, reason: 'not past 48 dp');
  });

  testWidgets('D670: a button pulses after a tap; not with reduced motion', (t) async {
    _phone(t);
    await t.pumpWidget(_themed(BrutalButton(key: const ValueKey('b'), onTap: () {}, child: const Text('GO'))));
    double scale() => t.widget<ScaleTransition>(find.descendant(of: find.byKey(const ValueKey('b')), matching: find.byType(ScaleTransition))).scale.value;
    expect(scale(), 1);
    await t.tap(find.byKey(const ValueKey('b')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 70));
    expect(scale(), greaterThan(1.03));
    await t.pump(const Duration(milliseconds: 200));
    expect(scale(), 1);
  });

  testWidgets('D670: no pulse with reduced motion', (t) async {
    _phone(t, still: true);
    await t.pumpWidget(_themed(BrutalButton(key: const ValueKey('b'), onTap: () {}, child: const Text('GO'))));
    double scale() => t.widget<ScaleTransition>(find.descendant(of: find.byKey(const ValueKey('b')), matching: find.byType(ScaleTransition))).scale.value;
    await t.tap(find.byKey(const ValueKey('b')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 70));
    expect(scale(), 1);
  });

  testWidgets('D671: a dialog drops in from above with a fade in 180 ms', (t) async {
    _phone(t);
    await t.pumpWidget(_themed(Builder(
      builder: (context) => BrutalButton(
        key: const ValueKey('open'),
        onTap: () => confirmRemove(context, title: 'REMOVE?', yes: 'REMOVE', keep: 'KEEP'),
        child: const Text('OPEN'),
      ),
    )));
    await t.tap(find.byKey(const ValueKey('open')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 60));
    final early = t.getRect(find.byKey(const ValueKey('confirm-dialog'))).top;
    await t.pump(const Duration(milliseconds: 200));
    final late = t.getRect(find.byKey(const ValueKey('confirm-dialog'))).top;
    expect(early, lessThan(late - 2), reason: 'it moves down into place');
    final route = ModalRoute.of(t.element(find.byKey(const ValueKey('confirm-dialog'))))!;
    expect(route.transitionDuration, const Duration(milliseconds: 180));
    // KEEP closes it.
    await t.tap(find.byKey(const ValueKey('confirm-cancel')));
    await _frames(t, 6);
    expect(find.byKey(const ValueKey('confirm-dialog')), findsNothing);
  });

  testWidgets('the keypad sheet slides like the other sheets (showBrutalSheet)', (t) async {
    _phone(t);
    final store = await _store();
    final db = _firstWith('dumbbell');
    addCard(store, db);
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
    await t.tap(find.byKey(const ValueKey('set-reps-0')).first);
    await _frames(t, 10);
    final route = ModalRoute.of(t.element(find.byKey(const ValueKey('pad-ok'))))!;
    expect(route.transitionDuration, const Duration(milliseconds: 280));
    expect(route.reverseTransitionDuration, const Duration(milliseconds: 200));
  });

  testWidgets('all done: no progress count and no check beside the day name (D690)', (t) async {
    _phone(t);
    final store = await _store();
    final db = _firstWith('dumbbell');
    addCard(store, db);
    store.addToToday(db);
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
    expect(find.byKey(const ValueKey('day-progress')), findsNothing);
    logSet(store, db);
    await _frames(t);
    expect(find.byKey(const ValueKey('day-progress')), findsNothing);
    expect(find.byKey(const ValueKey('day-progress-check')), findsNothing);
  });

  testWidgets('FORGE: BACK is as high as FORGE IT', (t) async {
    _phone(t);
    final store = await _store();
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
    store.setChalk(const {'tool.kettlebell', 'move.pulldown'});
    await t.pump();
    await openChalkSheet(t);
    await _frames(t, 10);
    await t.ensureVisible(find.byKey(const ValueKey('chalk-forge-it')));
    await t.tap(find.byKey(const ValueKey('chalk-forge-it')));
    await _frames(t, 20);
    final back = t.getRect(find.byKey(const ValueKey('forge-back')));
    final go = t.getRect(find.byKey(const ValueKey('forge-it')));
    expect(back.height, moreOrLessEquals(go.height, epsilon: 0.5));
    expect(back.bottom, moreOrLessEquals(go.bottom, epsilon: 0.5));
  });

  testWidgets('CHALK: a word chip takes a tap up to 48 dp high', (t) async {
    _phone(t);
    final store = await _store();
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
    await openChalkSheet(t);
    await _frames(t, 10);
    final chip = find.byKey(const ValueKey('chalk-focus.lower'));
    final box = t.getRect(chip);
    expect(box.height, lessThan(48));
    await t.tapAt(Offset(box.center.dx, box.top - (48 - box.height) / 2 + 1));
    await _frames(t, 6);
    expect(store.chalk, {'focus.lower'});
  });
}
