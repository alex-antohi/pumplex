// COMPLETE QUEST: the button in the dots row, the card, the done tag, the
// KEEP / SAVE AS sheet and the backup key.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/game/plan.dart';
import 'package:gym_app/i18n.dart';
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

const _button = ValueKey('complete-quest');
const _tag = ValueKey('quest-done-tag');
const _card = ValueKey('intro-card');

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
      for (final k in ['button', 'tag', 'title', 'keepTitle', 'saveTitle', 'keep', 'save', 'nope', 'full']) {
        expect(m.containsKey('questDone.$k'), isTrue, reason: '$lang $k');
      }
      expect(m.containsKey('questDone.joke.1'), isFalse, reason: lang);
    }
  });

  test('completeQuest needs a set; more sets after done; no XP bonus', () async {
    final (s, _) = await fresh();
    s.acceptSideQuest();
    s.completeQuest();
    expect(s.questDoneToday, isFalse);
    final ids = s.todayIds;
    s.addSet(ids.first);
    expect(s.allTodayCardsHaveSets, ids.length == 1);
    final xp = s.totalXp;
    s.completeQuest();
    expect(s.questDoneToday, isTrue);
    expect(s.totalXp, xp);
    s.addSet(ids.first);
    expect(s.setsToday(ids.first), 2);
    for (final id in ids) {
      if (s.setsToday(id) == 0) s.addSet(id);
    }
    expect(s.allTodayCardsHaveSets, isTrue);
  });

  test('saveTodayAsDay adds a plan day', () async {
    final (s, _) = await fresh();
    s.acceptSideQuest();
    s.addSet(s.todayIds.first);
    final kind = dayKindOf([for (final id in s.todayIds) exerciseCatalog.byId[id]!]);
    final d = s.saveTodayAsDay(kind);
    expect(d, isNotNull);
    expect(s.plan!.days.last.exercises, s.todayIds);
    expect(s.questToday?.id, d!.id);
  });

  test('backup keeps quest_done_v1; a file without it keeps the phone value', () async {
    final (s, prefs) = await fresh();
    s.acceptSideQuest();
    s.addSet(s.todayIds.first);
    s.completeQuest();
    final file = jsonDecode(s.backupJson()) as Map<String, dynamic>;
    expect(file[LogStore.questDoneKey], ['2026-11-21']);
    await prefs.remove(LogStore.questDoneKey);
    await s.importBackup(jsonEncode(file));
    expect(s.questDoneToday, isTrue);
    file.remove(LogStore.questDoneKey);
    await s.importBackup(jsonEncode(file));
    expect(s.questDoneToday, isTrue);
  });

  testWidgets('hidden before a set; quiet, then loud; tap -> card, done tag, SAVE AS sheet', (t) async {
    phone(t);
    final (s, _) = await fresh();
    s.acceptSideQuest();
    await t.pumpWidget(GymApp(store: s));
    await _frames(t);
    expect(find.byKey(_button), findsNothing);
    final ids = s.todayIds;
    s.addSet(ids.first);
    await _frames(t);
    expect(find.byKey(_button), findsOneWidget);
    expect(find.text('FINISH'), findsOneWidget);
    expect(s.allTodayCardsHaveSets, ids.length == 1);
    for (final id in ids.skip(1)) {
      s.addSet(id);
    }
    await _frames(t);
    expect(s.allTodayCardsHaveSets, isTrue);
    expect(find.byKey(_button), findsOneWidget);
    expect(t.getSize(find.byKey(_button)).height, greaterThanOrEqualTo(44));
    await t.tap(find.byKey(_button));
    await _frames(t, 4);
    expect(find.byKey(_card), findsOneWidget);
    expect(find.text('WORKOUT COMPLETE!'), findsOneWidget);
    expect(s.questDoneToday, isTrue);
    await t.tap(find.byKey(_card));
    await _frames(t);
    expect(find.byKey(_tag), findsOneWidget);
    expect(find.byKey(_button), findsNothing);
    // No quest day: SAVE AS.
    expect(find.text('SAVE AS A PLAN DAY?'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('quest-save')));
    await _frames(t);
    expect(s.plan?.days.length, 1);
    expect(find.text('SAVE AS A PLAN DAY?'), findsNothing);
  });

  testWidgets('KEEP sheet only when today changed from the quest day', (t) async {
    phone(t);
    final (s, _) = await fresh();
    s.setPlan(Plan(starterCycle('paladin', 3)));
    final day = s.plan!.days.first;
    s.acceptQuest(day.id);
    s.addSet(s.todayIds.first);
    await t.pumpWidget(GymApp(store: s));
    await _frames(t);
    // Same as the plan: no sheet.
    await t.tap(find.byKey(_button));
    await _frames(t, 4);
    await t.tap(find.byKey(_card));
    await _frames(t);
    expect(find.text('KEEP CHANGES FOR NEXT TIME?'), findsNothing);
    expect(find.text('SAVE AS A PLAN DAY?'), findsNothing);
  });

  testWidgets('KEEP sheet when changed; KEEP saves the list', (t) async {
    phone(t);
    final (s, _) = await fresh();
    s.setPlan(Plan(starterCycle('paladin', 3)));
    final day = s.plan!.days.first;
    s.acceptQuest(day.id);
    final other = exerciseCatalog.byId.keys.firstWhere((id) => !s.todayIds.contains(id));
    s.addSet(other);
    expect(s.todayDiffersFromQuest, isTrue);
    await t.pumpWidget(GymApp(store: s));
    await _frames(t);
    await t.tap(find.byKey(_button));
    await _frames(t, 4);
    await t.tap(find.byKey(_card));
    await _frames(t);
    expect(find.text('KEEP CHANGES FOR NEXT TIME?'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('quest-keep')));
    await _frames(t);
    expect(s.plan!.dayById(day.id)!.exercises, contains(other));
    // Then the workout ends (D140): back to the selection.
    expect(s.todayIds, isEmpty);
    expect(s.allSets(other), 1);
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
    s.acceptSideQuest();
    s.addSet(s.todayIds.first);
    await t.pumpWidget(GymApp(store: s));
    await _frames(t);
    expect(find.byKey(_button), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  test('QUEST DONE clears: new quest after an emptied Today, and no sets left', () async {
    final (s, _) = await fresh();
    s.acceptSideQuest();
    s.addSet(s.todayIds.first);
    s.completeQuest();
    expect(s.questDoneToday, isTrue);
    for (final id in s.todayIds) {
      s.removeFromToday(id);
    }
    expect(s.questDoneToday, isFalse);
    s.acceptSideQuest();
    s.addSet(s.todayIds.first);
    expect(s.questDoneToday, isFalse); // a quiet COMPLETE QUEST, not QUEST DONE
    s.completeQuest();
    expect(s.questDoneToday, isTrue);
    s.removeSet(s.todayIds.first); // total sets drop to 0
    expect(s.questDoneToday, isFalse);
    s.addSet(s.todayIds.first);
    s.completeQuest();
    s.setPlan(Plan([PlanDay(id: 'd1', kind: 'full', exercises: buildDay('full', difficulty: s.difficulty, fits: s.fitsMyGear))]));
    s.acceptQuest('d1'); // a new quest
    expect(s.questDoneToday, isFalse);
  });
}
