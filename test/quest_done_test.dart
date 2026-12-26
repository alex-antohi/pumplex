// FINISH (D376): the sign (D163), the SAVE / DISCARD / KEEP GOING question, the
// HOME with the result lines (D378) with no plan question (D387); no WORKOUT
// DONE tag (D156).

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
import 'package:gym_app/pumplex.dart' show BrutalButton;
import 'package:gym_app/i18n.dart';
import 'package:gym_app/labels.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/store.dart';
import 'swipe_log.dart';
import 'fixtures/plan_days.dart';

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

/// No working FINISH: before the first set it shows greyed and takes no tap (owner, 16 Dec 2026).
void _noFinish(WidgetTester t) {
  final f = find.byKey(_button);
  if (f.evaluate().isEmpty) return;
  expect(t.widget<BrutalButton>(f).onTap, isNull, reason: 'FINISH is greyed with no set');
}
const _cancel = ValueKey('cancel-workout'); // the EXIT sign: gone (D376)
const _card = ValueKey('level-burst');
const _backHome = ValueKey('dialogue-back-home'); // the results state: gone (D378)

void main() {
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  setUp(() => I18n.instance.useJson(langFiles));
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));

  final now = DateTime(2026, 11, 21, 10);

  /// FINISH is at the end of the list (D451): scroll to it, then tap.
  Future<void> tapFinish(WidgetTester t) async {
    await t.ensureVisible(find.byKey(_button));
    await t.pump();
    await t.tap(find.byKey(_button));
  }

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
      for (final k in ['button', 'finishTitle', 'discard', 'keepGoing']) {
        expect(m.containsKey('questDone.$k'), isTrue, reason: '$lang $k');
      }
      // The plan question went with its sheet (D387).
      for (final k in ['keepTitle', 'saveTitle', 'keep', 'save', 'nope', 'full']) {
        expect(m.containsKey('questDone.$k'), isFalse, reason: '$lang $k');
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

  test('the backup has no quest_done_v1 any more (version 9)', () async {
    final (s, _) = await fresh();
    openSideQuest(s);
    logSet(s, s.todayIds.first);
    s.finishWorkout();
    final file = jsonDecode(s.backupJson()) as Map<String, dynamic>;
    expect(file.containsKey('quest_done_v1'), isFalse);
    expect(file['version'], 9);
  });

  /// FINISH's question: [choice] is save, discard or keep.
  Future<void> confirm(WidgetTester t, [String choice = 'save']) async {
    expect(find.byKey(const ValueKey('finish-dialog')), findsOneWidget);
    await t.tap(find.byKey(ValueKey('finish-$choice')));
    await _frames(t, 4);
  }

  String bubble(WidgetTester t) => t.widget<Text>(find.byKey(const ValueKey('coach-line'))).data!;

  testWidgets('FINISH shows from the first set, also on ADD EXERCISE; it asks first; SAVE, then HOME with no tag', (t) async {
    phone(t);
    final (s, _) = await fresh();
    openSideQuest(s);
    await t.pumpWidget(GymApp(store: s));
    await _frames(t);
    _noFinish(t);
    expect(find.byKey(_cancel), findsNothing);
    await swipeLog(t, settle: false);
    await _frames(t);
    expect(find.byKey(_button), findsOneWidget);
    expect(find.byKey(_cancel), findsNothing);
    expect(find.text('FINISH'), findsOneWidget);
    expect(find.text('EXIT'), findsNothing);
    // The end of the list has both ADD EXERCISE and FINISH (D451).
    final ids = s.todayIds;
    final end = find.byKey(const ValueKey('list-end'));
    expect(find.descendant(of: end, matching: find.byKey(const ValueKey('today-open-chalk'))), findsOneWidget);
    expect(find.descendant(of: end, matching: find.byKey(_button)), findsOneWidget);
    // The level-up card of the first set closes by itself.
    await t.pump(const Duration(seconds: 5));
    await _frames(t);
    for (final id in ids) {
      if (s.setsToday(id) == 0) logSet(s, id);
    }
    await _frames(t);
    expect(s.allTodayCardsHaveSets, isTrue);
    expect(t.getSize(find.byKey(_button)).height, greaterThanOrEqualTo(44));
    // KEEP GOING: the workout stays.
    await tapFinish(t);
    await _frames(t, 4);
    await confirm(t, 'keep');
    expect(s.started, isTrue);
    expect(find.byKey(_card), findsNothing);
    // SAVE: no card and no plan question (D387).
    await tapFinish(t);
    await _frames(t, 4);
    await confirm(t);
    await _frames(t);
    expect(find.byKey(_card), findsNothing);
    expect(find.byKey(_backHome), findsNothing);
    expect(find.byKey(const ValueKey('quest-save')), findsNothing);
    expect(s.plan, isNull);
    // HOME, NOT STARTED: no results state, no tag, no FINISH; LOG SET again.
    expect(s.started, isFalse);
    expect(find.text('WORKOUT COMPLETE!'), findsNothing);
    expect(find.byKey(_backHome), findsNothing);
    expect(s.history.single.totalSets, ids.length);
    expect(find.byKey(const ValueKey('quest-done-tag')), findsNothing);
    _noFinish(t);
    expect(find.byKey(_cancel), findsNothing);
    expect(s.questToday, isNull);
    expect(find.byKey(const ValueKey('dialogue-done')), findsNothing);
  });

  testWidgets('with no set there is no FINISH and nothing is saved; the only set removed goes back to that (Q35, D374, D380)', (t) async {
    phone(t);
    final (s, _) = await fresh();
    s.setPlan(Plan(starterCycle('paladin', 3)));
    s.openCard(s.plan!.days.first.id);
    await t.pumpWidget(GymApp(store: s));
    await _frames(t);
    _noFinish(t);
    await swipeLog(t, settle: false);
    await _frames(t);
    expect(find.byKey(_button), findsOneWidget);
    s.removeSet(s.todayIds.first);
    await _frames(t);
    _noFinish(t);
    expect(find.byKey(_cancel), findsNothing);
    expect(s.started, isFalse);
    expect(s.history, isEmpty);
    expect(find.byKey(ValueKey('section-${s.todayIds.first}')), findsOneWidget);
    expect(find.byKey(const ValueKey('open-set')), findsOneWidget);
  });

  testWidgets("DISCARD: the sets and their XP go, HOME opens on today's day, the day it was started from is a row", (t) async {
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
    await tapFinish(t);
    await _frames(t, 4);
    expect(find.text('2 SETS'), findsOneWidget);
    await confirm(t, 'keep');
    expect(s.started, isTrue);
    expect(s.openSession!.totalSets, 2);
    await tapFinish(t);
    await _frames(t, 4);
    await confirm(t, 'discard');
    await _frames(t);
    expect(s.started, isFalse);
    expect(s.totalXp, 0);
    expect(s.history, isEmpty);
    expect(t.widget<Text>(find.byKey(const ValueKey('day-title'))).data, planDayLabel(days[0], s.plan).toUpperCase());
    expect(find.byKey(ValueKey('day-sq-${days[1].id}')), findsOneWidget);
    _noFinish(t);
  });

  testWidgets('SAVE asks nothing about the plan, and a set off the plan day is not taken (D387, D493)', (t) async {
    phone(t);
    final (s, _) = await fresh();
    s.setPlan(Plan(starterCycle('paladin', 3)));
    final day = s.plan!.days.first;
    s.openCard(day.id);
    final plan = s.plan!.toJson();
    final other = exerciseCatalog.byId.keys.firstWhere((id) => !s.todayIds.contains(id));
    s.addSet(other); // off the plan day: no card, so no set
    expect(s.inToday(other), isFalse);
    expect(s.started, isFalse);
    s.addSet(s.todayIds.first);
    await t.pumpWidget(GymApp(store: s));
    await _frames(t);
    await tapFinish(t);
    await _frames(t, 4);
    await confirm(t);
    await _frames(t);
    expect(find.byKey(const ValueKey('quest-keep')), findsNothing);
    expect(s.plan!.toJson(), plan);
    expect(bubble(t), contains('XP.'));
    expect(s.started, isFalse);
    expect(s.allSets(other), 0);
  });

  Future<void> finish(WidgetTester t) async {
    await tapFinish(t);
    await _frames(t, 4);
    await confirm(t);
    await _frames(t);
  }

  /// A plan day done once with 2 sets at 60 kg, then started again: the
  /// first move has a heavier set, one set more in all.
  Future<(LogStore, String)> secondRound() async {
    final (s, _) = await fresh();
    s.setPlan(Plan(starterCycle('paladin', 3)));
    final day = s.plan!.days.first;
    s.openCard(day.id);
    final id = s.todayIds.firstWhere((id) => s.isWeighted(id) && (s.isLoadedMove(id) || exerciseCatalog.byId[id]?.equipment != 'body only'));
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

  testWidgets('result lines: sets against last time, the XP, the new best, the next day (D378, D282)', (t) async {
    phone(t);
    final (s, id) = await secondRound();
    final name = displayName(exerciseCatalog.byId[id]!);
    await t.pumpWidget(GymApp(store: s));
    await _frames(t);
    await finish(t);
    final day = planDayLabel(s.plan!.days.first, s.plan).toUpperCase();
    final next = planDayLabel(s.nextPlanDay!, s.plan).toUpperCase();
    expect(bubble(t),
        '$day: 3 sets, 1 more than last time.\n1 exercise, +${s.xpOfSession(s.history.first)} XP.\nNew best on $name: 62.5 kg.\nNext up: $next.');
    for (final gone in ['BACK HOME', 'SEE SESSION', 'WORKOUT COMPLETE!']) {
      expect(find.text(gone), findsNothing, reason: gone);
    }
    expect(find.byKey(const ValueKey('dialogue-done')), findsNothing);
  });

  testWidgets('result lines compare with the last workout of the same day', (t) async {
    phone(t);
    final (s, _) = await fresh();
    final id = exerciseCatalog.byId.keys.first;
    s.setPlan(Plan([PlanDay(id: 'd1', exercises: [id])]));
    s.openCard('d1');
    s.addSet(id);
    s.finishWorkout();
    s.openCard('d1');
    s.addSet(id);
    s.addSet(id);
    await t.pumpWidget(GymApp(store: s));
    await _frames(t);
    await finish(t);
    expect(bubble(t), contains('1 more than last time.'));
  });

  testWidgets('result lines fit with many new bests at 360 x 780, font scale 1.6, Romanian', (t) async {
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
    expect(t.takeException(), isNull);
    expect('Record nou la'.allMatches(bubble(t)).length, 8);
    expect(t.renderObject<RenderParagraph>(find.byKey(const ValueKey('coach-line'))).didExceedMaxLines, isFalse);
    final box = t.getRect(find.byKey(const ValueKey('coach-bubble')));
    expect(box.bottom, lessThanOrEqualTo(t.getRect(find.byKey(const ValueKey('exercise-part'))).top));
  });

  testWidgets('result lines fit at 360 x 780, font scale 1.6, Romanian', (t) async {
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
    expect(t.takeException(), isNull);
  });
}
