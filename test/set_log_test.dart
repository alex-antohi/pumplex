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
    // No history: empty values.
    logSet(store, db);
    expect(store.setLogs(db), [const SetLog()]);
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
    expect(store.setLogs(body).single, const SetLog(kg: 0));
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

  testWidgets('the strip: there from the start (D85), edits the newest, steppers, hold by 5, keypad, trail', (t) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 2.75;
    t.view.padding = const FakeViewPadding(top: 110, bottom: 146);
    addTearDown(t.view.reset);
    final (store, _) = await newStore();
    final db = firstWith('dumbbell');
    addCard(store, db);
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
    // There before the first set (D85): it sets the coming set 1.
    expect(find.byKey(const ValueKey('log-strip')), findsOneWidget);
    expect(find.text('SET 1'), findsOneWidget);
    expect(find.text('OPTIONAL'), findsNothing); // no text in the corner (D85)
    await t.tap(find.byKey(const ValueKey('log-kg-plus')));
    await t.pump();
    expect(store.nextSetLog(db), const SetLog(kg: 2.5, kgTyped: true));
    logSet(store, db);
    await _frames(t, 4);
    expect(store.setLogs(db).single, const SetLog(kg: 2.5, kgTyped: true)); // the set took it
    expect(find.text('SET 1'), findsOneWidget);
    // The trail shows the set from the first set on (D107).
    expect(find.byKey(const ValueKey('log-pip-0')), findsOneWidget);
    expect(find.text('1 · ${pipText(store.setLogs(db).single)}'), findsOneWidget);
    // Steppers: 2.5 kg and 1 rep, saved as typed.
    for (var i = 0; i < 3; i++) {
      await t.tap(find.byKey(const ValueKey('log-kg-plus')));
    }
    await t.tap(find.byKey(const ValueKey('log-reps-plus')));
    await t.pump();
    final l = store.setLogs(db).single;
    expect((l.kg, l.reps, l.kgTyped, l.repsTyped), (10.0, 1, true, true));
    // A tap on the number: the arcade keypad.
    await t.tap(find.byKey(const ValueKey('log-reps-value')));
    await _frames(t, 10);
    expect(find.byKey(const ValueKey('pad-point')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('pad-del')));
    await t.tap(find.byKey(const ValueKey('pad-8')));
    await t.tap(find.byKey(const ValueKey('pad-ok')));
    await _frames(t, 10);
    expect(store.setLogs(db).single.reps, 8);
    // A hold steps by 5 (D85), kg and reps, and repeats.
    final g = await t.startGesture(t.getCenter(find.byKey(const ValueKey('log-reps-plus'))));
    await t.pump(const Duration(milliseconds: 600));
    await g.up();
    await t.pump();
    expect(store.setLogs(db).single.reps, 13);
    final h = await t.startGesture(t.getCenter(find.byKey(const ValueKey('log-kg-minus'))));
    await t.pump(const Duration(milliseconds: 600));
    await h.up();
    await t.pump();
    expect(store.setLogs(db).single.kg, 5);
    store.setSetLog(db, 0, kg: 10);
    store.setSetLog(db, 0, reps: 8);
    await t.pump();
    // The next set: carried.
    logSet(store, db);
    await _frames(t, 4);
    expect(find.text('SET 2'), findsOneWidget);
    expect(find.text('2 · 10×8'), findsOneWidget);
    // A tap on the first pip edits set 1; the last pip goes back.
    await t.tap(find.byKey(const ValueKey('log-pip-0')));
    await t.pump();
    expect(find.text('SET 1'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('log-reps-minus')));
    await t.pump();
    expect(store.setLogs(db).map((l) => l.reps), [7, 8]);
    await t.tap(find.byKey(const ValueKey('log-pip-1')));
    await t.pump();
    expect(find.text('SET 2'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  Future<void> pad(WidgetTester t, String start, {bool decimal = true}) async {
    await t.pumpWidget(MaterialApp(theme: pumplexTheme(Brightness.dark), home: Scaffold(body: ArcadeKeypad(start: start, decimal: decimal, unit: 'KG'))));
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
      theme: pumplexTheme(Brightness.dark),
      builder: (c, child) => MediaQuery(data: MediaQuery.of(c).copyWith(disableAnimations: true), child: child!),
      home: const Scaffold(body: ArcadeKeypad(start: '', decimal: true, unit: 'KG')),
    ));
    await t.pump(const Duration(milliseconds: 510));
    expect(op(), 1);
    await t.pump(const Duration(milliseconds: 500));
    expect(op(), 1);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('D196: the value is above the steppers, centered, no overflow at 360 x 640', (t) async {
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final (store, _) = await newStore();
    final db = firstWith('dumbbell');
    addCard(store, db);
    logSet(store, db);
    store.setSetLog(db, 0, kg: 102.5, reps: 100);
    await t.pumpWidget(MaterialApp(theme: pumplexTheme(Brightness.dark), home: Scaffold(body: LogStrip(store: store, id: db))));
    await t.pump();
    for (final id in ['kg', 'reps']) {
      final v = t.getRect(find.byKey(ValueKey('log-$id-value')));
      final m = t.getRect(find.byKey(ValueKey('log-$id-minus')));
      final p = t.getRect(find.byKey(ValueKey('log-$id-plus')));
      expect(v.bottom, lessThanOrEqualTo(m.top + 0.5), reason: id);
      expect(m.top, p.top, reason: id);
      expect(m.right, lessThan(p.left), reason: id);
      expect(v.height, greaterThanOrEqualTo(44), reason: id);
      expect((v.center.dx - (m.left + p.right) / 2).abs(), lessThan(1), reason: id);
    }
    expect(t.takeException(), isNull);
  });

  testWidgets('stepper buttons: tap box at least 48 x 44, the strip keeps its height, no overflow at 360 dp', (t) async {
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final (store, _) = await newStore();
    final db = firstWith('dumbbell');
    addCard(store, db);
    logSet(store, db);
    store.setSetLog(db, 0, kg: 102.5, reps: 100);
    await t.pumpWidget(MaterialApp(theme: pumplexTheme(Brightness.dark), home: Scaffold(body: LogStrip(store: store, id: db))));
    await t.pump();
    for (final k in ['log-kg-minus', 'log-kg-plus', 'log-reps-minus', 'log-reps-plus']) {
      final s = t.getSize(find.byKey(ValueKey(k)));
      expect(s.width, greaterThanOrEqualTo(48), reason: k);
      expect(s.height, greaterThanOrEqualTo(44), reason: k);
    }
    // The strip is as high as before the bigger tap boxes (the label, a
    // 34 dp button, 16 dp of padding and gap, the 3 dp borders): a higher
    // strip takes room from the chip rows above it (seen on a 360 x 790 dp
    // phone: the third chip row was cut).
    final label = t.getSize(find.byKey(const ValueKey('log-set'))).height;
    // The pip of set 1 shows, and it is not higher than the label (D107).
    expect(t.getSize(find.byKey(const ValueKey('log-pip-0'))).height, lessThanOrEqualTo(label));
    expect(t.getSize(find.byKey(const ValueKey('log-strip'))).height, label + 100); // D196: the value row (44) is new
    expect(t.takeException(), isNull);
  });

  testWidgets('a bodyweight squat: the strip shows 0 kg and reps; a set saves them', (t) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 2.75;
    t.view.padding = const FakeViewPadding(top: 110, bottom: 146);
    addTearDown(t.view.reset);
    final (store, _) = await newStore();
    final id = firstWith('body only');
    addCard(store, id);
    store.selectExercise(id);
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
    expect(find.byKey(const ValueKey('log-strip')), findsOneWidget);
    expect(store.nextSetLog(id), const SetLog(kg: 0));
    expect(find.descendant(of: find.byKey(const ValueKey('log-kg-value')), matching: find.text('0')), findsOneWidget);
    // Reps work as on a weighted move.
    await t.tap(find.byKey(const ValueKey('log-reps-plus')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('log-reps-plus')));
    await t.pump();
    expect(store.nextSetLog(id), const SetLog(kg: 0, reps: 2, repsTyped: true));
    logSet(store, id);
    await _frames(t, 4);
    expect(store.setLogs(id).single, const SetLog(kg: 0, reps: 2, repsTyped: true));
    // The trail shows the reps only.
    expect(find.text('1 · ×2'), findsOneWidget);
    // Added weight is possible.
    await t.tap(find.byKey(const ValueKey('log-kg-plus')));
    await t.pump();
    expect(store.setLogs(id).single.kg, 2.5);
    // The next set carries the weight and reps; the XP rule is the same as before (not loaded).
    logSet(store, id);
    expect(store.setLogs(id)[1], const SetLog(kg: 2.5, reps: 2));
    expect(store.openSession!.exercises.single.loaded, isFalse);
    expect(t.takeException(), isNull);
  });

  testWidgets('cardio has no strip', (t) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 2.75;
    t.view.padding = const FakeViewPadding(top: 110, bottom: 146);
    addTearDown(t.view.reset);
    final (store, _) = await newStore();
    final id = exerciseCatalog.all.firstWhere((e) => e.category == 'cardio').id;
    addCard(store, id);
    store.selectExercise(id);
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
    expect(find.byKey(const ValueKey('log-strip')), findsNothing);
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

  test('UNDO (D193): the next set gets the undone set\'s kg and reps; the last set leaves 0 sets and the card', () async {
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
    // Undo down to 0 sets: the card and the entry stay, the values wait.
    store.removeSet(db);
    store.removeSet(db);
    expect(store.setsToday(db), 0);
    expect(store.todayIds, contains(db));
    expect(store.openSession!.exercises.single.sets, 0);
    expect(store.openSession!.totalSets, 0);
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
