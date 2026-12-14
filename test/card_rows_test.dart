// The numbers-only exercise card (D235, D239, D277): a ladder of set rows
// under the title; the current set open in place with the dials and the
// slider. The last time and the best come from the open row's HISTORY line, in
// the coach bubble.
// A row fills only on DONE; the planned rows are ghost rows; ONE MORE SET
// adds one ghost row (D230); UNDO makes the row a ghost again. The card fits
// a 360 x 780 dp phone with the dialogue bar.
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
import 'package:gym_app/views/set_rows.dart';
import 'fixtures/dial.dart';
import 'fixtures/started.dart';
import 'fixtures/v4.dart';

const _profile = Profile(
  character: Character(sex: 'female', height: 80, muscle: 100, fat: 0),
  classId: 'paladin',
  difficultyId: 'sweat',
  areaId: 'gainsgard',
);

const _bench = 'Barbell_Bench_Press_-_Medium_Grip';
const _squat = 'Barbell_Squat';

/// A past session on 18 Nov with 3 bench sets, best 62.5 x 6.
final _past = jsonEncode({
  '2026-11-18': {
    'exercises': [
      {'exerciseId': _bench, 'sets': 3, 'log': [{'kg': 60, 'reps': 8}, {'kg': 62.5, 'reps': 6}, {'kg': 62.5, 'reps': 5}]},
    ],
  },
});

Future<LogStore> _store({bool past = false}) async {
  SharedPreferences.setMockInitialValues({
    'profile_v1': jsonEncode(_profile.toJson()),
    if (past) 'sessions_v4': v4(_past),
  });
  return LogStore(await SharedPreferences.getInstance(), clock: () => DateTime(2026, 11, 21, 10));
}

/// The app on a 360 x 780 dp phone (a 40 dp status bar), in a workout with
/// the bench and the squat; the bench card shown. The squat has 3 sets: the
/// level-ups of the first sets (and their intro cards) happen before the app.
Future<LogStore> _open(WidgetTester t, {bool past = false}) async {
  t.view.physicalSize = const Size(360 * 3, 780 * 3);
  t.view.devicePixelRatio = 3;
  t.view.padding = const FakeViewPadding(top: 120);
  addTearDown(t.view.reset);
  final store = await _store(past: past);
  startWorkout(store, [_bench, _squat], {_squat: 3});
  store.selectExercise(_bench);
  await t.pumpWidget(GymApp(store: store));
  await _settle(t);
  return store;
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 10; i++) {
    await t.pump(const Duration(milliseconds: 80));
  }
}

Finder _k(String k) => find.byKey(ValueKey(k));

/// The text of the open row's LAST line.
String _last(WidgetTester t) => t.widget<Text>(find.descendant(of: _k('set-last'), matching: find.byType(Text))).data!;

/// Buddy taps until the bubble's line starts with [start] (D452).
Future<void> _ask(WidgetTester t, String start) async {
  for (var i = 0; i < 10; i++) {
    await t.tap(_k('workout-character'));
    await _settle(t);
    if (_bubble(t).startsWith(start)) return;
  }
  fail('no "$start" line, the bubble says "${_bubble(t)}"');
}

/// A tap on [key], then time for a level-up card (it holds a few seconds).
Future<void> _press(WidgetTester t, String key) async {
  // A row of the ladder may be below the view.
  if (key.startsWith('set-')) {
    await t.ensureVisible(_k(key));
    await t.pump();
  }
  await t.tap(_k(key));
  await t.pump(const Duration(seconds: 5));
  await t.pump(const Duration(seconds: 5));
  await _settle(t);
}

/// A hold on [key], then time for the dialog.
Future<void> _hold(WidgetTester t, String key) async {
  await t.longPress(_k(key));
  await _settle(t);
}

/// The rows on the card: true for a filled (done) row, false for a ghost.
List<bool> _rows(WidgetTester t) {
  final out = <bool>[];
  for (var i = 0; _k('set-row-$i').evaluate().isNotEmpty; i++) {
    final c = t.widget<Container>(_k('set-row-$i'));
    out.add((c.decoration! as BoxDecoration).color == Pal.of(t.element(_k('set-row-$i'))).lime);
  }
  return out;
}

String _text(WidgetTester t, String key) => t.widget<Text>(_k(key)).data!;

/// The text of the coach bubble.
String _bubble(WidgetTester t) => t.widget<Text>(find.descendant(of: _k('coach-bubble'), matching: find.byType(Text))).data!;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  setUp(() => I18n.instance.useJson(langFiles));
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));

  group('store', () {
    test('target: the last day\'s set count, else 3; ONE MORE SET adds one past the target and past the coming row', () async {
      final store = await _store(past: true);
      startWorkout(store, [_bench, _squat]);
      expect((store.targetSets(_bench), store.targetSets(_squat)), (3, LogStore.defaultTargetSets));
      store.addPlannedSet(_bench);
      expect(store.plannedSets(_bench), 4);
      for (var i = 0; i < 6; i++) {
        logSet(store, _bench);
      }
      store.addPlannedSet(_bench);
      expect(store.plannedSets(_bench), 8, reason: '6 sets done, the coming row is the 7th: the new row is the 8th');
      expect(store.setsToday(_bench), 6, reason: 'ONE MORE SET logs nothing');
      // A new session starts from the target again.
      finishWorkout(store);
      startWorkout(store, [_bench]);
      expect(store.plannedSets(_bench), 6, reason: 'the last day now has 6 sets');
    });

    test('ghost values: the coming set, then set k of the last day; best: the heaviest, then the most reps', () async {
      final store = await _store(past: true);
      startWorkout(store, [_bench]);
      expect(store.plannedSetLog(_bench, 0), const SetLog(kg: 60, reps: 8));
      expect(store.plannedSetLog(_bench, 2), const SetLog(kg: 62.5, reps: 5));
      expect(store.bestSet(_bench), const SetLog(kg: 62.5, reps: 6));
      expect(store.bestSet(_squat), isNull);
    });
  });

  testWidgets('2 DONE: 2 filled rows and the rest ghost; ONE MORE SET: one more ghost row; UNDO: the row is a ghost again', (t) async {
    final store = await _open(t);
    expect(_rows(t), [false, false, false], reason: 'no last day: 3 planned rows');
    await _press(t, 'dialogue-done');
    await _press(t, 'dialogue-done');
    expect(store.setsToday(_bench), 2);
    expect(_rows(t), [true, true, false]);
    await _press(t, 'set-more');
    expect(_rows(t), [true, true, false, false]);
    expect(store.setsToday(_bench), 2, reason: 'ONE MORE SET logs nothing');
    // The new row is on the second line: the box scrolls to it.
    final box = t.getRect(_k('set-rows')), added = t.getRect(_k('set-row-3'));
    expect(added.top, greaterThanOrEqualTo(box.top));
    expect(added.bottom, lessThanOrEqualTo(box.bottom));
    await _press(t, 'undo-plate');
    expect(_rows(t), [true, false, false, false]);
    // The other card keeps its own rows.
    await _press(t, 'dialogue-next');
    expect(_rows(t), [true, true, true, false], reason: 'the squat: 3 done, the coming row');
    expect(t.takeException(), isNull);
  });

  testWidgets('DONE past the target fills a new row; the ghost rows show the planned values in grey', (t) async {
    final store = await _open(t, past: true);
    expect(_text(t, 'set-row-kg-1'), '62.5');
    expect(_text(t, 'set-row-reps-2'), '5');
    for (var i = 0; i < 4; i++) {
      await _press(t, 'dialogue-done');
    }
    expect(store.setsToday(_bench), 4);
    expect(_rows(t), [true, true, true, true, false], reason: 'and the coming set\'s row (D236)');
    final ghost = await _open(t);
    expect(ghost.setsToday(_bench), 0);
    // Row 0 is open (the coming set); row 1 is the first ghost.
    final kg = t.widget<Text>(_k('set-row-kg-1'));
    expect(kg.style!.color, Pal.of(t.element(_k('set-row-kg-1'))).inkSoft, reason: 'a ghost row is grey');
  });

  testWidgets('the LAST line (D277, D461): last time\'s values for this set; empty with none', (t) async {
    await _open(t, past: true);
    String text() => _last(t);
    expect(find.descendant(of: _k('log-strip'), matching: _k('set-last')), findsOneWidget);
    expect(text(), 'LAST 60 × 8');
    await _press(t, 'dialogue-done');
    expect(text(), 'LAST 62.5 × 6');
    // A done row open: its own set.
    await _press(t, 'set-row-0');
    expect(text(), 'LAST 60 × 8');
    // Past last time's sets: its last one.
    for (var i = 0; i < 3; i++) {
      await _press(t, 'dialogue-done');
    }
    expect(text(), 'LAST 62.5 × 5');
    await _open(t);
    expect(text(), '');
  });

  testWidgets('the LAST line: reps only for a set with no weight; cardio keeps a line under its row', (t) async {
    final body = exerciseCatalog.byId.values.firstWhere((e) => e.equipment == 'body only' && e.category == 'strength' && !e.id.toLowerCase().contains('weighted')).id;
    final cardio = exerciseCatalog.byId.values.firstWhere((e) => e.category == 'cardio').id;
    SharedPreferences.setMockInitialValues({
      'profile_v1': jsonEncode(_profile.toJson()),
      'sessions_v4': v4(_past.replaceAll(_bench, body).replaceAll(RegExp(r'"kg":[0-9.]+,'), '')),
    });
    final store = LogStore(await SharedPreferences.getInstance(), clock: () => DateTime(2026, 11, 21, 10));
    startWorkout(store, [body, cardio]);
    store.selectExercise(body);
    t.view.physicalSize = const Size(360 * 3, 780 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(GymApp(store: store));
    await _settle(t);
    String text() => _last(t);
    expect(text(), 'LAST 8 REPS');
    await _press(t, 'dialogue-next');
    expect(store.isWeighted(cardio), isFalse);
    expect(_k('log-strip'), findsNothing);
    expect(text(), '');
    expect(t.takeException(), isNull);
  });

  testWidgets('a Buddy tap (D452): last time, the best, HISTORY; tips only with no history; the card has no box', (t) async {
    await _open(t, past: true);
    expect(_k('last-best'), findsNothing);
    expect(_k('last-time-sets'), findsNothing);
    expect(_k('all-time-best'), findsNothing);
    await _ask(t, 'Last time: ');
    expect(_bubble(t), 'Last time: 60 kg × 8; 62.5 kg × 6, 5.');
    await _ask(t, 'Your best');
    expect(_bubble(t), 'Your best: 62.5 kilos for 6 reps.');
    await _ask(t, '18 Nov');
    expect(_bubble(t), '18 Nov: 60 kg × 8; 62.5 kg × 6, 5');
    await _open(t);
    for (var i = 0; i < 6; i++) {
      await t.tap(_k('workout-character'));
      await _settle(t);
      expect(_bubble(t), isNot(anyOf(startsWith('Last time'), startsWith('Your best'), startsWith('18 Nov'))));
    }
  });

  testWidgets('a Buddy tap: with no set of this variation, the best of the variation last time was shows', (t) async {
    final other = exerciseCatalog.groupOf(_bench)!.variants.firstWhere((v) => v.id != _bench).id;
    SharedPreferences.setMockInitialValues({
      'profile_v1': jsonEncode(_profile.toJson()),
      'sessions_v4': v4(_past.replaceAll(_bench, other)),
    });
    final store = LogStore(await SharedPreferences.getInstance(), clock: () => DateTime(2026, 11, 21, 10));
    startWorkout(store, [_bench]);
    store.selectExercise(_bench);
    t.view.physicalSize = const Size(360 * 3, 780 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(GymApp(store: store));
    await _settle(t);
    expect(store.bestSet(_bench), isNull);
    store.addSet(_bench); // a workout: the tap is about the exercise (D461)
    await _settle(t);
    await _ask(t, 'Last time: ');
    expect(_bubble(t), 'Last time: 60 kg × 8; 62.5 kg × 6, 5.');
    await _ask(t, '18 Nov');
  });

  testWidgets('the open row sets the next set (D236); a tap on a done row opens it, a tap on its number lets it go', (t) async {
    final store = await _open(t, past: true);
    for (var i = 0; i < 2; i++) {
      await _press(t, 'dialogue-done');
    }
    // The coming set 3 is the open row and takes the dials' value.
    await notches(t, 'dial-fine', 1); // one notch: 2.5 kg (D237)
    expect(store.setLogs(_bench).map((l) => l.kg), [60, 62.5]);
    expect(store.nextSetLog(_bench).kg, 65);
    expect(find.descendant(of: _k('log-kg-value'), matching: find.text('65')), findsOneWidget);
    await _press(t, 'set-row-0');
    await notches(t, 'dial-fine', 1);
    expect(store.setLogs(_bench).map((l) => l.kg), [62.5, 62.5]);
    await _press(t, 'set-row-0');
    await _press(t, 'dialogue-done');
    expect(store.setLogs(_bench).map((l) => l.kg), [62.5, 62.5, 65], reason: 'DONE logged the coming set');
  });

  testWidgets('a tap on a ghost row copies its values to the dials and the slider; nothing is logged (D278)', (t) async {
    final store = await _open(t, past: true);
    final xp = store.totalXp;
    expect(store.nextSetLog(_bench), const SetLog(kg: 60, reps: 8).carried);
    await _press(t, 'set-row-2');
    expect((store.nextSetLog(_bench).kg, store.nextSetLog(_bench).reps), (62.5, 5));
    expect((store.setsToday(_bench), store.totalXp), (0, xp));
    expect(find.descendant(of: _k('log-kg-value'), matching: find.text('62.5')), findsOneWidget);
    expect(find.descendant(of: _k('log-strip'), matching: find.text('5')), findsOneWidget);
    await _press(t, 'dialogue-done');
    expect(store.setLogs(_bench).map((l) => (l.kg, l.reps)), [(62.5, 5)]);
  });

  testWidgets('a ghost tap while a done row is open goes back to the coming set; the done set does not change', (t) async {
    final store = await _open(t, past: true);
    await _press(t, 'dialogue-done');
    await _press(t, 'set-row-0');
    await _press(t, 'set-row-2');
    expect(find.descendant(of: _k('log-strip'), matching: _k('set-row-1')), findsOneWidget);
    expect((store.nextSetLog(_bench).kg, store.nextSetLog(_bench).reps), (62.5, 5));
    expect(store.setLogs(_bench).map((l) => (l.kg, l.reps)), [(60, 8)]);
  });

  testWidgets('a hold on a done row asks; KEEP keeps it, REMOVE takes that set and its XP (D278, D136)', (t) async {
    final store = await _open(t, past: true);
    await _press(t, 'dialogue-done');
    final oneXp = store.totalXp;
    await _press(t, 'dialogue-done');
    final twoXp = store.totalXp;
    await _hold(t, 'set-row-0');
    expect(_k('set-remove-dialog'), findsOneWidget);
    expect(find.descendant(of: _k('set-remove-confirm'), matching: find.byWidgetPredicate((w) => w is PxIcon && w.id == 'trash')), findsOneWidget);
    await _press(t, 'set-remove-cancel');
    expect((store.setsToday(_bench), store.totalXp), (2, twoXp));
    await _hold(t, 'set-row-0');
    await _press(t, 'set-remove-confirm');
    expect(store.setLogs(_bench).map((l) => (l.kg, l.reps)), [(62.5, 6)], reason: 'the first set went, not the last');
    expect(store.totalXp, oneXp);
    expect(_rows(t), [true, false, false]);
    expect(_bubble(t), 'Set 1 taken back.');
  });

  testWidgets('a hold on the number of an open done row asks too; a hold on a ghost row does nothing', (t) async {
    final store = await _open(t, past: true);
    await _press(t, 'dialogue-done');
    await _hold(t, 'set-row-2');
    expect(_k('set-remove-dialog'), findsNothing);
    await _press(t, 'set-row-0');
    await _hold(t, 'set-row-0');
    await _press(t, 'set-remove-confirm');
    expect(store.setsToday(_bench), 0);
    expect(_rows(t), [false, false, false]);
    expect(t.takeException(), isNull);
  });

  testWidgets('the remove confirm fits 320 x 640 dp at text scale 1.6 in Romanian', (t) async {
    I18n.instance.setLanguage('ro');
    addTearDown(() => I18n.instance.setLanguage('en'));
    final store = await _open(t);
    await _press(t, 'dialogue-done');
    t.view.physicalSize = const Size(320 * 3, 640 * 3);
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await _settle(t);
    await _hold(t, 'set-row-0');
    expect(find.text('SCOȚI SERIA 1?'), findsOneWidget);
    expect(t.takeException(), isNull);
    expect(store.setsToday(_bench), 1);
  });

  testWidgets('ONE MORE SET on a long ladder: the open row stays in view', (t) async {
    final store = await _open(t);
    for (var i = 0; i < 8; i++) {
      store.addPlannedSet(_bench);
    }
    await _settle(t);
    await _press(t, 'set-more');
    final rows = t.getRect(_k('set-rows')), strip = t.getRect(_k('log-strip'));
    expect(strip.top, greaterThanOrEqualTo(rows.top - 0.01));
    expect(strip.bottom, lessThanOrEqualTo(rows.bottom + 0.01));
  });

  testWidgets('one ladder (D277): done rows above, the current set open with its controls, ghost rows below', (t) async {
    await _open(t, past: true);
    await _press(t, 'dialogue-done');
    Rect rect(String k) => t.getRect(_k(k));
    expect(_k('log-strip'), findsOneWidget);
    expect(find.descendant(of: _k('set-rows'), matching: _k('log-strip')), findsOneWidget);
    final strip = rect('log-strip');
    expect(rect('set-row-0').bottom, lessThanOrEqualTo(strip.top));
    expect(rect('set-row-2').top, greaterThanOrEqualTo(strip.bottom));
    expect(rect('set-row-0').height, thinRowHeight);
    expect(strip.height, openRowHeight);
    // The open row is the second set: its number, at the left of the dials.
    expect(find.descendant(of: _k('log-strip'), matching: _k('set-row-1')), findsOneWidget);
    // A done row opens in place; the coming set folds to a ghost row.
    await _press(t, 'set-row-0');
    expect(find.descendant(of: _k('log-strip'), matching: _k('set-row-0')), findsOneWidget);
    expect(rect('set-row-1').height, thinRowHeight);
    expect(_k('set-row-kg-1'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  for (final (w, h, scale, lang) in [(360.0, 780.0, 1.0, 'en'), (360.0, 791.0, 1.0, 'en'), (360.0, 780.0, 1.6, 'ro'), (320.0, 640.0, 1.6, 'ro')]) {
    testWidgets('the card fits $w x $h dp at text scale $scale ($lang): the title, then the open row whole', (t) async {
      I18n.instance.useJson(langFiles, lang: lang);
      t.view.physicalSize = Size(w * 3, h * 3);
      t.view.devicePixelRatio = 3;
      t.view.padding = const FakeViewPadding(top: 120);
      t.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final store = await _store(past: true);
      startWorkout(store, [_bench, _squat]);
      store.selectExercise(_bench);
      logSet(store, _bench);
      logSet(store, _bench);
      store.addPlannedSet(_bench);
      await t.pumpWidget(GymApp(store: store));
      await _settle(t);
      expect(t.takeException(), isNull);
      if (h < 700) return; // a short screen: no overflow is enough
      final card = t.getRect(_k('exercise-card'));
      final rows = t.getRect(_k('set-rows'));
      final strip = t.getRect(_k('log-strip'));
      expect(_k('last-best'), findsNothing);
      expect(rows.top, greaterThan(t.getRect(_k('exercise-title-area')).bottom - 1));
      expect(strip.top, greaterThanOrEqualTo(rows.top - 0.01), reason: 'the open row is in view');
      expect(strip.bottom, lessThanOrEqualTo(rows.bottom + 0.01), reason: 'the open row is in view');
      expect(strip.left, greaterThanOrEqualTo(card.left));
      expect(strip.right, lessThanOrEqualTo(card.right));
      expect(rows.bottom, lessThanOrEqualTo(t.getRect(_k('dialogue-done')).top));
      debugPrint('$w x $h x$scale: rows ${rows.height}, open ${strip.height}');
      // The pencil's 44 dp tap box ends above the ladder.
      expect(t.getRect(_k('today-edit')).bottom, lessThanOrEqualTo(rows.top + 0.01));
    });
  }
}
