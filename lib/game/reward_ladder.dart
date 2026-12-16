// The Reward ladder (D551, D553, D554): one fixed list of rungs, the same for
// every player. Each rung is a level and what it opens: an area, a title, a
// mark colour or an item slot. Pure game code: no UI, no text. Titles, mark
// colours and areas read it.

/// One rung: the level and what it opens. A rung may open several things.
class Rung {
  const Rung(this.level, {this.areaId, this.titleNo, this.inkId, this.itemSlot});

  final int level;

  /// The area that opens (an id of `areas`).
  final String? areaId;

  /// The title that starts here: 1-based, `title.<n>` in the text files.
  final int? titleNo;

  /// The mark colour that opens (an id of the ink list).
  final String? inkId;

  /// The item slot (1-4) that opens. It shows only when its art exists.
  final int? itemSlot;
}

/// Sorted by level, one rung for each level.
const rewardLadder = <Rung>[
  Rung(1, areaId: 'riptide', titleNo: 1, inkId: 'natural'),
  Rung(3, titleNo: 2),
  Rung(6, titleNo: 3, inkId: 'sky'),
  Rung(8, areaId: 'gainsgard'),
  Rung(10, titleNo: 4, inkId: 'orange'),
  Rung(13, areaId: 'rustbelt'),
  Rung(15, titleNo: 5, inkId: 'violet'),
  Rung(18, areaId: 'arcade'),
  Rung(20, titleNo: 6, inkId: 'pink'),
  Rung(23, itemSlot: 1),
  Rung(25, titleNo: 7),
  Rung(28, areaId: 'frostbite'),
  Rung(30, titleNo: 8),
  Rung(33, itemSlot: 2),
  Rung(37, itemSlot: 3),
  Rung(40, titleNo: 9),
  Rung(45, itemSlot: 4),
  Rung(50, titleNo: 10),
];

/// True when the art of an item slot exists. No item art exists yet (it joins
/// with the 3D remodel), so by default nothing is there.
typedef ItemArt = bool Function(int slot);

bool _noItemArt(int slot) => false;

/// Whether a rung shows to the lifter: an item rung only when its art exists.
bool itemRungShows(Rung rung, {ItemArt artExists = _noItemArt}) {
  final slot = rung.itemSlot;
  return slot == null || artExists(slot);
}

/// What is open for a Highest level.
class Opened {
  const Opened({required this.areas, required this.inks, required this.titleNo, required this.items});

  /// Area ids, in ladder order.
  final List<String> areas;

  /// Mark colour ids, in ladder order.
  final List<String> inks;

  /// The title of the Highest level (1-based).
  final int titleNo;

  /// Item slots that are open and have art.
  final List<int> items;
}

/// What is open at [highest] (a level above 50 opens the same as 50).
Opened openAt(int highest, {ItemArt artExists = _noItemArt}) {
  final areas = <String>[], inks = <String>[], items = <int>[];
  var titleNo = 1;
  for (final r in rewardLadder) {
    if (r.level > highest) break;
    if (r.areaId != null) areas.add(r.areaId!);
    if (r.inkId != null) inks.add(r.inkId!);
    if (r.titleNo != null) titleNo = r.titleNo!;
    if (r.itemSlot != null && itemRungShows(r, artExists: artExists)) items.add(r.itemSlot!);
  }
  return Opened(areas: areas, inks: inks, titleNo: titleNo, items: items);
}

/// The rungs that newly opened when the Highest level went from [before] to
/// [after]. Empty when it did not rise. Hidden item rungs are left out.
List<Rung> rungsBetween(int before, int after, {ItemArt artExists = _noItemArt}) => [
      for (final r in rewardLadder)
        if (r.level > before && r.level <= after && itemRungShows(r, artExists: artExists)) r,
    ];

/// The first shown rung above [highest]; null at the top of the ladder.
Rung? nextRung(int highest, {ItemArt artExists = _noItemArt}) {
  for (final r in rewardLadder) {
    if (r.level > highest && itemRungShows(r, artExists: artExists)) return r;
  }
  return null;
}

/// The title number (1-based) of the highest title rung at or under [level].
int titleNoAt(int level) => openAt(level).titleNo;

/// A level where a new title starts.
bool isTitleRung(int level) => rewardLadder.any((r) => r.level == level && r.titleNo != null);

/// The mark colour that opens exactly at [level] (not the natural one), else null.
String? inkOpensAt(int level) {
  for (final r in rewardLadder) {
    if (r.level == level && level > 1 && r.inkId != null) return r.inkId;
  }
  return null;
}

/// The level that opens the mark colour [id]; null for an unknown id.
int? inkOpenLevel(String id) {
  for (final r in rewardLadder) {
    if (r.inkId == id) return r.level;
  }
  return null;
}

/// The level that opens area [id]; null for an unknown id.
int? areaOpenLevel(String id) {
  for (final r in rewardLadder) {
    if (r.areaId == id) return r.level;
  }
  return null;
}
