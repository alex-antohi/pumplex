// MINIMAL weight and reps (D84, docs/moodboard/today-logging/MINIMAL.md):
// a strip after a set on a weighted move; values carry over (marked
// carried), steppers and the keypad mark them typed; the trail edits an
// older set; the undo takes the set and its values; XP never changes.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/i18n.dart';
import 'fixtures/started.dart';
import 'flows/support.dart' show openKgBox, openRepsBox;
import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/pumplex.dart';
import 'package:gym_app/store.dart';
import 'package:gym_app/views/play.dart' show SessionPage;
import 'package:gym_app/views/area_life.dart' show LifeFx;
import 'package:gym_app/views/set_log.dart';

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

/// A tap on number [key] (`log-kg-value`, `log-reps-value`), the [digits] on
/// the keypad ('.' is the point), OK.
Future<void> _pad(WidgetTester t, Object key, String digits) async {
  // The old names are the open row's boxes (owner, 20 Dec 2026: every row is open).
  await t.tap(key is Finder ? key : (key == 'log-kg-value' ? openKgBox : openRepsBox));
  await _frames(t, 10);
  for (final c in digits.split('')) {
    await t.tap(find.byKey(ValueKey(c == '.' ? 'pad-point' : 'pad-$c')));
  }
  await t.tap(find.byKey(const ValueKey('pad-ok')));
  await _frames(t, 10);
}

void main() {
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  setUp(() => I18n.instance.useJson(langFiles));
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));

  var now = DateTime(2026, 11, 21, 10);
  Future<(LogStore, SharedPreferences)> newStore() async {
    now = DateTime(2026, 11, 21, 10);
    SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile.toJson())});
    final prefs = await SharedPreferences.getInstance();
    return (LogStore(prefs, clock: () => now), prefs);
  }

  String firstWith(String equipment) =>
      exerciseCatalog.all.firstWhere((e) => e.equipment == equipment && e.category != 'cardio').id;

  test('every move but cardio logs; values carry (carried), typed when set; undo; XP unchanged; kept', () async {
    final (store, prefs) = await newStore();
    final db = firstWith('dumbbell'), body = firstWith('body only');
    final cardio = exerciseCatalog.all.firstWhere((e) => e.category == 'cardio').id;
    expect(store.isWeighted(db), isTrue);
    expect(store.isWeighted(firstWith('barbell')), isTrue);
    expect(store.isWeighted(body), isTrue);
    expect(store.isLoadedMove(body), isFalse);
    expect(store.isLoadedMove(db), isTrue);
    expect(store.isWeighted(firstWith('bands')), isTrue);
    expect(store.isWeighted(cardio), isFalse);
    // No history: no weight, and 8 reps (D471).
    logSet(store, db);
    expect(store.setLogs(db), [const SetLog(reps: 8)]);
    store.setSetLog(db, 0, kg: 22, reps: 10);
    expect(store.setLogs(db).single, const SetLog(kg: 22, reps: 10, kgTyped: true, repsTyped: true));
    // A new set carries the values, marked carried.
    logSet(store, db);
    expect(store.setLogs(db)[1], const SetLog(kg: 22, reps: 10));
    store.setSetLog(db, 1, kg: 24);
    expect(store.setLogs(db)[1], const SetLog(kg: 24, reps: 10, kgTyped: true));
    logSet(store, db);
    expect(store.setLogs(db)[2], const SetLog(kg: 24, reps: 10));
    // An older set can be fixed.
    store.setSetLog(db, 0, reps: 12);
    expect(store.setLogs(db)[0].reps, 12);
    // XP is the same with and without weight and reps.
    final xp = store.xpToday(db);
    store.setSetLog(db, 2, kg: 200, reps: 1);
    expect(store.xpToday(db), xp);
    // The undo takes the last set; the next set gets the undone set's values (D193).
    store.removeSet(db);
    expect(store.setLogs(db).length, 2);
    logSet(store, db);
    expect(store.setLogs(db)[2], const SetLog(kg: 200, reps: 1, kgTyped: true, repsTyped: true));
    // A bodyweight move logs from 0 kg (D122); cardio has no log.
    logSet(store, body);
    expect(store.setLogs(body).single, const SetLog(kg: 0, reps: 8));
    logSet(store, cardio);
    expect(store.openSession!.exercises.firstWhere((e) => e.exerciseId == cardio).log, isEmpty);
    // The next workout starts from the last session's sets.
    store.finishWorkout();
    now = now.add(const Duration(days: 1));
    logSet(store, db);
    expect(store.setLogs(db).single, const SetLog(kg: 22, reps: 12)); // set 1 of the last day (D107 follow-up)
    // Kept on the phone, and in the session JSON.
    final again = LogStore(prefs, clock: () => now);
    expect(again.setLogs(db).single, const SetLog(kg: 22, reps: 12));
    expect(SessionExercise.fromJson({'exerciseId': db, 'sets': 2}).log, isEmpty); // old sets stay valid
  });

  testWidgets('the boxes: there from the start (D85), set the coming set (D236), keypad only (D463); the boxes of each row set that row (D235)', (t) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 2.75;
    t.view.padding = const FakeViewPadding(top: 110, bottom: 146);
    addTearDown(t.view.reset);
    final (store, _) = await newStore();
    final db = firstWith('dumbbell');
    addCard(store, db);
    store.addPlannedSet(db); // a new exercise plans one row (D505): plan three
    store.addPlannedSet(db);
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
    // There before the first set (D85): it sets the coming set 1.
    expect(find.byKey(const ValueKey('set-kg-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('log-strip')), findsNothing);
    expect(find.text('SET 1'), findsNothing); // the set rows show the set (D235)
    expect(find.text('OPTIONAL'), findsNothing); // no text in the corner (D85)
    await _pad(t, 'log-kg-value', '2.5');
    expect(store.nextSetLog(db), const SetLog(kg: 2.5, reps: 8, kgTyped: true));
    logSet(store, db);
    await _frames(t, 4);
    expect(store.setLogs(db).single, const SetLog(kg: 2.5, reps: 8, kgTyped: true)); // the set took it
    // The set rows show the set (D235; the trail of D107 moved there).
    expect(t.widget<Text>(find.byKey(const ValueKey('set-row-kg-0'))).data, '2.5');
    // After a set the strip sets the next one (D236), typed.
    await _pad(t, 'log-kg-value', '10');
    expect((store.nextSetLog(db).kg, store.nextSetLog(db).kgTyped), (10.0, true));
    expect(store.setLogs(db).single.kg, 2.5, reason: 'set 1 stays');
    // A tap on the reps number: the arcade keypad.
    await t.tap(openRepsBox);
    await _frames(t, 10);
    expect(find.byKey(const ValueKey('pad-point')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('pad-del')));
    await t.tap(find.byKey(const ValueKey('pad-8')));
    await t.tap(find.byKey(const ValueKey('pad-ok')));
    await _frames(t, 10);
    expect(store.nextSetLog(db).reps, 8);
    await _pad(t, 'log-kg-value', '5');
    expect(store.nextSetLog(db).kg, 5);
    await _pad(t, 'log-kg-value', '10');
    expect(store.nextSetLog(db).kg, 10);
    logSet(store, db);
    await _frames(t, 4);
    expect(t.widget<Text>(find.byKey(const ValueKey('set-row-kg-1'))).data, '10');
    expect(t.widget<Text>(find.byKey(const ValueKey('set-row-reps-1'))).data, '8');
    // The first row's own box fixes set 1; the coming set is the third row's.
    await _pad(t, find.byKey(const ValueKey('set-kg-0')), '5');
    expect(store.setLogs(db).map((l) => l.kg), [5, 10]);
    await _pad(t, 'log-kg-value', '12.5');
    expect(store.setLogs(db).map((l) => l.kg), [5, 10]);
    expect(store.nextSetLog(db).kg, 12.5, reason: 'the coming set 3');
    expect(t.takeException(), isNull);
  });

  Future<void> pad(WidgetTester t, String start, {bool decimal = true}) async {
    await t.pumpWidget(MaterialApp(theme: pumplexTheme(), home: Scaffold(body: ArcadeKeypad(start: start, decimal: decimal, unit: 'KG'))));
  }

  String val(WidgetTester t) => t.widget<Text>(find.byKey(const ValueKey('pad-value'))).data!;

  testWidgets('keypad: the first digit replaces the start value; unit shown', (t) async {
    await pad(t, '72');
    expect(val(t), '72'); // selected: the cursor follows the value (D195)
    expect(find.text('KG'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('pad-8')));
    await t.pump();
    expect(val(t), '8');
    await t.tap(find.byKey(const ValueKey('pad-0')));
    await t.pump();
    expect(val(t), '80'); // normal: digits append
  });

  testWidgets('keypad: DEL clears a selected value, then removes one character', (t) async {
    await pad(t, '72');
    await t.tap(find.byKey(const ValueKey('pad-del')));
    await t.pump();
    expect(val(t), ''); // no dash: just the cursor (D195)
    await t.tap(find.byKey(const ValueKey('pad-1')));
    await t.tap(find.byKey(const ValueKey('pad-2')));
    await t.tap(find.byKey(const ValueKey('pad-del')));
    await t.pump();
    expect(val(t), '1');
  });

  testWidgets('keypad: "." keeps a selected value; then digits append', (t) async {
    await pad(t, '72');
    await t.tap(find.byKey(const ValueKey('pad-point')));
    await t.pump();
    expect(val(t), '72.');
    await t.tap(find.byKey(const ValueKey('pad-5')));
    await t.pump();
    expect(val(t), '72.5');
  });

  testWidgets('keypad: an empty start is not selected (digits append)', (t) async {
    await pad(t, '');
    await t.tap(find.byKey(const ValueKey('pad-4')));
    await t.tap(find.byKey(const ValueKey('pad-5')));
    await t.pump();
    expect(val(t), '45');
  });

  testWidgets('D195: the cursor shows after the value, when empty and when selected', (t) async {
    await pad(t, '72');
    final cursor = find.byKey(const ValueKey('pad-cursor'));
    expect(cursor, findsOneWidget);
    expect(t.widget<Opacity>(find.ancestor(of: cursor, matching: find.byType(Opacity)).first).opacity, 1);
    await t.tap(find.byKey(const ValueKey('pad-del')));
    await t.pump();
    expect(val(t), '');
    expect(find.text('—'), findsNothing);
    expect(cursor, findsOneWidget);
  });

  testWidgets('D195: the cursor blinks about every 500 ms, and is static with animations off', (t) async {
    LifeFx.enabled = true;
    addTearDown(() => LifeFx.enabled = false);
    double op() => t.widget<Opacity>(find.ancestor(of: find.byKey(const ValueKey('pad-cursor')), matching: find.byType(Opacity)).first).opacity;
    await pad(t, '');
    expect(op(), 1);
    await t.pump(const Duration(milliseconds: 510));
    expect(op(), 0);
    await t.pump(const Duration(milliseconds: 500));
    expect(op(), 1);
    await t.pumpWidget(const SizedBox()); // the timer goes with the widget
    // Animations off: always on.
    await t.pumpWidget(MaterialApp(
      theme: pumplexTheme(),
      builder: (c, child) => MediaQuery(data: MediaQuery.of(c).copyWith(disableAnimations: true), child: child!),
      home: const Scaffold(body: ArcadeKeypad(start: '', decimal: true, unit: 'KG')),
    ));
    await t.pump(const Duration(milliseconds: 510));
    expect(op(), 1);
    await t.pump(const Duration(milliseconds: 500));
    expect(op(), 1);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('a bodyweight squat: the weight is greyed (D466); a set saves 0 kg and the reps', (t) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 2.75;
    t.view.padding = const FakeViewPadding(top: 110, bottom: 146);
    addTearDown(t.view.reset);
    final (store, _) = await newStore();
    final id = firstWith('body only');
    addCard(store, id);
    store.addToToday(id);
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
    expect(find.byKey(const ValueKey('set-kg-0')), findsOneWidget);
    expect(store.nextSetLog(id), const SetLog(kg: 0, reps: 8));
    await t.tap(openKgBox); // greyed: it does nothing
    await _frames(t, 10);
    expect(find.byKey(const ValueKey('arcade-keypad')), findsNothing);
    expect(store.nextSetLog(id), const SetLog(kg: 0, reps: 8));
    // Reps work as on a weighted move (they start at 8 with no history).
    await _pad(t, 'log-reps-value', '10');
    expect(store.nextSetLog(id), const SetLog(kg: 0, reps: 10, repsTyped: true));
    logSet(store, id);
    await _frames(t, 4);
    expect(store.setLogs(id).single, const SetLog(kg: 0, reps: 10, repsTyped: true));
    // The weight box stays greyed, "—", off.
    expect(t.widget<Text>(find.byKey(const ValueKey('set-row-kg-0'))).data, '—');
    expect(t.widget<Text>(find.byKey(const ValueKey('set-row-reps-0'))).data, '10');
    expect(t.takeException(), isNull);
  });

  testWidgets('a bodyweight move with a weight last time, or a Weighted variation, keeps the weight', (t) async {
    final (store, _) = await newStore();
    final id = firstWith('body only');
    expect(hasWeight(store, id), isFalse);
    addCard(store, id);
    store.setNextSetLog(id, kg: 10, reps: 8);
    logSet(store, id);
    expect(hasWeight(store, id), isTrue, reason: 'today\'s weight is never hidden');
    finishWorkout(store);
    addCard(store, id);
    expect(hasWeight(store, id), isTrue);
    final weighted = exerciseCatalog.all.firstWhere((e) => e.equipment == 'body only' && e.id.toLowerCase().contains('weighted'));
    expect(hasWeight(store, weighted.id), isTrue);
    expect(hasWeight(store, firstWith('dumbbell')), isTrue);
  });

  testWidgets('cardio has no boxes', (t) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 2.75;
    t.view.padding = const FakeViewPadding(top: 110, bottom: 146);
    addTearDown(t.view.reset);
    final (store, _) = await newStore();
    final id = exerciseCatalog.all.firstWhere((e) => e.category == 'cardio').id;
    addCard(store, id);
    store.addToToday(id);
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
    expect(find.byKey(const ValueKey('log-strip')), findsNothing);
    expect(find.byKey(const ValueKey('set-kg-0')), findsNothing);
    expect(find.byKey(const ValueKey('set-reps-0')), findsNothing);
    expect(store.isWeighted(id), isFalse);
    expect(t.takeException(), isNull);
  });

  test('a 0 kg set shows the reps only in summaries', () async {
    expect(pipText(const SetLog(kg: 0, reps: 12)), '×12');
    expect(pipText(const SetLog(kg: 22.5, reps: 10)), '22.5×10');
    expect(SessionPage.setValues(const SetLog(kg: 0, reps: 12)), '12 REPS');
    expect(SessionPage.setValues(const SetLog(kg: 0)), '—');
    expect(SessionPage.setValues(const SetLog(kg: 22.5, reps: 10)), '22.5 KG × 10 REPS');
    // Saved and read back, the 0 stays.
    final j = jsonDecode(jsonEncode(const SetLog(kg: 0, reps: 12).toJson())) as Map<String, dynamic>;
    expect(SetLog.fromJson(j), const SetLog(kg: 0, reps: 12));
  });

  test('UNDO (D193): the next set gets the undone set\'s kg and reps; the only set leaves a draft with the card', () async {
    final (store, _) = await newStore();
    final db = firstWith('dumbbell');
    startWorkout(store, [db], {db: 1});
    store.setSetLog(db, 0, kg: 30, reps: 7);
    logSet(store, db);
    store.setSetLog(db, 1, kg: 32.5, reps: 5);
    final xp = store.xpToday(db);
    store.removeSet(db);
    expect(store.setsToday(db), 1);
    expect(store.nextSetLog(db).kg, 32.5);
    expect(store.nextSetLog(db).reps, 5);
    logSet(store, db);
    expect(store.setLogs(db)[1].kg, 32.5);
    expect(store.setLogs(db)[1].reps, 5);
    expect(store.xpToday(db), xp);
    // Undo down to 0 sets: the card stays on a draft (D422), the values wait.
    store.removeSet(db);
    store.removeSet(db);
    expect(store.setsToday(db), 0);
    expect(store.todayIds, contains(db));
    expect(store.started, isFalse);
    expect(store.openSession, isNull);
    expect(store.history, isEmpty);
    expect(store.xpToday(db), 0);
    expect(store.nextSetLog(db).kg, 30);
    expect(store.nextSetLog(db).reps, 7);
    logSet(store, db);
    expect(store.setLogs(db).single.kg, 30);
    expect(store.setLogs(db).single.reps, 7);
    // FINISH with another exercise: a 0-set entry is not saved.
    final other = firstWith('barbell');
    store.addToToday(other);
    logSet(store, other);
    store.removeSet(db);
    store.finishWorkout();
    expect([for (final e in store.history.single.exercises) e.exerciseId], [other]);
  });
}
