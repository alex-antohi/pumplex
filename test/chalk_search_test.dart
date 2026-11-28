// CHALK search contract: a filter points to the card; the card keeps ALL its
// variations (matching first). Move words come from the card's base name.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/game/chalk.dart';
import 'package:gym_app/game/exercises.dart';

void main() {
  late ExerciseCatalog catalog;
  late ChalkIndex index;
  setUpAll(() {
    catalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync());
    index = ChalkIndex(catalog);
  });

  ExerciseGroup card(List<ExerciseGroup> l, String name) => l.firstWhere((g) => g.name == name);

  test('ARMS + BARBELL keeps every Bench Press variation, matching first', () {
    final line = {'body.arms', 'tool.barbell'};
    final cards = index.search(line);
    final full = catalog.groups.firstWhere((g) => g.name == 'Bench Press');
    final bench = card(cards, 'Bench Press');
    expect(bench.variants.length, full.variants.length);
    expect(bench.variants.length, card(index.search({'move.bench'}), 'Bench Press').variants.length);
    final match = [for (final e in bench.variants) index.words[e.id]!.containsAll(line)];
    expect(match.first, isTrue);
    expect(!match.contains(false) || !match.sublist(match.indexOf(false)).contains(true), isTrue);
  });

  test('lit gear sorts first inside the matching part', () {
    final cards = index.search({'move.bench'}, lit: ['dumbbell']);
    final v = card(cards, 'Bench Press').variants;
    expect(chalkToolOf(v.first), 'dumbbell');
  });

  test('count is the rows of results, and 0 when no card matches', () {
    for (final line in [<String>{}, {'move.curl'}, {'body.arms', 'tool.barbell'}]) {
      expect(index.count(line), index.results(line).length);
    }
    expect(index.count({'tool.kettlebell', 'move.pulldown'}), 0);
  });

  test('a card has one move word, except by design', () {
    const ok = {'Bench Press', 'Wrist Curl', 'Push-Up to Side Plank'};
    for (final g in catalog.groups) {
      final moves = {for (final e in g.variants) ...index.words[e.id]!.where((w) => w.startsWith('move.'))};
      if (!ok.contains(g.name)) expect(moves.length, lessThanOrEqualTo(1), reason: '${g.name}: $moves');
    }
  });

  test('Reverse Fly is FLY only; real finds stay', () {
    bool under(String word, String name) => index.search({word}).any((g) => g.name == name);
    expect(under('move.raise', 'Reverse Fly'), isFalse);
    expect(under('move.fly', 'Reverse Fly'), isTrue);
    expect(under('move.curl', 'Leg Curl'), isTrue);
    expect(under('move.raise', 'Calf Raise'), isTrue);
    expect(under('move.press', 'Calf Raise'), isFalse);
    expect(under('move.extension', 'Skullcrusher'), isTrue);
    expect(under('move.pullup', 'Pull-Up'), isTrue);
  });
}
