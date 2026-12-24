// FORGE as a pop-up sheet: the typed TOOL and PATTERN, old saved data, the
// removed texts, and the reveal without a TO TODAY button.

import 'open_chalk_helper.dart';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/chalk.dart';
import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/forge.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/store.dart';
import 'package:gym_app/views/forge.dart' show forgeShown;

const _profile = Profile(
  character: Character(sex: 'female', height: 80, muscle: 100, fat: 0),
  classId: 'scrapper',
  difficultyId: 'sweat',
  areaId: 'gainsgard',
);

Future<void> _frames(WidgetTester t, [int n = 20]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<LogStore> _store() async {
  SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile.toJson())});
  return LogStore(await SharedPreferences.getInstance(), clock: () => DateTime(2026, 11, 21, 10));
}

/// Opens FORGE from CHALK with the chalk [words] (the FORGE IT button of CHALK).
Future<LogStore> _openForge(WidgetTester t, Set<String> words) async {
  final store = await _store();
  t.view.physicalSize = const Size(1080, 2340);
  t.view.devicePixelRatio = 2.75;
  t.view.padding = const FakeViewPadding(top: 110, bottom: 146);
  addTearDown(t.view.reset);
  await t.pumpWidget(GymApp(store: store));
  await _frames(t);
  store.setChalk(words);
  await t.pump();
  await openChalkSheet(t);
  await _frames(t, 10);
  await t.ensureVisible(find.byKey(const ValueKey('chalk-forge-it')));
  await t.tap(find.byKey(const ValueKey('chalk-forge-it')));
  await _frames(t, 20);
  expect(find.byKey(const ValueKey('forge-card')), findsOneWidget);
  return store;
}

Future<void> _openRow(WidgetTester t, String row) async {
  if (find.byKey(ValueKey('forge-tiles-$row')).evaluate().isNotEmpty) return; // already open
  await t.ensureVisible(find.byKey(ValueKey('forge-slot-$row')));
  await t.tap(find.byKey(ValueKey('forge-slot-$row')));
  await t.pump();
}

Future<void> _typeWord(WidgetTester t, String row, String word) async {
  await _openRow(t, row);
  await t.ensureVisible(find.byKey(ValueKey('forge-type-$row')));
  await t.tap(find.byKey(ValueKey('forge-type-$row')));
  await _frames(t, 4);
  for (final c in word.characters) {
    await t.tap(find.byKey(ValueKey('key-$c')));
  }
  await t.tap(find.byKey(const ValueKey('key-ok')));
  await t.pump();
}

String _slotWord(WidgetTester t, String row) => t.widget<Text>(find.byKey(ValueKey('forge-slot-$row-word'))).data!;

void main() {
  // FORGE is hidden in the app (launch cut); these tests bring its entries back.
  setUp(() => forgeShown = true);
  tearDown(() => forgeShown = false);
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  setUp(() => I18n.instance.useJson(langFiles));
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));

  test('a typed tool and pattern are kept as typed; old JSON (no such fields) still loads', () {
    final m = ForgedMove(
        id: 'custom_1', words: const {'move.curl'}, muscle: 'biceps', typedTool: ' sand  bag ', typedPattern: 'yoke');
    expect((m.typedTool, m.typedPattern), ('sand bag', 'yoke'));
    expect(m.name, 'sand bag Curl');
    final back = ForgedMove.fromJson(jsonDecode(jsonEncode(m.toJson())) as Map<String, dynamic>);
    expect((back.typedTool, back.typedPattern), ('sand bag', 'yoke'));
    expect(back.words, {'move.curl'});
    // Old data: no typedTool, no typedPattern.
    final old = ForgedMove.fromJson({'id': 'custom_2', 'words': ['tool.kettlebell', 'move.curl'], 'muscle': 'biceps'});
    expect((old.typedTool, old.typedPattern), (null, null));
    expect(old.toJson().containsKey('typedTool'), isFalse);
    expect(old.name, 'Kettlebell Curl');
    // A typed word takes the place of its row's chalk word; a marker word (from the store) works too.
    final swapped = ForgedMove(
        id: 'custom_3',
        words: {'tool.cable', 'pattern.push', 'move.fly', typedWordKey('tool', 'sled')},
        muscle: 'chest',
        typedPattern: 'slam');
    expect(swapped.words, {'move.fly'});
    expect((swapped.typedTool, swapped.typedPattern), ('sled', 'slam'));
  });

  test('CHALK and the exercise list are safe with a typed tool or pattern: a custom word, no crash', () {
    final m = ForgedMove(
        id: 'custom_5', words: const {'move.curl'}, muscle: 'biceps', typedTool: 'sandbag', typedPattern: 'yoke');
    final e = m.toExercise();
    expect((e.equipment, e.mods.containsKey('equip')), ('other', false));
    final index = ChalkIndex(catalogWithForged(exerciseCatalog, [m]));
    final words = index.words['custom_5']!;
    expect(words, contains('move.curl'));
    expect(words.where((w) => w.startsWith('tool.')), isEmpty);
    expect(index.search({'move.curl'}).any((g) => g.variants.any((v) => v.id == 'custom_5')), isTrue);
    // A typed move and a typed pattern: no chalk move word, no pattern word.
    final p = ForgedMove(id: 'custom_6', words: const {}, muscle: 'chest', typed: 'zercher', typedPattern: 'hug');
    expect(p.toExercise().pattern, isNull);
    expect(ChalkIndex(catalogWithForged(exerciseCatalog, [p])).words['custom_6']!.any((w) => w.startsWith('pattern.')), isFalse);
    expect(forgeName(const {}, typedPattern: 'hug'), 'hug');
    catalogWithForged(exerciseCatalog, const []);
  });

  testWidgets('FORGE opens as a bottom sheet; the removed texts are gone; each row has its "+ TYPE" entry', (t) async {
    await _openForge(t, {'tool.kettlebell', 'move.pulldown'});
    expect(find.ancestor(of: find.byKey(const ValueKey('forge-card')), matching: find.byType(BottomSheet)), findsOneWidget);
    for (final s in ['NEW MOVE', 'WORDS · TAP TO CHANGE', 'FROM CHALK', 'GUESSED']) {
      expect(find.text(s), findsNothing, reason: s);
    }
    for (final (row, label) in [('move', '+ TYPE THE EXERCISE'), ('tool', '+ TYPE THE GEAR'), ('pattern', '+ TYPE THE PATTERN')]) {
      await _openRow(t, row);
      expect(find.descendant(of: find.byKey(ValueKey('forge-type-$row')), matching: find.text(label)), findsOneWidget);
      await t.tap(find.byKey(ValueKey('forge-slot-$row')));
      await t.pump();
    }
    expect(t.takeException(), isNull);
  });

  testWidgets('the typed TOOL and PATTERN are saved; the reveal has no TO TODAY button and a tap closes the sheet', (t) async {
    final store = await _openForge(t, {'tool.kettlebell', 'move.pulldown'});
    await _typeWord(t, 'tool', 'SANDBAG');
    await _typeWord(t, 'pattern', 'YOKE');
    expect(_slotWord(t, 'tool'), 'SANDBAG');
    expect(_slotWord(t, 'pattern'), 'YOKE');
    expect(t.widget<Text>(find.byKey(const ValueKey('forge-name'))).data, 'SANDBAG PULLDOWN');
    // A chalk tool takes the typed one's place, and the other way round.
    await _openRow(t, 'tool');
    await t.tap(find.byKey(const ValueKey('forge-tool.cable')));
    await t.pump();
    expect(_slotWord(t, 'tool'), 'CABLE');
    await _typeWord(t, 'tool', 'SANDBAG');
    expect(_slotWord(t, 'tool'), 'SANDBAG');
    await t.ensureVisible(find.byKey(const ValueKey('forge-it')));
    await t.tap(find.byKey(const ValueKey('forge-it')));
    await _frames(t, 40);
    final f = store.forged.single;
    expect((f.typedTool, f.typedPattern), ('SANDBAG', 'YOKE'));
    expect(f.words, {'move.pulldown'});
    final again = LogStore(await SharedPreferences.getInstance(), clock: () => DateTime(2026, 11, 21, 11));
    expect((again.forged.single.typedTool, again.forged.single.typedPattern), ('SANDBAG', 'YOKE'));
    // The loot card shows them. No TO TODAY button, no FORGE ANOTHER, no ADDED TO hint (D385).
    final loot = find.byKey(const ValueKey('forge-loot'));
    expect(find.descendant(of: loot, matching: find.text('SANDBAG')), findsOneWidget);
    expect(find.descendant(of: loot, matching: find.text('YOKE')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const ValueKey('forge-reveal')), matching: find.text('TO TODAY')), findsNothing);
    expect(find.byKey(const ValueKey('forge-to-today')), findsNothing);
    expect(find.textContaining('ADDED TO'), findsNothing);
    expect(find.byKey(const ValueKey('forge-another')), findsNothing); // D154: no button
    expect(store.todayIds, [f.id]); // FORGE from HOME picks the move (D152)
    // A tap on the reveal still leaves it: the FORGE page closes.
    await t.tapAt(t.getTopLeft(find.byKey(const ValueKey('forge-reveal'))) + const Offset(10, 10));
    await _frames(t, 20);
    expect(find.byKey(const ValueKey('forge-card')), findsNothing);
    expect(t.takeException(), isNull);
  });

  test('a forged move with a typed tool is loaded; no tool still logs weight and reps', () async {
    final store = await _store();
    final typed = store.forge({'move.curl', typedWordKey('tool', 'sandbag')}, 'biceps', null);
    final plain = store.forge({'move.curl'}, 'biceps', null);
    expect(store.isWeighted(typed.id), isTrue);
    expect(store.isLoadedMove(typed.id), isTrue);
    expect(store.isLoadedMove(plain.id), isFalse);
    expect(store.isWeighted(plain.id), isTrue);
  });
}
