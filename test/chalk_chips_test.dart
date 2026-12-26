// ADD EXERCISE (CHALK): the focus chips and the tool row over one list. The
// parts never move; the muscles of the lit part show below them
// (docs/tickets/tool-on-card/01-focus-rows.md).

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data' show ByteData;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/chalk.dart';
import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/game/plan.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/store.dart';
import 'open_chalk_helper.dart';
import 'fixtures/plan_days.dart';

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
  SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_scrapper.toJson()), ...prefs});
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

/// The focus table of the spec (part 1): the number of cards for each chip.
const _parts = {'upper': 78, 'lower': 32, 'core': 23, 'full': 13};
const _muscles = {
  'upper': {'chest': 11, 'back': 24, 'shoulders': 25, 'biceps': 10, 'triceps': 12, 'forearms': 2},
  'lower': {'quads': 14, 'hamstrings': 8, 'glutes': 6, 'calves': 2, 'innerthigh': 2, 'outerthigh': 1},
  'core': <String, int>{},
  'full': {'jump': 10, 'carry': 1, 'cardio': 2},
};

/// The rect of every chip on screen, by its id.
Map<String, Rect> _rects(WidgetTester t) => {
      for (final prefix in ['chalk-focus.', 'chalk-tool.'])
        for (final id in _keys(t, prefix)) '$prefix$id': t.getRect(find.byKey(ValueKey('$prefix$id'), skipOffstage: false)),
    };

/// The muscle chips on screen, line by line.
List<List<String>> _lines(WidgetTester t, String part) {
  final lines = <double, List<String>>{};
  for (final m in _muscles[part]!.keys) {
    (lines[t.getRect(find.byKey(ValueKey('chalk-focus.$m'))).top] ??= []).add(m);
  }
  return [for (final y in lines.keys.toList()..sort()) lines[y]!];
}

void _phone360(WidgetTester t) {
  t.view.physicalSize = const Size(1080, 2340);
  t.view.devicePixelRatio = 3;
}

void main() {
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  setUp(() => I18n.instance.useJson(langFiles));
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));
  // The real chip font: the chips measure their words.
  setUpAll(() async {
    final bytes = File('assets/fonts/Anton-Regular.ttf').readAsBytesSync();
    await (FontLoader('Anton')..addFont(Future.value(ByteData.sublistView(bytes)))).load();
  });

  ChalkIndex index() => ChalkIndex.of(exerciseCatalog);

  testWidgets('CHALK opens on one list under the four parts and the tool row: no chip is lit, nothing folds', (t) async {
    final store = await _open(t);
    expect(store.chalk, isEmpty);
    expect(find.byKey(const ValueKey('chalk-chips-body')), findsOneWidget);
    expect(find.byKey(const ValueKey('chalk-chips-gear')), findsOneWidget);
    // Row 1: the four parts, side by side and equal; no ALL chip; no row 2.
    expect(_keys(t, 'chalk-focus.'), _parts.keys);
    final boxes = [for (final id in _parts.keys) t.getRect(find.byKey(ValueKey('chalk-focus.$id')))];
    for (final (i, b) in boxes.indexed) {
      expect(b.top, boxes.first.top, reason: '$i');
      expect(b.width, closeTo(boxes.first.width, 0.5), reason: '$i');
      expect(_lit(t, 'focus.${_parts.keys.elementAt(i)}'), isFalse);
    }
    expect(find.byKey(const ValueKey('chalk-all')), findsNothing);
    expect(find.byKey(const ValueKey('chalk-chips-muscle')), findsNothing);
    // The tool row: every rack tool, the class tools first; none lit.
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

  testWidgets('a part shows its cards and its muscles below it; a second tap puts it out; no chip of row 1 moves', (t) async {
    final store = await _open(t);
    final home = _rects(t);
    final row1 = [for (final id in _parts.keys) 'chalk-focus.$id'];
    void unmoved(String why) {
      final now = _rects(t);
      for (final k in row1) {
        expect(now[k], home[k], reason: '$why: $k');
      }
    }

    for (final part in [..._parts.keys, ..._parts.keys.toList().reversed]) {
      final lit = store.chalk.contains('focus.$part');
      await _chip(t, 'focus.$part');
      unmoved(part);
      if (lit) {
        expect(store.chalk, isEmpty, reason: part);
        expect(find.byKey(const ValueKey('chalk-chips-muscle')), findsNothing);
      } else {
        expect(store.chalk, {'focus.$part'});
        expect(_lit(t, 'focus.$part'), isTrue);
        expect(_keys(t, 'chalk-focus.'), [..._parts.keys, ..._muscles[part]!.keys]);
        final cards = store.chalkCards({'focus.$part'});
        expect(cards, hasLength(_parts[part]!));
        expect(_cards(t), cards.map((g) => g.key));
      }
    }
    expect(t.takeException(), isNull);
  });

  testWidgets('a muscle shows only its cards and moves no chip; a tap on it shows the part again; another part puts it out', (t) async {
    final store = await _open(t);
    await _chip(t, 'focus.upper');
    expect(_lines(t, 'upper'), [
      ['chest', 'back', 'shoulders'],
      ['biceps', 'triceps', 'forearms'],
    ]);
    // The chips are below row 1 and above the tool row.
    expect(t.getRect(find.byKey(const ValueKey('chalk-focus.chest'))).top, greaterThan(t.getRect(find.byKey(const ValueKey('chalk-focus.upper'))).bottom));
    expect(t.getRect(find.byKey(const ValueKey('chalk-chips-gear'))).top, greaterThan(t.getRect(find.byKey(const ValueKey('chalk-focus.biceps'))).bottom));
    final before = _rects(t);
    await _chip(t, 'focus.biceps');
    expect(_rects(t), before);
    expect(_lit(t, 'focus.upper'), isTrue);
    expect(_lit(t, 'focus.biceps'), isTrue);
    final biceps = store.chalkCards(store.chalk);
    expect(biceps, hasLength(_muscles['upper']!['biceps']!));
    expect(_cards(t), biceps.map((g) => g.key));
    for (final g in biceps) {
      expect(g.variants.any((e) => e.muscle == 'biceps'), isTrue, reason: g.key);
    }
    // Another muscle takes its place.
    await _chip(t, 'focus.triceps');
    expect(_lit(t, 'focus.biceps'), isFalse);
    expect(_cards(t), hasLength(_muscles['upper']!['triceps']!));
    // The lit muscle: the whole part again.
    await _chip(t, 'focus.triceps');
    expect(store.chalk, {'focus.upper'});
    await _chip(t, 'focus.back');
    await _chip(t, 'focus.lower');
    expect(store.chalk, {'focus.lower'});
    await _chip(t, 'focus.upper');
    expect(store.chalk, {'focus.upper'});
    expect(t.takeException(), isNull);
  });

  testWidgets('the list starts at the top after a chip tap; DONE and a new visit start with no lit chip', (t) async {
    final store = await _open(t);
    Future<void> scroll() async {
      await t.drag(find.byKey(const ValueKey('chalk-results-scroll')), const Offset(0, -400));
      await _frames(t);
    }

    double firstTop() => t.getRect(find.byKey(ValueKey('chalk-card-${_cards(t).first}'), skipOffstage: false)).top -
        t.getRect(find.byKey(const ValueKey('chalk-results-scroll'))).top;

    final top = firstTop();
    // A part, a muscle, the muscle again, and the part again.
    for (final id in ['focus.upper', 'focus.back', 'focus.back', 'focus.upper']) {
      await scroll();
      expect(firstTop(), lessThan(top), reason: id);
      await _chip(t, id);
      expect(firstTop(), closeTo(top, 0.5), reason: id);
    }
    await _chip(t, 'focus.upper');
    await _chip(t, 'focus.back');
    await t.tap(find.byKey(const ValueKey('chalk-back-today')));
    await _frames(t);
    await _openChalk(t);
    expect(store.chalk, isEmpty);
    expect(_lit(t, 'focus.upper'), isFalse);
    expect(find.byKey(const ValueKey('chalk-chips-muscle')), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('each focus chip says its name and if it is lit, and takes a tap 48 dp high', (t) async {
    final handle = t.ensureSemantics();
    final store = await _open(t);
    await _chip(t, 'focus.lower');
    for (final id in ['lower', 'quads']) {
      final chip = find.byKey(ValueKey('chalk-focus.$id'));
      final node = t.getSemantics(chip).getSemanticsData();
      expect(node.label, I18n.instance.t('chalk.focus.$id'), reason: id);
      expect(node.flagsCollection.isButton, isTrue, reason: id);
      expect(_lit(t, 'focus.$id'), id == 'lower');
    }
    // 4 dp above the 40 dp box of each row of chips.
    for (final id in ['upper', 'quads', 'calves']) {
      final box = t.getRect(find.byKey(ValueKey('chalk-focus.$id')));
      expect(box.height, 40, reason: id);
      await t.tapAt(Offset(box.center.dx, box.top - 3));
      await _frames(t, 8);
      expect(store.chalk, contains('focus.$id'), reason: id);
      if (id == 'upper') await _chip(t, 'focus.lower');
    }
    handle.dispose();
  });

  testWidgets('a tool chip shows only that tool and the card adds a variation of it; my gear does not change', (t) async {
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

  testWidgets('the focus and the tool work together, and each keeps its own chip', (t) async {
    final store = await _open(t);
    await _chip(t, 'focus.upper');
    await _chip(t, 'focus.biceps');
    await _chip(t, 'tool.barbell');
    const line = {'focus.upper', 'focus.biceps', 'tool.barbell'};
    expect(store.chalk, line);
    final cards = store.chalkCards(line);
    expect(cards, isNotEmpty);
    expect(_cards(t), cards.map((g) => g.key));
    for (final g in cards) {
      expect(g.variants.any((e) => index().words[e.id]!.containsAll(line)), isTrue, reason: g.key);
    }
    // The first card adds a barbell variation for the biceps.
    await t.ensureVisible(find.byKey(ValueKey('chalk-add-${cards.first.key}')));
    await t.tap(find.byKey(ValueKey('chalk-add-${cards.first.key}')));
    await _frames(t, 6);
    expect(index().words[store.todayIds.single]!.containsAll(line), isTrue);
    // A new part keeps the tool; a part put out keeps the tool; the tool chip keeps the part.
    await _chip(t, 'focus.lower');
    expect(store.chalk, {'focus.lower', 'tool.barbell'});
    await _chip(t, 'focus.lower');
    expect(store.chalk, {'tool.barbell'});
    await _chip(t, 'focus.core');
    await _chip(t, 'tool.barbell');
    expect(store.chalk, {'focus.core'});
    expect(t.takeException(), isNull);
  });

  testWidgets('no tool chip lit: a card adds the default variation of my gear (D492)', (t) async {
    final store = await _open(t);
    await _chip(t, 'focus.upper');
    final card = store.chalkCards(const {'focus.upper'}).first;
    await t.tap(find.byKey(ValueKey('chalk-add-${card.key}')));
    await _frames(t, 6);
    expect(store.todayIds.single, rackDefault(card, store.litTools).id);
    expect(find.text('IN TODAY'), findsWidgets);
  });

  testWidgets('two chips with no exercise: one plain line and no FORGE IT; the chip that gives nothing still takes a tap', (t) async {
    final store = await _open(t);
    // A part and a tool with no exercise.
    final pair = [
      for (final part in _parts.keys)
        for (final w in chalkRackTools)
          if (index().count({'focus.$part', w.key}) == 0) ('focus.$part', w.key),
    ].first;
    await _chip(t, pair.$1);
    await _chip(t, pair.$2);
    expect(store.chalk, {pair.$1, pair.$2});
    expect(_cards(t), isEmpty);
    expect(find.byKey(const ValueKey('chalk-results-empty')), findsOneWidget);
    expect(find.text(I18n.instance.t('chalk.none')), findsOneWidget);
    expect(find.byKey(const ValueKey('chalk-forge-it')), findsNothing, reason: 'FORGE is hidden');
    await _chip(t, pair.$2);
    expect(_cards(t), isNotEmpty);
    expect(t.takeException(), isNull);
  });

  testWidgets('FORGE is hidden (launch cut): no FORGE IT at the end of the list, no pencil on a forged card; the forged exercise still shows and adds', (t) async {
    final store = await _open(t);
    final move = store.forge({'move.curl', 'tool.dumbbell'}, 'biceps', 'MY CURL', toToday: false);
    await _openChalk(t);
    expect(find.byKey(const ValueKey('chalk-forge-it'), skipOffstage: false), findsNothing);
    final add = find.byKey(ValueKey('chalk-result-add-${move.id}'), skipOffstage: false);
    expect(add, findsOneWidget, reason: 'the forged exercise is in the list');
    expect(find.byKey(ValueKey('chalk-forge-edit-${move.id}'), skipOffstage: false), findsNothing);
    await t.ensureVisible(add);
    await t.pump(const Duration(milliseconds: 100));
    await t.tap(add);
    await t.pump(const Duration(milliseconds: 300));
    expect(store.todayIds, contains(move.id));
    expect(t.takeException(), isNull);
  });

  for (final lang in ['en', 'ro']) {
    for (final scale in [1.0, 1.6]) {
      testWidgets('360 dp, $lang, text $scale: the chips are on the screen with all their words, and nothing overflows', (t) async {
        I18n.instance.setLanguage(lang);
        addTearDown(() => I18n.instance.setLanguage('en'));
        t.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        await _open(t);
        _phone360(t);
        await _frames(t, 6);
        for (final part in _parts.keys) {
          await _chip(t, 'focus.$part');
          for (final id in [..._parts.keys, ..._muscles[part]!.keys]) {
            final chip = find.byKey(ValueKey('chalk-focus.$id'));
            final box = t.getRect(chip);
            expect(box.left, greaterThanOrEqualTo(0), reason: id);
            expect(box.right, lessThanOrEqualTo(360), reason: id);
            final text = t.getRect(find.descendant(of: chip, matching: find.byType(Text)));
            expect(box.inflate(0.5).contains(text.topLeft) && box.inflate(0.5).contains(text.bottomRight), isTrue, reason: '$id: $box $text');
          }
          if (_muscles[part]!.isNotEmpty) {
            final most = scale == 1.0 ? 3 : 2;
            final lines = _lines(t, part);
            expect(lines.map((l) => l.length), everyElement(lessThanOrEqualTo(3)), reason: part);
            if (scale == 1.0) expect(lines.first, hasLength(most), reason: part);
          }
        }
        await _chip(t, 'focus.full');
        await _chip(t, rackOrder('scrapper').last.key);
        expect(_cards(t).length + find.byKey(const ValueKey('chalk-results-empty')).evaluate().length, greaterThan(0));
        expect(t.takeException(), isNull);
      });
    }
  }

  testWidgets('HOME with no plan: ADD EXERCISE on the list, no BUILD A PLAN', (t) async {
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

  test('the focus table: the cards of each chip on the real list; no card is left out', () {
    Set<String> cards(String id) => index().search({'focus.$id'}).map((g) => g.key).toSet();
    for (final MapEntry(:key, :value) in _parts.entries) {
      expect(cards(key), hasLength(value), reason: key);
      for (final m in _muscles[key]!.entries) {
        expect(cards(m.key), hasLength(m.value), reason: m.key);
      }
      if (_muscles[key]!.isNotEmpty) expect({for (final m in _muscles[key]!.keys) ...cards(m)}, cards(key), reason: key);
    }
    expect(exerciseCatalog.groups, hasLength(144));
    expect({for (final p in _parts.keys) ...cards(p)}, {for (final g in exerciseCatalog.groups) g.key});
    // The chips are the table's, in its order.
    expect(chalkFocus.keys, _parts.keys);
    for (final part in _parts.keys) {
      expect(chalkFocus[part], _muscles[part]!.keys, reason: part);
    }
    // A jump, carry or cardio exercise is in FULL BODY only.
    for (final e in exerciseCatalog.all) {
      if (!['plyo', 'power', 'carry', 'cardio'].contains(e.pattern)) continue;
      final focus = index().words[e.id]!.where((k) => k.startsWith('focus.')).toList();
      expect(focus, hasLength(2), reason: e.id);
      expect(focus, contains('focus.full'), reason: e.id);
    }
    // Every chip has an English and a Romanian label.
    for (final id in [..._parts.keys, for (final m in _muscles.values) ...m.keys]) {
      for (final lang in langFiles.keys) {
        expect(langFiles[lang], contains('"chalk.focus.$id"'), reason: '$lang $id');
      }
    }
  });

  test('FORGE (hidden) gets the old words for the lit focus', () {
    expect(chalkOldWords({'focus.upper', 'focus.biceps', 'tool.cable'}), {'body.arms', 'tool.cable'});
    expect(chalkOldWords({'focus.lower', 'focus.quads'}), {'body.legs'});
    expect(chalkOldWords({'focus.core'}), {'body.core'});
    expect(chalkOldWords({'focus.full', 'focus.jump'}), {'pattern.jump'});
    expect(chalkOldWords({'focus.upper', 'move.curl'}), {'move.curl'});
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

  test('P6: Band-Assisted Pull-Up needs the band tool; a padded day never gets Ab Wheel Rollout', () {
    exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync());
    expect(chalkToolOf(exerciseCatalog.byId['Band_Assisted_Pull-Up']!), 'bands');
    expect(fitsGear(exerciseCatalog.byId['Band_Assisted_Pull-Up']!, ['bodyweight']), isFalse);
    expect(fitsGear(exerciseCatalog.byId['Band_Assisted_Pull-Up']!, ['bands']), isTrue);
    final days = starterCycle('scrapper', 0, fits: (e) => fitsGear(e, ['bodyweight', 'rings']));
    for (final d in days) {
      expect(d.exercises, isNot(contains('Ab_Roller')));
      expect(d.exercises, isNot(contains('Band_Assisted_Pull-Up')));
    }
  });
}
