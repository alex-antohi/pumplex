// The grouped ADD EXERCISE rows, CHALK's first screen (D170, D171, D172).

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/chalk.dart';
import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/game/plan.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/pumplex.dart' show pumplexTheme;
import 'package:gym_app/store.dart';
import 'package:gym_app/views/chalk.dart';
import 'open_chalk_helper.dart';

const _scrapper = Profile(
  character: Character(sex: 'female', height: 80, muscle: 100, fat: 0),
  classId: 'scrapper', // bodyweight and rings
  difficultyId: 'sweat',
  areaId: 'gainsgard',
);

Future<void> _frames(WidgetTester t, [int n = 20]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<LogStore> _open(WidgetTester t, {Map<String, Object> prefs = const {}, bool plan = false, bool chalk = true}) async {
  t.view.physicalSize = const Size(1080, 2340);
  t.view.devicePixelRatio = 2.75;
  t.view.padding = const FakeViewPadding(top: 110, bottom: 146);
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_scrapper.toJson()), LogStore.planAskedKey: true, ...prefs});
  final sp = await SharedPreferences.getInstance();
  final store = LogStore(sp, clock: () => DateTime(2026, 11, 21, 10));
  if (plan) store.setPlan(Plan([PlanDay(id: 'd1', kind: 'push', exercises: buildDay('push', difficulty: store.difficulty, fits: store.fitsMyGear))]));
  await t.pumpWidget(GymApp(store: store));
  await _frames(t);
  if (find.byKey(const ValueKey('intro-card')).evaluate().isNotEmpty) {
    await t.pump(const Duration(milliseconds: 4100));
    await _frames(t, 4);
  }
  if (chalk) await _openChalk(t);
  return store;
}

Future<void> _openChalk(WidgetTester t) async {
  final button = find.byKey(const ValueKey('today-open-chalk'));
  for (var i = 0; i < 30 && button.evaluate().isEmpty; i++) {
    await t.fling(find.byKey(const ValueKey('exercise-card')), const Offset(-300, 0), 1000);
    await _frames(t, 10);
  }
  await tapOpeningChalk(t, button, map: false);
  await _frames(t);
}

/// The row ids on screen order (built rows only, so scroll first).
List<String> _rowIds(WidgetTester t) => [
      for (final e in find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key as ValueKey<String>).value.startsWith('chalk-row-name-')).evaluate())
        (e.widget.key as ValueKey<String>).value.substring('chalk-row-name-'.length),
    ];

String _pager(WidgetTester t, String id) => t.widget<Text>(find.byKey(ValueKey('chalk-row-pager-$id'))).data!;

void main() {
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  setUp(() => I18n.instance.useJson(langFiles));
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));

  ChalkIndex index() => ChalkIndex.of(exerciseCatalog);
  const bodyOnly = ['bodyweight'];

  group('chalkGroupedRows', () {
    test('focus none: six parts in order, then WHOLE BODY; focus set: only those', () {
      final all = chalkGroupedRows(index(), lit: ['bodyweight', 'rings', 'dumbbell', 'barbell', 'machine', 'cable']);
      expect([for (final r in all) r.id], ['legs', 'chest', 'back', 'shoulders', 'core', 'arms', chalkWholeBodyRow]);
      final some = chalkGroupedRows(index(), lit: ['bodyweight', 'rings', 'dumbbell', 'barbell', 'machine', 'cable'], focus: {'arms', 'legs'});
      expect([for (final r in some) r.id], ['legs', 'arms']);
    });

    test('gear filters: every variant of every card uses a lit tool', () {
      for (final r in chalkGroupedRows(index(), lit: bodyOnly)) {
        for (final g in r.cards) {
          for (final v in g.variants) {
            expect(chalkToolOf(v), 'bodyweight', reason: '${r.id} ${v.id}');
          }
        }
      }
      final withBar = chalkGroupedRows(index(), lit: ['bodyweight', 'barbell']);
      final bodyIds = {for (final r in chalkGroupedRows(index(), lit: bodyOnly)) for (final g in r.cards) for (final v in g.variants) v.id};
      final barIds = {for (final r in withBar) for (final g in r.cards) for (final v in g.variants) v.id};
      expect(barIds.length, greaterThan(bodyIds.length));
      expect(barIds.containsAll(bodyIds), isTrue);
    });

    test('a row with no move is hidden; no lit tool: no row', () {
      expect(chalkGroupedRows(index(), lit: const []), isEmpty);
      // Jump, carry and cardio with only a ball lit: rows that stay empty go.
      final rows = chalkGroupedRows(index(), lit: ['ball']);
      for (final r in rows) {
        expect(r.cards, isNotEmpty);
      }
    });

    test('a move can sit in two rows, each with the variants of its part; most common first', () {
      final rows = chalkGroupedRows(index(), lit: bodyOnly);
      final byRow = {for (final r in rows) r.id: r};
      final twice = <String>{
        for (final a in byRow.values) for (final g in a.cards) if (byRow.values.where((b) => b.id != a.id && b.cards.any((x) => x.key == g.key)).isNotEmpty) g.key,
      };
      expect(twice, isNotEmpty);
      final key = twice.first;
      final in2 = [for (final r in rows) if (r.cards.any((g) => g.key == key)) r];
      for (final r in in2) {
        final card = r.cards.firstWhere((g) => g.key == key);
        for (final v in card.variants) {
          if (r.id != chalkWholeBodyRow) expect(index().words[v.id], contains('body.${r.id}'), reason: '$key in ${r.id}');
        }
      }
      for (final r in rows) {
        final ranks = [for (final g in r.cards) g.rank];
        expect(ranks, [...ranks]..sort(), reason: r.id);
      }
    });
  });

  testWidgets('CHALK opens on the rows; FOCUS none shows LEGS first, header has the place', (t) async {
    final store = await _open(t);
    expect(find.byKey(const ValueKey('chalk-rows')), findsOneWidget);
    expect(find.byKey(const ValueKey('chalk-lifter-panel')), findsNothing);
    expect(_rowIds(t).first, 'legs');
    expect(store.chalk, isEmpty);
    final n = chalkGroupedRows(index(), lit: store.litTools).first.cards.length;
    expect(_pager(t, 'legs'), '1 / $n');
    expect(find.text('LEGS'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('FOCUS set: only the picked parts, in order', (t) async {
    await _open(t, prefs: {LogStore.planFocusKey: jsonEncode(['arms', 'core'])});
    expect(_rowIds(t), ['core', 'arms']);
    expect(find.byKey(const ValueKey('chalk-row-whole')), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('the header place follows a swipe', (t) async {
    await _open(t);
    final strip = find.byKey(const ValueKey('chalk-row-strip-legs'));
    expect(_pager(t, 'legs').startsWith('1 / '), isTrue);
    await t.drag(strip, const Offset(-300, 0));
    await _frames(t);
    expect(_pager(t, 'legs').startsWith('2 / '), isTrue);
    await t.drag(strip, const Offset(300, 0));
    await _frames(t);
    expect(_pager(t, 'legs').startsWith('1 / '), isTrue);
  });

  testWidgets('a row with one move shows only the part name', (t) async {
    // Only a ball lit (and no bodyweight): few moves per part.
    final store = await _open(t, chalk: false);
    store.toggleGear('rings');
    store.toggleGear('bodyweight');
    store.toggleGear('ball');
    final single = [for (final r in chalkGroupedRows(index(), lit: store.litTools)) if (r.cards.length == 1) r.id];
    expect(single, isNotEmpty);
    await _openChalk(t);
    final id = single.first;
    await t.ensureVisible(find.byKey(ValueKey('chalk-row-name-$id')));
    await _frames(t, 4);
    expect(find.byKey(ValueKey('chalk-row-name-$id')), findsOneWidget);
    expect(find.byKey(ValueKey('chalk-row-pager-$id')), findsNothing);
  });

  testWidgets('no lit tool: one plain line, no rows', (t) async {
    final store = await _open(t, chalk: false);
    store.toggleGear('rings');
    store.toggleGear('bodyweight');
    expect(store.litTools, isEmpty);
    await _openChalk(t);
    expect(find.byKey(const ValueKey('chalk-rows-empty')), findsOneWidget);
    expect(_rowIds(t), isEmpty);
  });

  testWidgets('ADD keeps CHALK open and the card shows IN TODAY; FILTERS opens the visual map', (t) async {
    final store = await _open(t);
    final add = find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key as ValueKey<String>).value.startsWith('chalk-result-add-')).first;
    await t.tap(add);
    await _frames(t, 6);
    expect(store.pickedMoves, isNotEmpty);
    expect(find.byKey(const ValueKey('chalk-rows')), findsOneWidget);
    expect(find.text('IN TODAY'), findsWidgets);
    await t.tap(find.byKey(const ValueKey('chalk-filters')));
    await _frames(t);
    expect(find.byKey(const ValueKey('chalk-rows')), findsNothing);
    expect(find.byKey(const ValueKey('chalk-lifter-panel')), findsOneWidget);
    expect(find.byKey(const ValueKey('chalk-gear-rack')), findsOneWidget);
  });

  testWidgets('BodyTags.multi picks several parts; GearRack with no onPick toggles gear on a tap', (t) async {
    final store = await _open(t, chalk: false);
    var picked = <String>{};
    await t.pumpWidget(MaterialApp(
      theme: pumplexTheme(Brightness.dark),
      home: Scaffold(
        body: StatefulBuilder(
          builder: (context, set) => ListView(children: [
            BodyTags.multi(store: store, selected: picked, onChanged: (v) => set(() => picked = v)),
            GearRack(store: store),
          ]),
        ),
      ),
    ));
    await t.tap(find.byKey(const ValueKey('chalk-body.arms')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('chalk-body.core')));
    await t.pump();
    expect(picked, {'arms', 'core'});
    await t.tap(find.byKey(const ValueKey('chalk-body.arms')));
    await t.pump();
    expect(picked, {'core'});
    expect(find.byKey(const ValueKey('chalk-pattern.jump')), findsNothing);
    final lit = store.litTools.contains('dumbbell');
    await t.ensureVisible(find.byKey(const ValueKey('chalk-tool.dumbbell')));
    await t.tap(find.byKey(const ValueKey('chalk-tool.dumbbell')));
    await t.pump();
    expect(store.litTools.contains('dumbbell'), !lit);
  });

  testWidgets('planFocus is kept under plan_focus_v1 and is not in the backup', (t) async {
    final store = await _open(t, chalk: false);
    expect(store.planFocus, isEmpty);
    store.setPlanFocus({'arms', 'legs', 'nonsense'});
    expect(store.planFocus, {'arms', 'legs'});
    expect(LogStore.planFocusKey, 'plan_focus_v1');
    final sp = await SharedPreferences.getInstance();
    expect(jsonDecode(sp.getString('plan_focus_v1')!), ['arms', 'legs']);
    expect(store.backupJson(), isNot(contains('plan_focus')));
    store.setPlanFocus({});
    expect(sp.getString('plan_focus_v1'), isNull);
  });

  testWidgets('HOME with no plan: one card, ADD EXERCISE and MAKE A PLAN under it (D174)', (t) async {
    await _open(t, chalk: false);
    for (var i = 0; i < 4 && find.byKey(const ValueKey('today-open-chalk')).evaluate().isEmpty; i++) {
      await t.fling(find.byKey(const ValueKey('exercise-card')), const Offset(-300, 0), 1000);
      await _frames(t, 10);
    }
    expect(find.byKey(const ValueKey('today-open-chalk')), findsOneWidget);
    expect(find.byKey(const ValueKey('quest-make-plan')), findsOneWidget);
    expect(t.getTopLeft(find.byKey(const ValueKey('quest-make-plan'))).dy,
        greaterThan(t.getTopLeft(find.byKey(const ValueKey('today-open-chalk'))).dy));
    await t.tap(find.byKey(const ValueKey('quest-make-plan')));
    await _frames(t, 20);
    expect(find.byKey(const ValueKey('plan-sheet')), findsOneWidget);
  });

  testWidgets('HOME with a plan: no MAKE A PLAN button', (t) async {
    await _open(t, chalk: false, plan: true);
    for (var i = 0; i < 4; i++) {
      await t.fling(find.byKey(const ValueKey('exercise-card')), const Offset(-300, 0), 1000);
      await _frames(t, 10);
      expect(find.byKey(const ValueKey('quest-make-plan')), findsNothing);
    }
  });

  testWidgets('FILTERS on the map with nothing picked goes back to the grouped rows', (t) async {
    await _open(t);
    expect(find.byKey(const ValueKey('chalk-rows')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('chalk-filters')));
    await _frames(t);
    expect(find.byKey(const ValueKey('chalk-rows')), findsNothing);
    expect(find.byKey(const ValueKey('chalk-lifter-panel')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('chalk-filters')));
    await _frames(t);
    expect(find.byKey(const ValueKey('chalk-rows')), findsOneWidget);
    expect(find.byKey(const ValueKey('chalk-lifter-panel')), findsNothing);
  });

  testWidgets('HOME: a plan with only empty days: the NO PLAN card keeps EDIT PLAN; no plan: no link on it', (t) async {
    final store = await _open(t, chalk: false);
    expect(store.plan, isNull);
    expect(find.byKey(const ValueKey('quest-edit-plan')), findsNothing);
    store.setPlan(Plan(const [PlanDay(id: 'd1', exercises: [])]));
    await _frames(t, 10);
    expect(find.byKey(const ValueKey('quest-edit-plan')), findsOneWidget);
    expect(find.text('EDIT PLAN'), findsOneWidget);
  });

  test('P6: Band-Assisted Pull-Up needs the band tool; the builder never picks Ab Wheel Rollout', () {
    exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync());
    expect(chalkToolOf(exerciseCatalog.byId['Band_Assisted_Pull-Up']!), 'bands');
    expect(fitsGear(exerciseCatalog.byId['Band_Assisted_Pull-Up']!, ['bodyweight']), isFalse);
    expect(fitsGear(exerciseCatalog.byId['Band_Assisted_Pull-Up']!, ['bands']), isTrue);
    final days = buildPlan(classId: 'scrapper', difficulty: 0, fits: (e) => fitsGear(e, ['bodyweight', 'rings']));
    for (final d in days) {
      expect(d.exercises, isNot(contains('Ab_Roller')));
      expect(d.exercises, isNot(contains('Band_Assisted_Pull-Up')));
    }
  });
}
