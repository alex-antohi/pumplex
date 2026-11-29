// The CHALK move tiles: a grid of equal tiles (4 columns, 3 when narrow), the
// EDIT mode that removes tiles (HIDDEN group, saved) and adds them back.

import 'open_chalk_helper.dart';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/chalk.dart';
import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/store.dart';
import 'package:gym_app/views/chalk.dart' show kChalkTap, kChalkTileHeight;

const _profile = Profile(
  character: Character(sex: 'female', height: 80, muscle: 100, fat: 0),
  classId: 'scrapper',
  difficultyId: 'pain', // MOVE first and open
  areaId: 'gainsgard',
);

Future<void> _frames(WidgetTester t, [int n = 20]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _tapIn(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f);
  await _frames(t, 6);
}

/// The app at [width] dp with CHALK open (MOVE open) and the extra [prefs].
Future<LogStore> _open(WidgetTester t, {double width = 360, Map<String, Object> prefs = const {}}) async {
  t.view.physicalSize = Size(width * 3, 2400);
  t.view.devicePixelRatio = 3;
  t.view.padding = const FakeViewPadding(top: 110, bottom: 146);
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile.toJson()), ...prefs});
  final store = LogStore(await SharedPreferences.getInstance(), clock: () => DateTime(2026, 11, 21, 10));
  await t.pumpWidget(GymApp(store: store));
  await _frames(t);
  await openChalkSheet(t);
  await _frames(t, 10);
  return store;
}

Finder _tile(String id) => find.byKey(ValueKey('chalk-move.$id'));
final _shown = find.byKey(const ValueKey('chalk-moves'));
final _gone = find.byKey(const ValueKey('chalk-moves-hidden'));
final _edit = find.byKey(const ValueKey('chalk-move-edit'));

void main() {
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  setUp(() => I18n.instance.useJson(langFiles));
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));

  /// The tiles of the group [group], in the build order.
  List<Finder> tilesOf(Finder group) => [
    for (final w in chalkWords.where((w) => w.row == 'move'))
      if (find.descendant(of: group, matching: _tile(w.id)).evaluate().isNotEmpty) _tile(w.id),
  ];

  /// How many tiles of the first row share the top of the first tile.
  int columns(WidgetTester t) {
    final tiles = tilesOf(_shown);
    final top = t.getTopLeft(tiles.first).dy;
    return tiles.where((f) => (t.getTopLeft(f).dy - top).abs() < 1).length;
  }

  testWidgets('the grid has 4 columns at 360 dp and 3 at 320 dp; the tiles are equal', (t) async {
    await _open(t, width: 360);
    expect(columns(t), 4);
    final tiles = tilesOf(_shown);
    expect(tiles.length, greaterThan(10));
    final first = t.getSize(tiles.first);
    expect(first.height, kChalkTileHeight);
    for (final f in tiles) {
      expect(t.getSize(f), first, reason: 'equal tiles');
    }
    expect(first.width, greaterThan(50));
    await t.pumpWidget(const SizedBox());
    await _open(t, width: 320);
    expect(columns(t), 3);
    expect(t.getSize(tilesOf(_shown).first).height, kChalkTileHeight);
    expect(t.takeException(), isNull);
  });

  testWidgets('a big text scale gives 3 columns', (t) async {
    t.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await _open(t, width: 392);
    expect(columns(t), 3);
    expect(t.takeException(), isNull);
  });

  testWidgets('a tile tap outside edit mode picks the move and opens the results', (t) async {
    final store = await _open(t);
    await _tapIn(t, _tile('press'));
    await _frames(t, 10);
    expect(store.chalk, {'move.press'});
    expect(find.byKey(const ValueKey('chalk-results-view')), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('the EDIT button: 44 dp, a label, opens a closed fold, done leaves edit mode', (t) async {
    await _open(t, prefs: {LogStore.chalkFoldsKey: jsonEncode({'vibe': true, 'move': false})});
    expect(_edit, findsOneWidget);
    expect(t.getSize(_edit).width, greaterThanOrEqualTo(kChalkTap));
    expect(t.getSize(_edit).height, greaterThanOrEqualTo(kChalkTap));
    expect(find.bySemanticsLabel('EDIT TILES'), findsWidgets);
    expect(_shown, findsNothing);
    await t.tap(_edit); // opens the MOVE fold and turns edit mode on
    await _frames(t, 20);
    expect(_shown, findsOneWidget);
    expect(_gone, findsOneWidget);
    expect(find.byKey(const ValueKey('chalk-hidden-divider')), findsOneWidget);
    expect(find.text('HIDDEN'), findsOneWidget);
    await _tapIn(t, _edit); // done
    expect(_gone, findsNothing);
    expect(find.byKey(const ValueKey('chalk-hidden-divider')), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('edit mode: a tap never picks; the vibe filter does not hide tiles', (t) async {
    final store = await _open(t);
    final moves = chalkWords.where((w) => w.row == 'move').length;
    // A pick that makes some moves give 0 exercises: they leave the grid.
    store.setChalk({'tool.kettlebell'});
    await _frames(t, 10);
    final filtered = tilesOf(_shown).length;
    expect(filtered, moves); // the vibe words never hide a tile
    await t.tap(_edit);
    await _frames(t, 20);
    expect(tilesOf(_shown).length, moves);
    expect(find.byKey(const ValueKey('chalk-move.press-badge')), findsOneWidget);
    await _tapIn(t, _tile('press'));
    expect(store.chalk, {'tool.kettlebell'});
    expect(find.byKey(const ValueKey('chalk-results-view')), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('remove a tile: HIDDEN, saved, stays removed in a new sheet; add it back: last, saved', (t) async {
    final store = await _open(t);
    expect(store.chalkHiddenMoves, isEmpty);
    await t.tap(_edit);
    await _frames(t, 20);
    await _tapIn(t, _tile('press'));
    expect(store.chalkHiddenMoves, {'press'});
    expect(find.descendant(of: _shown, matching: _tile('press')), findsNothing);
    expect(find.descendant(of: _gone, matching: _tile('press')), findsOneWidget);
    expect(find.byKey(const ValueKey('chalk-move.press-badge')), findsOneWidget);
    expect(store.chalk, isEmpty);
    final raw = (await SharedPreferences.getInstance()).getString(LogStore.chalkHiddenMovesKey);
    expect(jsonDecode(raw!), ['press']);
    // Done: the removed tile is gone from the grid.
    await _tapIn(t, _edit);
    expect(find.descendant(of: _shown, matching: _tile('press')), findsNothing);
    expect(_tile('press'), findsNothing);
    // A new sheet: still removed (not in the grid, in HIDDEN in edit mode).
    await t.pumpWidget(const SizedBox());
    final again = await _open(t, prefs: {LogStore.chalkHiddenMovesKey: raw});
    expect(again.chalkHiddenMoves, {'press'});
    expect(_tile('press'), findsNothing);
    await t.tap(_edit);
    await _frames(t, 20);
    expect(find.descendant(of: _gone, matching: _tile('press')), findsOneWidget);
    // Add it back: it goes to the end of the shown tiles, and the saved list is empty.
    await _tapIn(t, _tile('press'));
    expect(again.chalkHiddenMoves, isEmpty);
    expect(find.descendant(of: _gone, matching: _tile('press')), findsNothing);
    // The last tile of the grid: the lowest row, then the rightmost.
    final shown = tilesOf(_shown)..sort((a, b) {
      final pa = t.getTopLeft(a), pb = t.getTopLeft(b);
      return pa.dy != pb.dy ? pa.dy.compareTo(pb.dy) : pa.dx.compareTo(pb.dx);
    });
    expect(shown.last.evaluate().single.widget.key, const ValueKey('chalk-move.press'));
    expect(t.takeException(), isNull);
  });

  testWidgets('a removed move that is picked still shows; a bad saved value is ignored', (t) async {
    final store = await _open(t, prefs: {LogStore.chalkHiddenMovesKey: jsonEncode(['press'])});
    expect(_tile('press'), findsNothing);
    store.setChalk({'move.press'});
    await _frames(t, 10);
    expect(_tile('press'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    final bad = await _open(t, prefs: {LogStore.chalkHiddenMovesKey: 'nope'});
    expect(bad.chalkHiddenMoves, isEmpty);
    expect(_tile('press'), findsOneWidget);
  });
}
