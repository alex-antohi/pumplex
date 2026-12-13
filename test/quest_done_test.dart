// FINISH and CANCEL (D151): the FINISH and EXIT signs (D163), the confirm, the card, the
// KEEP / SAVE AS sheet, the results state (D281); no WORKOUT DONE tag (D156).

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/exercises.dart';
import 'fixtures/started.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/game/plan.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/labels.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/views/profile.dart';
import 'package:gym_app/views/set_log.dart' show hasWeight;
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

const _button = ValueKey('complete-quest');
const _cancel = ValueKey('cancel-workout');
const _card = ValueKey('level-burst');
const _backHome = ValueKey('dialogue-back-home');

void main() {
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  setUp(() => I18n.instance.useJson(langFiles));
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));

  final now = DateTime(2026, 11, 21, 10);

  Future<(LogStore, SharedPreferences)> fresh() async {
    SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile.toJson())});
    final prefs = await SharedPreferences.getInstance();
    return (LogStore(prefs, clock: () => now), prefs);
  }

  void phone(WidgetTester t) {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 2.75;
    addTearDown(t.view.reset);
  }

  test('both languages have the keys', () {
    for (final lang in I18n.languages) {
      final m = jsonDecode(langFiles[lang]!) as Map;
      for (final k in ['button', 'cancel', 'finishTitle', 'cancelTitle', 'cancelYes', 'title', 'keepTitle', 'saveTitle', 'keep', 'save', 'nope', 'full']) {
        expect(m.containsKey('questDone.$k'), isTrue, reason: '$lang $k');
      }
      expect(m.containsKey('questDone.joke.1'), isFalse, reason: lang);
    }
  });

  test('the tag key is gone in both languages (D156)', () {
    for (final lang in I18n.languages) {
      expect((jsonDecode(langFiles[lang]!) as Map).containsKey('questDone.tag'), isFalse, reason: lang);
    }
  });

  test('every card with a set makes FINISH loud; FINISH gives no XP bonus', () async {
    final (s, _) = await fresh();
    openSideQuest(s);
    final ids = s.todayIds;
    logSet(s, ids.first);
    expect(s.allTodayCardsHaveSets, ids.length == 1);
    final xp = s.totalXp;
    for (final id in ids) {
      if (s.setsToday(id) == 0) logSet(s, id);
    }
    expect(s.allTodayCardsHaveSets, isTrue);
    final all = s.totalXp;
    expect(all, greaterThan(xp));
    s.finishWorkout();
    expect(s.totalXp, all);
  });

  test('saveTodayAsDay adds a plan day; the open session is now started from it', () async {
    final (s, _) = await fresh();
    openSideQuest(s);
    logSet(s, s.todayIds.first);
    final kind = dayKindOf([for (final id in s.todayIds) exerciseCatalog.byId[id]!]);
    final d = s.saveTodayAsDay(kind);
    expect(d, isNotNull);
    expect(s.plan!.days.last.exercises, s.todayIds);
    expect(s.questToday?.id, d!.id);
    s.finishWorkout();
    expect(s.history.single.from?.planDayId, d.id);
  });

  test('the backup has no quest_done_v1 any more (version 8)', () async {
    final (s, _) = await fresh();
    openSideQuest(s);
    logSet(s, s.todayIds.first);
    s.finishWorkout();
    final file = jsonDecode(s.backupJson()) as Map<String, dynamic>;
    expect(file.containsKey(LogStore.questDoneKey), isFalse);
    expect(file['version'], 8);
  });

  Future<void> confirm(WidgetTester t, String prefix, {bool yes = true}) async {
    expect(find.byKey(ValueKey('$prefix-dialog')), findsOneWidget);
    await t.tap(find.byKey(ValueKey(yes ? '$prefix-confirm' : '$prefix-cancel')));
    await _frames(t, 4);
  }

  testWidgets('FINISH and CANCEL show from the first set, also on ADD EXERCISE; FINISH asks first; SAVE AS, results, then HOME with no tag', (t) async {
    phone(t);
    final (s, _) = await fresh();
    openSideQuest(s);
    await t.pumpWidget(GymApp(store: s));
    await _frames(t);
    expect(find.byKey(_button), findsNothing);
    expect(find.byKey(_cancel), findsNothing);
    await t.tap(find.byKey(const ValueKey('dialogue-done')));
    await _frames(t);
    expect(find.byKey(_button), findsOneWidget);
    expect(find.byKey(_cancel), findsOneWidget);
    expect(find.text('FINISH'), findsOneWidget);
    expect(find.text('EXIT'), findsOneWidget); // the EXIT sign is CANCEL (D163)
    // The ADD EXERCISE card (the last one) has both too.
    final ids = s.todayIds;
    s.selectExercise(ids.last); // no dots in a workout (D277)
    await _frames(t);
    await t.drag(find.byKey(const ValueKey('exercise-card')), const Offset(-300, 0));
    await _frames(t);
    expect(find.byKey(const ValueKey('today-empty-card')), findsOneWidget);
    expect(find.byKey(_button), findsOneWidget);
    expect(find.byKey(_cancel), findsOneWidget);
    for (final id in ids) {
      if (s.setsToday(id) == 0) logSet(s, id);
    }
    await _frames(t);
    expect(s.allTodayCardsHaveSets, isTrue);
    expect(t.getSize(find.byKey(_button)).height, greaterThanOrEqualTo(44));
    expect(t.getSize(find.byKey(_cancel)).height, greaterThanOrEqualTo(44));
    // No: the workout stays.
    await t.tap(find.byKey(_button));
    await _frames(t, 4);
    await confirm(t, 'finish', yes: false);
    expect(s.started, isTrue);
    expect(find.byKey(_card), findsNothing);
    // Yes: no card; the sheet first (D281).
    await t.tap(find.byKey(_button));
    await _frames(t, 4);
    await confirm(t, 'finish');
    expect(find.byKey(_card), findsNothing);
    expect(find.byKey(_backHome), findsNothing);
    // No quest day: SAVE AS.
    expect(find.text('SAVE AS A PLAN DAY?'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('quest-save')));
    await _frames(t);
    expect(s.plan?.days.length, 1);
    expect(find.text('SAVE AS A PLAN DAY?'), findsNothing);
    // The results state, then BACK HOME.
    expect(s.started, isFalse);
    expect(find.text('WORKOUT COMPLETE!'), findsOneWidget);
    expect(find.byKey(const ValueKey('dialogue-done')), findsNothing);
    expect(find.byKey(_button), findsNothing);
    await t.tap(find.byKey(_backHome));
    await _frames(t);
    // HOME, NOT STARTED: no tag, no FINISH, no CANCEL; LOG SET again.
    expect(s.history.single.totalSets, ids.length);
    expect(find.byKey(const ValueKey('quest-done-tag')), findsNothing);
    expect(find.byKey(_button), findsNothing);
    expect(find.byKey(_cancel), findsNothing);
    expect(s.questToday, isNull);
    expect(find.byKey(const ValueKey('dialogue-done')), findsOneWidget);
  });

  testWidgets('with no set there is no FINISH and nothing is saved; UNDO of the only set goes back to that (Q35, D374, D380)', (t) async {
    phone(t);
    final (s, _) = await fresh();
    s.setPlan(Plan(starterCycle('paladin', 3)));
    s.openCard(s.plan!.days.first.id);
    await t.pumpWidget(GymApp(store: s));
    await _frames(t);
    expect(find.byKey(_button), findsNothing);
    await t.tap(find.byKey(const ValueKey('dialogue-done')));
    await _frames(t);
    expect(find.byKey(_button), findsOneWidget);
    s.undoNewestSet();
    await _frames(t);
    expect(find.byKey(_button), findsNothing);
    expect(find.byKey(_cancel), findsNothing);
    expect(s.started, isFalse);
    expect(s.history, isEmpty);
    expect(find.byKey(const ValueKey('exercise-card')), findsOneWidget);
  });

  testWidgets("CANCEL asks first; yes: the sets and their XP go, HOME opens on today's day, the day it was started from is a row", (t) async {
    phone(t);
    final (s, _) = await fresh();
    s.setPlan(Plan(starterCycle('paladin', 3)));
    final days = s.plan!.days;
    // Started from the second card (OR), not NEXT UP.
    s.openCard(days[1].id);
    logSet(s, s.todayIds.first);
    logSet(s, s.todayIds.first);
    await t.pumpWidget(GymApp(store: s));
    await _frames(t);
    await t.tap(find.byKey(_cancel));
    await _frames(t, 4);
    expect(find.text('2 SETS GO, WITH THEIR XP.'), findsOneWidget);
    await confirm(t, 'cancel', yes: false);
    expect(s.started, isTrue);
    expect(s.openSession!.totalSets, 2);
    await t.tap(find.byKey(_cancel));
    await _frames(t, 4);
    await confirm(t, 'cancel');
    await _frames(t);
    expect(s.started, isFalse);
    expect(s.totalXp, 0);
    expect(s.history, isEmpty);
    expect(t.widget<Text>(find.byKey(const ValueKey('day-title'))).data, planDayLabel(days[0], s.plan).toUpperCase());
    expect(find.byKey(ValueKey('day-row-${days[1].id}')), findsOneWidget);
    expect(find.byKey(_button), findsNothing);
    expect(find.byKey(_cancel), findsNothing);
  });

  testWidgets('CANCEL of a workout started from the picked moves: HOME shows that card again (Q22)', (t) async {
    phone(t);
    final (s, _) = await fresh();
    final ids = exerciseCatalog.byId.keys.take(2).toList();
    s.addToToday(ids[0]);
    s.addToToday(ids[1]);
    await t.pumpWidget(GymApp(store: s));
    await _frames(t);
    expect(s.started, isFalse);
    await t.tap(find.byKey(const ValueKey('dialogue-done')));
    await _frames(t);
    expect(s.started, isTrue);
    expect(s.todayIds, ids);
    await t.tap(find.byKey(_cancel));
    await _frames(t, 4);
    await confirm(t, 'cancel');
    await _frames(t);
    expect(s.started, isFalse);
    expect(s.pickedMoves, ids);
    expect(find.text('FREE WORKOUT'), findsOneWidget);
    expect(find.byKey(const ValueKey('dialogue-done')), findsOneWidget);
    expect(find.byKey(const ValueKey('today-open-chalk')), findsNothing);
  });

  testWidgets('KEEP sheet only when the workout changed from the plan day', (t) async {
    phone(t);
    final (s, _) = await fresh();
    s.setPlan(Plan(starterCycle('paladin', 3)));
    final day = s.plan!.days.first;
    s.openCard(day.id);
    logSet(s, s.todayIds.first);
    await t.pumpWidget(GymApp(store: s));
    await _frames(t);
    // Same as the plan: no sheet.
    await t.tap(find.byKey(_button));
    await _frames(t, 4);
    await confirm(t, 'finish');
    await _frames(t);
    expect(find.text('KEEP CHANGES FOR NEXT TIME?'), findsNothing);
    expect(find.text('SAVE AS A PLAN DAY?'), findsNothing);
    expect(s.started, isFalse);
    expect(find.byKey(_backHome), findsOneWidget);
  });

  testWidgets('KEEP sheet when changed; KEEP saves the list', (t) async {
    phone(t);
    final (s, _) = await fresh();
    s.setPlan(Plan(starterCycle('paladin', 3)));
    final day = s.plan!.days.first;
    s.openCard(day.id);
    final other = exerciseCatalog.byId.keys.firstWhere((id) => !s.todayIds.contains(id));
    s.addSet(other); // an exercise off the plan day joins its card
    expect(s.todayDiffersFromQuest, isTrue);
    await t.pumpWidget(GymApp(store: s));
    await _frames(t);
    await t.tap(find.byKey(_button));
    await _frames(t, 4);
    await confirm(t, 'finish');
    await _frames(t);
    expect(find.text('KEEP CHANGES FOR NEXT TIME?'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('quest-keep')));
    await _frames(t);
    expect(s.plan!.dayById(day.id)!.exercises, contains(other));
    // Then the workout ends: a past session, its results.
    expect(find.byKey(_backHome), findsOneWidget);
    expect(s.openSession, isNull);
    expect(s.started, isFalse);
    expect(s.allSets(other), 1);
  });

  String bubble(WidgetTester t) => t.widget<Text>(find.byKey(const ValueKey('coach-line'))).data!;

  Future<void> finish(WidgetTester t) async {
    await t.tap(find.byKey(_button));
    await _frames(t, 4);
    await confirm(t, 'finish');
    await _frames(t);
  }

  /// A plan day done once with 2 sets at 60 kg, then started again: the
  /// first move has a heavier set, one set more in all.
  Future<(LogStore, String)> secondRound() async {
    final (s, _) = await fresh();
    s.setPlan(Plan(starterCycle('paladin', 3)));
    final day = s.plan!.days.first;
    s.openCard(day.id);
    final id = s.todayIds.firstWhere((id) => hasWeight(s, id));
    void log(double kg) {
      s.setNextSetLog(id, kg: kg, reps: 5);
      s.addSet(id);
    }

    log(60);
    log(60);
    s.finishWorkout();
    // The next plan day round: back to this one.
    s.openCard(day.id);
    log(62.5);
    log(50);
    log(50);
    return (s, id);
  }

  testWidgets('results: sets against last time, the new best, the next day (D281, D282)', (t) async {
    phone(t);
    final (s, id) = await secondRound();
    final name = displayName(exerciseCatalog.byId[id]!);
    await t.pumpWidget(GymApp(store: s));
    await _frames(t);
    await finish(t);
    final day = planDayLabel(s.plan!.days.first, s.plan).toUpperCase();
    final next = planDayLabel(s.nextPlanDay!, s.plan).toUpperCase();
    expect(bubble(t), '$day: 3 sets, 1 more than last time.\nNew best on $name: 62.5 kg.\nNext up: $next.');
    expect(find.text('3 SETS · 1 EXERCISE · +${sessionXp(s, s.history.first)} XP'), findsOneWidget);
    expect(find.text('BACK HOME'), findsOneWidget);
    expect(find.text('SEE SESSION'), findsOneWidget);
    await t.tap(find.byKey(_backHome));
    await _frames(t);
    expect(find.byKey(const ValueKey('dialogue-done')), findsOneWidget);
    expect(find.byKey(_backHome), findsNothing);
    expect(find.byKey(const ValueKey('result-title')), findsNothing);
  });

  testWidgets('results: SEE SESSION opens this session in the profile; back goes to HOME', (t) async {
    phone(t);
    final (s, _) = await secondRound();
    await t.pumpWidget(GymApp(store: s));
    await _frames(t);
    await finish(t);
    await t.tap(find.byKey(const ValueKey('dialogue-see-session')));
    await _frames(t);
    final detail = t.widget<SessionDetail>(find.byType(SessionDetail));
    expect(detail.session.id, s.history.first.id);
    for (var i = 0; i < 3; i++) {
      await t.binding.handlePopRoute();
      await _frames(t);
    }
    expect(find.byKey(const ValueKey('dialogue-done')), findsOneWidget);
    expect(find.byKey(_backHome), findsNothing);
  });

  testWidgets('results: the phone back button goes to HOME', (t) async {
    phone(t);
    final (s, _) = await secondRound();
    await t.pumpWidget(GymApp(store: s));
    await _frames(t);
    await finish(t);
    await t.binding.handlePopRoute();
    await _frames(t);
    expect(find.byKey(const ValueKey('dialogue-done')), findsOneWidget);
    expect(find.byKey(_backHome), findsNothing);
  });

  testWidgets('results after SAVE AS still compare with last time', (t) async {
    phone(t);
    final (s, _) = await fresh();
    final id = exerciseCatalog.byId.keys.first;
    startWorkout(s, [id]);
    s.addSet(id);
    s.finishWorkout();
    s.openCard(LogStore.lastKey);
    s.addSet(id);
    s.addSet(id);
    await t.pumpWidget(GymApp(store: s));
    await _frames(t);
    await finish(t);
    await t.tap(find.byKey(const ValueKey('quest-save')));
    await _frames(t);
    expect(bubble(t), contains('1 more than last time.'));
  });

  testWidgets('results fit with many new bests at 360 x 780, font scale 1.6, Romanian', (t) async {
    t.view.physicalSize = const Size(360 * 3, 780 * 3);
    t.view.devicePixelRatio = 3;
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearAllTestValues);
    I18n.instance.setLanguage('ro');
    addTearDown(() => I18n.instance.setLanguage('en'));
    final (s, _) = await fresh();
    final ids = exerciseCatalog.byId.values.where((m) => m.equipment == 'barbell').take(8).map((m) => m.id).toList();
    void round(double kg) {
      startWorkout(s, ids);
      for (final id in ids) {
        s.setNextSetLog(id, kg: kg, reps: 5);
        s.addSet(id);
      }
    }

    round(50);
    s.finishWorkout();
    round(60);
    await t.pumpWidget(GymApp(store: s));
    await _frames(t);
    await finish(t);
    await t.tap(find.byKey(const ValueKey('quest-nope')));
    await _frames(t);
    expect(t.takeException(), isNull);
    expect('Record nou la'.allMatches(bubble(t)).length, 8);
    expect(t.renderObject<RenderParagraph>(find.byKey(const ValueKey('coach-line'))).didExceedMaxLines, isFalse);
    final box = t.getRect(find.byKey(const ValueKey('coach-bubble')));
    expect(box.bottom, lessThanOrEqualTo(t.getRect(find.byKey(const ValueKey('exercise-part'))).top));
  });

  testWidgets('results fit at 360 x 780, font scale 1.6, Romanian', (t) async {
    t.view.physicalSize = const Size(360 * 3, 780 * 3);
    t.view.devicePixelRatio = 3;
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearAllTestValues);
    I18n.instance.setLanguage('ro');
    addTearDown(() => I18n.instance.setLanguage('en'));
    final (s, _) = await secondRound();
    await t.pumpWidget(GymApp(store: s));
    await _frames(t);
    await finish(t);
    expect(t.takeException(), isNull);
    expect(find.text('ÎNAPOI ACASĂ'), findsOneWidget);
    expect(bubble(t), contains('Record nou la'));
    final box = t.getRect(find.byKey(const ValueKey('coach-bubble')));
    expect(box.bottom, lessThanOrEqualTo(t.getRect(find.byKey(const ValueKey('exercise-part'))).top));
  });

  testWidgets('fits at 360 dp, font scale 1.6, Romanian', (t) async {
    t.view.physicalSize = const Size(360 * 3, 740 * 3);
    t.view.devicePixelRatio = 3;
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearAllTestValues);
    I18n.instance.setLanguage('ro');
    addTearDown(() => I18n.instance.setLanguage('en'));
    final (s, _) = await fresh();
    openSideQuest(s);
    logSet(s, s.todayIds.first);
    await t.pumpWidget(GymApp(store: s));
    await _frames(t);
    expect(find.byKey(_button), findsOneWidget);
    expect(find.byKey(_cancel), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
