// CHALK, the exercise search (D72, docs/moodboard/chalk/HANDOFF.md). The
// lifter never types: they tap word tiles, and each word narrows the list.
// CHALK searches ALL exercises: it ignores the class and the filters.
//
// The words come in rows: PATTERN, MOVE, TOOL, BODY. ANGLE and GRIP are
// variations, picked on the exercise card's chips (D55, D57), not here. A
// word is `<row>.<id>` (for example `tool.dumbbell`); its label is the translation
// key `chalk.<row>.<id>`. An exercise has a word when it matches it.
// The one rule, for the tiles, the count, the cards and the results list:
// an EXERCISE matches when it has every word of the chalk line (one word
// per row); a card matches when some exercise of it matches, and the
// results list shows each matching exercise (not only the card's first).

import 'exercises.dart';

/// The rows of the CHALK sheet, top to bottom.
const chalkRows = ['pattern', 'move', 'tool', 'body'];

/// One word tile: its row, its id and its English label (the fallback of
/// the translation key `chalk.<row>.<id>`).
class ChalkWord {
  const ChalkWord(this.row, this.id, this.label);

  final String row, id, label;

  /// `<row>.<id>`, as kept in the chalk line.
  String get key => '$row.$id';
}

/// The movement patterns (D69) as words: several patterns can share one.
/// Fly goes with push; rear delt and shrug go with pull. The other isolation
/// patterns (biceps, triceps, forearms, raise, calves, hamcurl, abductor,
/// adductor) get no PATTERN word, so the row stays short: a MOVE word
/// (curl, extension, raise, ...) or the BODY word finds them.
const chalkPatternWords = <String, List<String>>{
  'push': ['hpush', 'vpush', 'fly'],
  'pull': ['hpull', 'vpull', 'rear', 'shrug'],
  'squat': ['squat'],
  'hinge': ['hinge'],
  'single': ['single'],
  'core': ['flex', 'antiext', 'rotation'],
  'jump': ['plyo', 'power'],
  'carry': ['carry'],
  'cardio': ['cardio'],
};

/// The moves, found in the exercise's name (English, from the database).
/// Leg Curl is CURL + LEGS and Calf Raise is RAISE + LEGS (no tile of their
/// own). ROW is the strength row only: the Rowing Machine is CARDIO.
final chalkMoveWords = <String, RegExp>{
  'press': RegExp(r'\bpress', caseSensitive: false),
  'fly': RegExp(r'\bfly|\bflye', caseSensitive: false),
  'pullover': RegExp(r'pullover', caseSensitive: false),
  'curl': RegExp(r'\bcurl', caseSensitive: false),
  'wristcurl': RegExp(r'wrist curl', caseSensitive: false),
  'raise': RegExp(r'\braise', caseSensitive: false),
  'row': RegExp(r'\brow\b|\brows\b', caseSensitive: false),
  'squat': RegExp(r'\bsquat', caseSensitive: false),
  'lunge': RegExp(r'\blunge', caseSensitive: false),
  'deadlift': RegExp(r'deadlift', caseSensitive: false),
  'hipthrust': RegExp(r'hip thrust', caseSensitive: false),
  'bridge': RegExp(r'\bbridge', caseSensitive: false),
  'pullup': RegExp(r'pull-?up|chin-?up', caseSensitive: false),
  'pushup': RegExp(r'push-?up', caseSensitive: false),
  // A support hold is the top of a dip (D90 step 3 part B).
  'dip': RegExp(r'\bdips?\b|support hold', caseSensitive: false),
  // A skullcrusher is a lying triceps extension.
  'extension': RegExp(r'extension|skull ?crusher', caseSensitive: false),
  'pushdown': RegExp(r'push-?down', caseSensitive: false),
  'kickback': RegExp(r'kickback', caseSensitive: false),
  'pulldown': RegExp(r'pulldown|pull-down', caseSensitive: false),
  'crunch': RegExp(r'crunch', caseSensitive: false),
  'plank': RegExp(r'plank', caseSensitive: false),
  'shrug': RegExp(r'shrug', caseSensitive: false),
};

/// The tools: the equipment modifier, else the database equipment. Since
/// D90 step 2 the two balls are one tool (equipment `ball`, modifier Ball)
/// and Rings/TRX is a tool (equipment `rings`, modifier Rings). The old
/// ball values stay here, so nothing older loses its tool.
const chalkToolOfEquipment = {
  'body only': 'bodyweight',
  'dumbbell': 'dumbbell',
  'barbell': 'barbell',
  'cable': 'cable',
  'machine': 'machine',
  'kettlebells': 'kettlebell',
  'bands': 'bands',
  'e-z curl bar': 'ezbar',
  'ball': 'ball',
  'exercise ball': 'ball',
  'medicine ball': 'ball',
  'rings': 'rings',
};
const chalkToolOfMod = {
  'Bodyweight': 'bodyweight',
  'Dumbbell': 'dumbbell',
  'Barbell': 'barbell',
  'Cable': 'cable',
  'Machine': 'machine',
  'Smith Machine': 'smith',
  'Kettlebell': 'kettlebell',
  'Bands': 'bands',
  'EZ Bar': 'ezbar',
  'Ball': 'ball',
  'Exercise Ball': 'ball',
  'Medicine Ball': 'ball',
  'Rings': 'rings',
};

/// A towel is a second tool on top of Bodyweight (Towel Row, Towel Hang).
/// Since D90 step 2 it is a word only, not a gear-rack slot
/// ([chalkRackTools]): CHALK and FORGE still know it.
final chalkTowel = RegExp(r'\btowel', caseSensitive: false);

/// Every word tile, row by row, in the order the sheet shows them.
const chalkWords = <ChalkWord>[
  ChalkWord('pattern', 'push', 'Push'),
  ChalkWord('pattern', 'pull', 'Pull'),
  ChalkWord('pattern', 'squat', 'Squat'),
  ChalkWord('pattern', 'hinge', 'Hinge'),
  ChalkWord('pattern', 'single', 'Single leg'),
  ChalkWord('pattern', 'core', 'Core'),
  ChalkWord('pattern', 'jump', 'Jump'),
  ChalkWord('pattern', 'carry', 'Carry'),
  ChalkWord('pattern', 'cardio', 'Cardio'),
  ChalkWord('move', 'press', 'Press'),
  ChalkWord('move', 'bench', 'Bench'),
  ChalkWord('move', 'fly', 'Fly'),
  ChalkWord('move', 'pullover', 'Pullover'),
  ChalkWord('move', 'curl', 'Curl'),
  ChalkWord('move', 'wristcurl', 'Wrist curl'),
  ChalkWord('move', 'raise', 'Raise'),
  ChalkWord('move', 'row', 'Row'),
  ChalkWord('move', 'squat', 'Squat'),
  ChalkWord('move', 'lunge', 'Lunge'),
  ChalkWord('move', 'deadlift', 'Deadlift'),
  ChalkWord('move', 'hipthrust', 'Hip thrust'),
  ChalkWord('move', 'bridge', 'Bridge'),
  ChalkWord('move', 'pullup', 'Pull-up'),
  ChalkWord('move', 'pushup', 'Push-up'),
  ChalkWord('move', 'dip', 'Dip'),
  ChalkWord('move', 'extension', 'Extension'),
  ChalkWord('move', 'pushdown', 'Pushdown'),
  ChalkWord('move', 'kickback', 'Kickback'),
  ChalkWord('move', 'pulldown', 'Pulldown'),
  ChalkWord('move', 'crunch', 'Crunch'),
  ChalkWord('move', 'plank', 'Plank'),
  ChalkWord('move', 'shrug', 'Shrug'),
  ChalkWord('tool', 'dumbbell', 'Dumbbell'),
  ChalkWord('tool', 'barbell', 'Barbell'),
  ChalkWord('tool', 'kettlebell', 'Kettlebell'),
  ChalkWord('tool', 'cable', 'Cable'),
  ChalkWord('tool', 'machine', 'Machine'),
  ChalkWord('tool', 'smith', 'Smith machine'),
  ChalkWord('tool', 'ezbar', 'EZ bar'),
  ChalkWord('tool', 'bands', 'Bands'),
  ChalkWord('tool', 'ball', 'Ball'),
  ChalkWord('tool', 'rings', 'Rings / TRX'),
  ChalkWord('tool', 'towel', 'Towel'),
  ChalkWord('tool', 'bodyweight', 'Bodyweight'),
  ChalkWord('body', 'chest', 'Chest'),
  ChalkWord('body', 'back', 'Back'),
  ChalkWord('body', 'shoulders', 'Shoulders'),
  ChalkWord('body', 'arms', 'Arms'),
  ChalkWord('body', 'legs', 'Legs'),
  ChalkWord('body', 'core', 'Core'),
];

ChalkWord? chalkWordByKey(String key) => chalkWords.where((w) => w.key == key).firstOrNull;

/// The gear rack (D87, D90 step 2): one slot per tool, 11 slots. The towel
/// is a TOOL word but not a slot.
final chalkRackTools = [for (final w in chalkWords) if (w.row == 'tool' && w.id != 'towel') w];

/// The gear each class lights (D50, the lit rule of D89; D90 step 2), as
/// TOOL word ids, the class's tools first. Bodyweight is lit for every class.
/// Trap Bar and Landmine lifts are barbell lifts, so they are Plate Paladin
/// gear. The lifter's own adds and removes change it ([MyGear]).
const classGear = <String, List<String>>{
  'scrapper': ['bodyweight', 'rings'],
  'bruiser': ['dumbbell', 'kettlebell', 'bands', 'ball', 'bodyweight'],
  'paladin': ['barbell', 'ezbar', 'dumbbell', 'kettlebell', 'bodyweight'],
  'cablemancer': ['machine', 'cable', 'smith', 'bodyweight'],
};

/// The first 5 move words of OR SAY THE MOVE per class (D89), then "+n".
const classMoves = <String, List<String>>{
  'scrapper': ['pushup', 'pullup', 'dip', 'squat', 'lunge'],
  'bruiser': ['press', 'curl', 'row', 'lunge', 'raise'],
  'paladin': ['bench', 'squat', 'deadlift', 'row', 'press'],
  'cablemancer': ['pulldown', 'row', 'pushdown', 'fly', 'crunch'],
};

/// "My gear" (D89): the lifter's own changes to the class gear, as TOOL
/// word ids. Saved in the store and in the backup; an old save has none.
class MyGear {
  const MyGear({this.added = const {}, this.removed = const {}});

  static const none = MyGear();

  /// Tools the lifter lit on top of the class gear, and class tools they put out.
  final Set<String> added, removed;

  /// The lit rule (D89): the class gear (D50, Bodyweight always), plus the
  /// lifter's adds, minus their removes. The class's tools first, then the
  /// adds in rack order.
  List<String> lit(String classId) => [
        for (final t in {...?classGear[classId], 'bodyweight'}) if (!removed.contains(t)) t,
        for (final w in chalkRackTools)
          if (added.contains(w.id) && !(classGear[classId]?.contains(w.id) ?? false) && w.id != 'bodyweight') w.id,
      ];

  /// A long-press on [tool] in the rack: a lit tool goes out, a dim one is lit.
  MyGear toggle(String classId, String tool) {
    final own = {...?classGear[classId], 'bodyweight'}.contains(tool);
    final on = lit(classId).contains(tool);
    return MyGear(
      added: own || on ? ({...added}..remove(tool)) : {...added, tool},
      removed: own && on ? {...removed, tool} : ({...removed}..remove(tool)),
    );
  }

  Map<String, Object?> toJson() => {'added': added.toList(), 'removed': removed.toList()};

  /// Tolerant: anything broken is no change.
  factory MyGear.fromJson(Object? j) {
    Set<String> ids(Object? v) => {if (v is List) for (final t in v) if (t is String) t};
    return j is Map ? MyGear(added: ids(j['added']), removed: ids(j['removed'])) : none;
  }
}

/// The rack order (D201): the class tools first (D89: the class gear and
/// Bodyweight), then the other tools in rack order. It depends on the class
/// only, never on the lit state, so a tap on a tool does not move the tools.
List<ChalkWord> rackOrder(String classId) {
  final own = {...?classGear[classId], 'bodyweight'}.toList(); // a set: no tool twice
  return [
    for (final id in own) ...chalkRackTools.where((w) => w.id == id),
    for (final w in chalkRackTools) if (!own.contains(w.id)) w,
  ];
}

/// The TOOL word id of exercise [e] (not the towel, a second tool), or null.
String? chalkToolOf(CatalogExercise e) {
  // No equipment in the database (null, or empty) is Bodyweight.
  final equipment = e.equipment.isEmpty ? 'body only' : e.equipment;
  // Band-assisted moves need a band (P6).
  if (e.mods['load'] == 'Band Assisted') return 'bands';
  return e.mods['equip'] != null ? chalkToolOfMod[e.mods['equip']] : chalkToolOfEquipment[equipment];
}

/// The rack default of card [g] (R1 of the variation fixes): the normal
/// variant of the card's first ranked tool that is [lit], else of its first
/// ranked tool, else its first real variant. Made-up variants never.
CatalogExercise rackDefault(ExerciseGroup g, List<String> lit) {
  final normals = [for (final v in g.variants) if (v.normal && !v.made) v]
    ..sort((a, b) => (a.toolRank ?? 0) - (b.toolRank ?? 0));
  return normals.where((v) => lit.contains(chalkToolOf(v))).firstOrNull ??
      normals.firstOrNull ??
      g.variants.where((v) => !v.made).firstOrNull ??
      g.variants.first;
}

/// The variations of [card] that have every word of [line].
Iterable<CatalogExercise> _fitting(ExerciseGroup card, Set<String> line, ChalkIndex index) =>
    card.variants.where((e) => index.words[e.id]?.containsAll(line) ?? line.isEmpty);

/// The tools that [card] shows with the words of [line]: the tools of its
/// matching variations, never of a made-up one. The first is the usual tool:
/// they are in the card's tool rank, then in card order.
List<String> cardTools(ExerciseGroup card, Set<String> line, ChalkIndex index) {
  final ranked = [for (final v in card.variants) if (v.normal && !v.made) v]
    ..sort((a, b) => (a.toolRank ?? 0) - (b.toolRank ?? 0));
  final shown = {for (final e in _fitting(card, line, index)) if (!e.made) ?chalkToolOf(e)};
  return [
    ...{
      for (final e in [...ranked, ...card.variants])
        if (shown.contains(chalkToolOf(e))) chalkToolOf(e)!,
    },
  ];
}

/// Which of the [tools] of a card ([cardTools]) the card shows: the one the
/// lifter [picked] on it, else the usual one. Ticket 03 adds the tool memory
/// of the log here.
String? cardTool(List<String> tools, String? picked) => tools.contains(picked) ? picked : tools.firstOrNull;

/// What [card] adds with [tool] and the words of [line]: the tool's normal
/// variation when it matches, else its first matching one, in card order.
/// With no [tool], the rack default of the matching ones.
CatalogExercise toolVariation(ExerciseGroup card, String? tool, Set<String> line, ChalkIndex index) {
  final fit = [for (final e in _fitting(card, line, index)) if (!e.made && chalkToolOf(e) == tool) e];
  if (fit.isEmpty) {
    final any = _fitting(card, line, index).toList();
    return rackDefault(any.isEmpty ? card : card.only(any), const []);
  }
  return fit.where((e) => e.normal).firstOrNull ?? fit.first;
}

/// Variation [e] fits the [lit] gear (D89): the class mark, no XP effect.
bool fitsGear(CatalogExercise e, List<String> lit) => lit.contains(chalkToolOf(e));

/// The cards whose move the lifter's art matches (D225, D227): standing, both arms together, with that gear
/// (not seated, incline, preacher, alternating, one-arm, cable, band, machine or kettlebell cards).
// The press is OFF (D226) until the NEW-body press is built (then 'Standing_Military_Press': 'press'). The curl (D227): the barbell
// curl plays 'curl' (a barbell), the dumbbell curl 'curl-db' (two dumbbells): the same arm frames, the app draws the gear.
const lifterMoveCards = <String, String>{'Barbell_Curl': 'curl', 'Dumbbell_Bicep_Curl': 'curl-db'};

/// The move the lifter does on the card of [e] (D225): from [lifterMoveCards], else null.
String? lifterMoveOf(CatalogExercise e) => lifterMoveCards[e.id];

/// The focus chips of ADD EXERCISE (tool on the card, part 1): each part and
/// its muscles, in the order of the rows. Their words are `focus.<id>`.
const chalkFocus = <String, List<String>>{
  'upper': ['chest', 'back', 'shoulders', 'biceps', 'triceps', 'forearms'],
  'lower': ['quads', 'hamstrings', 'glutes', 'calves', 'innerthigh', 'outerthigh'],
  'core': [],
  'full': ['jump', 'carry', 'cardio'],
};

/// The label of each focus chip (the fallback of `chalk.focus.<id>`).
const chalkFocusWords = <String, ChalkWord>{
  'upper': ChalkWord('focus', 'upper', 'Upper'),
  'lower': ChalkWord('focus', 'lower', 'Lower'),
  'core': ChalkWord('focus', 'core', 'Core'),
  'full': ChalkWord('focus', 'full', 'Full body'),
  'chest': ChalkWord('focus', 'chest', 'Chest'),
  'back': ChalkWord('focus', 'back', 'Back'),
  'shoulders': ChalkWord('focus', 'shoulders', 'Shoulders'),
  'biceps': ChalkWord('focus', 'biceps', 'Biceps'),
  'triceps': ChalkWord('focus', 'triceps', 'Triceps'),
  'forearms': ChalkWord('focus', 'forearms', 'Forearms'),
  'quads': ChalkWord('focus', 'quads', 'Quads'),
  'hamstrings': ChalkWord('focus', 'hamstrings', 'Hamstrings'),
  'glutes': ChalkWord('focus', 'glutes', 'Glutes'),
  'calves': ChalkWord('focus', 'calves', 'Calves'),
  'innerthigh': ChalkWord('focus', 'innerthigh', 'Inner thigh'),
  'outerthigh': ChalkWord('focus', 'outerthigh', 'Outer thigh'),
  'jump': ChalkWord('focus', 'jump', 'Jump'),
  'carry': ChalkWord('focus', 'carry', 'Carry'),
  'cardio': ChalkWord('focus', 'cardio', 'Cardio'),
};

/// The focus chip of a database muscle: CORE is a part with no muscle chips.
const _focusOfMuscle = {
  'chest': 'chest',
  'lats': 'back',
  'middle back': 'back',
  'lower back': 'back',
  'traps': 'back',
  'shoulders': 'shoulders',
  'biceps': 'biceps',
  'triceps': 'triceps',
  'forearms': 'forearms',
  'quadriceps': 'quads',
  'hamstrings': 'hamstrings',
  'glutes': 'glutes',
  'calves': 'calves',
  'adductors': 'innerthigh',
  'abductors': 'outerthigh',
  'abdominals': 'core',
};

/// An exercise with one of these patterns is in FULL BODY only.
const _focusOfPattern = {'plyo': 'jump', 'power': 'jump', 'carry': 'carry', 'cardio': 'cardio'};

/// The focus words of [e]: its part, and its muscle when the part has muscles.
List<String> _focusOf(CatalogExercise e) {
  final whole = _focusOfPattern[e.pattern];
  final chip = whole ?? _focusOfMuscle[e.muscle];
  if (chip == null) return const [];
  final part = chalkFocus.containsKey(chip) ? chip : chalkFocus.keys.firstWhere((p) => chalkFocus[p]!.contains(chip));
  return ['focus.$part', if (chip != part) 'focus.$chip'];
}

/// [line] with its focus words as the old BODY and PATTERN words, which FORGE
/// reads. UPPER and FULL BODY alone have no old word.
Set<String> chalkOldWords(Iterable<String> line) {
  final out = <String>{};
  for (final k in line) {
    if (!k.startsWith('focus.')) {
      out.add(k);
      continue;
    }
    final id = k.substring(6);
    if (chalkFocus['upper']!.contains(id)) {
      out.add(chalkWordByKey('body.$id') != null ? k.replaceFirst('focus', 'body') : 'body.arms');
    } else if (id == 'lower' || chalkFocus['lower']!.contains(id)) {
      out.add('body.legs');
    } else if (chalkFocus['full']!.contains(id)) {
      out.add('pattern.$id');
    } else if (id == 'core') {
      out.add('body.core');
    }
  }
  return out;
}

/// The words of exercise [e].
Set<String> _wordsOf(CatalogExercise e) {
  final w = <String>{};
  for (final MapEntry(:key, :value) in chalkPatternWords.entries) {
    if (value.contains(e.pattern)) w.add('pattern.$key');
  }
  // The move words come from the card's base name (Reverse Fly is FLY, not
  // RAISE because one variation's database name says "raise"); a card whose
  // base name has no move word falls back to the exercise's own name.
  final text = chalkMoveWords.values.any((r) => r.hasMatch(e.base)) ? e.base : e.name;
  for (final MapEntry(:key, :value) in chalkMoveWords.entries) {
    if (value.hasMatch(text)) w.add('move.$key');
  }
  // BENCH is the Bench Press move (D89), by its move, not its name.
  if (e.base.toLowerCase() == 'bench press') w.add('move.bench');
  final tool = chalkToolOf(e);
  if (tool != null) w.add('tool.$tool');
  if (e.mods['setup'] == 'Towel' || chalkTowel.hasMatch(e.name)) w.add('tool.towel');
  for (final b in bodyParts) {
    if (b.muscles.contains(e.muscle)) w.add('body.${b.id}');
  }
  return w..addAll(_focusOf(e));
}

/// The words of every exercise of [catalog], worked out once.
class ChalkIndex {
  ChalkIndex(this.catalog)
      : words = {
          for (final g in catalog.groups)
            for (final e in g.variants) e.id: _wordsOf(e),
        };

  final ExerciseCatalog catalog;
  final Map<String, Set<String>> words;

  static ChalkIndex? _last;

  /// The index of [catalog] (made again only when the list changes).
  static ChalkIndex of(ExerciseCatalog catalog) =>
      identical(_last?.catalog, catalog) ? _last! : (_last = ChalkIndex(catalog));

  bool _has(CatalogExercise e, Iterable<String> line) => (words[e.id] ?? const {}).containsAll(line);

  /// The cards with an exercise that has every word of [line], each with ALL
  /// its variations (the filter points to the exercise; the lifter picks the
  /// variation). Inside a card: the rack default first when it matches, else
  /// the matching normal variant of the first ranked lit tool (R1 of the
  /// variation fixes), then the variations that match and use lit gear,
  /// then the matching ones, then the rest, each part in card order.
  /// With [lit] gear (D89): the cards whose matching variations use it first,
  /// by gear (the first lit tool they use, in [lit] order; no divider), then
  /// the rest. Then the most common first (D67), then by name.
  List<ExerciseGroup> search(Iterable<String> line, {List<String> lit = const []}) {
    int gear(CatalogExercise e) {
      final i = lit.indexOf(chalkToolOf(e) ?? '');
      return i < 0 ? lit.length : i;
    }

    final out = <(ExerciseGroup, int)>[];
    for (final g in catalog.groups) {
      final keep = [for (final e in g.variants) if (_has(e, line)) e];
      if (keep.isEmpty) continue;
      final mine = [for (final e in keep) if (gear(e) < lit.length) e];
      final home = rackDefault(g, lit);
      final normals = [for (final e in keep) if (e.normal) e]..sort((a, b) => (a.toolRank ?? 0) - (b.toolRank ?? 0));
      final head = keep.contains(home)
          ? home
          : normals.where((e) => gear(e) < lit.length).firstOrNull ?? (mine.isEmpty ? normals.firstOrNull : null);
      out.add((
        g.only([
          ?head,
          for (final e in mine) if (e != head) e,
          for (final e in keep) if (gear(e) == lit.length && e != head) e,
          for (final e in g.variants) if (!keep.contains(e)) e,
        ]),
        mine.isEmpty ? lit.length : mine.map(gear).reduce((a, b) => a < b ? a : b),
      ));
    }
    out.sort((a, b) {
      if (a.$2 != b.$2) return a.$2 - b.$2;
      final (x, y) = (a.$1, b.$1);
      return x.rank != y.rank ? x.rank - y.rank : x.name.compareTo(y.name);
    });
    return [for (final (g, _) in out) g];
  }

  /// The CHALK results list: one row per exercise that has every word of
  /// [line], card by card in [search] order. A card can give several rows
  /// (PUSH + FLY: Cable Fly, Dumbbell Fly, ...): the list never hides a
  /// match behind the card's first exercise. Each row keeps its card, with
  /// the matching exercises only, as the carousel shows it.
  List<ChalkResult> results(Iterable<String> line, {List<String> lit = const []}) => [
        for (final g in search(line, lit: lit))
          for (final e in g.variants) ChalkResult(g, e),
      ];

  /// How many exercises the screen shows for [line]: all the variations of
  /// the matching cards (the rows of [results]). 0 only when no card matches.
  int count(Iterable<String> line) =>
      catalog.groups.fold(0, (n, g) => g.variants.any((e) => _has(e, line)) ? n + g.variants.length : n);
}

/// One CHALK result row: an [exercise] with every picked word, and its
/// [card] (the card's matching exercises, as the carousel shows it).
class ChalkResult {
  const ChalkResult(this.card, this.exercise);

  final ExerciseGroup card;
  final CatalogExercise exercise;
}

/// The chalk line with [word] put in: it takes the place of the word of its
/// row, or comes out when it is there already.
Set<String> chalkToggle(Set<String> line, ChalkWord word) {
  if (line.contains(word.key)) return {...line}..remove(word.key);
  return {for (final k in line) if (!k.startsWith('${word.row}.')) k, word.key};
}
