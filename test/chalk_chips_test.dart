// ADD EXERCISE (CHALK): the focus chips over one list, and the tool on each
// card. The parts never move; the muscles of the lit part show below them
// (docs/tickets/tool-on-card/01-focus-rows.md, 02-tool-button.md).

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data' show ByteData;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/semantics.dart' show SemanticsData;
import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/chalk.dart';
import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/game/plan.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/views/chalk.dart' show kChalkTap;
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
      for (final id in _keys(t, 'chalk-focus.')) 'chalk-focus.$id': t.getRect(find.byKey(ValueKey('chalk-focus.$id'), skipOffstage: false)),
    };

const _bench = 'move:bench press', _squat = 'move:squat', _curl = 'move:bicep curl';

Finder _k(String key) => find.byKey(ValueKey(key));

/// The words on the tool button of card [card]; null with no button.
String? _tool(WidgetTester t, String card) {
  final button = find.byKey(ValueKey('chalk-tool-$card'), skipOffstage: false);
  if (button.evaluate().isEmpty) return null;
  return t.widget<Text>(find.descendant(of: button, matching: find.byType(Text), skipOffstage: false)).data;
}

/// The tools of the open list, in reading order.
List<String> _options(WidgetTester t) => _keys(t, 'chalk-pick-');

Future<void> _tap(WidgetTester t, String key) async {
  await t.ensureVisible(_k(key));
  await _frames(t, 4);
  await t.tap(_k(key));
  await _frames(t, 8);
}

/// Opens the tool list of [card] and picks [tool].
Future<void> _pick(WidgetTester t, String card, String tool) async {
  await _tap(t, 'chalk-tool-$card');
  await _tap(t, 'chalk-pick-$tool');
}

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

  testWidgets('CHALK opens on one list under the four parts: no chip is lit, nothing folds, no tool row', (t) async {
    final store = await _open(t);
    expect(store.chalk, isEmpty);
    expect(find.byKey(const ValueKey('chalk-chips-body')), findsOneWidget);
    expect(find.byKey(const ValueKey('chalk-chips-gear')), findsNothing);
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
    // No tool chips: the tool is on the card.
    expect(_keys(t, 'chalk-tool.'), isEmpty);
    // The list: the cards of the search with no word.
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
    // The chips are below row 1.
    expect(t.getRect(find.byKey(const ValueKey('chalk-focus.chest'))).top, greaterThan(t.getRect(find.byKey(const ValueKey('chalk-focus.upper'))).bottom));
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

  testWidgets('the tool button shows the icon, the name and an arrow; it opens the tools in the card, the usual tool first; a tap picks one and closes the list', (t) async {
    final store = await _open(t);
    expect(_tool(t, _bench), 'BARBELL'); // a scrapper has no barbell: the class has no effect
    final button = _k('chalk-tool-$_bench');
    expect(find.descendant(of: button, matching: find.byType(Image)), findsNWidgets(2)); // the tool icon and the arrow
    final add = _k('chalk-add-$_bench');
    expect(t.getSize(button).height, t.getSize(add).height);
    expect(t.getSize(button).height, greaterThanOrEqualTo(kChalkTap));
    expect(t.getRect(button).left, greaterThan(t.getRect(add).right));
    expect(_options(t), isEmpty);
    await _tap(t, 'chalk-tool-$_bench');
    expect(_options(t), ['barbell', 'dumbbell', 'smith', 'ezbar']);
    for (final tool in _options(t)) {
      final option = find.descendant(of: _k('chalk-card-$_bench'), matching: _k('chalk-pick-$tool'));
      expect(option, findsOneWidget, reason: tool);
      expect(find.descendant(of: option, matching: find.byType(Image)), findsOneWidget, reason: tool);
      expect(t.getSize(option).height, greaterThanOrEqualTo(kChalkTap), reason: tool);
    }
    // A second tap on the button closes the list.
    await _tap(t, 'chalk-tool-$_bench');
    expect(_options(t), isEmpty);
    await _pick(t, _bench, 'dumbbell');
    expect(_options(t), isEmpty);
    expect(_tool(t, _bench), 'DUMBBELL');
    expect(store.chalk, isEmpty);
    expect(_k('chalk-result-add-Dumbbell_Bench_Press'), findsOneWidget);
    await _tap(t, 'chalk-add-$_bench');
    expect(store.todayIds, ['Dumbbell_Bench_Press']);
    expect(t.takeException(), isNull);
  });

  testWidgets('one card is open at a time', (t) async {
    await _open(t);
    await _tap(t, 'chalk-tool-$_bench');
    await _tap(t, 'chalk-tool-$_squat');
    expect(find.byKey(const ValueKey('chalk-tools-$_bench')), findsNothing);
    expect(find.byKey(const ValueKey('chalk-tools-$_squat')), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('a card with one tool has no tool button', (t) async {
    final store = await _open(t);
    final one = store.chalkCards(const <String>{}).firstWhere((g) => g.variants.map(chalkToolOf).toSet().length == 1);
    expect(_tool(t, _bench), isNotNull);
    expect(_k('chalk-add-${one.key}'), findsOneWidget);
    expect(_tool(t, one.key), isNull);
    expect(t.takeException(), isNull);
  });

  testWidgets('with a focus lit a card shows the tools of the matching variations, and an add trains the focus', (t) async {
    final store = await _open(t);
    await _chip(t, 'focus.upper');
    await _chip(t, 'focus.triceps');
    // No triceps bench press with a dumbbell.
    expect(_tool(t, _bench), 'BARBELL');
    await _tap(t, 'chalk-tool-$_bench');
    expect(_options(t), ['barbell', 'smith', 'ezbar']);
    await _tap(t, 'chalk-tool-$_bench');
    // The normal barbell bench press trains the chest: the first matching one.
    await _tap(t, 'chalk-add-$_bench');
    expect(store.todayIds, ['Close-Grip_Barbell_Bench_Press']);
    // The chest has the normal variation.
    await _chip(t, 'focus.chest');
    await _tap(t, 'chalk-add-$_bench');
    expect(store.todayIds.last, 'Barbell_Bench_Press_-_Medium_Grip');
    expect(t.takeException(), isNull);
  });

  testWidgets('IN TODAY is for one variation: another tool brings the add button back, and the day gets both', (t) async {
    final store = await _open(t);
    await _tap(t, 'chalk-add-$_bench');
    expect(_k('chalk-result-today-Barbell_Bench_Press_-_Medium_Grip'), findsOneWidget);
    expect(_k('chalk-add-$_bench'), findsOneWidget);
    expect(_tool(t, _bench), 'BARBELL');
    await _pick(t, _bench, 'dumbbell');
    expect(_k('chalk-result-add-Dumbbell_Bench_Press'), findsOneWidget);
    await _tap(t, 'chalk-add-$_bench');
    expect(store.todayIds, ['Barbell_Bench_Press_-_Medium_Grip', 'Dumbbell_Bench_Press']);
    expect(_k('chalk-result-today-Dumbbell_Bench_Press'), findsOneWidget);
    // Back to the first tool: it says IN TODAY again.
    await _pick(t, _bench, 'barbell');
    expect(_k('chalk-result-today-Barbell_Bench_Press_-_Medium_Grip'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('first day: a dumbbell bench press changes the barbell cards, not the curl; the sheet shows it again after it closes', (t) async {
    await _open(t);
    await _pick(t, _bench, 'dumbbell');
    expect(_tool(t, _squat), 'BARBELL', reason: 'a pick is for its card only');
    await _tap(t, 'chalk-add-$_bench');
    const others = [_squat, 'move:shoulder press', 'move:deadlift', 'move:romanian deadlift'];
    for (final card in others) {
      expect(_tool(t, card), 'DUMBBELL', reason: card);
    }
    expect(_tool(t, _curl), 'EZ BAR');
    // The open page has the bench press with no logged set.
    await _tap(t, 'chalk-back-today');
    await _openChalk(t);
    expect(_tool(t, _bench), 'DUMBBELL');
    expect(_tool(t, _squat), 'DUMBBELL');
    expect(t.takeException(), isNull);
  });

  testWidgets('a log with a barbell bench press and a cable curl: the squat shows the barbell, the curl the cable', (t) async {
    final log = [
      const Session(id: 's1', date: '2026-11-19', exercises: [
        SessionExercise(exerciseId: 'Barbell_Bench_Press_-_Medium_Grip', sets: 1),
        SessionExercise(exerciseId: 'Cable_Hammer_Curls_-_Rope_Attachment', sets: 1),
        SessionExercise(exerciseId: 'Standing_Biceps_Cable_Curl', sets: 1),
      ]),
    ];
    await _open(t, prefs: {LogStore.sessionsKey: jsonEncode([for (final s in log) s.toJson()])});
    expect(_tool(t, _squat), 'BARBELL');
    expect(_tool(t, _curl), 'CABLE');
    expect(t.takeException(), isNull);
  });

  testWidgets('an exercise that was added, never logged and then removed leaves no memory', (t) async {
    final store = await _open(t);
    await _pick(t, _bench, 'dumbbell');
    await _tap(t, 'chalk-add-$_bench');
    await _tap(t, 'chalk-back-today');
    store.removeExercise('Dumbbell_Bench_Press');
    await _frames(t);
    await _openChalk(t);
    expect(_tool(t, _bench), 'BARBELL');
    expect(_tool(t, _squat), 'BARBELL');
    expect(t.takeException(), isNull);
  });

  testWidgets('another plan day gives the tool; the memory is read when the sheet opens, not at each change', (t) async {
    final store = await _open(t, chalk: false);
    store.setPlan(Plan(const [PlanDay(id: 'd1', exercises: []), PlanDay(id: 'd2', exercises: ['Dumbbell_Bench_Press'])]));
    await _openChalk(t);
    expect(_tool(t, _bench), 'DUMBBELL');
    expect(_tool(t, _squat), 'DUMBBELL');
    store.setPlan(Plan(const [PlanDay(id: 'd1', exercises: []), PlanDay(id: 'd2', exercises: [])]));
    await _frames(t);
    expect(_tool(t, _bench), 'DUMBBELL');
    expect(t.takeException(), isNull);
  });

  testWidgets('smart order: the movements that the day lacks come first; an add moves no card; a new visit makes a new order', (t) async {
    final store = await _open(t, chalk: false);
    store.addToToday('Barbell_Bench_Press_-_Medium_Grip');
    await _openChalk(t);
    const press = 'move:shoulder press', dip = 'move:dip', raise = 'move:lateral raise', fly = 'move:fly', plank = 'move:plank';
    final opened = _cards(t);
    expect(opened.take(5), [press, dip, raise, fly, plank]);
    await _tap(t, 'chalk-add-$press');
    expect(_cards(t), opened);
    // A chip: the lead cards again, from the movements missed at the open.
    await _chip(t, 'focus.upper');
    expect(_cards(t).take(4), [press, dip, raise, fly]);
    await _chip(t, 'focus.upper');
    expect(_cards(t), opened);
    await _tap(t, 'chalk-back-today');
    await _openChalk(t);
    expect(_cards(t).take(4), [dip, raise, fly, plank]);
    expect(_cards(t), hasLength(opened.length));
    expect(t.takeException(), isNull);
  });

  testWidgets('a full day says so as before, with no tool button', (t) async {
    final store = await _open(t, chalk: false);
    store.setPlan(Plan(const [PlanDay(id: 'd1', exercises: [])]));
    await _openChalk(t);
    await _tap(t, 'chalk-tool-$_bench'); // a list left open goes too
    final moves = [for (final g in exerciseCatalog.groups) if (g.key != _bench) g.variants.first.id].take(maxDayMoves);
    for (final id in moves) {
      store.addToToday(id);
    }
    await _frames(t);
    expect(store.dayFull, isTrue);
    expect(find.descendant(of: _k('chalk-add-$_bench'), matching: find.text(I18n.instance.t('chalk.dayFull'))), findsOneWidget);
    expect(_tool(t, _bench), isNull);
    expect(_keys(t, 'chalk-tool-'), isEmpty);
    expect(_options(t), isEmpty);
    expect(t.takeException(), isNull);
  });

  testWidgets('a picked tool that is not added is forgotten when the sheet closes', (t) async {
    await _open(t);
    await _pick(t, _squat, 'dumbbell');
    expect(_tool(t, _squat), 'DUMBBELL');
    await _chip(t, 'focus.lower');
    expect(_tool(t, _squat), 'DUMBBELL', reason: 'a chip does not close the sheet');
    await t.tap(_k('chalk-back-today'));
    await _frames(t);
    await _openChalk(t);
    expect(_tool(t, _squat), 'BARBELL');
    expect(t.takeException(), isNull);
  });

  testWidgets('the list is the most common first, then by name; the class and my gear have no effect', (t) async {
    final sorted = [...exerciseCatalog.groups]..sort((a, b) => a.rank != b.rank ? a.rank - b.rank : a.name.compareTo(b.name));
    final order = [for (final g in sorted) g.key];
    final store = await _open(t);
    expect(_cards(t), order);
    store.toggleGear('cable');
    store.toggleGear('rings');
    await _frames(t, 4);
    expect(_cards(t), order);
    expect(_tool(t, _bench), 'BARBELL');
    expect(find.bySemanticsLabel('my gear'), findsNothing);
    for (final s in t.widgetList<Semantics>(find.descendant(of: _k('chalk-results'), matching: find.byType(Semantics)))) {
      expect(s.properties.value, isNot('my gear'));
    }
    expect(t.takeException(), isNull);
  });

  testWidgets('a screen reader hears the tool, its exercise, if the list is open, and the picked option', (t) async {
    final handle = t.ensureSemantics();
    await _open(t);
    SemanticsData node() => t.getSemantics(_k('chalk-tool-$_bench')).getSemanticsData();
    bool open() => '${node().flagsCollection.isExpanded}'.toLowerCase().contains('true');
    expect(node().label, 'Gear: Barbell. Change the gear for Bench Press');
    expect(node().flagsCollection.isButton, isTrue);
    expect(open(), isFalse);
    await _tap(t, 'chalk-tool-$_bench');
    expect(open(), isTrue);
    for (final (tool, name, lit) in [('barbell', 'Barbell', true), ('dumbbell', 'Dumbbell', false)]) {
      final option = t.getSemantics(_k('chalk-pick-$tool')).getSemanticsData();
      expect(option.label, name);
      expect(option.flagsCollection.isButton, isTrue);
      expect(_lit(t, 'pick-$tool'), lit, reason: tool);
    }
    handle.dispose();
  });

  testWidgets('no exercise has all the words: one plain line and no FORGE IT', (t) async {
    final store = await _open(t);
    store.setChalk({'focus.upper', 'move.squat'});
    await _frames(t);
    expect(_cards(t), isEmpty);
    expect(find.byKey(const ValueKey('chalk-results-empty')), findsOneWidget);
    expect(find.text(I18n.instance.t('chalk.none')), findsOneWidget);
    expect(find.byKey(const ValueKey('chalk-forge-it')), findsNothing, reason: 'FORGE is hidden');
    await _chip(t, 'focus.upper');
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
        await _chip(t, 'focus.full'); // the lit part again: all cards
        // Every tool button, and every tool of the lists, is whole on the screen.
        void whole(String key) {
          final box = t.getRect(find.byKey(ValueKey(key), skipOffstage: false));
          expect(box.left, greaterThanOrEqualTo(0), reason: key);
          expect(box.right, lessThanOrEqualTo(360), reason: key);
          final text = find.descendant(of: find.byKey(ValueKey(key), skipOffstage: false), matching: find.byType(RichText), skipOffstage: false);
          final words = t.renderObject<RenderParagraph>(text);
          final plain = words.text.toPlainText();
          for (final m in RegExp(r'\S+').allMatches(plain)) {
            final tops = {for (final b in words.getBoxesForSelection(TextSelection(baseOffset: m.start, extentOffset: m.end))) b.top};
            expect(tops, hasLength(1), reason: '$key: "${m[0]}" is broken');
          }
          final rect = t.getRect(text);
          expect(box.inflate(0.5).contains(rect.topLeft) && box.inflate(0.5).contains(rect.bottomRight), isTrue, reason: '$key: $box $rect');
        }

        final buttons = _keys(t, 'chalk-tool-');
        expect(buttons, hasLength(greaterThan(60)));
        for (final card in buttons) {
          whole('chalk-tool-$card');
          whole('chalk-add-$card');
        }
        // The two cards that have the longest tool names, with each tool picked.
        for (final card in [_bench, _squat]) {
          await _tap(t, 'chalk-tool-$card');
          final tools = _options(t);
          for (final tool in tools) {
            whole('chalk-pick-$tool');
            expect(t.getSize(_k('chalk-pick-$tool')).height, greaterThanOrEqualTo(kChalkTap), reason: tool);
          }
          await _tap(t, 'chalk-tool-$card');
          for (final tool in tools) {
            await _pick(t, card, tool);
            whole('chalk-tool-$card');
            whole('chalk-add-$card');
          }
          // IN TODAY beside the tool button, with every word whole.
          await t.ensureVisible(_k('chalk-add-$card'));
          await _frames(t, 4);
          await t.tap(_k('chalk-add-$card'));
          await _frames(t, 6);
          for (final tool in tools) {
            await _pick(t, card, tool);
            whole('chalk-add-$card');
          }
        }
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

  test('the tool of a card, on the real list: every focus gets a variation that matches it', () {
    for (final g in exerciseCatalog.groups) {
      for (final word in <String>{for (final e in g.variants) ...index().words[e.id]!.where((k) => k.startsWith('focus.'))}) {
        final line = {word};
        final tools = cardTools(g, line, index());
        expect(tools, isNotEmpty, reason: '${g.key} $word');
        for (final tool in tools) {
          final v = toolVariation(g, tool, line, index());
          expect(chalkToolOf(v), tool, reason: '${g.key} $word');
          expect(index().words[v.id], contains(word), reason: '${g.key} $word $tool');
        }
      }
    }
    final bench = exerciseCatalog.byKey[_bench]!;
    // A made-up variant gives no tool.
    const made = CatalogExercise(id: 'made', name: 'Cable Bench Press', category: 'strength', equipment: 'cable', force: null, mechanic: null, muscle: 'chest', madeFrom: 'Dumbbell_Bench_Press');
    expect(cardTools(bench.only([...bench.variants, made]), const {}, index()), cardTools(bench, const {}, index()));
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
