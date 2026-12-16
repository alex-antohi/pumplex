// Simplify ticket 01 (D381, D406-D411, D428): 10 XP a set in every mode,
// every set earns XP (D491), the LEVEL burst that needs no tap, and no
// WORKOUT STARTED! burst.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/content.dart';
import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/game/rules.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/store.dart';
import 'fixtures/started.dart';
import 'flows/support.dart' show inSection;
import 'swipe_log.dart';

const _squat = 'Barbell_Squat';
final _at = DateTime(2026, 11, 21, 10);
const _id = '2026-11-21T10:00:00'; // the workout's id: its start time

Future<LogStore> _store({String mode = 'nightmare'}) async {
  SharedPreferences.setMockInitialValues({
    'profile_v1': jsonEncode(Profile(
      character: const Character(sex: 'female', height: 80, muscle: 100, fat: 0),
      classId: 'paladin',
      difficultyId: mode,
      areaId: 'gainsgard',
    ).toJson()),
  });
  return LogStore(await SharedPreferences.getInstance(), clock: () => _at);
}

Finder _k(String k) => find.byKey(ValueKey(k));

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 10; i++) {
    await t.pump(const Duration(milliseconds: 80));
  }
}

Future<void> _wait(WidgetTester t, int ms) async {
  for (var i = 0; i < ms; i += 50) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

/// LOG SET in the bar, then time for the set burst to show.
Future<void> _log(WidgetTester t) async {
  await swipeLog(t, settle: false);
  await _wait(t, 200);
}

/// With no open row (every planned set of the workout is logged, D454) LOG
/// SET is off: ONE MORE SET of [id] opens the next row.
Future<void> _openRow(WidgetTester t, LogStore store, String id) async {
  if (store.openSet?.id == id) return;
  await t.ensureVisible(inSection(id, 'set-more'));
  await t.pump();
  await t.tap(inSection(id, 'set-more'));
  await _settle(t);
}

String _burstText(WidgetTester t) => t.widget<Text>(_k('burst-text')).data!;

/// Logs sets (in the store) until the next set of the last card, on the
/// screen, reaches [level].
void _oneSetBelow(LogStore store, int level) {
  final ids = store.chalkCards(const {}).map((g) => store.variantFor(g).id).toList();
  for (final id in ids) {
    startWorkout(store, [id]);
    for (var k = 0; k < 9; k++) {
      final l = levelFor(store.totalXp);
      if (l.level == level - 1 && l.need - l.into <= 10) return;
      store.addSet(id);
      if (levelFor(store.totalXp).level >= level) {
        store.removeSet(id);
        break;
      }
    }
  }
  fail('no state one set below level $level');
}

Future<void> _app(WidgetTester t, LogStore store) async {
  t.view.physicalSize = const Size(1080, 2340);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  await t.pumpWidget(GymApp(store: store));
  await _settle(t);
}

/// The XP of [sets] sets of one exercise in one workout, counted by hand:
/// 10 each (30 on a critical set, which is in the first 10), and 50 for the first.
int _fresh(int sets) {
  final g = exerciseCatalog.groupKeyOf(_squat);
  var xp = 50;
  for (var n = 1; n <= sets; n++) {
    xp += isCritical(_id, g, n) ? 30 : 10;
  }
  return xp;
}

/// Where the open set is on screen (D506).
Rect _openSet(WidgetTester t) => t.getRect(_k('open-set').hitTestable().first);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  setUp(() => I18n.instance.useJson(langFiles));
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));

  testWidgets('D408, D428: a set removed in the middle leaves a fresh count of the sets that are left', (t) async {
    final store = await _store();
    startWorkout(store, [_squat], {_squat: 12});
    expect(store.openSession!.id, _id);
    expect(store.totalXp, _fresh(12));
    store.addToToday(_squat);
    await _app(t, store);

    await t.ensureVisible(_k('set-row-3'));
    await t.pump();
    await t.tap(_k('set-row-3'));
    await _settle(t);
    await t.ensureVisible(_k('set-trash'));
    await t.pump();
    await t.tap(_k('set-trash'));
    await _settle(t);

    expect(store.setsToday(_squat), 11);
    expect(store.totalXp, _fresh(11));
    // Two more: the count falls.
    store.removeSet(_squat, 3);
    store.removeSet(_squat, 3);
    expect(store.totalXp, _fresh(9));
  });

  test('D406, D409: a set pays 10 XP in every mode, a bodyweight exercise too', () async {
    for (final mode in ['sofa', 'nightmare']) {
      for (final id in [_squat, 'Pushups']) {
        final store = await _store(mode: mode);
        startWorkout(store, [id], {id: 2});
        final crit = isCritical(_id, exerciseCatalog.groupKeyOf(id), 2);
        expect(store.lastSetReward(id).xp, crit ? 30 : 10, reason: '$mode $id');
      }
    }
  });

  testWidgets('D491: a set past the 10th of an exercise pays XP like any set', (t) async {
    final store = await _store();
    startWorkout(store, [_squat], {_squat: 10});
    store.addToToday(_squat);
    await _app(t, store);
    await _openRow(t, store, _squat);
    await _log(t);
    expect(store.setsToday(_squat), 11);
    final crit = isCritical(_id, exerciseCatalog.groupKeyOf(_squat), 11);
    expect(_burstText(t), contains(crit ? '+30 XP' : '+10 XP'));
  });

  testWidgets('D381: the first set starts the workout, with no WORKOUT STARTED! burst', (t) async {
    final store = await _store();
    store.addToToday(_squat);
    await _app(t, store);
    expect(store.started, isFalse);
    expect(_k('burst-text'), findsNothing);
    await _log(t);
    expect(store.started, isTrue);
    // The set's own burst only.
    expect(_burstText(t), startsWith(isCritical(_id, exerciseCatalog.groupKeyOf(_squat), 1) ? 'CRITICAL!' : 'FIRST SET!'));
    expect(find.textContaining('WORKOUT STARTED'), findsNothing);
  });

  testWidgets('D411, D431: FIRST SET!, then the LEVEL burst; no tap needed and LOG SET stays live', (t) async {
    final store = await _store();
    startWorkout(store, [_squat]);
    store.addToToday(_squat);
    store.addPlannedSet(_squat); // a second planned row keeps LOG SET live (D505)
    await _app(t, store);

    await _log(t); // 60 XP or more: level 2 or 3
    final level = levelFor(store.totalXp).level;
    expect(level, greaterThan(1));
    expect(_burstText(t), startsWith(isCritical(_id, exerciseCatalog.groupKeyOf(_squat), 1) ? 'CRITICAL!' : 'FIRST SET!'));
    expect(_k('level-burst'), findsNothing, reason: 'the set burst plays first');
    expect(_k('intro-card'), findsNothing);

    await _wait(t, 1400);
    expect(_k('level-burst'), findsOneWidget);
    expect(find.descendant(of: _k('level-burst'), matching: find.text('LEVEL $level')), findsOneWidget);
    expect(
        t.getRect(_k('level-burst')).bottom, lessThan(t.getRect(_k('dialogue-done')).top), reason: 'does not cover LOG SET');
    expect(t.getRect(_k('level-burst')).overlaps(_openSet(t)), isFalse, reason: 'does not cover the open set (D506)');

    await _log(t); // a swipe while it shows: the open set takes it
    expect(store.setsToday(_squat), 2);
    expect(_k('level-burst'), findsOneWidget);

    await _wait(t, 4000);
    expect(_k('level-burst'), findsNothing, reason: 'it goes by itself');
  });

  testWidgets('D411: a title level names the title and the mark colour; other levels give a line', (t) async {
    final shown = <int, String>{};
    for (final target in [3, 4, 6]) {
      final store = await _store();
      _oneSetBelow(store, target);
      final last = store.openSession!.exercises.last.exerciseId;
      store.addToToday(last);
      await t.pumpWidget(const SizedBox());
      await _app(t, store);
      await _openRow(t, store, last);
      await _log(t);
      expect(levelFor(store.totalXp).level, target);
      await _wait(t, 1400);
      shown[target] = t
          .widgetList<Text>(find.descendant(of: _k('level-burst'), matching: find.byType(Text)))
          .map((w) => w.data)
          .join(' | ');
      expect(_k('intro-action'), findsNothing, reason: 'no SEE IT');
      await _wait(t, 4000);
    }
    expect(shown[3], 'LEVEL 3 | NEW TITLE: GYM ROOKIE');
    expect(shown[4], 'LEVEL 4 | ${levelUpLines[4 % 5]}');
    expect(shown[6], 'LEVEL 6 | NEW TITLE: REP GOBLIN | NEW MARK COLOUR: SKY');
  });

  testWidgets('the LEVEL burst fits 360 x 780 dp in Romanian at text scale 1.6', (t) async {
    I18n.instance.setLanguage('ro');
    addTearDown(() => I18n.instance.setLanguage('en'));
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final store = await _store();
    _oneSetBelow(store, 6); // title and mark colour: three lines
    final last = store.openSession!.exercises.last.exerciseId;
    store.addToToday(last);
    await _app(t, store);
    await _openRow(t, store, last);
    await _log(t);
    await _wait(t, 1800);
    final burst = _k('level-burst');
    expect(burst, findsOneWidget);
    for (final e in find.descendant(of: burst, matching: find.byType(Text)).evaluate()) {
      final r = t.getRect(find.byElementPredicate((x) => x == e));
      expect(r.left, greaterThanOrEqualTo(0), reason: (e.widget as Text).data);
      expect(r.right, lessThanOrEqualTo(360), reason: (e.widget as Text).data);
    }
    expect(t.getRect(burst).bottom, lessThan(t.getRect(_k('dialogue-done')).top));
    // The open row moved on to the next exercise, below the view: nothing to cover.
    final open = _k('open-set').hitTestable();
    if (open.evaluate().isNotEmpty) {
      expect(t.getRect(burst).overlaps(t.getRect(open.first)), isFalse, reason: 'does not cover the open set (D506)');
    }
    expect(t.takeException(), isNull);
  });
}
