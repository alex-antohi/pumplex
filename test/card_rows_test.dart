// The numbers-only exercise card (D235, D239, D277): a ladder of set rows
// under the title; the current set open in place with the dials and the
// slider. The last time and the best come from the open row's HISTORY line, in
// the coach bubble.
// A row fills only on DONE; the planned rows are ghost rows; ONE MORE SET
// adds one ghost row (D230); the trash on an open logged set makes a row a
// ghost again (D446). The exercises
// are sections of one list (D441); on a 360 x 780 dp phone each row shows
// whole above the dialogue bar.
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
import 'fixtures/started.dart';
import 'fixtures/v4.dart';
import 'flows/support.dart' show setReps;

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
/// the bench and the squat; the bench row open. The squat has 3 sets: the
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

/// [key] in the section of exercise [id] (D441: every exercise has its own
/// rows). Keys that are once on the screen need no section.
Finder _in(String key, [String id = _bench]) => find.descendant(of: _k('section-$id'), matching: _k(key));

/// A row key is looked up in the bench section, any other key everywhere.
Finder _f(String key) => key.startsWith('set-row') || key == 'set-more' ? _in(key) : _k(key);

/// The LAST under each number of the open row (D464): "weight / reps", or
/// the reps alone.
String _last(WidgetTester t) => [
      for (final k in ['log-kg-last', 'log-reps-last'])
        if (_k(k).evaluate().isNotEmpty) t.widget<Text>(_k(k)).data!,
    ].join(' / ');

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
  if (key == 'dialogue-done') await setReps(t);
  // A row of the ladder may be below the view.
  if (key.startsWith('set-')) {
    await t.ensureVisible(_f(key));
    await t.pump();
  }
  await t.tap(_f(key));
  await t.pump(const Duration(seconds: 5));
  await t.pump(const Duration(seconds: 5));
  await _settle(t);
}

/// The rows of exercise [id]: true for a filled (done) row, false for a ghost.
List<bool> _rows(WidgetTester t, [String id = _bench]) {
  final out = <bool>[];
  for (var i = 0; _in('set-row-$i', id).evaluate().isNotEmpty; i++) {
    final row = _in('set-row-$i', id);
    final c = t.widget<Container>(row);
    out.add((c.decoration! as BoxDecoration).color == Pal.of(t.element(row)).lime);
  }
  return out;
}

String _text(WidgetTester t, String key) => t.widget<Text>(_f(key)).data!;

/// The text of the coach bubble.
String _bubble(WidgetTester t) => t.widget<Text>(find.descendant(of: _k('coach-bubble'), matching: find.byType(Text))).data!.replaceAll('\u00a0', ' ');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  setUp(() => I18n.instance.useJson(langFiles));
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));

  group('store', () {
    test('target: the last day\'s set count, else 3; ONE MORE SET adds one past the target and past the sets done', () async {
      final store = await _store(past: true);
      startWorkout(store, [_bench, _squat]);
      expect((store.targetSets(_bench), store.targetSets(_squat)), (3, LogStore.defaultTargetSets));
      store.addPlannedSet(_bench);
      expect(store.plannedSets(_bench), 4);
      for (var i = 0; i < 6; i++) {
        logSet(store, _bench);
      }
      store.addPlannedSet(_bench);
      expect(store.plannedSets(_bench), 7, reason: '6 sets done: the new row is the 7th');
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

  testWidgets('2 DONE: 2 filled rows and the rest ghost; ONE MORE SET: one more ghost row; the trash: the row is a ghost again', (t) async {
    final store = await _open(t);
    expect(_rows(t), [false, false, false], reason: 'no last day: 3 planned rows');
    await _press(t, 'dialogue-done');
    await _press(t, 'dialogue-done');
    expect(store.setsToday(_bench), 2);
    expect(_rows(t), [true, true, false]);
    await _press(t, 'set-more');
    expect(_rows(t), [true, true, false, false]);
    expect(store.setsToday(_bench), 2, reason: 'ONE MORE SET logs nothing');
    // The list shows the new row (D444).
    final box = t.getRect(_k('exercise-list')), added = t.getRect(_in('set-row-3'));
    expect(added.top, greaterThanOrEqualTo(box.top));
    expect(added.bottom, lessThanOrEqualTo(box.bottom));
    await _press(t, 'set-row-1'); // the newest set
    await _press(t, 'set-trash');
    expect(_rows(t), [true, false, false, false]);
    // The other exercise keeps its own rows.
    expect(_rows(t, _squat), [true, true, true], reason: 'the squat: 3 planned, 3 done');
    expect(t.takeException(), isNull);
  });

  testWidgets('past the target LOG SET is off; ONE MORE SET and DONE fill a new row; the ghost rows show the planned values in grey', (t) async {
    final store = await _open(t, past: true);
    expect(_text(t, 'set-row-kg-1'), '62.5');
    expect(_text(t, 'set-row-reps-2'), '5');
    for (var i = 0; i < 4; i++) {
      await _press(t, 'dialogue-done');
    }
    expect(store.setsToday(_bench), 3, reason: 'every planned row is logged');
    expect(_rows(t), [true, true, true]);
    await _press(t, 'set-more');
    await _press(t, 'dialogue-done');
    expect(store.setsToday(_bench), 4);
    expect(_rows(t), [true, true, true, true]);
    final ghost = await _open(t);
    expect(ghost.setsToday(_bench), 0);
    // Row 0 is open (the coming set); row 1 is the first ghost.
    final kg = t.widget<Text>(_in('set-row-kg-1'));
    expect(kg.style!.color, Pal.of(t.element(_in('set-row-kg-1'))).inkSoft, reason: 'a ghost row is grey');
  });

  testWidgets('LAST under each number (D464): last time\'s values for this set; a dash with none', (t) async {
    final store = await _open(t, past: true);
    String text() => _last(t);
    expect(text(), 'LAST 60 / LAST 8');
    await _press(t, 'dialogue-done');
    expect(text(), 'LAST 62.5 / LAST 6');
    // A done row open: its own set.
    await _press(t, 'set-row-0');
    expect(text(), 'LAST 60 / LAST 8');
    // Past last time's sets: its last one.
    await _press(t, 'dialogue-done'); // DONE closes the row (D445)
    for (var i = 0; i < 2; i++) {
      await _press(t, 'dialogue-done');
    }
    await _press(t, 'set-more');
    expect(store.setsToday(_bench), 3, reason: 'the open row is set 4');
    expect(text(), 'LAST 62.5 / LAST 5');
    await _open(t);
    expect(text(), 'LAST — / LAST —');
  });

  testWidgets('a set with no weight has a dash over the reps LAST; cardio has no inputs', (t) async {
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
    expect(text(), 'LAST — / LAST 8');
    // A tap on the cardio row opens it (D443).
    await t.ensureVisible(_in('set-row-0', cardio));
    await t.pump();
    await t.tap(_in('set-row-0', cardio));
    await _settle(t);
    expect(store.openSet?.id, cardio);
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
    // The coming set 3 is the open row and takes the buttons' value (D463).
    await _press(t, 'kg-up');
    expect(store.setLogs(_bench).map((l) => l.kg), [60, 62.5]);
    expect(store.nextSetLog(_bench).kg, 65);
    expect(find.descendant(of: _k('log-kg-value'), matching: find.text('65')), findsOneWidget);
    await _press(t, 'set-row-0');
    await _press(t, 'kg-up');
    expect(store.setLogs(_bench).map((l) => l.kg), [62.5, 62.5]);
    await _press(t, 'set-row-0');
    await _press(t, 'dialogue-done');
    expect(store.setLogs(_bench).map((l) => l.kg), [62.5, 62.5, 65], reason: 'DONE logged the coming set');
  });

  testWidgets('a tap on a ghost row copies its values to the inputs; nothing is logged (D278)', (t) async {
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

  testWidgets('the trash on an open done row takes that set and its XP at once (D446, D136)', (t) async {
    final store = await _open(t, past: true);
    await _press(t, 'dialogue-done');
    final oneXp = store.totalXp;
    await _press(t, 'dialogue-done');
    await _press(t, 'set-row-0');
    await _press(t, 'set-trash');
    expect(store.setLogs(_bench).map((l) => (l.kg, l.reps)), [(62.5, 6)], reason: 'the first set went, not the last');
    expect(store.totalXp, oneXp);
    expect(_rows(t), [true, false, false]);
    expect(_bubble(t), 'Set 1 taken back.');
  });

  testWidgets('a ghost row has no trash; the trash of the only set leaves ghost rows', (t) async {
    final store = await _open(t, past: true);
    await _press(t, 'dialogue-done');
    expect(_k('set-trash'), findsNothing);
    await _press(t, 'set-row-2');
    expect(_k('set-trash'), findsNothing);
    await _press(t, 'set-row-0');
    expect(_k('set-trash'), findsOneWidget);
    await _press(t, 'set-trash');
    expect(store.setsToday(_bench), 0);
    expect(_rows(t), [false, false, false]);
    expect(t.takeException(), isNull);
  });

  testWidgets('ONE MORE SET on a long ladder: the open row stays in view', (t) async {
    final store = await _open(t);
    for (var i = 0; i < 8; i++) {
      store.addPlannedSet(_bench);
    }
    // The open row on the last planned set: ONE MORE SET shows (D447).
    for (var i = 0; i < 10; i++) {
      store.addSet(_bench);
    }
    await t.pump(const Duration(seconds: 5));
    await t.pump(const Duration(seconds: 5));
    await _settle(t);
    await _press(t, 'set-more');
    expect(_rows(t).length, 12);
    final rows = t.getRect(_k('exercise-list')), strip = t.getRect(_k('log-strip'));
    expect(strip.top, greaterThanOrEqualTo(rows.top - 0.01));
    expect(strip.bottom, lessThanOrEqualTo(rows.bottom + 0.01));
  });

  testWidgets('one ladder (D277): done rows above, the current set open with its controls, ghost rows below', (t) async {
    await _open(t, past: true);
    await _press(t, 'dialogue-done');
    Rect rect(String k) => t.getRect(_f(k));
    expect(_k('log-strip'), findsOneWidget);
    expect(find.descendant(of: _in('set-rows'), matching: _k('log-strip')), findsOneWidget);
    final strip = rect('log-strip');
    expect(rect('set-row-0').bottom, lessThanOrEqualTo(strip.top));
    expect(rect('set-row-2').top, greaterThanOrEqualTo(strip.bottom));
    expect(rect('set-row-0').height, thinRowHeight);
    expect(strip.height, openRowHeight);
    // The open row is the second set: its number, at the left of the inputs.
    expect(find.descendant(of: _k('log-strip'), matching: _k('set-row-1')), findsOneWidget);
    // A done row opens in place; the coming set folds to a ghost row.
    await _press(t, 'set-row-0');
    expect(find.descendant(of: _k('log-strip'), matching: _k('set-row-0')), findsOneWidget);
    expect(rect('set-row-1').height, thinRowHeight);
    expect(_in('set-row-kg-1'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  for (final (w, h, scale, lang) in [(360.0, 780.0, 1.0, 'en'), (360.0, 791.0, 1.0, 'en'), (360.0, 780.0, 1.6, 'ro'), (320.0, 640.0, 1.6, 'ro')]) {
    testWidgets('the list fits $w x $h dp at text scale $scale ($lang): the title, then the rows, each whole', (t) async {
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
      final list = t.getRect(_k('exercise-list'));
      final strip = t.getRect(_k('log-strip'));
      expect(_k('last-best'), findsNothing);
      expect(strip.top, greaterThanOrEqualTo(list.top - 0.01), reason: 'the open row is in view');
      expect(strip.bottom, lessThanOrEqualTo(list.bottom + 0.01), reason: 'the open row is in view');
      expect(strip.left, greaterThanOrEqualTo(list.left));
      expect(strip.right, lessThanOrEqualTo(list.right));
      expect(list.bottom, lessThanOrEqualTo(t.getRect(_k('dialogue-done')).top));
      final rows = t.getRect(_in('set-rows'));
      expect(rows.top, greaterThan(t.getRect(_in('exercise-title-area')).bottom - 1));
      // The pencil's 44 dp tap box ends above the ladder.
      expect(t.getRect(_in('today-edit')).bottom, lessThanOrEqualTo(rows.top + 0.01));
      debugPrint('$w x $h x$scale: list ${list.height}, open ${strip.height}');
      // Every row of the exercise shows whole when scrolled to.
      for (var i = 0; _in('set-row-$i').evaluate().isNotEmpty; i++) {
        final open = find.descendant(of: _k('log-strip'), matching: _k('set-row-$i')).evaluate().isNotEmpty;
        final row = open ? _k('log-strip') : _in('set-row-$i');
        await t.ensureVisible(row);
        await t.pump();
        final r = t.getRect(row);
        expect(r.top, greaterThanOrEqualTo(list.top - 0.01), reason: 'row $i');
        expect(r.bottom, lessThanOrEqualTo(list.bottom + 0.01), reason: 'row $i');
        expect(r.left, greaterThanOrEqualTo(0), reason: 'row $i');
        expect(r.right, lessThanOrEqualTo(w), reason: 'row $i');
      }
      expect(t.takeException(), isNull);
    });
  }
}
