// The numbers-only exercise card (D235, D239, D277): a ladder of set rows
// under the title; every row is always open: number, WEIGHT, REPS, CHECK (owner,
// 20 Dec 2026). The last time and the best come from the Buddy's HISTORY line,
// in the coach bubble.
// A row's check lights only when the set is logged; the planned rows are grey;
// ONE MORE SET adds one planned row (D230); a tap on a lit check un-logs the
// set and its row is planned again (values kept). The exercises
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
import 'flows/support.dart' show deleteSet, openSwipe, typeKg, typeOnPad;
import 'swipe_log.dart';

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
  store.addToToday(_bench);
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
Finder _f(String key) => key.startsWith('set-') ? _in(key) : _k(key);

/// Buddy taps until the bubble's line starts with [start] (D452).
Future<void> _ask(WidgetTester t, String start) async {
  for (var i = 0; i < 10; i++) {
    await t.tap(_k('workout-character'));
    await _settle(t);
    if (_bubble(t).startsWith(start)) return;
  }
  fail('no "$start" line, the bubble says "${_bubble(t)}"');
}

/// LOG SET by a swipe on the open set (D506), then time for a level-up card.
Future<void> _log(WidgetTester t) async {
  await swipeLog(t, settle: false);
  await t.pump(const Duration(seconds: 5));
  await t.pump(const Duration(seconds: 5));
  await _settle(t);
}

/// A tap on [key], then time for a level-up card (it holds a few seconds).
Future<void> _press(WidgetTester t, String key) async {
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

/// The rows of exercise [id]: true for a logged row (lit check), false for a planned one.
List<bool> _rows(WidgetTester t, [String id = _bench]) {
  final out = <bool>[];
  for (var i = 0; _in('set-row-$i', id).evaluate().isNotEmpty; i++) {
    final check = find.descendant(of: _in('set-check-$i', id), matching: find.byType(Brutal));
    out.add(t.widget<Brutal>(check).color == Pal.of(t.element(check)).lime);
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
    test('target: the last day\'s set count, else 1 (D111, D505); ONE MORE SET adds one past the target and past the sets done', () async {
      final store = await _store(past: true);
      startWorkout(store, [_bench, _squat]);
      expect((store.targetSets(_bench), store.targetSets(_squat)), (3, 1));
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

  testWidgets('2 logged: 2 lit checks and the rest planned; ONE MORE SET: one more planned row; a lit check un-logged: the row is planned again', (t) async {
    final store = await _open(t, past: true);
    expect(_rows(t), [false, false, false], reason: 'the last day had 3 sets: 3 planned rows (D111)');
    await _log(t);
    await _log(t);
    expect(store.setsToday(_bench), 2);
    expect(_rows(t), [true, true, false]);
    await _press(t, 'set-more');
    expect(_rows(t), [true, true, false, false]);
    expect(store.setsToday(_bench), 2, reason: 'ONE MORE SET logs nothing');
    // The list shows the new row (D444).
    final box = t.getRect(_k('exercise-list')), added = t.getRect(_in('set-row-3'));
    expect(added.top, greaterThanOrEqualTo(box.top));
    expect(added.bottom, lessThanOrEqualTo(box.bottom));
    await deleteSet(t, 1, id: _bench); // the newest set (D509)
    expect(_rows(t), [true, false, false, false]);
    // The other exercise keeps its own rows.
    expect(_rows(t, _squat), [true, true, true], reason: 'the squat: 3 planned, 3 done');
    expect(t.takeException(), isNull);
  });

  testWidgets('past the target no check is open; ONE MORE SET and its check fill a new row; the planned rows show their values in grey', (t) async {
    final store = await _open(t, past: true);
    expect(_text(t, 'set-row-kg-1'), '62.5');
    expect(_text(t, 'set-row-reps-2'), '5');
    for (var i = 0; i < 3; i++) {
      await _log(t);
    }
    expect(store.setsToday(_bench), 3, reason: 'every planned row is logged');
    expect(openSwipe, findsNothing, reason: 'no open set: nothing more to log');
    expect(_rows(t), [true, true, true]);
    await _press(t, 'set-more');
    await _log(t);
    expect(store.setsToday(_bench), 4);
    expect(_rows(t), [true, true, true, true]);
    final ghost = await _open(t, past: true);
    expect(ghost.setsToday(_bench), 0);
    final kg = t.widget<Text>(_in('set-row-kg-1'));
    expect(kg.style!.color, Pal.of(t.element(_in('set-row-kg-1'))).inkQuiet, reason: 'a planned row is grey');
  });

  testWidgets('no LAST under the numbers (D527); no strip, no hold button, no DONE, no trash', (t) async {
    await _open(t, past: true);
    for (final key in ['log-strip', 'log-set', 'set-done', 'set-delete', 'log-kg-last', 'log-reps-last']) {
      expect(_k(key), findsNothing, reason: key);
    }
    expect(find.descendant(of: _in('set-rows'), matching: find.textContaining('LAST')), findsNothing);
    expect(_in('set-kg-0'), findsOneWidget);
    expect(_in('set-reps-0'), findsOneWidget);
    expect(_in('set-check-0'), findsOneWidget);
  });

  testWidgets('a bodyweight set has a live weight box showing "—"; cardio has the number and the check only', (t) async {
    final body = exerciseCatalog.byId.values.firstWhere((e) => e.equipment == 'body only' && e.category == 'strength' && !e.id.toLowerCase().contains('weighted')).id;
    final cardio = exerciseCatalog.byId.values.firstWhere((e) => e.category == 'cardio').id;
    SharedPreferences.setMockInitialValues({
      'profile_v1': jsonEncode(_profile.toJson()),
      'sessions_v4': v4(_past.replaceAll(_bench, body).replaceAll(RegExp(r'"kg":[0-9.]+,'), '')),
    });
    final store = LogStore(await SharedPreferences.getInstance(), clock: () => DateTime(2026, 11, 21, 10));
    startWorkout(store, [body, cardio]);
    store.addToToday(body);
    t.view.physicalSize = const Size(360 * 3, 780 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(GymApp(store: store));
    await _settle(t);
    expect(_in('set-kg-0', body), findsOneWidget);
    expect(t.widget<Text>(_in('set-row-kg-0', body)).data, '—');
    expect(t.widget<Pressable>(find.descendant(of: _in('set-kg-0', body), matching: find.byType(Pressable))).onTap, isNotNull, reason: 'the weight box takes a tap');
    expect(_in('set-reps-0', body), findsOneWidget);
    await t.ensureVisible(_in('set-check-0', cardio));
    await t.pump();
    expect(store.isWeighted(cardio), isFalse);
    expect(_in('set-kg-0', cardio), findsNothing);
    expect(_in('set-reps-0', cardio), findsNothing);
    expect(_in('set-check-0', cardio), findsOneWidget);
    await t.tap(_in('set-check-0', cardio));
    await _settle(t);
    expect(store.setsToday(cardio), 1);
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
    store.addToToday(_bench);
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

  testWidgets('the coming row takes the keypad value (D236); a logged row keeps its place when its box is typed', (t) async {
    final store = await _open(t, past: true);
    for (var i = 0; i < 2; i++) {
      await _log(t);
    }
    // The coming set 3 is the open row and takes the keypad's value (D463).
    await typeKg(t, '65');
    expect(store.setLogs(_bench).map((l) => l.kg), [60, 62.5]);
    expect(store.nextSetLog(_bench).kg, 65);
    expect(_text(t, 'set-row-kg-2'), '65');
    await t.ensureVisible(_in('set-kg-0'));
    await typeOnPad(t, _in('set-kg-0'), '62.5');
    expect(store.setLogs(_bench).map((l) => l.kg), [62.5, 62.5]);
    await _log(t);
    expect(store.setLogs(_bench).map((l) => l.kg), [62.5, 62.5, 65], reason: 'the check logged the coming set');
  });

  testWidgets('a value typed on a planned row stays on that row; nothing is logged; its check logs its values (D278)', (t) async {
    final store = await _open(t, past: true);
    final xp = store.totalXp;
    expect(store.nextSetLog(_bench), const SetLog(kg: 60, reps: 8).carried);
    await typeOnPad(t, _in('set-kg-2'), '65');
    expect((store.nextSetLog(_bench).kg, store.nextSetLog(_bench).reps), (60, 8), reason: 'the other rows keep their own');
    expect((store.plannedSetLog(_bench, 2).kg, store.plannedSetLog(_bench, 2).reps), (65, 5));
    expect((store.setsToday(_bench), store.totalXp), (0, xp));
    expect(_text(t, 'set-row-kg-2'), '65');
    expect(_text(t, 'set-row-kg-1'), '62.5');
    await t.ensureVisible(_in('set-check-2'));
    await t.pump();
    await t.tap(_in('set-check-2'));
    await _settle(t);
    expect(store.setLogs(_bench).map((l) => (l.kg, l.reps)), [(65, 5)], reason: 'sets are kept in order');
  });

  testWidgets('typing a planned row does not change a logged one', (t) async {
    final store = await _open(t, past: true);
    await _log(t);
    await typeOnPad(t, _in('set-kg-2'), '70');
    expect(store.setLogs(_bench).map((l) => (l.kg, l.reps)), [(60, 8)]);
    expect(store.plannedSetLog(_bench, 2).kg, 70);
    expect(store.plannedSetLog(_bench, 1).kg, 62.5, reason: 'row 2 stays as it was');
  });

  testWidgets('a tap on a lit check takes that set and its XP at once (D446, D136)', (t) async {
    final store = await _open(t, past: true);
    await _log(t);
    final oneXp = store.totalXp;
    await _log(t);
    await deleteSet(t, 0, id: _bench);
    expect(store.setLogs(_bench).map((l) => (l.kg, l.reps)), [(62.5, 6)], reason: 'the first set went, not the last');
    expect(store.totalXp, oneXp);
    expect(_rows(t), [true, false, false]);
    expect(_bubble(t), 'Set 1 taken back.');
  });

  testWidgets('no row has a trash or DONE; an un-log of the only set leaves planned rows', (t) async {
    final store = await _open(t, past: true);
    await _log(t);
    for (final key in ['set-trash', 'set-done', 'set-delete']) {
      expect(_k(key), findsNothing, reason: key);
    }
    await deleteSet(t, 0, id: _bench);
    expect(store.setsToday(_bench), 0);
    expect(_rows(t), [false, false, false]);
    expect(_text(t, 'set-row-kg-0'), '60', reason: 'the values stay');
    expect(t.takeException(), isNull);
  });

  testWidgets('ONE MORE SET on a long ladder: the open row stays in view', (t) async {
    final store = await _open(t);
    for (var i = 0; i < 10; i++) {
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
    final rows = t.getRect(_k('exercise-list')), strip = t.getRect(_k('open-set'));
    expect(strip.top, greaterThanOrEqualTo(rows.top - 0.01));
    expect(strip.bottom, lessThanOrEqualTo(rows.bottom + 0.01));
  });

  testWidgets('one ladder (D277): every row is the same open row, the first not logged is the open one', (t) async {
    await _open(t, past: true);
    await _log(t);
    Rect rect(String k) => t.getRect(_f(k));
    expect(find.descendant(of: _in('set-rows'), matching: _k('open-set')), findsOneWidget);
    expect(find.descendant(of: _k('open-set'), matching: _k('set-row-1')), findsOneWidget);
    for (var i = 0; i < 3; i++) {
      expect(rect('set-row-$i').height, setRowHeight, reason: 'row $i');
      expect(_in('set-kg-$i'), findsOneWidget);
      expect(_in('set-reps-$i'), findsOneWidget);
      expect(_in('set-check-$i'), findsOneWidget);
    }
    expect(rect('set-row-0').bottom, lessThanOrEqualTo(rect('set-row-1').top));
    expect(rect('set-row-1').bottom, lessThanOrEqualTo(rect('set-row-2').top));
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
      store.addToToday(_bench);
      logSet(store, _bench);
      logSet(store, _bench);
      store.addPlannedSet(_bench);
      await t.pumpWidget(GymApp(store: store));
      await _settle(t);
      expect(t.takeException(), isNull);
      if (h < 700) return; // a short screen: no overflow is enough
      final list = t.getRect(_k('exercise-list'));
      final strip = t.getRect(_k('open-set'));
      expect(_k('last-best'), findsNothing);
      expect(strip.top, greaterThanOrEqualTo(list.top - 0.01), reason: 'the open row is in view');
      expect(strip.bottom, lessThanOrEqualTo(list.bottom + 0.01), reason: 'the open row is in view');
      expect(strip.left, greaterThanOrEqualTo(list.left));
      expect(strip.right, lessThanOrEqualTo(list.right));
      expect(list.bottom, lessThanOrEqualTo(t.getRect(_k('exercise-part')).bottom));
      final rows = t.getRect(_in('set-rows'));
      expect(rows.top, greaterThan(t.getRect(_in('exercise-title-area')).bottom - 1));
      debugPrint('$w x $h x$scale: list ${list.height}, open ${strip.height}');
      // Every row of the exercise shows whole when scrolled to.
      for (var i = 0; _in('set-row-$i').evaluate().isNotEmpty; i++) {
        final row = _in('set-row-$i');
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
