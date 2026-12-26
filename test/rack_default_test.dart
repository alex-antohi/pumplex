// The usual tool (R1 of the variation fixes, docs/variation-fixes-plan.md):
// each card has one normal variant per tool and a tool rank; a card opens on
// the normal variant of its first ranked tool.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/chalk.dart';
import 'package:gym_app/game/exercises.dart';

void main() {
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));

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

  test('a card opens on the normal variant of its first ranked tool, never on a made-up one', () {
    for (final g in exerciseCatalog.groups) {
      final d = rackDefault(g);
      expect(d.normal, isTrue, reason: g.key);
      expect(d.toolRank, 0, reason: g.key);
    }
    // The owner's example: Shoulder Press never opens on Bands.
    final press = exerciseCatalog.byKey['move:shoulder press']!;
    expect(rackDefault(press).mods['equip'], 'Barbell');
    final made = madeUpVariant(press, {'equip': 'Bands', 'side': 'One Arm', 'position': 'Seated'});
    expect(rackDefault(press.only([made, ...press.variants])).made, isFalse);
  });
}
