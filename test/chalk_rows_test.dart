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
  await tapOpeningChalk(t, button);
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
      expect([for (final r in all) r.id], ['legs', 'chest', 'back', 'shoulders', 'core', 'arms', 'jump', 'carry', 'cardio']);
      final some = chalkGroupedRows(index(), lit: ['bodyweight', 'rings', 'dumbbell', 'barbell', 'machine', 'cable'], focus: {'arms', 'legs'});
      expect([for (final r in some) r.id], ['legs', 'arms']);
      // JUMP, CARRY and CARDIO are rows, not focus options (owner, 20 Dec 2026):
      // a focus holding them (a saved one) shows its body parts only.
      final mixed = chalkGroupedRows(index(), lit: ['bodyweight', 'rings', 'dumbbell', 'barbell', 'machine', 'cable'], focus: {'arms', 'jump', 'cardio'});
      expect([for (final r in mixed) r.id], ['arms']);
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

    test('a move can sit in two rows; most common first', () {
      final rows = chalkGroupedRows(index(), lit: bodyOnly);
      final byRow = {for (final r in rows) r.id: r};
      final twice = <String>{
        for (final a in byRow.values) for (final g in a.cards) if (byRow.values.where((b) => b.id != a.id && b.cards.any((x) => x.key == g.key)).isNotEmpty) g.key,
      };
      expect(twice, isNotEmpty);
      for (final r in rows) {
        final ranks = [for (final g in r.cards) g.rank];
        expect(ranks, [...ranks]..sort(), reason: r.id);
      }
    });

    test('D184: the card is the full card, opened on the rack default of the part', () {
      final lit = ['bodyweight', 'dumbbell'];
      final rows = {for (final r in chalkGroupedRows(index(), lit: lit)) r.id: r};
      ExerciseGroup card(String row, String id) => rows[row]!.cards.firstWhere((g) => g.variants.any((v) => v.id == id));
      final arms = card('arms', 'Pushups');
      // The full card: the normal Push-Up chip is there too, and the card
      // holds every variant that fits the gear.
      final all = [for (final v in index().catalog.groups.firstWhere((g) => g.key == arms.key).variants) if (!v.made && fitsGear(v, lit)) v.id];
      expect(arms.variants.map((v) => v.id).toSet(), all.toSet());
      expect(arms.variants.map((v) => v.id), contains('Pushups'));
      expect(arms.variants.first.muscle, 'triceps');
      expect(arms.variants.first.id, isNot('Pushups'));
      final chest = card('chest', 'Pushups');
      expect(chest.variants.first.id, 'Pushups');
      expect(chest.variants.length, arms.variants.length);
      expect(card('chest', 'Dumbbell_Bench_Press').variants.first.id, 'Dumbbell_Bench_Press');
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
    expect(find.byType(Scrollbar), findsNothing); // no scrollbar (owner, 16 Dec 2026)
    await t.drag(find.byKey(const ValueKey('chalk-rows-scroll')), const Offset(0, -200)); // scrolling still works
    await _frames(t);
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

  testWidgets('D201: a tap on a tool never moves the tools in the rack', (t) async {
    final store = await _open(t, chalk: false);
    await _openChalk(t);
    await t.tap(find.byKey(const ValueKey('chalk-gear-card')));
    await _frames(t, 6);
    Finder tool(String key) => find.descendant(of: find.byKey(const ValueKey('chalk-gear-rack')), matching: find.byKey(ValueKey('chalk-$key')));
    Map<String, Offset> slots() => {
          for (final w in chalkRackTools) w.id: t.getTopLeft(tool(w.key)),
        };
    final before = slots();
    expect(before.length, chalkRackTools.length);
    for (final id in ['dumbbell', 'rings', 'bodyweight', 'cable']) {
      await t.ensureVisible(tool('tool.$id'));
      await t.tap(tool('tool.$id'));
      await _frames(t, 4);
      // ensureVisible may scroll: compare the places to the first tool.
      final now = slots();
      final shift = now.values.first - before.values.first;
      expect({for (final e in now.entries) e.key: e.value - shift}, before, reason: 'after a tap on $id');
    }
    expect(store.litTools, isNot(contains('rings')));
  });

  testWidgets('D202: 1 tool to 0 tools: the rack and the list keep their place', (t) async {
    final store = await _open(t, chalk: false);
    store.toggleGear('rings'); // bodyweight only
    await _openChalk(t);
    await t.tap(find.byKey(const ValueKey('chalk-gear-card')));
    await _frames(t, 6);
    final rows = _rowIds(t);
    expect(rows, isNotEmpty);
    double y(String key) => t.getTopLeft(find.byKey(ValueKey(key))).dy;
    final rack = y('chalk-gear-rack'), gear = y('chalk-gear-card'), focus = y('chalk-focus-card'), head = y('chalk-row-head-${rows.first}');
    final icons = t.getSize(find.byKey(const ValueKey('chalk-gear-icons'))).height;
    final cards = t.getSize(find.byKey(const ValueKey('chalk-gear-card'))).height;
    await t.tap(find.descendant(of: find.byKey(const ValueKey('chalk-gear-rack')), matching: find.byKey(const ValueKey('chalk-tool.bodyweight'))));
    await _frames(t, 6);
    expect(store.litTools, isEmpty);
    expect(find.byKey(const ValueKey('chalk-rows-empty')), findsOneWidget);
    expect(y('chalk-gear-rack'), rack);
    expect(y('chalk-gear-card'), gear);
    expect(y('chalk-focus-card'), focus);
    // The empty space starts where the first row began, and is as tall as a list.
    expect(y('chalk-rows-empty-space'), head);
    expect(t.getSize(find.byKey(const ValueKey('chalk-rows-empty-space'))).height, greaterThan(200));
    expect(t.getSize(find.byKey(const ValueKey('chalk-gear-card'))).height, cards);
    // The gear icon row keeps its height with no icon.
    expect(t.getSize(find.byKey(const ValueKey('chalk-gear-icons'))).height, icons);
    expect(find.descendant(of: find.byKey(const ValueKey('chalk-gear-icons')), matching: find.byType(Image)), findsNothing);
  });

  testWidgets('ADD keeps CHALK open and the card shows IN TODAY; there is no FILTERS and no map', (t) async {
    final store = await _open(t);
    final add = find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key as ValueKey<String>).value.startsWith('chalk-result-add-')).first;
    await t.tap(add);
    await _frames(t, 6);
    expect(store.todayIds, isNotEmpty);
    expect(find.byKey(const ValueKey('chalk-rows')), findsOneWidget);
    expect(find.text('IN TODAY'), findsWidgets);
    expect(find.byKey(const ValueKey('chalk-filters')), findsNothing);
    expect(find.byKey(const ValueKey('chalk-fold-vibe')), findsNothing);
    expect(find.byKey(const ValueKey('chalk-fold-move')), findsNothing);
  });

  testWidgets('BodyTags.multi picks several parts; GearRack with no onPick toggles gear on a tap', (t) async {
    final store = await _open(t, chalk: false);
    var picked = <String>{};
    await t.pumpWidget(MaterialApp(
      theme: pumplexTheme(),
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
    // The FOCUS options are the six body parts: no JUMP, CARRY or CARDIO tag.
    for (final id in ['jump', 'carry', 'cardio']) {
      expect(find.byKey(ValueKey('chalk-pattern.$id')), findsNothing, reason: id);
    }
    expect(find.text('WHOLE BODY:'), findsNothing);
    expect(find.text('JUMP'), findsNothing);
    expect(find.text('CARRY'), findsNothing);
    expect(find.text('CARDIO'), findsNothing);
    for (final b in ['legs', 'chest', 'back', 'shoulders', 'core', 'arms']) {
      expect(find.byKey(ValueKey('chalk-body.$b')), findsOneWidget, reason: b);
    }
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
    // JUMP, CARRY and CARDIO are no focus: they are dropped on write ...
    store.setPlanFocus({'cardio', 'arms', 'jump'});
    expect(store.planFocus, {'arms'});
    store.setPlanFocus({'carry'});
    expect(store.planFocus, isEmpty);
    // ... and on read, from a focus saved before.
    final saved = await SharedPreferences.getInstance();
    await saved.setString('plan_focus_v1', jsonEncode(['arms', 'jump', 'carry', 'cardio']));
    expect(store.planFocus, {'arms'});
    store.setPlanFocus({});
    expect(LogStore.planFocusKey, 'plan_focus_v1');
    final sp = await SharedPreferences.getInstance();
    store.setPlanFocus({'arms', 'legs'});
    expect(jsonDecode(sp.getString('plan_focus_v1')!), ['arms', 'legs']);
    expect(store.backupJson(), isNot(contains('plan_focus')));
    store.setPlanFocus({});
    expect(sp.getString('plan_focus_v1'), isNull);
  });

  testWidgets('HOME with no plan: one card, BUILD A PLAN over ADD EXERCISE (D389)', (t) async {
    await _open(t, chalk: false);
    expect(find.byKey(const ValueKey('today-open-chalk')), findsOneWidget);
    expect(find.byKey(const ValueKey('today-build-plan')), findsOneWidget);
    expect(t.getBottomLeft(find.byKey(const ValueKey('today-build-plan'))).dy,
        lessThan(t.getTopLeft(find.byKey(const ValueKey('today-open-chalk'))).dy));
  });

  testWidgets('HOME with a plan: no BUILD A PLAN button', (t) async {
    await _open(t, chalk: false, plan: true);
    expect(find.byKey(const ValueKey('today-build-plan')), findsNothing);
    expect(find.byKey(const ValueKey('today-build-plan')), findsNothing);
  });

  testWidgets('HOME: no EDIT PLAN link on the empty card or the bar, with or without a plan (D375)', (t) async {
    final store = await _open(t, chalk: false);
    expect(store.plan, isNull);
    expect(find.byKey(const ValueKey('today-empty-card')), findsOneWidget);
    expect(find.text('EDIT PLAN'), findsNothing);
    store.setPlan(Plan(const [PlanDay(id: 'd1', exercises: [])]));
    await _frames(t, 10);
    expect(find.byKey(const ValueKey('today-empty-card')), findsOneWidget);
    expect(find.text('EDIT PLAN'), findsNothing);
  });

  testWidgets('the row is as tall as its current card and follows it on a swipe', (t) async {
    await _open(t);
    final strip = find.byKey(const ValueKey('chalk-row-strip-legs'));
    final box = find.byKey(const ValueKey('chalk-row-height-legs'));
    double h() => t.getSize(box).height;
    final n = int.parse(_pager(t, 'legs').split('/').last.trim());
    final heights = <double>[h()];
    for (var i = 1; i < n && i < 8; i++) {
      await t.fling(strip, const Offset(-400, 0), 3000);
      await _frames(t, 30);
      heights.add(h());
    }
    // The row height follows the card: it is not the same for every card.
    expect(heights.reduce((a, b) => a < b ? a : b), lessThan(heights.reduce((a, b) => a > b ? a : b)));
    // Going back to the first card gives its height again.
    for (var i = 1; i < heights.length; i++) {
      await t.fling(strip, const Offset(400, 0), 3000);
      await _frames(t, 30);
    }
    expect(h(), closeTo(heights.first, 0.5));
  });

  testWidgets('a swipe moves exactly one card and stops with it in place', (t) async {
    await _open(t);
    final strip = find.byKey(const ValueKey('chalk-row-strip-legs'));
    ScrollableState sc() => t.state<ScrollableState>(find.descendant(of: strip, matching: find.byType(Scrollable)));
    expect(sc().position.pixels, 0);
    // A hard fling still moves one card only.
    await t.fling(strip, const Offset(-400, 0), 3000);
    await _frames(t, 30);
    final one = sc().position.pixels;
    expect(_pager(t, 'legs').startsWith('2 / '), isTrue);
    expect(one, greaterThan(200));
    await t.fling(strip, const Offset(-400, 0), 3000);
    await _frames(t, 30);
    expect(_pager(t, 'legs').startsWith('3 / '), isTrue);
    expect(sc().position.pixels, closeTo(one * 2, 1));
    // A short drag that does not pass half a card falls back.
    await t.drag(strip, const Offset(-40, 0));
    await _frames(t, 30);
    expect(sc().position.pixels, closeTo(one * 2, 1));
  });

  testWidgets('the GEAR and FOCUS cards sit on top of the rows and refilter them at once', (t) async {
    final store = await _open(t);
    expect(find.byKey(const ValueKey('chalk-gear-card')), findsOneWidget);
    expect(find.byKey(const ValueKey('chalk-focus-card')), findsOneWidget);
    expect(_rowIds(t).length, greaterThan(2));
    await t.tap(find.byKey(const ValueKey('chalk-focus-card')));
    await _frames(t);
    await t.tap(find.byKey(const ValueKey('chalk-body.arms')));
    await _frames(t);
    expect(store.planFocus, {'arms'});
    expect(_rowIds(t), ['arms']);
    expect(find.byKey(const ValueKey('chalk-pattern.jump')), findsNothing);
    // No focus left: the six parts, then the JUMP, CARRY and CARDIO rows.
    await t.tap(find.byKey(const ValueKey('chalk-body.arms')));
    await _frames(t);
    expect(store.planFocus, isEmpty);
    expect(_rowIds(t).take(6), ['legs', 'chest', 'back', 'shoulders', 'core', 'arms']);
    expect(_rowIds(t).skip(6), everyElement(isIn(['jump', 'carry', 'cardio'])));
    expect(find.byKey(const ValueKey('chalk-forge-it')), findsOneWidget);
    // GEAR: a tap on a lit tool puts it out and the rows refilter.
    await t.tap(find.byKey(const ValueKey('chalk-gear-card')));
    await _frames(t);
    expect(find.byKey(const ValueKey('chalk-gear-rack')), findsOneWidget);
  });

  test('D201: rackOrder is the class tools first, then the rest, each tool once', () {
    for (final c in classGear.keys) {
      final ids = [for (final w in rackOrder(c)) w.id];
      expect(ids.toSet().length, ids.length, reason: c);
      expect(ids.length, chalkRackTools.length, reason: c);
      final own = {...classGear[c]!, 'bodyweight'};
      expect(ids.take(own.length).toSet(), own, reason: c);
      expect(ids.skip(own.length).toList(), [for (final w in chalkRackTools) if (!own.contains(w.id)) w.id], reason: c);
    }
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
