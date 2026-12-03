// The rack default (R1 of the variation fixes, docs/variation-fixes-plan.md):
// each card has one normal variant per tool and a tool rank; a card opens on
// the normal variant of its first ranked tool that the CHALK rack lights,
// else of its first ranked tool.
//
// DEFAULTS_TABLE=<file> writes the class default table of the 30 most
// common cards to that file (docs/variation-fixes-report.md).

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/chalk.dart';
import 'package:gym_app/game/exercises.dart';

void main() {
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));
  const classes = ['scrapper', 'bruiser', 'paladin', 'cablemancer'];

  test('every tool of every card has one normal variant and a rank (R1)', () {
    for (final g in exerciseCatalog.groups) {
      final ranks = <String?, int>{};
      for (final v in g.variants) {
        expect(v.toolRank, isNotNull, reason: v.id);
        final r = ranks.putIfAbsent(v.mods['equip'], () => v.toolRank!);
        expect(v.toolRank, r, reason: '${v.id}: one rank per tool');
      }
      expect(ranks.values.toSet(), {for (var i = 0; i < ranks.length; i++) i}, reason: g.key);
      for (final tool in ranks.keys) {
        expect(g.variants.where((v) => v.mods['equip'] == tool && v.normal).length, 1, reason: '${g.key} $tool');
      }
      // Rings is always the last tool (D90 step 2).
      if (ranks.containsKey('Rings')) expect(ranks['Rings'], ranks.length - 1, reason: g.key);
    }
  });

  test('the default follows the rack: the first ranked lit tool, else the first tool', () {
    for (final c in classes) {
      final lit = MyGear.none.lit(c);
      for (final g in exerciseCatalog.groups) {
        final d = rackDefault(g, lit);
        expect(d.normal, isTrue, reason: '$c ${g.key}');
        final litNormals = [for (final v in g.variants) if (v.normal && lit.contains(chalkToolOf(v))) v];
        if (litNormals.isEmpty) {
          expect(d.toolRank, 0, reason: '$c ${g.key}: no lit tool, the first tool');
        } else {
          expect(d.toolRank, litNormals.map((v) => v.toolRank!).reduce((a, b) => a < b ? a : b), reason: '$c ${g.key}');
        }
      }
    }
    // The owner's examples: Shoulder Press never opens on Bands.
    final press = exerciseCatalog.byKey['move:shoulder press']!;
    expect(rackDefault(press, MyGear.none.lit('paladin')).mods['equip'], 'Barbell');
    expect(rackDefault(press, MyGear.none.lit('bruiser')).mods['equip'], 'Dumbbell');
    // A made-up variant is never the default.
    final made = madeUpVariant(press, {'equip': 'Bands', 'side': 'One Arm', 'position': 'Seated'});
    expect(rackDefault(press.only([made, ...press.variants]), MyGear.none.lit('bruiser')).made, isFalse);
  });

  test('the class default table of the 30 most common cards', () {
    final top = [...exerciseCatalog.groups]..sort((a, b) => a.rank != b.rank ? a.rank - b.rank : a.name.compareTo(b.name));
    final out = StringBuffer()
      ..writeln('| # | Card | Scrapper | Bruiser | Paladin | Cablemancer |')
      ..writeln('|---|---|---|---|---|---|');
    for (final (i, g) in top.take(30).indexed) {
      final cells = [
        for (final c in classes)
          () {
            final lit = MyGear.none.lit(c);
            final d = rackDefault(g, lit);
            // A star: no tool of the card is lit; the card opens on its first tool.
            return lit.contains(chalkToolOf(d)) ? d.name : '${d.name} *';
          }(),
      ];
      out.writeln('| ${i + 1} | ${g.name} | ${cells.join(' | ')} |');
    }
    expect(out.toString().split('\n').length, greaterThan(30));
    final file = Platform.environment['DEFAULTS_TABLE'];
    if (file != null) File(file).writeAsStringSync(out.toString());
  });
}
