// CHALK, the exercise search (D72, D81): word tiles narrow the list over ALL
// exercises (no class, no filters); a second tap unpicks a tile; the
// results sit at the bottom; a tap selects a card; BACK TO TODAY; 0
// matches offers FORGE. No ANGLE or GRIP (chips on the card).

import 'open_chalk_helper.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data' show ByteData;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/i18n.dart';
import 'fixtures/started.dart';
import 'package:gym_app/game/chalk.dart';
import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/forge.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/pumplex.dart';
import 'package:gym_app/store.dart';
import 'package:gym_app/views/chalk.dart' show chalkConnectors, chalkPipLabel, chalkToolIcon, chalkWordsOfExercise, kChalkTap;
import 'package:gym_app/views/play.dart' show SessionPage;

/// The cards of the class and mode, in the Suggested order: the cards the
/// carousel keeps (D82). The old filter list (store.cards) is gone.
List<ExerciseGroup> _cards(LogStore s) => s.chalkCards(const {}); // every card, my gear first (D89)

const _profile = Profile(
  character: Character(sex: 'female', height: 80, muscle: 100, fat: 0),
  classId: 'scrapper', // no gear: CHALK still finds barbell moves
  difficultyId: 'sweat',
  areaId: 'gainsgard',
);

/// A chip of the card [g] (selected [from]) that picks another variation:
/// its key and the id the pick gives.
({String chip, String id}) _chipFrom(ExerciseGroup g, CatalogExercise from) {
  for (final (axis, values) in g.axesFor(from)) {
    for (final value in values) {
      if (from.mods[axis.id] == value) continue;
      final tgt = chipVariant(g, from, axis.id, value);
      if (!tgt.made && tgt.id != from.id) return (chip: 'mod-${axis.id}-${value ?? 'none'}', id: tgt.id);
    }
  }
  throw StateError('no chip on ${g.key}');
}

Future<void> _frames(WidgetTester t, [int n = 20]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

/// Swipes the carousel back (it wraps) until the card [key] shows: the
/// quest cards (D-quest) come first on an empty Today.
Future<void> _swipeTo(WidgetTester t, String key, {bool back = false}) async {
  for (var i = 0; i < 12 && find.byKey(ValueKey(key)).evaluate().isEmpty; i++) {
    await t.fling(find.byKey(const ValueKey('exercise-card')), Offset(back ? 300 : -300, 0), 1000);
    await t.pump(const Duration(milliseconds: 50));
    for (var k = 0; k < 10; k++) {
      await t.pump(const Duration(milliseconds: 50));
    }
  }
}
/// Scrolls [f] into view, then taps it.
Future<void> _tapIn(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f);
}

Future<LogStore> _openApp(WidgetTester t) async {
  t.view.physicalSize = const Size(1080, 2340);
  t.view.devicePixelRatio = 2.75;
  t.view.padding = const FakeViewPadding(top: 110, bottom: 146);
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile.toJson())});
  final prefs = await SharedPreferences.getInstance();
  final store = LogStore(prefs, clock: () => DateTime(2026, 11, 21, 10));
  await t.pumpWidget(GymApp(store: store));
  await _frames(t);
  return store;
}

/// The scrollable of the CHALK results list (rows are built lazily).
final _resultsList = find.descendant(of: find.byKey(const ValueKey('chalk-results-scroll')), matching: find.byType(Scrollable));

/// Words no exercise has all of: CHALK offers FORGE.
const _noMove = {'tool.kettlebell', 'move.pulldown'};

void main() {
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  setUp(() => I18n.instance.useJson(langFiles));
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));

  test('the word index: every word finds something; words narrow; one word per row', () {
    final index = ChalkIndex.of(exerciseCatalog);
    for (final w in chalkWords) {
      // The towel rows are aliases now (R3 of the variation fixes): TOWEL
      // finds the lifter's forged towel moves only.
      if (w.key == 'tool.towel') continue;
      expect(index.count({w.key}), greaterThan(0), reason: w.key);
    }
    final line = {'tool.dumbbell', 'move.press'};
    final found = index.search(line);
    expect(found, isNotEmpty);
    for (final g in found) {
      for (final e in g.variants.where((e) => index.words[e.id]!.containsAll(line))) {
        expect(e.mods['equip'] ?? e.equipment, anyOf('Dumbbell', 'dumbbell'));
        expect(e.name.toLowerCase(), contains('press'));
      }
    }
    expect(index.count(line), lessThan(index.count({'move.press'})));
    // A word takes the place of its row's word, or comes out again.
    final dumbbell = chalkWordByKey('tool.dumbbell')!, barbell = chalkWordByKey('tool.barbell')!;
    expect(chalkToggle(line, barbell), {'tool.barbell', 'move.press'});
    expect(chalkToggle(line, dumbbell), {'move.press'});
    // No ANGLE and no GRIP (D81): those are chips on the exercise card.
    expect(chalkRows, ['pattern', 'move', 'tool', 'body']);
    expect(chalkWords.where((w) => w.row == 'angle' || w.row == 'grip'), isEmpty);
    expect(index.words.values.expand((w) => w).where((k) => k.startsWith('angle.') || k.startsWith('grip.')), isEmpty);
    // Every word has an English and a Romanian label.
    for (final w in chalkWords) {
      expect(langFiles['en']!.contains('"chalk.${w.key}"'), isTrue, reason: w.key);
      expect(langFiles['ro']!.contains('"chalk.${w.key}"'), isTrue, reason: w.key);
    }
    expect(index.count(_noMove), 0);
  });

  test('the word index: every card is found by at least one single word', () {
    final index = ChalkIndex.of(exerciseCatalog);
    final found = {
      for (final w in chalkWords)
        for (final g in index.search({w.key})) g.key,
    };
    for (final g in exerciseCatalog.groups) {
      expect(found, contains(g.key), reason: g.name);
    }
    // Every card has a PATTERN or a MOVE word, except the few odd ones
    // that only BODY (and TOOL) find.
    final what = {
      for (final w in chalkWords.where((w) => w.row == 'pattern' || w.row == 'move'))
        for (final g in index.search({w.key})) g.key,
    };
    final odd = [for (final g in exerciseCatalog.groups) if (!what.contains(g.key)) g.name]..sort();
    expect(odd.length, lessThanOrEqualTo(10), reason: '$odd');
    // Support Hold (D90 step 2) is the top of a dip: the DIP word finds it.
    expect(odd, isNot(contains('Support Hold')));
    expect(index.search({'move.dip'}).map((g) => g.key), contains('move:support hold'));
  });

  test('a Smith machine row is the SMITH tool, not MACHINE (equipment machine, D90 step 3)', () {
    final index = ChalkIndex.of(exerciseCatalog);
    final smith = [for (final e in exerciseCatalog.all) if (e.mods['equip'] == 'Smith Machine') e];
    expect(smith.length, greaterThan(10));
    for (final e in smith) {
      expect(e.equipment, 'machine', reason: e.id); // the Cablemancer's gear (D50)
      expect(index.words[e.id], contains('tool.smith'), reason: e.id);
      expect(index.words[e.id], isNot(contains('tool.machine')), reason: e.id);
    }
    // Every row with "Smith" in its id has the Smith Machine tool.
    for (final e in exerciseCatalog.all.where((e) => e.id.toLowerCase().contains('smith'))) {
      expect(e.mods['equip'], 'Smith Machine', reason: e.id);
    }
    // No exercise has a null or empty equipment (Decline Push-Up had null).
    expect(exerciseCatalog.all.where((e) => e.equipment.isEmpty), isEmpty);
  });

  test('the word index: the user-test gaps (towel, rowing machine, null gear, isolation moves)', () {
    final index = ChalkIndex.of(exerciseCatalog);
    Set<String> cards(Set<String> line) => index.search(line).map((g) => g.key).toSet();
    Set<String> names(Set<String> line) => {for (final g in index.search(line)) for (final e in g.variants) if (index.words[e.id]!.containsAll(line)) e.name};
    // The Towel Row is an alias of the Inverted Row (R3, B3 of the variation fixes).
    expect(names({'tool.towel', 'move.row'}), isEmpty);
    expect(exerciseCatalog.resolveId('Towel_Row'), 'Inverted_Row');
    // No equipment in the database is Bodyweight.
    expect(index.words['Inverted_Row'], contains('tool.bodyweight'));
    // The Rowing Machine is CARDIO, not ROW.
    expect(names({'pattern.cardio'}), contains('Rowing Machine'));
    expect(names({'move.row'}), isNot(contains('Rowing Machine')));
    expect(names({'pattern.carry'}), contains("Dumbbell Farmer's Walk"));
    // The isolation moves.
    expect(cards({'move.pushdown'}), {'move:triceps pushdown'});
    expect(cards({'move.kickback', 'body.arms'}), {'move:triceps kickback'});
    expect(cards({'move.pullover'}), {'move:pullover'});
    expect(cards({'move.hipthrust'}), {'move:hip thrust'});
    expect(cards({'move.bridge'}), {'move:glute bridge', 'move:back bridge'});
    expect(cards({'move.wristcurl'}), {'move:wrist curl'});
    expect(cards({'move.curl', 'body.legs'}), {'move:leg curl', 'move:nordic curl'});
    expect(cards({'move.raise', 'body.legs'}), contains('move:calf raise'));
    expect(cards({'move.extension'}), contains('move:skullcrusher'));
    expect(cards({'pattern.push'}), contains('move:fly'));
    expect(cards({'pattern.pull'}), containsAll(['move:face pull', 'move:shrug']));
  });

  test('PUSH + FLY: the results list has the Dumbbell Fly, not only the Cable Fly (owner bug)', () {
    final index = ChalkIndex.of(exerciseCatalog);
    Iterable<String> flies(Set<String> line) => index.results(line).where((r) => index.words[r.exercise.id]!.containsAll(line)).map((r) => r.exercise.name);
    final names = flies({'pattern.push', 'move.fly'}).toList();
    expect(names, containsAll(['Cable Fly', 'Dumbbell Fly', 'Incline Dumbbell Fly', 'Decline Cable Fly']));
    expect(names, isNot(contains('Dumbbell Reverse Fly'))); // a PULL (rear delt) move
    // Adding DUMBBELL only narrows: the dumbbell flies stay.
    final dumbbell = flies({'pattern.push', 'move.fly', 'tool.dumbbell'}).toSet();
    expect(names.toSet().containsAll(dumbbell), isTrue);
    expect(dumbbell, contains('Dumbbell Fly'));
  });

  test('every move has one pattern and one rank for all its exercises (the data tools check it too)', () {
    final raw = (jsonDecode(File(ExerciseCatalog.asset).readAsStringSync()) as List).cast<Map<String, dynamic>>();
    final byBase = <String, List<Map<String, dynamic>>>{};
    for (final e in raw) {
      (byBase[(e['base'] as String).toLowerCase()] ??= []).add(e);
    }
    for (final MapEntry(:key, :value) in byBase.entries) {
      expect(value.map((e) => e['pattern']).toSet().length, 1, reason: key);
      expect(value.map((e) => e['rank']).toSet().length, 1, reason: key);
    }
  });

  test('every pair of words: the results equal a brute-force reference read straight from exercises.json', () {
    // The reference: the CHALK rule applied to the raw JSON, exercise by
    // exercise, with no cards: an exercise matches when it has every word.
    final raw = (jsonDecode(File(ExerciseCatalog.asset).readAsStringSync()) as List).cast<Map<String, dynamic>>();
    Set<String> wordsOf(Map<String, dynamic> j) {
      final name = j['name'] as String, pattern = j['pattern'] as String?;
      final mods = Map<String, String>.from(j['mods'] as Map? ?? const {});
      final equipment = (j['equipment'] as String?) ?? '';
      final muscle = ((j['primaryMuscles'] as List?) ?? const []).cast<String>().firstOrNull ?? '';
      final base = (j['base'] as String?) ?? name;
      final moveText = chalkMoveWords.values.any((r) => r.hasMatch(base)) ? base : name;
      final tool = mods['load'] == 'Band Assisted' ? 'bands' : mods['equip'] != null ? chalkToolOfMod[mods['equip']] : chalkToolOfEquipment[equipment.isEmpty ? 'body only' : equipment];
      return {
        for (final MapEntry(:key, :value) in chalkPatternWords.entries)
          if (value.contains(pattern)) 'pattern.$key',
        for (final MapEntry(:key, :value) in chalkMoveWords.entries)
          if (value.hasMatch(moveText)) 'move.$key',
        if ((j['base'] as String?)?.toLowerCase() == 'bench press') 'move.bench',
        if (tool != null) 'tool.$tool',
        if (mods['setup'] == 'Towel' || chalkTowel.hasMatch(name)) 'tool.towel',
        for (final b in bodyParts)
          if (b.muscles.contains(muscle)) 'body.${b.id}',
      };
    }

    final ref = {for (final j in raw) j['id'] as String: wordsOf(j)};
    final baseOf = {for (final j in raw) j['id'] as String: 'move:${(j['base'] as String).toLowerCase()}'};
    final index = ChalkIndex(ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));
    var lines = 0, nonEmpty = 0;
    for (var a = 0; a < chalkRows.length; a++) {
      for (var b = a + 1; b < chalkRows.length; b++) {
        for (final x in chalkWords.where((w) => w.row == chalkRows[a])) {
          for (final y in chalkWords.where((w) => w.row == chalkRows[b])) {
            final line = {x.key, y.key};
            final hit = {for (final MapEntry(:key, :value) in ref.entries) if (value.containsAll(line)) baseOf[key]};
            final want = {for (final id in ref.keys) if (hit.contains(baseOf[id])) id}; // the whole card (search contract)
            final rows = index.results(line);
            final got = rows.map((r) => r.exercise.id).toList();
            final why = '$line';
            // The list shows each matching exercise once, no more and no less.
            expect(got.toSet(), want, reason: why);
            expect(got.length, want.length, reason: '$why: a row twice');
            expect(index.count(line), want.length, reason: why);
            // Each row sits on its own card, and the cards are the matching moves.
            for (final r in rows) {
              expect(r.card.key, baseOf[r.exercise.id], reason: why);
              expect(r.card.variants, contains(r.exercise), reason: why);
            }
            expect(index.search(line).map((g) => g.key).toSet(), {for (final id in want) baseOf[id]}, reason: why);
            lines++;
            if (want.isNotEmpty) nonEmpty++;
          }
        }
      }
    }
    expect(lines, greaterThan(700));
    expect(nonEmpty, greaterThan(200));
  });

  testWidgets('CHALK PUSH + FLY lists every fly of the Fly card, the Dumbbell Fly too (owner bug)', (t) async {
    final store = await _openApp(t);
    store.setChalk({'pattern.push', 'move.fly'});
    await _frames(t, 4);
    await openChalkSheet(t);
    await _frames(t, 10);
    // The Dumbbell Fly is a variation of the FLY card (D87): the card keeps it.
    final shown = ChalkIndex.of(exerciseCatalog).search(store.chalk);
    final card = shown.firstWhere((g) => g.variants.any((v) => v.id == 'Dumbbell_Flyes'));
    // A pick of its equipment chip selects it; it does not add it.
    final dumb = card.variants.firstWhere((v) => v.id == 'Dumbbell_Flyes');
    final row = find.byKey(ValueKey('mod-equip-${dumb.mods['equip']}'), skipOffstage: false);
    await t.ensureVisible(row.first);
    await t.pump();
    await t.tap(row.first, warnIfMissed: false);
    await _frames(t, 4);
    expect(store.pickedMoves, isEmpty);
    expect(find.byKey(const ValueKey('chalk-result-add-Dumbbell_Flyes')), findsOneWidget);
    await t.ensureVisible(find.byKey(ValueKey('chalk-add-${card.key}')));
    await t.pump();
    await t.tap(find.byKey(ValueKey('chalk-add-${card.key}')));
    await _frames(t, 4);
    expect(store.pickedMoves, ['Dumbbell_Flyes'] );
    expect(t.takeException(), isNull);
  });

  testWidgets('FORGE IT sits under every results list and opens FORGE with the words; 0 results keep NO SUCH MOVE', (t) async {
    final store = await _openApp(t);
    store.setChalk({'pattern.push', 'move.fly'});
    await _frames(t, 4);
    await openChalkSheet(t);
    await _frames(t, 10);
    final forgeIt = find.byKey(const ValueKey('chalk-forge-it'), skipOffstage: false);
    expect(find.byKey(const ValueKey('chalk-forge')), findsNothing);
    await t.scrollUntilVisible(find.byKey(const ValueKey('chalk-forge-it')), 80,
        scrollable: find.descendant(of: find.byKey(const ValueKey('chalk-results-scroll')), matching: find.byType(Scrollable)));
    await t.ensureVisible(forgeIt);
    await _frames(t, 4);
    expect(forgeIt, findsOneWidget);
    expect(find.text('FORGE IT'), findsOneWidget);
    // It is the last thing in the list: under the last result row.
    final lastCard = ChalkIndex.of(exerciseCatalog).search(store.chalk).last;
    expect(t.getRect(forgeIt).top, greaterThan(t.getRect(find.byKey(ValueKey('chalk-card-${lastCard.key}'))).bottom));
    // With matches it is a quiet outline button: no fill.
    final dec = t
        .widget<Container>(find.descendant(of: forgeIt, matching: find.byWidgetPredicate((w) => w is Container && w.decoration != null)).first)
        .decoration as BoxDecoration;
    expect(dec.color, isNull);
    expect(t.getSize(forgeIt).height, greaterThanOrEqualTo(kChalkTap));
    await t.tap(forgeIt);
    await _frames(t, 20);
    expect(find.byKey(const ValueKey('forge-card')), findsOneWidget);
    // From the picked words.
    expect(t.widget<Text>(find.byKey(const ValueKey('forge-name'))).data,
        forgeName(store.chalk, look: I18n.instance.lookup).toUpperCase());
    expect(find.byKey(const ValueKey('chalk-sheet')), findsNothing);
    // 0 results: NO SUCH MOVE. FORGE IT?, and no list.
    Navigator.of(t.element(find.byKey(const ValueKey('forge-card')))).pop();
    await _frames(t, 20);
    store.setChalk(_noMove);
    await _frames(t, 4);
    await openChalkSheet(t);
    await _frames(t, 10);
    expect(find.byKey(const ValueKey('chalk-forge')), findsOneWidget);
    expect(find.byKey(const ValueKey('chalk-forge-it')), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('CHALK visual map (D87): lifter + body tags + gear rack; a tool folds into LOADOUT and loot cards; 0 = FORGE, no results',
      (t) async {
    final store = await _openApp(t);
    await openChalkSheet(t);
    await _frames(t, 10);
    final sheet = t.getRect(find.byKey(const ValueKey('chalk-sheet')));
    expect(sheet.height, closeTo(t.view.physicalSize.height / t.view.devicePixelRatio * kChalkSheetFraction, 0.5));
    // Opened: the lifter, six body tags, the whole-body words, the gear rack.
    expect(find.byKey(const ValueKey('chalk-lifter')), findsOneWidget);
    for (final id in ['shoulders', 'arms', 'legs', 'chest', 'core', 'back']) {
      expect(find.byKey(ValueKey('chalk-body.$id')), findsOneWidget, reason: id);
    }
    for (final id in ['jump', 'carry', 'cardio']) {
      expect(find.byKey(ValueKey('chalk-pattern.$id')), findsOneWidget, reason: id);
    }
    // The rack has 11 slots (D90 step 2): Rings/TRX is in, the towel is a word only.
    final tools = chalkRackTools;
    expect(tools.map((w) => w.id).toSet(),
        {'bodyweight', 'dumbbell', 'barbell', 'ezbar', 'kettlebell', 'cable', 'machine', 'smith', 'bands', 'ball', 'rings'});
    for (final w in tools) {
      expect(find.byKey(ValueKey('chalk-${w.key}')), findsOneWidget, reason: w.key);
      expect(File(chalkToolIcon(w.id)).existsSync(), isTrue, reason: chalkToolIcon(w.id)); // an icon per tool
    }
    expect(find.byKey(const ValueKey('chalk-tool.towel')), findsNothing);
    // A body tag only toggles the word: the picker stays. There is no SHOW n MOVES.
    await t.tap(find.byKey(const ValueKey('chalk-body.chest')));
    await _frames(t, 20);
    expect(store.chalk, {'body.chest'});
    expect(find.byKey(const ValueKey('chalk-lifter')), findsOneWidget);
    expect(find.byKey(const ValueKey('chalk-results-view')), findsNothing);
    expect(find.byKey(const ValueKey('chalk-show')), findsNothing);
    await t.ensureVisible(find.byKey(const ValueKey('chalk-tool.dumbbell')));
    await t.tap(find.byKey(const ValueKey('chalk-tool.dumbbell')));
    await _frames(t, 20);
    expect(store.chalk, {'body.chest', 'tool.dumbbell'});
    expect(find.byKey(const ValueKey('chalk-lifter')), findsNothing);
    expect(find.byKey(const ValueKey('chalk-loadout')), findsOneWidget);
    expect(find.byKey(const ValueKey('chalk-word-tool.dumbbell')), findsOneWidget);
    expect(find.byKey(const ValueKey('chalk-unfold')), findsNothing); // no "+" in the LOADOUT
    // A header line: the count, and no WHERE? WITH WHAT? label.
    final shown = ChalkIndex.of(exerciseCatalog).search(store.chalk);
    expect(find.text('WHERE? WITH WHAT?'), findsNothing);
    // Cards: one per move; no DO IT, one ADD TO TODAY button.
    expect(find.byKey(ValueKey('chalk-card-${shown.first.key}')), findsOneWidget);
    expect(find.byKey(ValueKey('chalk-add-${shown.first.key}')), findsOneWidget);
    expect(find.text('DO IT'), findsNothing);
    // FILTERS goes back to the picker and drops every picked word (D145).
    await t.tap(find.byKey(const ValueKey('chalk-filters')));
    await _frames(t, 20);
    expect(find.byKey(const ValueKey('chalk-lifter')), findsOneWidget);
    expect(store.chalk, isEmpty);
    expect(find.byKey(const ValueKey('chalk-results-view')), findsNothing);
    // Picked new: a body tag keeps the picker, a tool opens the results.
    await t.tap(find.byKey(const ValueKey('chalk-body.chest')));
    await _frames(t, 20);
    expect(store.chalk, {'body.chest'});
    expect(find.byKey(const ValueKey('chalk-results-view')), findsNothing);
    await t.ensureVisible(find.byKey(const ValueKey('chalk-tool.dumbbell')));
    await t.tap(find.byKey(const ValueKey('chalk-tool.dumbbell')));
    await _frames(t, 20);
    expect(store.chalk, {'body.chest', 'tool.dumbbell'});
    expect(find.byKey(const ValueKey('chalk-results-view')), findsOneWidget);
    // x on a loadout word drops it; with a word left the results stay.
    await t.tap(find.byKey(const ValueKey('chalk-word-tool.dumbbell')));
    await _frames(t, 20);
    expect(store.chalk, {'body.chest'});
    expect(find.byKey(const ValueKey('chalk-results-view')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('chalk-word-body.chest')));
    await _frames(t, 20);
    expect(store.chalk, isEmpty);
    expect(find.byKey(const ValueKey('chalk-lifter')), findsOneWidget); // no word: the picker
    // A dimmed tool that clashes is still tappable: it is picked, the picker
    // stays and FORGE shows (no results view, no 0 matches).
    store.setChalk({'body.core'});
    await t.pump();
    expect(find.byKey(const ValueKey('chalk-forge')), findsNothing); // with matches: no FORGE button
    await t.ensureVisible(find.byKey(const ValueKey('chalk-tool.ezbar')));
    await t.tap(find.byKey(const ValueKey('chalk-tool.ezbar')));
    await _frames(t, 20);
    expect(store.chalk, {'body.core', 'tool.ezbar'});
    expect(find.byKey(const ValueKey('chalk-results-view')), findsNothing);
    expect(find.byKey(const ValueKey('chalk-lifter')), findsOneWidget);
    expect(find.byKey(const ValueKey('chalk-forge')), findsOneWidget);
    expect(find.textContaining('0 MATCHES'), findsNothing);
    // 0 matches by words: still the picker and the FORGE button, nothing else.
    store.setChalk(_noMove);
    await _frames(t, 4);
    expect(find.byKey(const ValueKey('chalk-results-view')), findsNothing);
    expect(find.byKey(const ValueKey('chalk-forge')), findsOneWidget);
    expect(find.byKey(const ValueKey('chalk-forge-it')), findsNothing);
    expect(find.byKey(const ValueKey('chalk-empty-slot')), findsNothing);
    // A word that brings matches back: the button goes.
    store.setChalk({'tool.kettlebell'});
    await _frames(t, 4);
    expect(find.byKey(const ValueKey('chalk-forge')), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('a tool and a MOVE word open the results; there is no WHICH MOVE? in them', (t) async {
    final store = await _openApp(t);
    await openChalkSheet(t);
    await _frames(t, 10);
    await t.tap(find.byKey(const ValueKey('chalk-tool.barbell')));
    await _frames(t, 20);
    expect(find.byKey(const ValueKey('chalk-results-view')), findsOneWidget);
    expect(find.byKey(const ValueKey('chalk-narrow')), findsNothing);
    expect(find.text('WHICH MOVE?'), findsNothing);
    expect(find.byKey(const ValueKey('chalk-move.press')), findsNothing);
    // From the picker (the MOVE fold is closed here: open it): a move opens the results.
    await t.tap(find.byKey(const ValueKey('chalk-filters')));
    await _frames(t, 20);
    await _tapIn(t, find.byKey(const ValueKey('chalk-fold-move')));
    await _frames(t, 20);
    await t.ensureVisible(find.byKey(const ValueKey('chalk-move.press')));
    await _tapIn(t, find.byKey(const ValueKey('chalk-move.press')));
    await _frames(t, 20);
    expect(store.chalk, {'move.press'}); // FILTERS dropped the barbell (D145)
    expect(find.byKey(const ValueKey('chalk-results-view')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('chalk-filters')));
    await _frames(t, 20);
    store.setChalk({});
    await _frames(t, 20);
    await t.ensureVisible(find.byKey(const ValueKey('chalk-move.fly')));
    await t.tap(find.byKey(const ValueKey('chalk-move.fly')));
    await _frames(t, 20);
    expect(store.chalk, {'move.fly'});
    expect(find.byKey(const ValueKey('chalk-results-view')), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('CHALK opens fresh each time (D143): after DONE, after back, after a tap outside; always the picker', (t) async {
    final store = await _openApp(t);
    Future<void> openWith(Set<String> words) async {
      store.setChalk(words);
      await openChalkSheet(t); // words carried: it shows its results
      await _frames(t, 10);
    }

    // Words picked, then DONE.
    await openWith({'tool.barbell', 'move.press'});
    expect(find.byKey(const ValueKey('chalk-results-view')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('chalk-back-today')));
    await _frames(t, 20);
    // The next open: nothing picked, the picker (not the list).
    await openChalkSheet(t, carryWords: false);
    await _frames(t, 10);
    expect(store.chalk, isEmpty);
    expect(find.byKey(const ValueKey('chalk-tiles')), findsOneWidget);
    expect(find.byKey(const ValueKey('chalk-results-view')), findsNothing);
    // A close with no DONE: the phone back (a pop).
    await t.tap(find.byKey(const ValueKey('chalk-body.chest')));
    await t.tap(find.byKey(const ValueKey('chalk-tool.dumbbell')));
    await _frames(t, 20);
    expect(store.chalk, {'body.chest', 'tool.dumbbell'});
    expect(find.byKey(const ValueKey('chalk-results-view')), findsOneWidget);
    Navigator.of(t.element(find.byKey(const ValueKey('chalk-sheet')))).pop();
    await _frames(t, 20);
    expect(find.byKey(const ValueKey('chalk-sheet')), findsNothing);
    await openChalkSheet(t, carryWords: false);
    await _frames(t, 10);
    expect(store.chalk, isEmpty);
    expect(find.byKey(const ValueKey('chalk-tiles')), findsOneWidget);
    // A close by a tap outside the sheet (the barrier).
    await t.tap(find.byKey(const ValueKey('chalk-body.core')));
    await _frames(t, 4);
    expect(store.chalk, {'body.core'});
    await t.tapAt(const Offset(20, 20));
    await _frames(t, 20);
    expect(find.byKey(const ValueKey('chalk-sheet')), findsNothing);
    await openChalkSheet(t, carryWords: false);
    await _frames(t, 10);
    expect(store.chalk, isEmpty);
    expect(find.byKey(const ValueKey('chalk-tiles')), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('CHALK from the swap icon of the EDIT sheet opens with the words of the swapped move (D143, item 18); the next open is fresh',
      (t) async {
    final store = await _openApp(t);
    final id = 'Barbell_Squat';
    addCard(store, id);
    await _frames(t, 10);
    await t.tap(find.byKey(const ValueKey('today-edit')));
    await _frames(t, 20);
    await t.tap(find.byKey(const ValueKey('edit-swap')));
    await _frames(t, 20);
    final words = chalkWordsOfExercise(id);
    expect(words, isNotEmpty);
    expect(words.map((w) => w.split('.').first).toSet().difference({'body', 'tool', 'move'}), isEmpty);
    expect(store.chalk, words);
    expect(find.byKey(const ValueKey('chalk-results-view')), findsOneWidget);
    // The first pick takes the place of the swapped move.
    final add = find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key as ValueKey<String>).value.startsWith('chalk-result-add-'));
    final other = (t.widget(add.first).key as ValueKey<String>).value.substring('chalk-result-add-'.length);
    await t.ensureVisible(add.first);
    await t.pump();
    await t.tap(add.first);
    await _frames(t, 10);
    expect(store.todayIds, [other]);
    // CHALK stays on the list (D144); DONE closes it.
    expect(find.byKey(const ValueKey('chalk-results-view')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('chalk-back-today')));
    await _frames(t, 20);
    // An ordinary open after the swap: nothing picked.
    await openChalkSheet(t, carryWords: false);
    await _frames(t, 10);
    expect(store.chalk, isEmpty);
    expect(find.byKey(const ValueKey('chalk-tiles')), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('Bench Press card: a few chip groups, a pick changes the selection and the add key, the card is short', (t) async {
    t.view.physicalSize = const Size(360 * 3, 2400);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    Future<ByteData> font(String n) async => ByteData.sublistView(File('assets/fonts/$n').readAsBytesSync());    await (FontLoader('Anton')..addFont(font('Anton-Regular.ttf'))).load();    await (FontLoader('Space Mono')..addFont(font('SpaceMono-Regular.ttf'))..addFont(font('SpaceMono-Bold.ttf'))).load();
    final store = await _openApp(t);
    store.setChalk({'move.bench'});
    await _frames(t, 4);
    await openChalkSheet(t);
    await _frames(t, 10);
    final card = ChalkIndex.of(exerciseCatalog).search(store.chalk).firstWhere((g) => g.variants.length > 20);
    final first = card.variants.first;
    final axes = card.axes;
    expect(axes.length, greaterThan(1));
    final inCard = find.byKey(ValueKey('chalk-card-${card.key}'));
    await t.scrollUntilVisible(inCard, 80, scrollable: _resultsList);
    await t.pump();
    expect(find.descendant(of: inCard, matching: find.byWidgetPredicate((w) => w.key.toString().contains('mod-row-'))), findsWidgets);
    // Every chip of the group shows (the card was 420 dp with the chips of one equipment).
    expect(t.getSize(inCard).height, lessThan(480));
    expect(find.byKey(ValueKey('chalk-result-add-${first.id}')), findsOneWidget);
    final hop = _chipFrom(card, first);
    await t.tap(find.descendant(of: inCard, matching: find.byKey(ValueKey(hop.chip))));
    await _frames(t, 4);
    expect(find.byKey(ValueKey('chalk-result-add-${hop.id}')), findsOneWidget);
    expect(find.byKey(ValueKey('chalk-result-add-${first.id}')), findsNothing);
    expect(store.todayIds, isEmpty);
    expect(t.takeException(), isNull);
  });

  testWidgets('a card opens on the variation already in Today; the count header has a singular', (t) async {
    final store = await _openApp(t);
    store.setChalk({'tool.barbell', 'move.press'});
    final cards = ChalkIndex.of(exerciseCatalog).search(store.chalk);
    final card = cards.firstWhere((g) => g.variants.length > 1);
    final later = card.variants.last;
    addCard(store, later.id);
    await _frames(t, 4);
    await openChalkSheet(t);
    await _frames(t, 10);
    await t.scrollUntilVisible(find.byKey(ValueKey('chalk-card-${card.key}')), 80, scrollable: _resultsList);
    await t.pump();
    expect(find.byKey(ValueKey('chalk-result-today-${later.id}')), findsOneWidget);
    expect(tn('chalk.count', 1), '1 EXERCISE');
    expect(tn('chalk.count', 3), '3 EXERCISES');
  });

  testWidgets('result card: chips, ONE button; ADD TO TODAY / IN TODAY REMOVE / a set locks it; DONE closes', (t) async {
    final store = await _openApp(t);
    // CHALK from a started workout (from HOME an add only picks, D152).
    const x0 = 'Barbell_Squat';
    startWorkout(store, [x0]);
    await _frames(t, 4);
    store.setChalk({'tool.barbell', 'move.press'});
    await _frames(t, 4);
    await openChalkSheet(t);
    await _frames(t, 10);
    final cards = ChalkIndex.of(exerciseCatalog).search(store.chalk);
    final card = cards.firstWhere((g) => g.variants.length > 1);
    final first = card.variants.first;
    final hop = _chipFrom(card, first), second = card.variants.firstWhere((v) => v.id == hop.id);
    await t.scrollUntilVisible(find.byKey(ValueKey('chalk-card-${card.key}')), 80, scrollable: _resultsList);
    await t.pump();
    final inCard = find.byKey(ValueKey('chalk-card-${card.key}'));
    Finder chip(String k) => find.descendant(of: inCard, matching: find.byKey(ValueKey(k)));
    // Chips of the axes, no per-variation button; no long selected name on the card.
    expect(find.byKey(ValueKey('chalk-result-${first.id}'), skipOffstage: false), findsNothing);
    expect(chip(hop.chip), findsOneWidget);
    expect(t.getSize(chip(hop.chip)).height, greaterThan(20));
    expect(find.descendant(of: inCard, matching: find.text(displayName(first).toUpperCase())), findsNothing);
    expect(find.byKey(ValueKey('chalk-selected-${card.key}')), findsNothing);
    expect(find.byKey(ValueKey('chalk-info-${card.key}')), findsNothing);
    expect(find.byKey(ValueKey('chalk-result-add-${first.id}')), findsOneWidget);
    expect(t.getSize(find.byKey(ValueKey('chalk-add-${card.key}'))).height, greaterThanOrEqualTo(kChalkTap));
    expect(find.text('ADD TO TODAY'), findsWidgets);
    // A chip pick selects the second variation; ADD adds that one; CHALK stays.
    await t.tap(chip(hop.chip));
    await _frames(t, 4);
    expect(find.byKey(ValueKey('chalk-result-add-${second.id}')), findsOneWidget);
    expect(find.byKey(ValueKey('chalk-result-add-${first.id}')), findsNothing);
    expect(store.todayIds, [x0]);
    await t.ensureVisible(find.byKey(ValueKey('chalk-add-${card.key}')));
    await t.pump();
    await t.tap(find.byKey(ValueKey('chalk-add-${card.key}')));
    await _frames(t, 4);
    expect(store.todayIds, [x0, second.id]);
    expect(find.byKey(const ValueKey('chalk-sheet')), findsOneWidget);
    // Added (D144): CHALK stays on the list, the same card shows IN TODAY.
    expect(store.chalk, {'tool.barbell', 'move.press'});
    expect(find.byKey(const ValueKey('chalk-results-view')), findsOneWidget);
    expect(find.byKey(const ValueKey('chalk-tiles')), findsNothing);
    expect(inCard, findsOneWidget);
    await t.scrollUntilVisible(inCard, 80, scrollable: _resultsList);
    await t.pump();
    // A status line with an icon (no check glyph) and a quiet REMOVE button.
    expect(find.byKey(ValueKey('chalk-result-today-${second.id}')), findsOneWidget);
    expect(find.text('IN TODAY'), findsOneWidget);
    expect(find.textContaining('✓'), findsNothing);
    expect(find.byKey(ValueKey('chalk-result-add-${second.id}')), findsNothing);
    final remove = find.byKey(ValueKey('chalk-result-remove-${second.id}'));
    expect(remove, findsOneWidget);
    expect(t.getSize(remove).height, greaterThanOrEqualTo(kChalkTap));
    // REMOVE asks first: KEEP keeps it, REMOVE takes it out (the undo).
    await t.ensureVisible(remove);
    await t.pump();
    await t.tap(remove);
    await _frames(t, 6);
    expect(find.byKey(const ValueKey('today-remove-dialog')), findsOneWidget);
    expect(find.text('REMOVE FROM TODAY?'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('today-remove-cancel')));
    await _frames(t, 6);
    expect(store.todayIds, contains(second.id));
    await t.tap(remove);
    await _frames(t, 6);
    await t.tap(find.byKey(const ValueKey('today-remove-confirm')));
    await _frames(t, 6);
    expect(store.todayIds, [x0]);
    expect(find.byKey(ValueKey('chalk-result-add-${second.id}')), findsOneWidget);
    expect(find.byKey(ValueKey('chalk-result-remove-${second.id}')), findsNothing);
    // A variation with a set is not removed: the state only.
    addCard(store, second.id);
    logSet(store, second.id);
    await _frames(t, 4);
    expect(store.setsToday(second.id), greaterThan(0));
    expect(find.byKey(ValueKey('chalk-result-today-${second.id}')), findsOneWidget);
    expect(find.byKey(ValueKey('chalk-result-remove-${second.id}')), findsNothing);
    expect(store.todayIds, contains(second.id));
    // A card with one variation has no chips.
    final one = ChalkIndex.of(exerciseCatalog).search({'tool.barbell'}).firstWhere((g) => g.variants.length == 1);
    store.setChalk({'tool.barbell'});
    await _frames(t, 4);
    await t.scrollUntilVisible(find.byKey(ValueKey('chalk-card-${one.key}')), 120, scrollable: _resultsList);
    await t.pump();
    expect(find.byKey(ValueKey('chalk-result-${one.variants.single.id}')), findsNothing);
    expect(find.byKey(ValueKey('chalk-add-${one.key}')), findsOneWidget);
    // DONE closes CHALK.
    expect(find.text('DONE'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('chalk-back-today')));
    await _frames(t, 20);
    expect(find.byKey(const ValueKey('chalk-sheet')), findsNothing);
    expect(t.takeException(), isNull);
  });

  test('pip labels: never empty or only "WITH" / "CU", unique in a card; WITH BANDS keeps BANDS (EN, RO)', () {
    final index = ChalkIndex.of(exerciseCatalog);
    final bands = exerciseCatalog.groups.expand((g) => g.variants).firstWhere((v) => v.name == 'Barbell Bench Press with Bands');
    for (final lang in ['en', 'ro']) {
      I18n.instance.useJson(langFiles, lang: lang);
      // The whole catalog, and the cards as CHALK shows them for each word
      // (a TOOL word keeps only that tool's variations).
      final shown = <String, List<ExerciseGroup>>{
        'all': exerciseCatalog.groups,
        for (final w in chalkWords) w.key: index.search({w.key}),
      };
      for (final MapEntry(key: line, value: cards) in shown.entries) {
        for (final g in cards) {
          final labels = [for (final v in g.variants) chalkPipLabel(v, g)];
          for (final l in labels) {
            final words = l.split(' ').where((w) => w.isNotEmpty);
            expect(words.isNotEmpty && !words.every(chalkConnectors.contains), isTrue, reason: '$lang $line ${g.key}: "$l"');
          }
          expect(labels.toSet().length, labels.length, reason: '$lang $line ${g.key}: $labels');
        }
      }
      final whole = index.search({'tool.barbell'}).firstWhere((g) => g.variants.contains(bands));
      final bench = whole.only([for (final v in whole.variants) if (chalkToolOf(v) == 'barbell') v]);
      expect(chalkPipLabel(bands, bench), lang == 'en' ? 'WITH BANDS' : 'CU BENZI');
    }
    I18n.instance.useJson(langFiles);
  });

  test('the fold titles exist in EN and RO; the old SAY THE MOVE, WHICH MOVE? and WAYS keys are gone', () {
    for (final lang in ['en', 'ro']) {
      final json = jsonDecode(langFiles[lang]!) as Map<String, dynamic>;
      for (final k in ['chalk.vibe', 'chalk.moveFold']) {
        expect(json[k], isA<String>(), reason: '$lang $k');
      }
      expect(json.keys.where((k) => k == 'chalk.sayMove' || k == 'chalk.narrow' || k.startsWith('chalk.ways.')), isEmpty, reason: lang);
    }
    expect(t('chalk.vibe'), 'VIBE SELECTION');
    expect(t('chalk.moveFold'), 'MOVE SELECTION');
  });

  testWidgets('a one-variation card has no chips; no card has an info line or a selected-name line', (tester) async {
    final store = await _openApp(tester);
    final index = ChalkIndex.of(exerciseCatalog);
    const line = {'tool.barbell'};
    final cards = index.search(line);
    final one = cards.firstWhere((g) => g.variants.length == 1);
    final many = cards.firstWhere((g) => g.variants.length > 1);
    store.setChalk(line);
    await _frames(tester, 4);
    await openChalkSheet(tester);
    await _frames(tester, 10);
    expect(find.byKey(ValueKey('chalk-info-${many.key}')), findsNothing);
    expect(find.byKey(ValueKey('chalk-selected-${many.key}')), findsNothing);
    await tester.scrollUntilVisible(find.byKey(ValueKey('chalk-card-${one.key}')), 120, scrollable: _resultsList);
    await tester.pump();
    expect(find.byKey(ValueKey('chalk-info-${one.key}')), findsNothing);
    // No chips, no left strip: the name and the button.
    expect(find.descendant(of: find.byKey(ValueKey('chalk-card-${one.key}')), matching: find.byType(Image)), findsNothing);
    expect(find.byKey(ValueKey('chalk-result-${one.variants.single.id}')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a drag on the cards scrolls them', (tester) async {
    final store = await _openApp(tester);
    store.setChalk({'tool.barbell'});
    await _frames(tester, 4);
    await openChalkSheet(tester);
    await _frames(tester, 10);
    final results = tester.state<ScrollableState>(_resultsList);
    final before = results.position.pixels;
    await tester.drag(_resultsList, const Offset(0, -200));
    await _frames(tester, 4);
    expect(results.position.pixels, greaterThan(before));
    expect(tester.takeException(), isNull);
  });
  /// The app with the profile at [difficulty] and the extra saved [prefs], CHALK open.
  Future<LogStore> openWith(WidgetTester t, String difficulty, [Map<String, Object> prefs = const {}]) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 2.75;
    t.view.padding = const FakeViewPadding(top: 110, bottom: 146);
    addTearDown(t.view.reset);
    final profile = Profile(character: _profile.character, classId: _profile.classId, difficultyId: difficulty, areaId: _profile.areaId);
    SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(profile.toJson()), ...prefs});
    final store = LogStore(await SharedPreferences.getInstance(), clock: () => DateTime(2026, 11, 21, 10));
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
    await openChalkSheet(t);
    await _frames(t, 10);
    return store;
  }

  final vibeHeader = find.byKey(const ValueKey('chalk-fold-vibe')), moveHeader = find.byKey(const ValueKey('chalk-fold-move'));
  final sheetFinder = find.byKey(const ValueKey('chalk-sheet'));

  /// Both headers are on the screen, inside the sheet, under the title.
  void headersVisible(WidgetTester t) {
    final sheet = t.getRect(sheetFinder);
    for (final h in [vibeHeader, moveHeader]) {
      expect(h, findsOneWidget);
      final r = t.getRect(h);
      expect(r.top, greaterThanOrEqualTo(sheet.top), reason: 'header in the sheet');
      expect(r.bottom, lessThanOrEqualTo(sheet.bottom), reason: 'header in the sheet');
    }
  }

  for (final (diff, vibeFirst) in [('sofa', true), ('warmup', true), ('sweat', true), ('pain', false), ('brutal', false), ('nightmare', false)]) {
    testWidgets('accordion at $diff: ${vibeFirst ? 'VIBE first and open, MOVE closed' : 'MOVE first and open, VIBE closed'}', (t) async {
      await openWith(t, diff);
      final first = vibeFirst ? vibeHeader : moveHeader, second = vibeFirst ? moveHeader : vibeHeader;
      expect(find.text('VIBE SELECTION'), findsOneWidget);
      expect(find.text('MOVE SELECTION'), findsOneWidget);
      expect(find.text('OR SAY THE MOVE'), findsNothing);
      expect(t.getRect(first).top < t.getRect(second).top, isTrue);
      headersVisible(t);
      // The open section has its content, the closed one has none.
      expect(find.byKey(const ValueKey('chalk-lifter')), vibeFirst ? findsOneWidget : findsNothing);
      expect(find.byKey(const ValueKey('chalk-gear-rack')), vibeFirst ? findsOneWidget : findsNothing);
      expect(find.byKey(const ValueKey('chalk-moves')), vibeFirst ? findsNothing : findsOneWidget);
      // A tap on the only open header does nothing: one section stays open.
      await t.tap(first);
      await _frames(t, 20);
      expect(find.byKey(const ValueKey('chalk-lifter')), vibeFirst ? findsOneWidget : findsNothing);
      expect(find.byKey(const ValueKey('chalk-moves')), vibeFirst ? findsNothing : findsOneWidget);
      // A tap opens the closed one: both are open (one scroll for the whole picker).
      await t.tap(second);
      await _frames(t, 20);
      expect(find.byKey(const ValueKey('chalk-moves')), findsOneWidget);
      expect(find.byKey(const ValueKey('chalk-lifter')), findsOneWidget);
      expect(t.getRect(first).top < t.getRect(second).top, isTrue);
      // A second tap closes it again.
      await _tapIn(t, second);
      await _frames(t, 20);
      expect(find.byKey(const ValueKey('chalk-lifter')), vibeFirst ? findsOneWidget : findsNothing);
      expect(find.byKey(const ValueKey('chalk-moves')), vibeFirst ? findsNothing : findsOneWidget);
      // The other way: open the second, close the first: the second stays alone.
      await t.tap(second);
      await _frames(t, 20);
      await _tapIn(t, first);
      await _frames(t, 20);
      expect(find.byKey(const ValueKey('chalk-lifter')), vibeFirst ? findsNothing : findsOneWidget);
      expect(find.byKey(const ValueKey('chalk-moves')), vibeFirst ? findsOneWidget : findsNothing);
      headersVisible(t);
      await t.tap(second); // the last open one: no effect
      await _frames(t, 20);
      expect(find.byKey(const ValueKey('chalk-moves')), vibeFirst ? findsOneWidget : findsNothing);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('both folds open: ONE scroll, the top fold fully laid out; one fold open: both headers on screen, the content scrolls', (t) async {
    await openWith(t, 'sofa');
    // VIBE only: both headers on the screen, its own scroll.
    headersVisible(t);
    expect(find.byKey(const ValueKey('chalk-scroll-vibe')), findsOneWidget);
    expect(find.byKey(const ValueKey('chalk-scroll-all')), findsNothing);
    final mTopOne = t.getRect(moveHeader).top;
    await t.tap(moveHeader);
    await _frames(t, 20);
    // Both open: one scrollable for the picker, none inside a fold.
    expect(find.byKey(const ValueKey('chalk-scroll-vibe')), findsNothing);
    expect(find.byKey(const ValueKey('chalk-scroll-move')), findsNothing);
    final all = find.descendant(of: find.byKey(const ValueKey('chalk-scroll-all')), matching: find.byType(Scrollable));
    expect(all, findsOneWidget);
    expect(find.descendant(of: find.byKey(const ValueKey('chalk-tiles')), matching: find.byType(Scrollable)), findsOneWidget);
    // The top fold shows completely: the lifter panel and the gear rack are laid out whole,
    // and the move header follows right under them.
    final panel = t.getRect(find.byKey(const ValueKey('chalk-lifter-panel')));
    final rack = t.getRect(find.byKey(const ValueKey('chalk-gear-rack')));
    expect(panel.height, greaterThan(150));
    expect(rack.bottom, lessThanOrEqualTo(t.getRect(moveHeader).top));
    expect(t.getRect(moveHeader).top, greaterThan(mTopOne));
    final pos = t.state<ScrollableState>(all).position;
    expect(pos.maxScrollExtent, greaterThan(0));
    // A drag scrolls the whole picker: the headers move with it.
    final vTop = t.getRect(vibeHeader).top;
    await t.drag(all, const Offset(0, -150));
    await _frames(t, 10);
    expect(pos.pixels, greaterThan(0));
    expect(t.getRect(vibeHeader).top, lessThan(vTop));
    // Only MOVE open: both headers stay together at the top; the move scroll is its own.
    await _tapIn(t, vibeHeader);
    await _frames(t, 20);
    headersVisible(t);
    expect(find.byKey(const ValueKey('chalk-scroll-move')), findsOneWidget);
    expect(find.byKey(const ValueKey('chalk-scroll-all')), findsNothing);
    expect(t.getRect(moveHeader).top, lessThan(mTopOne));
    expect(t.takeException(), isNull);
  });

  testWidgets('the folds never filter each other: a vibe pick hides no move tile; a picked move greys no tool', (t) async {
    final store = await openWith(t, 'pain');
    final index = ChalkIndex.of(exerciseCatalog);
    final moves = chalkWords.where((w) => w.row == 'move').toList();
    store.setChalk({'tool.ezbar'});
    await _frames(t, 10);
    // Some move gives 0 with the EZ bar, yet every tile shows.
    expect([for (final w in moves) if (index.count({'tool.ezbar', w.key}) == 0) w], isNotEmpty);
    for (final w in moves) {
      expect(find.byKey(ValueKey('chalk-${w.key}'), skipOffstage: false), findsOneWidget, reason: w.key);
    }
    // A picked move greys no tool (no body tag is picked).
    if (find.byKey(ValueKey('chalk-${chalkRackTools.first.key}'), skipOffstage: false).evaluate().isEmpty) {
      await t.tap(vibeHeader);
      await _frames(t, 10);
    }
    final move = moves.firstWhere((w) => chalkRackTools.any((tool) => index.count({w.key, tool.key}) == 0));
    store.setChalk({move.key});
    await _frames(t, 10);
    for (final tool in chalkRackTools) {
      final tile = find.byKey(ValueKey('chalk-${tool.key}'), skipOffstage: false);
      final fade = t.widget<Opacity>(find.descendant(of: tile, matching: find.byType(Opacity), skipOffstage: false).first);
      expect(fade.opacity, greaterThan(0.3), reason: tool.key);
    }
    expect(t.takeException(), isNull);
  });

  testWidgets('words with 0 exercises: the picker stays with a FORGE button above DONE that opens FORGE; never a results view', (t) async {
    final store = await openWith(t, 'sofa');
    expect(find.byKey(const ValueKey('chalk-forge')), findsNothing);
    store.setChalk(_noMove);
    await _frames(t, 10);
    expect(find.byKey(const ValueKey('chalk-results-view')), findsNothing);
    expect(find.byKey(const ValueKey('chalk-subtitle')), findsNothing);
    final forge = find.byKey(const ValueKey('chalk-forge')), done = find.byKey(const ValueKey('chalk-back-today'));
    expect(forge, findsOneWidget);
    expect(t.getRect(forge).bottom, lessThanOrEqualTo(t.getRect(done).top));
    expect(t.getRect(forge).top, greaterThan(t.getRect(vibeHeader).bottom));
    expect(find.descendant(of: forge, matching: find.text(I18n.instance.lookup('forge.go')!)), findsOneWidget);
    headersVisible(t);
    await t.tap(forge);
    await _frames(t, 20);
    expect(find.byKey(const ValueKey('forge-card')), findsOneWidget);
    expect(find.byKey(const ValueKey('chalk-sheet')), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('a tool tap that gives 0 matches selects the tool, stays in the picker and shows FORGE; saved words with 0 matches open the picker', (t) async {
    final store = await openWith(t, 'sofa');
    store.setChalk({'body.core'});
    await _frames(t, 10);
    final index = ChalkIndex.of(exerciseCatalog);
    final clash = chalkRackTools.firstWhere((w) => index.count({'body.core', w.key}) == 0);
    await t.ensureVisible(find.byKey(ValueKey('chalk-${clash.key}')));
    await t.tap(find.byKey(ValueKey('chalk-${clash.key}')));
    await _frames(t, 20);
    expect(store.chalk, {'body.core', clash.key});
    expect(find.byKey(const ValueKey('chalk-results-view')), findsNothing);
    expect(find.byKey(const ValueKey('chalk-forge')), findsOneWidget);
    // Back to a word that gives matches: the button is gone.
    await t.tap(find.byKey(ValueKey('chalk-${clash.key}')));
    await _frames(t, 20);
    expect(find.byKey(const ValueKey('chalk-forge')), findsNothing);
    // The sheet opens with kept words that give 0 matches: the picker.
    store.setChalk(_noMove);
    await _frames(t, 4);
    Navigator.of(t.element(find.byKey(const ValueKey('chalk-sheet')))).pop();
    await _frames(t, 20);
    await openChalkSheet(t);
    await _frames(t, 10);
    expect(store.chalk, _noMove);
    expect(find.byKey(const ValueKey('chalk-results-view')), findsNothing);
    expect(find.byKey(const ValueKey('chalk-forge')), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('a header tap saves both fold states; a saved state wins, the order still follows the difficulty', (t) async {
    final store = await openWith(t, 'sofa');
    expect(store.chalkFolds, isNull);
    await _tapIn(t, vibeHeader); // the only open one: no change, nothing saved
    await _frames(t, 20);
    expect(store.chalkFolds, isNull);
    await _tapIn(t, moveHeader);
    await _frames(t, 20);
    expect(store.chalkFolds, (vibe: true, move: true));
    await _tapIn(t, vibeHeader);
    await _frames(t, 20);
    expect(store.chalkFolds, (vibe: false, move: true));
    expect((await SharedPreferences.getInstance()).getString(LogStore.chalkFoldsKey), jsonEncode({'vibe': false, 'move': true}));
    // A fresh app with that saved state, at another difficulty.
    final saved = {LogStore.chalkFoldsKey: jsonEncode({'vibe': false, 'move': true})};
    await t.pumpWidget(const SizedBox());
    final again = await openWith(t, 'sweat', saved);
    expect(again.chalkFolds, (vibe: false, move: true));
    expect(find.byKey(const ValueKey('chalk-lifter')), findsNothing);
    expect(find.byKey(const ValueKey('chalk-moves')), findsOneWidget);
    expect(t.getRect(vibeHeader).top, lessThan(t.getRect(moveHeader).top)); // sweat: VIBE first
    // Both open is a state of its own.
    await t.pumpWidget(const SizedBox());
    await openWith(t, 'sofa', {LogStore.chalkFoldsKey: jsonEncode({'vibe': true, 'move': true})});
    expect(find.byKey(const ValueKey('chalk-lifter')), findsOneWidget);
    expect(find.byKey(const ValueKey('chalk-moves')), findsOneWidget);
    // Saved as both closed: the difficulty default opens (VIBE at sofa, MOVE at pain).
    await t.pumpWidget(const SizedBox());
    await openWith(t, 'sofa', {LogStore.chalkFoldsKey: jsonEncode({'vibe': false, 'move': false})});
    expect(find.byKey(const ValueKey('chalk-lifter')), findsOneWidget);
    expect(find.byKey(const ValueKey('chalk-moves')), findsNothing);
    await t.pumpWidget(const SizedBox());
    await openWith(t, 'pain', {LogStore.chalkFoldsKey: jsonEncode({'vibe': false, 'move': false})});
    expect(find.byKey(const ValueKey('chalk-lifter')), findsNothing);
    expect(find.byKey(const ValueKey('chalk-moves')), findsOneWidget);
    // A broken value is ignored: the difficulty default.
    await t.pumpWidget(const SizedBox());
    final broken = await openWith(t, 'pain', {LogStore.chalkFoldsKey: 'nope'});
    expect(broken.chalkFolds, isNull);
    expect(find.byKey(const ValueKey('chalk-moves')), findsOneWidget);
    expect(find.byKey(const ValueKey('chalk-lifter')), findsNothing);
  });

  testWidgets('body tag and WHOLE BODY word only toggle; a tool and a move open the results', (t) async {
    final store = await openWith(t, 'sofa');
    await t.tap(find.byKey(const ValueKey('chalk-body.legs')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('chalk-pattern.jump')));
    await _frames(t, 20);
    expect(store.chalk, {'body.legs', 'pattern.jump'});
    expect(find.byKey(const ValueKey('chalk-lifter')), findsOneWidget);
    expect(find.byKey(const ValueKey('chalk-results-view')), findsNothing);
    await t.tap(find.byKey(const ValueKey('chalk-body.legs'))); // a second tap unpicks
    await _frames(t, 20);
    expect(store.chalk, {'pattern.jump'});
    expect(find.byKey(const ValueKey('chalk-results-view')), findsNothing);
    // A tool opens the results.
    await t.ensureVisible(find.byKey(const ValueKey('chalk-tool.bodyweight')));
    await t.tap(find.byKey(const ValueKey('chalk-tool.bodyweight')));
    await _frames(t, 20);
    expect(store.chalk, {'pattern.jump', 'tool.bodyweight'});
    expect(find.byKey(const ValueKey('chalk-results-view')), findsOneWidget);
    // A move opens the results.
    await t.tap(find.byKey(const ValueKey('chalk-filters')));
    await _frames(t, 20);
    store.setChalk({});
    await _tapIn(t, find.byKey(const ValueKey('chalk-fold-move')));
    await _frames(t, 20);
    final move = chalkWords.firstWhere((w) => w.row == 'move' && find.byKey(ValueKey('chalk-${w.key}')).evaluate().isNotEmpty);
    final key = find.byKey(ValueKey('chalk-${move.key}'));
    await t.ensureVisible(key);
    await t.pump();
    expect(t.getSize(key).height, greaterThanOrEqualTo(kChalkTap));
    await t.tap(key);
    await _frames(t, 20);
    expect(store.chalk, {move.key});
    expect(find.byKey(const ValueKey('chalk-results-view')), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  // R2 of the variation fixes: the chips are the selected tool's rows (an
  // axis with one value for the tool is hidden), all open.
  testWidgets('a CHALK card shows every chip of the selected tool, all open (a missing combination is made up, R3)', (t) async {
    final store = await openWith(t, 'sweat');
    await _tapIn(t, moveHeader);
    await _frames(t, 20);
    await _tapIn(t, find.byKey(const ValueKey('chalk-move.bench')));
    await _frames(t, 20);
    final card = store.chalkCards(store.chalk).firstWhere((g) => g.variants.length > 20);
    final first = card.variants.first;
    final inCard = find.byKey(ValueKey('chalk-card-${card.key}'));
    await t.scrollUntilVisible(inCard, 80, scrollable: _resultsList);
    await t.pump();
    var shown = 0;
    for (final (axis, values) in card.axesFor(first)) {
      for (final value in values) {
        final chip = find.descendant(of: inCard, matching: find.byKey(ValueKey('mod-${axis.id}-${value ?? 'none'}')), skipOffstage: false);
        expect(chip, findsOneWidget, reason: '${axis.id} $value');
        shown++;
        // Every chip is open: none is greyed or dimmed.
        expect(find.descendant(of: chip, matching: find.byType(Opacity), skipOffstage: false), findsNothing, reason: '${axis.id} $value');
      }
    }
    // Only the tool's rows: no chip of a value the tool lacks.
    final all = find.descendant(
        of: inCard,
        matching: find.byWidgetPredicate((w) => w.key is ValueKey<String> && RegExp(r'^mod-(?!row-|label-)').hasMatch((w.key! as ValueKey<String>).value)),
        skipOffstage: false);
    expect(all.evaluate().length, shown);
    expect(shown, lessThan(card.axes.fold<int>(0, (n, a) => n + a.$2.length)));
    expect(store.chalk, {'move.bench'});
    expect(t.takeException(), isNull);
  });

  // R2 of the variation fixes: the rows follow the selected tool (they were
  // the same for every tool before).
  testWidgets('CHALK card chips follow the tool: a tap shows the rows of the selected tool, only the selected marks move otherwise (Overhead Triceps Extension)',
      (t) async {
    final store = await openWith(t, 'pain');
    await _tapIn(t, find.byKey(const ValueKey('chalk-move.extension')));
    await _frames(t, 20);
    final card = ChalkIndex.of(exerciseCatalog).search(store.chalk).firstWhere((g) => g.key == 'move:overhead triceps extension');
    final inCard = find.byKey(ValueKey('chalk-card-${card.key}'));
    await t.scrollUntilVisible(inCard, 80, scrollable: _resultsList);
    await t.pump();
    List<String> chips() => [
          for (final e in find.descendant(of: inCard, matching: find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('mod-')), skipOffstage: false).evaluate())
            (e.widget.key! as ValueKey<String>).value,
        ];
    List<String> rows(CatalogExercise v) => [
          for (final (axis, values) in card.axesFor(v)) ...[
            'mod-row-${axis.id}',
            for (final x in values) 'mod-${axis.id}-${x ?? 'none'}',
          ],
        ];
    var cur = store.chalkCards(store.chalk).firstWhere((g) => g.key == card.key).variants.first;
    expect(chips().where((k) => !k.startsWith('mod-label-')).toList(), rows(cur));
    // Cable, then dumbbell and every other tool in turn: the rows of that tool.
    final order = ['Cable', 'Dumbbell', 'Barbell', 'EZ Bar', 'Kettlebell'];
    for (final equip in order) {
      final chip = find.descendant(of: inCard, matching: find.byKey(ValueKey('mod-equip-$equip')), skipOffstage: false);
      await t.ensureVisible(chip);
      await t.pump();
      await t.tap(chip, warnIfMissed: false);
      await _frames(t, 4);
      cur = chipVariant(card, cur, 'equip', equip);
      expect(chips().where((k) => !k.startsWith('mod-label-')).toList(), rows(cur), reason: equip);
    }
    // On one tool (Dumbbell) every value in turn: the rows stay.
    final dumbbell = find.descendant(of: inCard, matching: find.byKey(const ValueKey('mod-equip-Dumbbell')), skipOffstage: false);
    await t.ensureVisible(dumbbell);
    await t.pump();
    await t.tap(dumbbell, warnIfMissed: false);
    await _frames(t, 4);
    cur = chipVariant(card, cur, 'equip', 'Dumbbell');
    final same = rows(cur);
    for (final (axis, values) in card.axesFor(cur).skip(1)) {
      for (final value in values) {
        final chip = find.descendant(of: inCard, matching: find.byKey(ValueKey('mod-${axis.id}-${value ?? 'none'}')), skipOffstage: false);
        await t.ensureVisible(chip);
        await t.pump();
        await t.tap(chip, warnIfMissed: false);
        await _frames(t, 4);
        expect(chips().where((k) => !k.startsWith('mod-label-')).toList(), same, reason: '${axis.id} $value');
      }
    }
    expect(t.takeException(), isNull);
  });


  for (final lang in ['en', 'ro']) {
    testWidgets('GEAR RACK at 360 dp ($lang): one label size, two lines, one slot height, no overflow', (tester) async {
      tester.view.physicalSize = const Size(990, 2035); // 360 x 740 dp
      tester.view.devicePixelRatio = 2.75;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile.toJson())});
      final prefs = await SharedPreferences.getInstance();
      final store = LogStore(prefs, clock: () => DateTime(2026, 11, 21, 10));
      I18n.instance.useJson(langFiles, lang: lang);
      addTearDown(() => I18n.instance.useJson(langFiles));
      await tester.pumpWidget(GymApp(store: store));
      await _frames(tester);
      await openChalkSheet(tester);
      await _frames(tester, 10);
      final sizes = <double>{}, heights = <double>{}, labels = <double>{};
      for (final w in chalkRackTools) {
        final slot = find.byKey(ValueKey('chalk-${w.key}'));
        heights.add(tester.getSize(slot).height);
        final label = find.byKey(ValueKey('chalk-rack-label-${w.id}'));
        labels.add(tester.getSize(label).height);
        final text = tester.widget<Text>(find.descendant(of: label, matching: find.byType(Text)));
        expect(text.maxLines, 2);
        sizes.add(text.style!.fontSize!);
      }
      expect(sizes.length, 1, reason: '$sizes');
      // The longest word takes two lines (KETTLE / BELL, `chalk.rack.*`), so
      // the one size is not made small for it.
      final kettle = find.descendant(
        of: find.byKey(const ValueKey('chalk-rack-label-kettlebell')),
        matching: find.byType(Text),
      );
      expect(tester.widget<Text>(kettle).data, 'KETTLE\nBELL');
      expect(heights.length, 1, reason: '$heights');
      expect(labels.length, 1, reason: '$labels');
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('BACK TO TODAY (D81): wipes the words, closes CHALK, the carousel goes to the first Today card', (t) async {
    final store = await _openApp(t);
    final a = _cards(store)[2], b = _cards(store)[5];
    addCard(store, store.variantFor(a).id);
    addCard(store, store.variantFor(b).id);
    store.setChalk({'tool.barbell', 'move.press'});
    await _frames(t, 4);
    await openChalkSheet(t);
    await _frames(t, 10);
    await t.tap(find.byKey(const ValueKey('chalk-back-today')));
    await _frames(t, 20);
    expect(find.byKey(const ValueKey('chalk-back-today')), findsNothing); // closed
    expect(store.chalk, isEmpty);
    expect(store.pickedCard, store.variantFor(a).id);
    expect(find.byKey(ValueKey('exercise-${a.key}')), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('BACK TO TODAY with an empty Today: the start of the list', (t) async {
    final store = await _openApp(t);
    store.setChalk({'tool.barbell', 'move.press'});
    store.selectExercise(ChalkIndex.of(exerciseCatalog).results(store.chalk)[1].exercise.id);
    await _frames(t, 4);
    await openChalkSheet(t);
    await _frames(t, 10);
    await t.tap(find.byKey(const ValueKey('chalk-back-today')));
    await _frames(t, 20);
    expect(store.chalk, isEmpty);
    expect(store.todayIds, isEmpty);
    expect(store.carousel, isEmpty); // the preview went too (D82)
    expect(find.byKey(const ValueKey('quest-card')), findsOneWidget); // a quest card first
    await _swipeTo(t, 'today-open-chalk', back: true);
    expect(find.byKey(const ValueKey('today-open-chalk')), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  test('FORGE: the name and body from the words, no angle or grip; a forged move is found and kept', () async {
    final line = {'tool.kettlebell', 'move.curl'};
    expect(forgeName(line), 'Kettlebell Curl');
    expect(forgeBody(line), ('arms', 'biceps'));
    expect(forgeBody({'body.legs', 'move.curl'}), ('legs', 'quadriceps'));
    expect(forgeName({'pattern.hinge', 'tool.bodyweight'}), 'Hinge');
    SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile.toJson())});
    final prefs = await SharedPreferences.getInstance();
    final store = LogStore(prefs, clock: () => DateTime(2026, 11, 21, 10));
    final before = exerciseCatalog.all.length;
    final move = store.forge(line, 'biceps', 'Benchy McPressface');
    expect(exerciseCatalog.all.length, before + 1);
    final e = exerciseCatalog.byId[move.id]!;
    expect((e.name, e.nick, e.equipment, e.muscle), ('Kettlebell Curl', 'Benchy McPressface', 'kettlebells', 'biceps'));
    // No angle and no grip (D81): only the tool in the mods.
    expect(e.mods, {'equip': 'Kettlebell'});
    // CHALK finds it with the words it came from; the workout shows it.
    expect(ChalkIndex.of(exerciseCatalog).search(line).map((g) => g.key), contains(move.id));
    expect(store.pickedMoves, contains(move.id)); // FORGE IT from HOME picks it (D152)
    expect(store.pickedCard, move.id);
    logSet(store, move.id);
    expect(store.groupSetsToday(move.id), 1);
    // Kept on the phone: a new start has it again (once).
    final again = LogStore(prefs, clock: () => DateTime(2026, 11, 21, 11));
    expect(again.forged.map((f) => f.id), [move.id]);
    expect(exerciseCatalog.all.where((x) => x.id == move.id).length, 1);
    // An older forged move with ANGLE or GRIP words loses them.
    final old = ForgedMove.fromJson({
      'id': 'custom_9',
      'words': ['angle.decline', 'grip.wide', 'tool.kettlebell', 'move.curl'],
      'muscle': 'biceps',
    });
    expect(old.words, line);
    expect(old.name, 'Kettlebell Curl');
    expect(old.toExercise().mods, {'equip': 'Kettlebell'});
  });

  testWidgets('past sessions show a forged move by its nickname', (t) async {
    SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile.toJson())});
    final prefs = await SharedPreferences.getInstance();
    final store = LogStore(prefs, clock: () => DateTime(2026, 11, 21, 10));
    final move = store.forge({'tool.kettlebell', 'move.curl'}, 'biceps', 'Benchy');
    logSet(store, move.id);
    await t.pumpWidget(MaterialApp(
      theme: pumplexTheme(Brightness.light),
      home: Scaffold(body: SessionPage(session: store.openSession!, xp: 0, live: true)),
    ));
    expect(find.text('BENCHY  1'), findsOneWidget);
    expect(find.textContaining('KETTLEBELL CURL'), findsNothing);
  });

  /// Opens CHALK with the words [_noMove] and taps NO SUCH MOVE. FORGE IT?
  Future<void> openForge(WidgetTester t, LogStore store) async {
    store.setChalk(_noMove);
    await t.pump();
    await openChalkSheet(t);
    await _frames(t, 10);
    await t.ensureVisible(find.byKey(const ValueKey('chalk-forge')));
    await t.tap(find.byKey(const ValueKey('chalk-forge')));
    await _frames(t, 20);
    expect(find.byKey(const ValueKey('forge-card')), findsOneWidget);
  }

  String slotWord(WidgetTester t, String row) => t.widget<Text>(find.byKey(ValueKey('forge-slot-$row-word'))).data!;

  testWidgets('FORGE (D83): a chalk-word forge plays the ANVIL, then the NEW ITEM! card; a tap on the loot card lands on the new Today card',
      (t) async {
    final store = await _openApp(t);
    await openForge(t, store); // tap 1: FORGE IT in CHALK
    await t.tap(find.byKey(const ValueKey('forge-it'))); // tap 2: FORGE IT
    await t.pump();
    // Saved before the hammer falls.
    final f = store.forged.single;
    expect(f.typed, isNull);
    expect(store.pickedMoves, [f.id]);
    expect(store.pickedCard, f.id);
    // The anvil stage: the chalk words drop onto it.
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('forge-reveal')), findsOneWidget);
    final anvil = find.byKey(const ValueKey('forge-anvil'));
    expect(anvil, findsOneWidget);
    expect(find.text('THE ANVIL'), findsOneWidget);
    expect(find.descendant(of: anvil, matching: find.text('PULLDOWN')), findsOneWidget);
    expect(find.descendant(of: anvil, matching: find.text('KETTLEBELL')), findsOneWidget);
    expect(find.byKey(const ValueKey('forge-loot')), findsNothing);
    // Then the loot card, in the COMMON frame (chalk words only); it stays.
    await _frames(t, 40);
    expect(anvil, findsNothing);
    expect(find.text('NEW ITEM!'), findsOneWidget);
    final loot = find.byKey(const ValueKey('forge-loot'));
    expect(find.descendant(of: loot, matching: find.text('KETTLEBELL PULLDOWN')), findsOneWidget);
    expect(find.descendant(of: loot, matching: find.text('COMMON · MIX')), findsOneWidget);
    expect(find.descendant(of: loot, matching: find.text('FORGED BY YOU')), findsOneWidget);
    // No button (D154): FORGE ANOTHER is gone; from Today the card says ADDED TO TODAY.
    expect(find.byKey(const ValueKey('forge-another')), findsNothing);
    expect(find.text('FORGE ANOTHER'), findsNothing);
    expect(find.text('ADDED TO TODAY'), findsOneWidget);
    // A tap on the loot card closes it early: the first CHALK screen, nothing picked.
    await t.tapAt(t.getTopLeft(find.byKey(const ValueKey('forge-reveal'))) + const Offset(10, 10)); // a tap on the loot overlay
    await _frames(t, 20);
    expect(find.byKey(const ValueKey('forge-reveal')), findsNothing);
    expect(find.byKey(const ValueKey('forge-card')), findsNothing);
    expect(find.byKey(const ValueKey('chalk-rows-view')), findsOneWidget);
    expect(store.chalk, isEmpty);
    expect(store.forged.length, 1);
    expect(store.pickedMoves, [f.id]); // FORGE from HOME picks the move (D152)
    expect(store.started, isFalse);
    expect(t.takeException(), isNull);
  });

  testWidgets('FORGE reveal (D154): the NEW ITEM! card has no button and closes by itself after 3 s, on the first CHALK screen',
      (t) async {
    final store = await _openApp(t);
    await openForge(t, store);
    await t.tap(find.byKey(const ValueKey('forge-it')));
    await _frames(t, 40); // the anvil is done (1.4 s): the card is in
    expect(find.byKey(const ValueKey('forge-loot')), findsOneWidget);
    expect(find.byKey(const ValueKey('forge-another')), findsNothing);
    expect(find.descendant(of: find.byKey(const ValueKey('forge-reveal')), matching: find.byType(BrutalButton)), findsNothing);
    await _frames(t, 20); // 1 s into the 3 s: still there
    expect(find.byKey(const ValueKey('forge-loot')), findsOneWidget);
    await _frames(t, 80); // past the 3 s
    expect(find.byKey(const ValueKey('forge-reveal')), findsNothing);
    expect(find.byKey(const ValueKey('forge-card')), findsNothing);
    expect(find.byKey(const ValueKey('chalk-rows-view')), findsOneWidget); // the first CHALK screen
    expect(find.byKey(const ValueKey('chalk-results-view')), findsNothing);
    expect(store.chalk, isEmpty);
    expect(store.pickedMoves, [store.forged.single.id]); // the move is picked already (D152)
    expect(store.started, isFalse);
    expect(t.takeException(), isNull);
  });

  testWidgets('FORGE IT from CHALK opened on the NO PLAN card: the card closes by itself, the first CHALK screen shows with nothing picked; after DONE the move is on the picked card, no workout (D152, D154)',
      (t) async {
    final store = await _openApp(t);
    await openForge(t, store);
    await t.tap(find.byKey(const ValueKey('forge-it')));
    await _frames(t, 40);
    expect(find.byKey(const ValueKey('forge-loot')), findsOneWidget);
    await _frames(t, 100); // past the 3 s: it closes by itself
    expect(find.byKey(const ValueKey('forge-reveal')), findsNothing);
    expect(find.byKey(const ValueKey('chalk-rows-view')), findsOneWidget);
    expect(store.chalk, isEmpty);
    final id = store.forged.single.id;
    expect(store.pickedMoves, [id]);
    expect(store.started, isFalse);
    await t.tap(find.byKey(const ValueKey('chalk-back-today')));
    await _frames(t, 20);
    expect(store.started, isFalse);
    expect(store.pickedMoves, [id]);
    expect(find.byKey(const ValueKey('quest-card')), findsOneWidget); // HOME: the card with the picked moves
    expect(find.byKey(const ValueKey('quest-accept')), findsOneWidget);
    expect(find.byKey(const ValueKey('today-open-chalk')), findsNothing);
    expect(find.textContaining('KETTLEBELL PULLDOWN'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('FORGE reveal: with reduced motion the loot card shows at once', (t) async {
    t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final store = await _openApp(t);
    await openForge(t, store);
    await t.tap(find.byKey(const ValueKey('forge-it')));
    await t.pump();
    expect(find.byKey(const ValueKey('forge-anvil')), findsNothing);
    expect(find.byKey(const ValueKey('forge-loot')), findsOneWidget);
    await t.tapAt(t.getTopLeft(find.byKey(const ValueKey('forge-reveal'))) + const Offset(10, 10)); // a tap on the loot overlay
    await _frames(t, 20);
    expect(find.byKey(const ValueKey('forge-reveal')), findsNothing);
    expect(find.byKey(const ValueKey('chalk-rows-view')), findsOneWidget);
    expect(store.pickedMoves, [store.forged.single.id]);
    expect(t.takeException(), isNull);
  });

  testWidgets('FORGE card (MINIMAL): 3 slots, tiles only for the open slot, no ANGLE or GRIP, no GUESSED tag, nickname', (t) async {
    final store = await _openApp(t);
    await openForge(t, store);
    expect(find.text('FORGE'), findsOneWidget);
    expect(find.text('KETTLEBELL PULLDOWN'), findsOneWidget);
    // The 3 slots, in the mockup's order.
    final xs = [for (final r in forgeSlotsForTest) t.getRect(find.byKey(ValueKey('forge-slot-$r'))).left];
    expect(xs, orderedEquals([...xs]..sort()));
    expect((slotWord(t, 'move'), slotWord(t, 'tool'), slotWord(t, 'pattern')), ('PULLDOWN', 'KETTLEBELL', '—'));
    // No tiles until a slot opens; then only that row's.
    expect(find.byKey(const ValueKey('forge-tool.kettlebell')), findsNothing);
    await t.tap(find.byKey(const ValueKey('forge-slot-tool')));
    await t.pump();
    expect(find.byKey(const ValueKey('forge-tool.kettlebell')), findsOneWidget);
    expect(find.byKey(const ValueKey('forge-move.curl')), findsNothing);
    await t.tap(find.byKey(const ValueKey('forge-tool.cable')));
    await t.pump();
    expect(slotWord(t, 'tool'), 'CABLE');
    for (final w in ['forge-angle.incline', 'forge-grip.wide']) {
      expect(find.byKey(ValueKey(w)), findsNothing);
    }
    expect(find.text('ANGLE'), findsNothing);
    expect(find.text('GRIP'), findsNothing);
    // No GUESSED tag, before or after the lifter taps a muscle.
    expect(find.byKey(const ValueKey('forge-guessed')), findsNothing);
    expect(find.text('GUESSED'), findsNothing);
    await t.tap(find.byKey(const ValueKey('forge-muscle-middle back')));
    await t.pump();
    // The nickname on the arcade keyboard; BODY and MUSCLE hide while it is up.
    await t.tap(find.byKey(const ValueKey('forge-nickname')));
    await _frames(t, 4);
    expect(find.byKey(const ValueKey('arcade-keyboard')), findsOneWidget);
    expect(find.byKey(const ValueKey('key-1')), findsNothing); // no digits
    expect(find.byKey(const ValueKey('forge-muscle-lats')), findsNothing);
    for (final k in ['B', 'E', 'N', 'C', 'H', 'Ș']) {
      await t.tap(find.byKey(ValueKey('key-$k')));
    }
    await t.tap(find.byKey(const ValueKey('key-del')));
    await t.pump();
    expect(find.text('BENCH_'), findsOneWidget);
    // The bar sits over the keyboard.
    expect(t.getRect(find.byKey(const ValueKey('forge-it'))).bottom,
        lessThanOrEqualTo(t.getRect(find.byKey(const ValueKey('arcade-keyboard'))).top));
    await t.tap(find.byKey(const ValueKey('forge-it'))); // works before OK
    await _frames(t, 40);
    // The loot card: the nickname big, the words' name under it.
    final loot = find.byKey(const ValueKey('forge-loot'));
    expect(t.widget<Text>(find.byKey(const ValueKey('forge-loot-name'))).data, 'BENCH');
    expect(find.descendant(of: loot, matching: find.text('CABLE PULLDOWN')), findsOneWidget);
    await t.tapAt(t.getTopLeft(find.byKey(const ValueKey('forge-reveal'))) + const Offset(10, 10)); // a tap on the loot overlay
    await _frames(t, 20);
    final f = store.forged.single;
    expect((f.nickname, f.muscle), ('BENCH', 'middle back'));
    expect(f.words, {'tool.cable', 'move.pulldown'});
    expect(exerciseCatalog.byId[f.id]!.mods.keys, ['equip']);
    expect(store.pickedMoves, [f.id]); // FORGE from HOME picks (D152)
    expect(store.forgedById(f.id)!.nickname, 'BENCH'); // the nickname is the card's title
    expect(t.takeException(), isNull);
  });

  testWidgets('FORGE: + TYPE THE MOVE makes the MOVE, kept as typed; the ANVIL reveal plays and a skip tap does nothing else',
      (t) async {
    final store = await _openApp(t);
    await openForge(t, store);
    await t.tap(find.byKey(const ValueKey('forge-slot-move')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('forge-type-move')));
    await _frames(t, 4);
    expect(find.byKey(const ValueKey('arcade-keyboard')), findsOneWidget);
    for (final k in ['S', 'N', 'A', 'T', 'C', 'H']) {
      await t.tap(find.byKey(ValueKey('key-$k')));
    }
    await t.pump();
    expect(slotWord(t, 'move'), 'SNATCH');
    expect(find.text('KETTLEBELL SNATCH'), findsOneWidget);
    final forgeIt = t.getCenter(find.byKey(const ValueKey('forge-it')));
    await t.tap(find.byKey(const ValueKey('forge-it')));
    await t.pump();
    final f = store.forged.single;
    expect((f.typed, f.name), ('SNATCH', 'Kettlebell SNATCH'));
    expect(f.words, {'tool.kettlebell'}); // the typed word took the MOVE word's place
    expect(store.pickedMoves, [f.id]);
    // The reveal plays; a tap on FORGE IT's spot only skips it to the loot card.
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('forge-anvil')), findsOneWidget);
    expect(find.byKey(const ValueKey('forge-loot')), findsNothing);
    await t.tapAt(forgeIt);
    await t.pump();
    expect(find.byKey(const ValueKey('forge-loot')), findsOneWidget);
    expect(find.text('RARE · NEW WORD'), findsOneWidget); // a typed word is RARE
    expect(store.forged.length, 1);
    expect(store.pickedMoves, [f.id]);
    expect(store.setsToday(f.id), 0);
    // The card stays a while (3 s), with no button.
    await _frames(t, 40);
    expect(find.byKey(const ValueKey('forge-loot')), findsOneWidget);
    expect(find.byKey(const ValueKey('forge-another')), findsNothing);
    // Kept on the phone as typed.
    final again = LogStore(await SharedPreferences.getInstance(), clock: () => DateTime(2026, 11, 21, 11));
    expect(again.forged.single.typed, 'SNATCH');
    // It closes by itself: the first CHALK screen, nothing picked (D154).
    await _frames(t, 40);
    expect(find.byKey(const ValueKey('forge-reveal')), findsNothing);
    expect(find.byKey(const ValueKey('forge-card')), findsNothing);
    expect(find.byKey(const ValueKey('chalk-sheet')), findsOneWidget);
    expect(find.byKey(const ValueKey('chalk-rows-view')), findsOneWidget);
    expect(store.chalk, isEmpty);
    expect(store.forged.length, 1);
    expect(t.takeException(), isNull);
  });

  test('FORJA (D83): the Romanian words, no FAUR left', () {
    expect(RegExp('FAUR', caseSensitive: false).hasMatch(langFiles['ro']!), isFalse);
    I18n.instance.useJson(langFiles, lang: 'ro');
    expect([t('forge.title'), t('forge.go'), t('chalk.forge'), t('forge.typeMove'), t('forge.typeTool')],
        ['FORJA', 'FORJEAZĂ', 'NU EXISTĂ. O FORJEZI?', '+ SCRIE MIȘCAREA', '+ SCRIE UNEALTA']);
    // The ANVIL reveal (D83).
    expect([t('forge.loot'), t('forge.revealHintDay'), t('forge.rarityCommon'), t('forge.xpLikeAny')],
        ['OBIECT NOU!', 'ADĂUGAT LA ZI', 'COMUN · MIX', 'CA ORICE MIȘCARE']);
    I18n.instance.useJson(langFiles);
    expect([t('forge.title'), t('forge.go'), t('chalk.forge'), t('forge.typeMove')],
        ['FORGE', 'FORGE IT', 'NO SUCH MOVE. FORGE IT?', '+ TYPE THE MOVE']);
  });

  /// Opens the EDIT sheet of the Today card shown, then FORGE by a tap on the name (D153).
  Future<void> openForgeFromEdit(WidgetTester t) async {
    await t.tap(find.byKey(const ValueKey('today-edit')));
    await _frames(t, 20);
    expect(find.byKey(const ValueKey('edit-name')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('edit-name-forge')));
    await _frames(t, 20);
    expect(find.byKey(const ValueKey('forge-card')), findsOneWidget);
  }

  testWidgets('FORGE edit (D153): a tap on the name in the EDIT sheet opens the same card; BACK and SAVE return to the sheet; MELT with a dialog',
      (t) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 2.75;
    t.view.padding = const FakeViewPadding(top: 110, bottom: 146);
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile.toJson())});
    final store = LogStore(await SharedPreferences.getInstance(), clock: () => DateTime(2026, 11, 21, 10));
    final move = store.forge({'tool.kettlebell'}, 'biceps', null, typed: 'snatch');
    logSet(store, move.id);
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
    // The long press on the title does nothing now.
    await t.longPress(find.byKey(const ValueKey('exercise-title-area')));
    await _frames(t, 10);
    expect(find.byKey(const ValueKey('forge-card')), findsNothing);
    // The EDIT sheet looks the same as for any move; the name has an edit icon.
    await t.tap(find.byKey(const ValueKey('today-edit')));
    await _frames(t, 20);
    for (final k in ['edit-name', 'edit-swap', 'edit-earlier', 'edit-later', 'edit-remove', 'edit-done']) {
      expect(find.byKey(ValueKey(k)), findsOneWidget, reason: k);
    }
    expect(find.byKey(const ValueKey('edit-name-icon')), findsOneWidget);
    expect(find.byKey(const ValueKey('forge-card')), findsNothing);
    await t.tap(find.byKey(const ValueKey('edit-name-forge')));
    await _frames(t, 20);
    expect(find.byKey(const ValueKey('forge-card')), findsOneWidget);
    expect(find.text('EDIT MOVE'), findsOneWidget);
    expect(slotWord(t, 'move'), 'SNATCH'); // prefilled
    expect(find.byKey(const ValueKey('forge-guessed')), findsNothing); // the muscle was picked
    expect(find.descendant(of: find.byKey(const ValueKey('forge-it')), matching: find.text('SAVE')), findsOneWidget);
    expect(find.byKey(const ValueKey('forge-melt')), findsOneWidget);
    // MELT has a trash icon.
    expect(find.descendant(of: find.byKey(const ValueKey('forge-melt')), matching: find.byKey(const ValueKey('forge-melt-icon'))),
        findsOneWidget);
    // BACK returns to the EDIT sheet.
    await t.tap(find.byKey(const ValueKey('forge-back')));
    await _frames(t, 20);
    expect(find.byKey(const ValueKey('forge-card')), findsNothing);
    expect(find.byKey(const ValueKey('edit-name')), findsOneWidget);
    // SAVE: a nickname; the id, the set and the Today place stay; back in the EDIT sheet.
    await t.tap(find.byKey(const ValueKey('edit-name-forge')));
    await _frames(t, 20);
    await t.tap(find.byKey(const ValueKey('forge-nickname')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('key-Z')));
    await t.tap(find.byKey(const ValueKey('forge-it')));
    await _frames(t, 20);
    expect(find.byKey(const ValueKey('forge-reveal')), findsNothing); // no reveal on SAVE
    expect(find.byKey(const ValueKey('forge-card')), findsNothing);
    expect(store.forged.single.nickname, 'Z');
    expect(store.forged.single.typed, 'snatch');
    expect(store.todayIds, [move.id]);
    expect(store.setsToday(move.id), 1);
    expect(t.widget<Text>(find.byKey(const ValueKey('edit-name'))).data, 'Z'); // the EDIT sheet, with the new name
    // MELT asks first (the move has a set); KEEP keeps it.
    await t.tap(find.byKey(const ValueKey('edit-name-forge')));
    await _frames(t, 20);
    await t.tap(find.byKey(const ValueKey('forge-melt')));
    await _frames(t, 10);
    expect(find.byKey(const ValueKey('forge-melt-dialog')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('forge-melt-cancel')));
    await _frames(t, 10);
    expect(store.forged, hasLength(1));
    await t.tap(find.byKey(const ValueKey('forge-melt')));
    await _frames(t, 10);
    await t.tap(find.byKey(const ValueKey('forge-melt-confirm')));
    await _frames(t, 20);
    expect(store.forged, isEmpty);
    expect(store.todayIds, isEmpty);
    expect(store.allSets(move.id), 0);
    expect(exerciseCatalog.byId[move.id], isNull);
    expect(find.byKey(const ValueKey('forge-card')), findsNothing);
    expect(find.byKey(const ValueKey('edit-name')), findsNothing); // the EDIT sheet closed too
    await _swipeTo(t, 'today-open-chalk', back: true);
    expect(find.byKey(const ValueKey('today-open-chalk')), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('the EDIT sheet of a catalog move: no edit icon, a tap on the name does nothing', (t) async {
    final store = await _openApp(t);
    addCard(store, exerciseCatalog.all.first.id);
    await _frames(t, 10);
    await t.tap(find.byKey(const ValueKey('today-edit')));
    await _frames(t, 20);
    expect(find.byKey(const ValueKey('edit-name')), findsOneWidget);
    expect(find.byKey(const ValueKey('edit-name-icon')), findsNothing);
    await t.tap(find.byKey(const ValueKey('edit-name')));
    await _frames(t, 10);
    expect(find.byKey(const ValueKey('forge-card')), findsNothing);
    expect(find.byKey(const ValueKey('edit-name')), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('MELT with no sets asks too, with no sets line', (t) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 2.75;
    t.view.padding = const FakeViewPadding(top: 110, bottom: 146);
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile.toJson())});
    final store = LogStore(await SharedPreferences.getInstance(), clock: () => DateTime(2026, 11, 21, 10));
    store.forge({'tool.kettlebell'}, 'biceps', null, typed: 'snatch');
    store.startPicked(); // a started workout with the forged card
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
    await openForgeFromEdit(t);
    await t.tap(find.byKey(const ValueKey('forge-melt')));
    await _frames(t, 10);
    expect(find.byKey(const ValueKey('forge-melt-dialog')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const ValueKey('forge-melt-dialog')), matching: find.textContaining('XP')), findsNothing);
    await t.tap(find.byKey(const ValueKey('forge-melt-cancel')));
    await _frames(t, 10);
    expect(store.forged, hasLength(1));
    await t.tap(find.byKey(const ValueKey('forge-melt')));
    await _frames(t, 10);
    await t.tap(find.byKey(const ValueKey('forge-melt-confirm')));
    await _frames(t, 20);
    expect(store.forged, isEmpty);
  });

  testWidgets('a long-press on a catalog card title opens nothing', (t) async {
    final store = await _openApp(t);
    addCard(store, exerciseCatalog.all.first.id);
    await _frames(t, 10);
    await t.longPress(find.byKey(const ValueKey('exercise-title-area')));
    await _frames(t, 10);
    expect(find.byKey(const ValueKey('forge-card')), findsNothing);
    expect(t.takeException(), isNull);
  });
}

/// The FORGE slots, left to right (lib/views/forge.dart).
const forgeSlotsForTest = ['move', 'tool', 'pattern'];
