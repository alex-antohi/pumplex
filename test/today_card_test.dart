// The Today card (D108): the history lines (D159), the "n SETS" count with no
// target, the next-set default per set number, MOVE EARLIER / LATER, SWAP
// EXERCISE keeping the place, and the delete confirm at 0 sets (REMOVE in the
// EDIT sheet, D165).

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/chalk.dart';
import 'fixtures/started.dart';
import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/labels.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/store.dart';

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

  var now = DateTime(2026, 11, 19, 10);
  Future<(LogStore, SharedPreferences)> newStore() async {
    now = DateTime(2026, 11, 19, 10);
    SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile.toJson())});
    final prefs = await SharedPreferences.getInstance();
    return (LogStore(prefs, clock: () => now), prefs);
  }

  String firstWith(String equipment) =>
      exerciseCatalog.all.firstWhere((e) => e.equipment == equipment && e.category != 'cardio').id;

  /// On 19 Nov: [id] 102 kg x 4, then 72 kg x 12. Then it is 21 Nov.
  Future<(LogStore, SharedPreferences)> withLastDay(String id) async {
    final r = await newStore();
    final store = r.$1;
    logSet(store, id);
    store.setSetLog(id, 0, kg: 102, reps: 4);
    logSet(store, id);
    store.setSetLog(id, 1, kg: 72, reps: 12);
    store.finishWorkout(); // the workout of 19 Nov is a past session
    now = DateTime(2026, 11, 21, 10);
    return r;
  }

  List<String> cardIds(LogStore store, int n, [int skip = 0]) =>
      [for (final g in store.chalkCards(const {}).skip(skip).take(n)) g.variants.first.id];

  test('lastDaySets: with no day of this variation, the last day of another variation of the move', () async {
    final card = exerciseCatalog.groups.firstWhere((g) => g.variants.length > 1);
    final (a, b) = (card.variants[0].id, card.variants[1].id);
    final (store, _) = await withLastDay(a);
    expect(store.lastDaySets(b), isNull);
    final last = store.lastDaySets(b, sameMove: true)!;
    expect((last.date, last.sets, last.other), ('2026-11-19', 2, a));
    // The variation's own day wins, with no other id.
    expect(store.lastDaySets(a, sameMove: true)!.other, isNull);
  });

  test('lastDaysSets: newest first, at most 3, this variation wins per day', () async {
    final card = exerciseCatalog.groups.firstWhere((g) => g.variants.length > 1);
    final (a, b) = (card.variants[0].id, card.variants[1].id);
    final (store, _) = await newStore();
    for (final (day, id) in [(10, a), (12, b), (14, a), (16, a), (17, b)]) {
      now = DateTime(2026, 11, day, 10);
      logSet(store, id);
      store.setSetLog(id, 0, kg: day.toDouble(), reps: 5);
      if (day == 16) {
        logSet(store, b); // both variations on 16 Nov: a wins
      }
      store.finishWorkout();
    }
    now = DateTime(2026, 11, 21, 10);
    expect([for (final d in store.lastDaysSets(a)) d.date], ['2026-11-16', '2026-11-14', '2026-11-10']);
    final move = store.lastDaysSets(a, sameMove: true);
    expect([for (final d in move) (d.date, d.other)], [('2026-11-17', b), ('2026-11-16', null), ('2026-11-14', null)]);
    expect(store.lastDaysSets(a, days: 5, sameMove: true).length, 5);
    expect(store.lastDaysSets(a, days: 1).single.date, '2026-11-16');
    expect(store.lastDaySets(a, sameMove: true)!.date, '2026-11-16');
  });

  test('lastDaySets: the newest day before today, with all its sets', () async {
    final id = firstWith('barbell');
    final (store, _) = await withLastDay(id);
    final last = store.lastDaySets(id)!;
    expect(last.date, '2026-11-19');
    expect(last.sets, 2);
    expect([for (final l in last.log) (l.kg, l.reps)], [(102.0, 4), (72.0, 12)]);
    expect(store.lastDaySets(firstWith('dumbbell')), isNull);
    // Today's own sets are not "last time".
    logSet(store, id);
    expect(store.lastDaySets(id)!.date, '2026-11-19');
    // A workout finished earlier the same day counts (D159, data-schema 7.4).
    now = DateTime(2026, 11, 19, 12);
    expect(store.lastDaySets(id)!.date, '2026-11-19');
  });

  test('a bodyweight move logs from 0 kg and keeps its sets as the last time', () async {
    final (store, _) = await newStore();
    final body = firstWith('body only');
    for (var i = 0; i < 3; i++) {
      logSet(store, body);
    }
    store.finishWorkout();
    now = DateTime(2026, 11, 21, 10);
    final last = store.lastDaySets(body)!;
    expect((last.sets, last.log.every((l) => l.kg == 0)), (3, true));
  });

  test('next-set default: set k starts with set k of the last day, then the set before', () async {
    final id = firstWith('barbell');
    final (store, _) = await withLastDay(id);
    expect(store.nextSetLog(id), const SetLog(kg: 102, reps: 4));
    logSet(store, id);
    expect(store.setLogs(id)[0], const SetLog(kg: 102, reps: 4));
    expect(store.nextSetLog(id), const SetLog(kg: 72, reps: 12));
    logSet(store, id);
    expect(store.setLogs(id)[1], const SetLog(kg: 72, reps: 12));
    // Past the last day's sets: the present carry rule.
    store.setSetLog(id, 1, kg: 80);
    logSet(store, id);
    expect(store.setLogs(id)[2], const SetLog(kg: 80, reps: 12));
  });

  test('moveInToday: one place, stops at the ends, saves the whole list, the carousel follows', () async {
    final (store, prefs) = await newStore();
    final [a, b, c] = cardIds(store, 3);
    addCard(store, a);
    addCard(store, b);
    addCard(store, c);
    store.moveInToday(b, -1);
    expect(store.todayIds, [b, a, c]);
    expect(store.pickedCard, b);
    store.moveInToday(b, -1); // already first
    expect(store.todayIds, [b, a, c]);
    store.moveInToday(b, 1);
    store.moveInToday(b, 1);
    expect(store.todayIds, [a, c, b]);
    // An exercise in Today only by its sets is saved into the list.
    final d = cardIds(store, 1, 5).single;
    logSet(store, d);
    store.moveInToday(d, -1);
    expect(store.todayIds, [a, c, d, b]);
    expect(jsonDecode(prefs.getString(LogStore.openSessionKey)!)['moves'], [a, c, d, b]);
  });

  test('SWAP: the next CHALK plus takes the place of the target; its sets go; the swap clears', () async {
    final (store, _) = await newStore();
    final [a, b, c, d, e] = cardIds(store, 5);
    addCard(store, a);
    addCard(store, b);
    addCard(store, c);
    logSet(store, b);
    store.startSwap(b);
    addCard(store, d);
    expect(store.todayIds, [a, d, c]);
    expect(store.setsToday(b), 0);
    expect(store.pickedCard, d);
    expect(store.swapTarget, isNull);
    addCard(store, e); // a plain plus again: the end
    expect(store.todayIds, [a, d, c, e]);
    // The target clears with no pick.
    store.startSwap(a);
    store.clearSwap();
    addCard(store, b);
    expect(store.todayIds, [a, d, c, e, b]);
  });

  Future<void> openApp(WidgetTester t, LogStore store) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 2.75;
    t.view.padding = const FakeViewPadding(top: 110, bottom: 146);
    addTearDown(t.view.reset);
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
    if (find.byKey(const ValueKey('intro-card')).evaluate().isNotEmpty) {
      await t.pump(const Duration(milliseconds: 4100));
      await _frames(t, 4);
    }
  }

  testWidgets('the card: the last session (date, weight, reps, sets), "n SETS" with no target, no chips, EDIT sheet', (t) async {
    final id = firstWith('barbell');
    final (store, _) = await withLastDay(id);
    addCard(store, id);
    store.selectExercise(id);
    await openApp(t, store);
    // The history line (D159): the date of the last session, then its sets.
    expect(find.text('19 NOV'), findsOneWidget);
    expect(find.text('102×4 · 72×12'), findsOneWidget);
    expect(find.byKey(const ValueKey('last-time-label')), findsOneWidget);
    expect(find.byKey(const ValueKey('last-time-sets')), findsOneWidget);
    expect(find.byKey(const ValueKey('card-set-count')), findsNothing);
    expect(find.textContaining('/ 2'), findsNothing);
    expect(
        find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('mod-row-')),
        findsNothing);
    final box = t.getRect(find.byKey(const ValueKey('mod-area')));
    await t.tap(find.byKey(const ValueKey('world-object')));
    await _frames(t, 70);
    expect(t.getRect(find.byKey(const ValueKey('mod-area'))), box, reason: 'the card does not jump');
    expect(find.descendant(of: find.byKey(const ValueKey('card-set-count')), matching: find.text('1 SET')), findsOneWidget);
    expect(find.byKey(const ValueKey('undo-chip')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('world-object')));
    await _frames(t, 70);
    expect(find.descendant(of: find.byKey(const ValueKey('card-set-count')), matching: find.text('2 SETS')), findsOneWidget);
    // UNDO on the stage front takes the newest set back (D164).
    await t.tap(find.byKey(const ValueKey('undo-chip')));
    await _frames(t, 20);
    expect(store.setsToday(id), 1);
    expect(find.descendant(of: find.byKey(const ValueKey('card-set-count')), matching: find.text('1 SET')), findsOneWidget);
    // EDIT: a 44 dp button; the sheet has the buttons.
    expect(t.getSize(find.byKey(const ValueKey('today-edit'))).height, greaterThanOrEqualTo(44));
    await t.tap(find.byKey(const ValueKey('today-edit')));
    await _frames(t, 10);
    expect(find.byKey(const ValueKey('edit-swap')), findsOneWidget);
    expect(find.byKey(const ValueKey('edit-earlier')), findsOneWidget);
    expect(find.byKey(const ValueKey('edit-remove')), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  Future<void> openPhone(WidgetTester t, LogStore store, double scale) async {
    t.view.physicalSize = const Size(360 * 3, 790 * 3);
    t.view.devicePixelRatio = 3;
    t.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
    if (find.byKey(const ValueKey('intro-card')).evaluate().isNotEmpty) {
      await t.pump(const Duration(milliseconds: 4100));
      await _frames(t, 4);
    }
  }

  for (final scale in [1.0, 1.3, 1.6]) {
    testWidgets('the past-session date is whole and the line does not overflow at text scale $scale', (t) async {
      final id = firstWith('barbell');
      final (store, _) = await newStore();
      for (final (kg, reps) in [(60.0, 8), (62.5, 6), (62.5, 5), (65.0, 4)]) {
        logSet(store, id);
        store.setSetLog(id, store.setLogs(id).length - 1, kg: kg, reps: reps);
      }
      store.finishWorkout();
      now = DateTime(2026, 11, 21, 10);
      addCard(store, id);
      store.selectExercise(id);
      await openPhone(t, store, scale);
      final label = find.byKey(const ValueKey('last-time-label'));
      expect(label, findsOneWidget);
      final date = t.renderObject<RenderParagraph>(find.descendant(of: label, matching: find.byType(RichText)));
      expect(date.size.width, greaterThanOrEqualTo(date.getMaxIntrinsicWidth(double.infinity)));
      expect(find.byKey(const ValueKey('last-time-sets')), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('world-object')));
      await _frames(t, 70);
      final para = t.renderObject<RenderParagraph>(
          find.descendant(of: find.byKey(const ValueKey('card-set-count')), matching: find.byType(RichText)).first);
      expect(para.didExceedMaxLines, isFalse);
      final ex = t.takeException();
      if (ex != null) debugPrint(ex.toString());
      expect(ex, isNull);
    });
  }

  testWidgets('history lines (D159): none with no past session; a workout finished earlier today counts; two on one day: the newest first', (t) async {
    final id = firstWith('barbell');
    final (store, _) = await newStore(); // 19 Nov
    // No history: no line, no overflow.
    addCard(store, id);
    store.selectExercise(id);
    await openApp(t, store);
    // No navigation bar (the phone's bars are hidden, D81): with it, the
    // card (shorter since the sign strip and the stage front, D163, D164)
    // has room for one history line only.
    t.view.padding = const FakeViewPadding(top: 110);
    await _frames(t);
    expect(find.byKey(const ValueKey('last-time-label')), findsNothing);
    expect(find.byKey(const ValueKey('last-time-sets')), findsNothing);
    expect(t.takeException(), isNull);
    // A workout finished earlier today: 50 kg x 5.
    store.addSet(id);
    store.setSetLog(id, 0, kg: 50, reps: 5);
    store.finishWorkout();
    // A second workout the same day: 60 kg x 3, finished later.
    now = DateTime(2026, 11, 19, 18);
    startWorkout(store, [id], {id: 1});
    store.setSetLog(id, 0, kg: 60, reps: 3);
    store.finishWorkout();
    expect(store.history.length, 2);
    // A new workout: the card shows today's date and the newest session first.
    now = DateTime(2026, 11, 19, 20);
    startWorkout(store, [id]);
    store.selectExercise(id);
    await _frames(t);
    expect(t.widget<Text>(find.byKey(const ValueKey('last-time-label'))).data, '19 NOV');
    expect(t.widget<Text>(find.byKey(const ValueKey('last-time-sets'))).data, '60×3');
    expect(find.text('50×5'), findsOneWidget); // the older one on the next line
    expect(t.takeException(), isNull);
  });

  testWidgets('history lines at 360 dp, text scale 1.6, Romanian: no overflow', (t) async {
    I18n.instance.useJson(langFiles, lang: 'ro');
    final id = firstWith('barbell');
    final (store, _) = await newStore();
    for (var d = 10; d <= 18; d += 2) {
      now = DateTime(2026, 11, d, 10);
      startWorkout(store, [id], {id: 4});
      for (var k = 0; k < 4; k++) {
        store.setSetLog(id, k, kg: 102.5 + k, reps: 12);
      }
      store.finishWorkout();
    }
    now = DateTime(2026, 11, 21, 10);
    addCard(store, id);
    store.selectExercise(id);
    await openPhone(t, store, 1.6);
    expect(find.byKey(const ValueKey('last-time-label')), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  for (final lang in ['ro', 'en']) {
    testWidgets('tag shows a name once when body and muscle match ($lang)', (t) async {
      I18n.instance.useJson(langFiles, lang: lang);
      final same = exerciseCatalog.all.where((e) => e.category != 'cardio').firstWhere(
          (e) => bodyPartLabel(ChalkIndex.of(exerciseCatalog).tagsOf(e).part!.id).toLowerCase() == muscleLabel(e.muscle).toLowerCase(),
          orElse: () => throw StateError('no matching move'));
      final (store, _) = await newStore();
      addCard(store, same.id);
      store.selectExercise(same.id);
      await openApp(t, store);
      final label = bodyPartLabel(ChalkIndex.of(exerciseCatalog).tagsOf(same).part!.id).toUpperCase();
      expect(find.descendant(of: find.byKey(const ValueKey('card-info-body')), matching: find.text(label)), findsOneWidget);
    });
  }

  testWidgets('delete asks also at 0 sets; REMOVE is only in the EDIT sheet (D165)', (t) async {
    final (store, _) = await newStore();
    final id = firstWith('dumbbell');
    addCard(store, id);
    store.selectExercise(id);
    await openApp(t, store);
    expect(find.byKey(const ValueKey('today-remove')), findsNothing);
    Future<void> remove() async {
      await t.tap(find.byKey(const ValueKey('today-edit')));
      await _frames(t, 10);
      await t.ensureVisible(find.byKey(const ValueKey('edit-remove')));
      await t.tap(find.byKey(const ValueKey('edit-remove')));
      await _frames(t, 10);
    }

    await remove();
    expect(find.text('REMOVE FROM TODAY?'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('today-remove-cancel')));
    await _frames(t, 10);
    expect(store.todayIds, [id]);
    await remove();
    await t.tap(find.byKey(const ValueKey('today-remove-confirm')));
    await _frames(t, 10);
    expect(store.todayIds, isEmpty);
  });
}
