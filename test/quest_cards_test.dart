// HOME's draft days (D272, D375, D441): today (the plan pointer) is open as
// one list of its exercises; the other plan days and LAST TIME are rows at its
// end. No plan: LAST TIME is open. LOG SET starts the open day.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/i18n.dart';
import 'fixtures/started.dart';
import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/game/plan.dart';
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

Future<void> _openDay(WidgetTester t, String day) async {
  await t.ensureVisible(find.byKey(ValueKey('day-row-$day')));
  await t.tap(find.byKey(ValueKey('day-row-$day')));
  await _frames(t, 10);
}

String _title(WidgetTester t) => t.widget<Text>(find.byKey(const ValueKey('day-title'))).data!;

void main() {
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  setUp(() {
    I18n.instance.useJson(langFiles);
  });
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));
  // The sign shrinks a long name to fit: measure with the real font, the test
  // font is much wider than Anton.
  setUpAll(() async {
    final bytes = File('assets/fonts/Anton-Regular.ttf').readAsBytesSync();
    await (FontLoader('Anton')..addFont(Future.value(ByteData.sublistView(bytes)))).load();
  });

  var now = DateTime(2026, 11, 21, 10);

  Future<LogStore> open(WidgetTester t, {bool plan = true, bool past = false}) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 2.75;
    t.view.padding = const FakeViewPadding(top: 110, bottom: 146);
    addTearDown(t.view.reset);
    now = DateTime(2026, 11, 21, 10);
    SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile.toJson()), LogStore.planAskedKey: true});
    final prefs = await SharedPreferences.getInstance();
    var store = LogStore(prefs, clock: () => now);
    if (plan) {
      store.setPlan(Plan([PlanDay(id: 'd1', kind: 'push', exercises: buildDay('push', difficulty: store.difficulty, fits: store.fitsMyGear)), PlanDay(id: 'd2', kind: 'pull', exercises: buildDay('pull', difficulty: store.difficulty, fits: store.fitsMyGear)), PlanDay(id: 'd3', kind: 'legs', exercises: buildDay('legs', difficulty: store.difficulty, fits: store.fitsMyGear))]));
    }
    if (past) {
      startWorkout(store, const [], {store.sideQuest.first: 1}); // a one-off workout, no plan day
      store.finishWorkout();
      now = DateTime(2026, 11, 22, 10);
      store = LogStore(prefs, clock: () => now);
    }
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
    if (find.byKey(const ValueKey('intro-card')).evaluate().isNotEmpty) {
      await t.pump(const Duration(milliseconds: 4100));
      await _frames(t, 4);
    }
    return store;
  }

  testWidgets('with a plan and past days: today open, the other days, LAST TIME as rows, no NO PLAN row (D273); no COPY card (D148)', (t) async {
    final store = await open(t, past: true);
    expect(store.questOptions.map((d) => d.id), ['d1', 'd2', 'd3']);
    expect(find.byKey(const ValueKey('day-today')), findsOneWidget);
    expect(_title(t), 'DAY 1');
    expect(find.byKey(const ValueKey('dialogue-done')), findsOneWidget);
    expect(t.getSize(find.byKey(const ValueKey('dialogue-done'))).height, greaterThanOrEqualTo(44));
    final tops = [
      for (final k in ['section-${store.todayIds.first}', 'today-open-chalk', 'day-row-d2', 'day-row-d3', 'day-row-last'])
        t.getTopLeft(find.byKey(ValueKey(k))).dy,
    ];
    expect(tops, [...tops]..sort());
    // + NEW WORKOUT is the way to a one-off workout.
    expect(find.byKey(const ValueKey('day-row-free')), findsNothing);
    expect(find.byKey(const ValueKey('day-row-new')), findsOneWidget);
    expect(find.byKey(const ValueKey('today-open-chalk')), findsOneWidget); // the end of the list (D451)
    expect(find.byKey(const ValueKey('today-build-plan')), findsNothing); // there is a plan
    expect(find.byKey(const ValueKey('copy-day-card')), findsNothing);
    expect(find.textContaining('COPY'), findsNothing);
    expect(find.byKey(const ValueKey('today-empty-card')), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('NO PLAN and a plan day: the title has the same size on screen', (t) async {
    final store = await open(t, past: true);
    store.openCard(LogStore.freeKey); // the one-off card, with picked moves
    store.addToToday(store.sideQuest.first);
    store.openCard('d1');
    // No navigation bar (the phone's bars are hidden, D81).
    t.view.padding = const FakeViewPadding(top: 110);
    await _frames(t);
    Offset titleSize() {
      final f = find.byKey(const ValueKey('day-title'));
      return t.getBottomRight(f) - t.getTopLeft(f);
    }

    final day = titleSize();
    await _openDay(t, 'free');
    expect(_title(t), 'FREE WORKOUT');
    final noPlan = titleSize();
    expect(noPlan.dy, day.dy);
    expect(t.takeException(), isNull);
  });

  testWidgets('the plan day draft holds all its moves, no "+N MORE" (D181)', (t) async {
    final store = await open(t, past: true);
    final ids = store.questTemplate(store.questOptions.first);
    expect(ids, isNotEmpty);
    expect(store.todayIds, ids);
    var above = double.negativeInfinity;
    for (var i = 0; i < ids.length; i++) {
      final section = find.byKey(ValueKey('section-${ids[i]}'));
      expect(find.descendant(of: section, matching: find.text('${i + 1} / ${ids.length}')), findsOneWidget);
      expect(t.getTopLeft(section).dy, greaterThan(above), reason: 'in the day\'s order');
      above = t.getTopLeft(section).dy;
    }
    final chalk = find.byKey(const ValueKey('today-open-chalk'));
    expect(chalk, findsOneWidget);
    expect(t.getTopLeft(chalk).dy, greaterThan(above), reason: 'ADD EXERCISE is last');
    expect(find.textContaining(RegExp(r'\+\d+ MORE'), skipOffstage: false), findsNothing);
    expect(store.started, isFalse);
    expect(t.takeException(), isNull);
  });

  testWidgets('LOG SET fills Today and stays on exercise 1', (t) async {
    final store = await open(t);
    final ids = store.questTemplate(store.plan!.days.first);
    await t.tap(find.byKey(const ValueKey('dialogue-done')));
    await _frames(t, 20);
    expect(store.todayIds, ids);
    expect(store.questToday?.id, 'd1');
    expect(find.byKey(const ValueKey('quest-card')), findsNothing);
    final first = find.byKey(ValueKey('section-${ids.first}'));
    expect(find.descendant(of: first, matching: find.byKey(const ValueKey('open-set'))), findsOneWidget);
    expect(find.descendant(of: first, matching: find.byKey(const ValueKey('exercise-title'))), findsOneWidget);
    expect(store.pickedCard, ids.first);
    expect(find.text('1 / ${ids.length}'), findsOneWidget); // no dots in a workout (D277)
    expect(find.byKey(const ValueKey('today-dot-0')), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('the pencil on the day line opens the DAY sheet of the open day (D390)', (t) async {
    await open(t);
    for (final (day, name) in [('d1', 'DAY 1'), ('d2', 'DAY 2')]) {
      if (day != 'd1') await _openDay(t, day);
      await t.tap(find.byKey(const ValueKey('day-edit')));
      await _frames(t, 20);
      expect(t.widget<Text>(find.byKey(const ValueKey('day-name-text'))).data, name);
      await t.tap(find.byKey(const ValueKey('day-done')));
      await _frames(t, 20);
      expect(find.byKey(const ValueKey('day-sheet')), findsNothing);
    }
    expect(t.takeException(), isNull);
  });

  testWidgets('no plan and a past day: LAST TIME is open; LOG SET starts its moves', (t) async {
    final store = await open(t, plan: false, past: true);
    expect(_title(t), 'LAST TIME');
    expect(find.byKey(const ValueKey('day-row-last')), findsNothing);
    // Only in the end block, with ADD EXERCISE.
    expect(find.text('BUILD A PLAN'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const ValueKey('list-end')), matching: find.text('BUILD A PLAN')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('dialogue-done')));
    await _frames(t, 20);
    expect(store.todayIds, hasLength(1));
    expect(store.openSession?.from?.kind, 'last');
    expect(t.takeException(), isNull);
  });

  testWidgets('360 dp, text scale 1.6, Romanian: the draft list fits', (t) async {
    I18n.instance.useJson(langFiles, lang: 'ro');
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final store = await open(t);
    t.view.physicalSize = const Size(990, 2172); // 360 x 790 dp
    await _frames(t);
    expect(find.descendant(of: find.byKey(const ValueKey('day-today')), matching: find.text('AZI')), findsOneWidget);
    final part = t.getRect(find.byKey(const ValueKey('exercise-part')));
    final button = t.getRect(find.byKey(const ValueKey('dialogue-done')));
    final list = find.byKey(const ValueKey('exercise-list'));
    expect(t.getRect(list).bottom, lessThanOrEqualTo(part.bottom + 0.5));
    expect(button.top, greaterThanOrEqualTo(part.bottom - 0.5), reason: 'LOG SET is on the bar, under the list');
    // Each row of the first exercise shows whole when scrolled to.
    final first = find.byKey(ValueKey('section-${store.todayIds.first}'));
    for (var i = 0; i < store.plannedSets(store.todayIds.first); i++) {
      var row = find.descendant(of: first, matching: find.byKey(ValueKey('set-row-$i')));
      // The open row (the first one) is the whole box with the dials.
      if (i == 0) row = find.byKey(const ValueKey('open-set'));
      await t.ensureVisible(row);
      await t.pump();
      final r = t.getRect(row), view = t.getRect(list);
      expect(r.top, greaterThanOrEqualTo(view.top - 0.5), reason: 'row $i');
      expect(r.bottom, lessThanOrEqualTo(view.bottom + 0.5), reason: 'row $i');
      expect(r.left, greaterThanOrEqualTo(view.left - 0.5), reason: 'row $i');
      expect(r.right, lessThanOrEqualTo(view.right + 0.5), reason: 'row $i');
    }
    expect(button.height, greaterThanOrEqualTo(44));
    await t.tap(find.byKey(const ValueKey('dialogue-done')));
    await _frames(t, 20);
    expect(store.started, isTrue);
    expect(t.takeException(), isNull);
  });

  testWidgets('HOME: a row per other day, no dots, no swipe text, no remark lines', (t) async {
    final store = await open(t, past: true);
    for (final d in store.questOptions.skip(1)) {
      expect(find.byKey(ValueKey('day-row-${d.id}')), findsOneWidget);
    }
    expect(find.byKey(const ValueKey('today-dot-0')), findsNothing);
    expect(find.byKey(const ValueKey('exercise-counter')), findsNothing);
    expect(find.textContaining('SWIPE'), findsNothing);
    expect(find.textContaining('EVERYTHING'), findsNothing);
  });

  testWidgets('no dots on HOME or in a workout; the title says "n / m" (D277)', (t) async {
    final store = await open(t);
    expect(find.byKey(const ValueKey('exercise-counter')), findsNothing);
    await t.tap(find.byKey(const ValueKey('dialogue-done')));
    await _frames(t, 20);
    expect(find.byKey(const ValueKey('exercise-counter')), findsNothing);
    expect(find.text('1 / ${store.todayIds.length}'), findsOneWidget);
    logSet(store, store.todayIds.first);
    await _frames(t, 10);
    expect(find.byKey(const ValueKey('complete-quest')), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('360 dp, text scale 1.6, Romanian: the ladder, then count and FINISH, no overflow', (t) async {
    I18n.instance.useJson(langFiles, lang: 'ro');
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final store = await open(t, past: true);
    t.view.physicalSize = const Size(990, 2172);
    await _frames(t);
    expect(t.takeException(), isNull);
    await t.tap(find.byKey(const ValueKey('dialogue-done')));
    await _frames(t, 20);
    logSet(store, store.todayIds.first);
    await _frames(t, 10);
    expect(find.text('1 / ${store.todayIds.length}'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
