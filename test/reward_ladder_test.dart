// Reward ladder (D551, D553, D554): one pure module says what each level opens.

import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/reward_ladder.dart';

void main() {
  test('the ladder data', () {
    expect([for (final r in rewardLadder) if (r.areaId != null) (r.areaId, r.level)],
        [('riptide', 1), ('gainsgard', 8), ('rustbelt', 13), ('arcade', 18), ('frostbite', 28)]);
    expect([for (final r in rewardLadder) if (r.titleNo != null) r.level], [1, 3, 6, 10, 15, 20, 25, 30, 40, 50]);
    expect([for (final r in rewardLadder) if (r.titleNo != null) r.titleNo], [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]);
    expect([for (final r in rewardLadder) if (r.inkId != null && r.level > 1) (r.inkId, r.level)],
        [('sky', 6), ('orange', 10), ('violet', 15), ('pink', 20)]);
    expect([for (final r in rewardLadder) if (r.itemSlot != null) (r.itemSlot, r.level)],
        [(1, 23), (2, 33), (3, 37), (4, 45)]);
    // Rungs are sorted by level, one rung for each level.
    final levels = [for (final r in rewardLadder) r.level];
    expect(levels, [...levels]..sort());
    expect(levels.toSet().length, levels.length);
  });

  test('openAt: what a Highest level has open', () {
    expect(openAt(1).areas, ['riptide']);
    expect(openAt(7).areas, ['riptide']);
    expect(openAt(8).areas, ['riptide', 'gainsgard']);
    expect(openAt(28).areas, ['riptide', 'gainsgard', 'rustbelt', 'arcade', 'frostbite']);
    expect(openAt(1).inks, ['natural']);
    expect(openAt(10).inks, ['natural', 'sky', 'orange']);
    expect(openAt(2).titleNo, 1);
    expect(openAt(3).titleNo, 2);
    expect(openAt(49).titleNo, 9);
    expect(openAt(1).items, isEmpty);
  });

  test('levels above 50 open the same as 50', () {
    final top = openAt(50);
    expect(openAt(99).areas, top.areas);
    expect(openAt(99).inks, top.inks);
    expect(openAt(99).titleNo, 10);
    expect(rungsBetween(50, 99), isEmpty);
    expect(nextRung(50), isNull);
    expect(nextRung(99), isNull);
  });

  test('items show only when their art exists (none today)', () {
    final item = rewardLadder.firstWhere((r) => r.itemSlot == 1);
    expect(itemRungShows(item), isFalse);
    expect(itemRungShows(item, artExists: (slot) => slot == 1), isTrue);
    expect(itemRungShows(item, artExists: (slot) => slot == 2), isFalse);
    final area = rewardLadder.firstWhere((r) => r.areaId == 'gainsgard');
    expect(itemRungShows(area), isTrue);
    expect(openAt(45, artExists: (_) => true).items, [1, 2, 3, 4]);
    expect(openAt(45).items, isEmpty);
  });

  test('rungsBetween: what newly opened', () {
    expect([for (final r in rungsBetween(1, 8)) r.level], [3, 6, 8]);
    expect(rungsBetween(8, 8), isEmpty);
    expect(rungsBetween(9, 5), isEmpty);
    expect([for (final r in rungsBetween(5, 11)) r.level], [6, 8, 10]);
    // An item rung shows only with art.
    expect([for (final r in rungsBetween(20, 24)) r.level], isEmpty);
    expect([for (final r in rungsBetween(20, 24, artExists: (_) => true)) r.level], [23]);
  });

  test('nextRung: the first rung above a Highest level', () {
    expect(nextRung(1)!.level, 3);
    expect(nextRung(7)!.level, 8);
    expect(nextRung(8)!.level, 10);
    expect(nextRung(22)!.level, 25); // item 23 has no art: not a goal
    expect(nextRung(22, artExists: (_) => true)!.level, 23);
    expect(nextRung(49)!.level, 50);
  });

  test('areaOpenLevel and inkOpenLevel', () {
    expect(areaOpenLevel('riptide'), 1);
    expect(areaOpenLevel('rustbelt'), 13);
    expect(areaOpenLevel('frostbite'), 28);
    expect(areaOpenLevel('nowhere'), isNull);
    expect(inkOpenLevel('violet'), 15);
    expect(inkOpenLevel('nope'), isNull);
  });

  test('the title and mark colour lookups', () {
    expect(titleNoAt(1), 1);
    expect(titleNoAt(2), 1);
    expect(titleNoAt(50), 10);
    expect(titleNoAt(200), 10);
    expect(isTitleRung(10), isTrue);
    expect(isTitleRung(11), isFalse);
    expect(inkOpensAt(6), 'sky');
    expect(inkOpensAt(1), isNull);
    expect(inkOpensAt(7), isNull);
  });
}
