// ADD EXERCISE (CHALK): two rows of chips over one list (launch cut, version B;
// owner, 24 Dec 2026). The fold cards, the gear rack and the sideways rows are gone.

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

/// The keys on screen that start with [prefix], without it, top to bottom.
List<String> _keys(WidgetTester t, String prefix) => [
      for (final e in find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key as ValueKey<String>).value.startsWith(prefix)).evaluate())
        (e.widget.key as ValueKey<String>).value.substring(prefix.length),
    ];

/// The cards of the list, top to bottom.
List<String> _cards(WidgetTester t) => _keys(t, 'chalk-card-');

Future<void> _chip(WidgetTester t, String id) async {
  final chip = find.byKey(ValueKey('chalk-$id'));
  await t.ensureVisible(chip);
  await _frames(t, 4);
  await t.tap(chip);
  await _frames(t, 8);
}

// The flag is a bool or a tristate, by the Flutter version.
bool _lit(WidgetTester t, String id) =>
    '${t.getSemantics(find.byKey(ValueKey('chalk-$id'))).getSemanticsData().flagsCollection.isSelected}'.toLowerCase().contains('true');

void main() {
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  setUp(() => I18n.instance.useJson(langFiles));
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));

  ChalkIndex index() => ChalkIndex.of(exerciseCatalog);

  testWidgets('CHALK opens on one list under two chip rows: ALL is lit, no tool is lit, nothing folds', (t) async {
    final store = await _open(t);
    expect(store.chalk, isEmpty);
    expect(find.byKey(const ValueKey('chalk-chips-body')), findsOneWidget);
    expect(find.byKey(const ValueKey('chalk-chips-gear')), findsOneWidget);
    expect(_lit(t, 'all'), isTrue);
    // Row 1: ALL, the six parts, then JUMP, CARRY and CARDIO.
    for (final id in ['body.legs', 'body.chest', 'body.back', 'body.shoulders', 'body.core', 'body.arms', 'pattern.jump', 'pattern.carry', 'pattern.cardio']) {
      expect(find.byKey(ValueKey('chalk-$id'), skipOffstage: false), findsOneWidget, reason: id);
    }
    // Row 2: every rack tool, the class tools first; none lit.
    final tools = rackOrder(store.gameClass.id);
    expect(_keys(t, 'chalk-tool.').first, tools.first.id);
    for (final w in tools) {
      expect(find.byKey(ValueKey('chalk-${w.key}'), skipOffstage: false), findsOneWidget, reason: w.key);
    }
    expect(_lit(t, tools.first.key), isFalse);
    // The list: the cards of the search with no word, the lit gear first.
    final all = store.chalkCards(const <String>{});
    expect(_cards(t), isNotEmpty);
    expect(_cards(t), all.map((g) => g.key));
    // Gone: the GEAR and FOCUS cards, the rack, the body figure, the rows.
    for (final key in ['chalk-gear-card', 'chalk-focus-card', 'chalk-gear-rack', 'chalk-lifter-panel', 'chalk-rows', 'chalk-rows-view', 'chalk-loadout', 'chalk-filters']) {
      expect(find.byKey(ValueKey(key)), findsNothing, reason: key);
    }
    expect(_keys(t, 'chalk-row-strip-'), isEmpty);
    expect(find.byType(Scrollbar), findsNothing); // no scrollbar (owner, 16 Dec 2026)
    // The chips stay; the list scrolls under them.
    final chips = t.getTopLeft(find.byKey(const ValueKey('chalk-chips')));
    final first = t.getTopLeft(find.byKey(ValueKey('chalk-card-${all.first.key}'))).dy;
    await t.drag(find.byKey(const ValueKey('chalk-results-scroll')), const Offset(0, -300));
    await _frames(t);
    expect(t.getTopLeft(find.byKey(const ValueKey('chalk-chips'))), chips);
    expect(t.getTopLeft(find.byKey(ValueKey('chalk-card-${all.first.key}'), skipOffstage: false)).dy, lessThan(first - 200));
    expect(t.takeException(), isNull);
  });

  testWidgets('row 1: one chip is lit; a part filters the list, a second tap or ALL shows all again', (t) async {
    final store = await _open(t);
    await _chip(t, 'body.legs');
    expect(store.chalk, {'body.legs'});
    expect(_lit(t, 'body.legs'), isTrue);
    expect(_lit(t, 'all'), isFalse);
    final legs = store.chalkCards(const {'body.legs'});
    expect(_cards(t), legs.map((g) => g.key));
    for (final g in legs) {
      expect(g.variants.any((e) => index().words[e.id]!.contains('body.legs')), isTrue, reason: g.key);
    }
    // Another part takes its place.
    await _chip(t, 'body.chest');
    expect(store.chalk, {'body.chest'});
    expect(_lit(t, 'body.legs'), isFalse);
    // A WHOLE BODY word is a chip of the same row.
    await _chip(t, 'pattern.cardio');
    expect(store.chalk, {'pattern.cardio'});
    // A tap on the lit chip puts it out: ALL.
    await _chip(t, 'pattern.cardio');
    expect(store.chalk, isEmpty);
    expect(_lit(t, 'all'), isTrue);
    await _chip(t, 'body.arms');
    await _chip(t, 'all');
    expect(store.chalk, isEmpty);
    expect(t.takeException(), isNull);
  });

  testWidgets('row 2: a tool chip shows only that tool and the card adds a variation of it; my gear does not change', (t) async {
    final store = await _open(t);
    final lit = [...store.litTools];
    expect(lit, isNot(contains('barbell')));
    await _chip(t, 'tool.barbell');
    expect(store.chalk, {'tool.barbell'});
    expect(_lit(t, 'tool.barbell'), isTrue);
    expect(store.litTools, lit, reason: 'a chip only filters');
    final cards = store.chalkCards(const {'tool.barbell'});
    expect(_cards(t), cards.map((g) => g.key));
    // ADD TO TODAY adds a barbell variation, not the default of my gear.
    await t.ensureVisible(find.byKey(ValueKey('chalk-add-${cards.first.key}')));
    await t.tap(find.byKey(ValueKey('chalk-add-${cards.first.key}')));
    await _frames(t, 6);
    expect(store.todayIds, hasLength(1));
    expect(chalkToolOf(exerciseCatalog.byId[store.todayIds.single]!), 'barbell');
    expect(find.byKey(const ValueKey('chalk-results-view')), findsOneWidget, reason: 'an add keeps CHALK open');
    // Another tool takes its place; a second tap puts it out.
    await _chip(t, 'tool.dumbbell');
    expect(store.chalk, {'tool.dumbbell'});
    await _chip(t, 'tool.dumbbell');
    expect(store.chalk, isEmpty);
    expect(store.litTools, lit);
    expect(t.takeException(), isNull);
  });

  testWidgets('the two rows work together, and each keeps its own chip', (t) async {
    final store = await _open(t);
    await _chip(t, 'body.arms');
    await _chip(t, 'tool.barbell');
    expect(store.chalk, {'body.arms', 'tool.barbell'});
    final cards = store.chalkCards(const {'body.arms', 'tool.barbell'});
    expect(cards, isNotEmpty);
    expect(_cards(t), cards.map((g) => g.key));
    for (final g in cards) {
      expect(g.variants.any((e) => index().words[e.id]!.containsAll(const ['body.arms', 'tool.barbell'])), isTrue, reason: g.key);
    }
    // The first card adds a barbell variation for the arms.
    await t.ensureVisible(find.byKey(ValueKey('chalk-add-${cards.first.key}')));
    await t.tap(find.byKey(ValueKey('chalk-add-${cards.first.key}')));
    await _frames(t, 6);
    expect(index().words[store.todayIds.single]!.containsAll(const ['body.arms', 'tool.barbell']), isTrue);
    // A new part keeps the tool; ALL keeps the tool; the tool chip keeps the part.
    await _chip(t, 'body.legs');
    expect(store.chalk, {'body.legs', 'tool.barbell'});
    await _chip(t, 'all');
    expect(store.chalk, {'tool.barbell'});
    await _chip(t, 'body.back');
    await _chip(t, 'tool.barbell');
    expect(store.chalk, {'body.back'});
    expect(t.takeException(), isNull);
  });

  testWidgets('no tool chip lit: a card adds the default variation of my gear (D492)', (t) async {
    final store = await _open(t);
    await _chip(t, 'body.chest');
    final card = store.chalkCards(const {'body.chest'}).first;
    await t.tap(find.byKey(ValueKey('chalk-add-${card.key}')));
    await _frames(t, 6);
    expect(store.todayIds.single, rackDefault(card, store.litTools).id);
    expect(find.text('IN TODAY'), findsWidgets);
  });

  testWidgets('two chips with no exercise: one plain line and FORGE IT; the chip that gives nothing still takes a tap', (t) async {
    final store = await _open(t);
    // A pair of chips with no exercise.
    final pair = [
      for (final b in ChalkChips.parts)
        for (final w in chalkRackTools)
          if (index().count({b.key, w.key}) == 0) (b.key, w.key),
    ].first;
    await _chip(t, pair.$1);
    await _chip(t, pair.$2);
    expect(store.chalk, {pair.$1, pair.$2});
    expect(_cards(t), isEmpty);
    expect(find.byKey(const ValueKey('chalk-results-empty')), findsOneWidget);
    expect(find.byKey(const ValueKey('chalk-forge-it')), findsOneWidget);
    await _chip(t, pair.$2);
    expect(_cards(t), isNotEmpty);
    expect(t.takeException(), isNull);
  });

  for (final lang in ['en', 'ro']) {
    testWidgets('360 dp, $lang, text 1.6: the chip rows are 48 dp high and nothing overflows', (t) async {
      I18n.instance.setLanguage(lang);
      addTearDown(() => I18n.instance.setLanguage('en'));
      t.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await _open(t);
      expect(t.getSize(find.byKey(const ValueKey('chalk-chips-body'))).height, 48);
      expect(t.getSize(find.byKey(const ValueKey('chalk-chips-gear'))).height, 48);
      await _chip(t, 'pattern.cardio');
      await _chip(t, rackOrder('scrapper').last.key);
      expect(_cards(t).length + find.byKey(const ValueKey('chalk-results-empty')).evaluate().length, greaterThan(0));
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('GearRack with no onPick (BUILD A PLAN) lights a tool or puts it out on a tap', (t) async {
    final store = await _open(t, chalk: false);
    await t.pumpWidget(MaterialApp(
      theme: pumplexTheme(),
      home: Scaffold(body: ListView(children: [GearRack(store: store)])),
    ));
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

  testWidgets('HOME with no plan: ADD EXERCISE on the list, BUILD A PLAN only in the Menu', (t) async {
    await _open(t, chalk: false);
    expect(find.byKey(const ValueKey('today-open-chalk')), findsOneWidget);
    expect(find.byKey(const ValueKey('today-build-plan')), findsNothing);
  });

  testWidgets('HOME with a plan: no BUILD A PLAN button on the list', (t) async {
    await _open(t, chalk: false, plan: true);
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
