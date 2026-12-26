// TODAY IS NEVER EMPTY: the training plan and its day builder.
//
// A plan is a cycle of up to 7 days (push, pull, legs and so on). Each
// day has a kind: an ordered list of movement patterns ([dayPatterns]).
// [buildFromPatterns] fills a list of moves: for each pattern, the most
// common move (lowest rank) that fits the gear, one variant per move.
// The app builds no plan: the lifter makes every day (owner, 26 Dec 2026).
// The store (lib/store.dart) keeps the plan (`plan_v1`) and the day each
// workout started from. Pure code: no store,
// no UI.

import 'exercises.dart';

/// The day kinds, in the order the setup shows them.
const dayKinds = ['full', 'fullA', 'fullB', 'push', 'pull', 'legs', 'upper', 'lower'];

/// The pattern priority list of each day kind. A pattern that comes twice
/// gives a second move of that pattern. The last patterns are fallbacks:
/// they fill the day when the gear has no move for an earlier one.
const dayPatterns = <String, List<String>>{
  'full': [
    'squat', 'hpush', 'hpull', 'hinge', 'vpush', 'vpull', 'single', 'antiext', //
    'biceps', 'triceps', 'calves', 'flex', 'rear', 'raise', 'plyo', 'rotation', 'carry',
  ],
  'fullA': [
    'squat', 'hpush', 'hpull', 'antiext', 'single', 'triceps', 'biceps', 'calves', //
    'raise', 'flex', 'plyo', 'hinge', 'vpush', 'vpull',
  ],
  'fullB': [
    'hinge', 'vpull', 'flex', 'vpush', 'single', 'rear', 'hamcurl', 'raise', //
    'hpush', 'hpull', 'squat', 'biceps', 'triceps', 'rotation', 'plyo',
  ],
  'push': [
    'hpush', 'vpush', 'triceps', 'raise', 'fly', 'triceps', 'hpush', 'antiext', //
    'vpush', 'flex', 'plyo',
  ],
  'pull': [
    'hpull', 'vpull', 'biceps', 'rear', 'hpull', 'biceps', 'shrug', 'forearms', //
    'vpull', 'flex', 'rotation', 'carry', 'hinge',
  ],
  'legs': [
    'squat', 'hinge', 'single', 'calves', 'hamcurl', 'flex', 'squat', 'hinge', //
    'abductor', 'adductor', 'plyo', 'single', 'antiext',
  ],
  'upper': [
    'hpush', 'hpull', 'vpush', 'vpull', 'biceps', 'triceps', 'raise', 'rear', //
    'fly', 'antiext', 'flex', 'hpush', 'hpull',
  ],
  'lower': [
    'squat', 'hinge', 'single', 'antiext', 'calves', 'hamcurl', 'flex', 'abductor', //
    'hinge', 'squat', 'plyo', 'adductor', 'rotation',
  ],
};

/// The moves of a day by difficulty index 0 Sofa .. 5 Nightmare (D33).
const daySizes = [3, 3, 4, 5, 6, 8];

int daySize(int difficulty) => daySizes[difficulty.clamp(0, daySizes.length - 1)];

/// A plan day has at most this many exercises.
const maxDayMoves = 12;

/// The moves (cards) that [buildFromPatterns] may pick: the list's real moves, not
/// forged ones (`custom_`) and not made-up variants. Most common first.
List<ExerciseGroup> _pool(ExerciseCatalog cat) {
  final out = [
    for (final g in cat.groups)
      if (g.variants.any((v) => !v.made && !v.id.startsWith('custom_'))) g,
  ];
  out.sort((a, b) => a.rank != b.rank ? a.rank - b.rank : a.key.compareTo(b.key));
  return out;
}

/// The variant of move [g] to put in a day (like the starter Today, D98):
/// the rack default (the normal of the first ranked tool that fits the
/// gear, as CHALK shows it; docs/variation-fixes-plan.md R1) when it is not
/// HARD for the mode; else one that fits the gear, with the lowest score,
/// not HARD when one exists. Null when no variant fits.
CatalogExercise? dayVariant(ExerciseGroup g, {required int difficulty, required bool Function(CatalogExercise) fits}) {
  final fit = [
    for (final v in g.variants)
      // The ab wheel is a tool of its own, not bodyweight: the builder skips it (P6).
      if (!v.made && !v.id.startsWith('custom_') && v.mods['type'] != 'Ab Wheel' && fits(v)) v,
  ];
  if (fit.isEmpty) return null;
  final normals = [for (final v in fit) if (v.normal) v]..sort((a, b) => (a.toolRank ?? 0) - (b.toolRank ?? 0));
  final home = normals.firstOrNull;
  if (home != null && !isHardFor(home, difficulty)) return home;
  final order = {for (final (i, v) in fit.indexed) v.id: i};
  fit.sort((a, b) {
    final s = (a.score ?? 3) - (b.score ?? 3);
    return s != 0 ? s : order[a.id]! - order[b.id]!;
  });
  return fit.where((v) => !isHardFor(v, difficulty)).firstOrNull ?? fit.first;
}

/// The move of a pattern (D169): the most common move not in [used] whose
/// variant is not HARD for the mode; else the first one at most one step
/// HARD (score <= mode + 2), when it is common (rank <= 60: a niche move
/// that is not HARD does not beat it); else null (the slot is left out). [pattern]
/// null: any pattern. Returns the variant and its move.
(CatalogExercise, ExerciseGroup)? _pick(List<ExerciseGroup> pool, String? pattern, Set<String> used,
    {required int difficulty,
    required bool Function(CatalogExercise) fits}) {
  (CatalogExercise, ExerciseGroup)? soft;
  for (final g in pool) {
    if ((pattern != null && g.pattern != pattern) || used.contains(g.key)) continue;
    final v = dayVariant(g, difficulty: difficulty, fits: fits);
    if (v == null) continue;
    if (!isHardFor(v, difficulty)) return (v, g);
    // A common move one step HARD beats a niche move (rank > 60) that is not HARD.
    if (soft != null && g.rank > 60) break;
    if (soft == null && (v.score ?? 0) <= difficulty.clamp(0, 5) + 2) soft = (v, g);
  }
  return soft;
}

const _coreSet = {'flex', 'antiext', 'rotation'};

/// A day from a pattern list: for each pattern in order, the most common
/// move of that pattern not used yet that fits the gear ([_pick]: not HARD,
/// else one step HARD, else the slot is left out), at most [size] moves.
/// When the list ends short, it runs again (a second move of a pattern)
/// while that still adds moves. [avoid] holds exercise ids or move keys
/// that must not be picked. Never two variants of one move.
List<String> buildFromPatterns(List<String> patterns,
    {required int size,
    required int difficulty,
    required bool Function(CatalogExercise) fits,
    Set<String> avoid = const {},
    ExerciseCatalog? catalog}) {
  final cat = catalog ?? exerciseCatalog;
  final pool = _pool(cat);
  final used = <String>{for (final a in avoid) _keyOf(cat, a)};
  final out = <String>[];
  final pats = <String>[];
  var added = true;
  while (out.length < size && added) {
    added = false;
    for (final p in patterns) {
      if (out.length >= size) break;
      var m = _pick(pool, p, used, difficulty: difficulty, fits: fits);
      // P5: flex and antiext are one core slot: a HARD pick gives way to a
      // not HARD move of the other pattern.
      if (m != null && isHardFor(m.$1, difficulty) && (p == 'flex' || p == 'antiext')) {
        final alt = _pick(pool, p == 'flex' ? 'antiext' : 'flex', used, difficulty: difficulty, fits: fits);
        if (alt != null && !isHardFor(alt.$1, difficulty)) m = alt;
      }
      // A vertical pull that is missing or a HARD niche drill gives way to a row.
      if (p == 'vpull' && (m == null || (m.$2.rank > 60 && isHardFor(m.$1, difficulty)))) {
        final alt = _pick(pool, 'hpull', used, difficulty: difficulty, fits: fits);
        if (alt != null) m = alt;
      }
      if (m == null) continue;
      used.add(m.$2.key);
      out.add(m.$1.id);
      pats.add(m.$1.pattern ?? '');
      added = true;
    }
  }
  // P7: core moves go at the end of the day; the others keep their order.
  return [
    for (final (i, id) in out.indexed)
      if (!_coreSet.contains(pats[i])) id,
    for (final (i, id) in out.indexed)
      if (_coreSet.contains(pats[i])) id,
  ];
}

String _keyOf(ExerciseCatalog cat, String a) => cat.groupOf(cat.resolveId(a))?.key ?? a;

const _pushBucket = {'hpush', 'vpush', 'triceps', 'fly', 'raise'};
const _pullBucket = {'hpull', 'vpull', 'biceps', 'rear', 'shrug', 'forearms'};
const _legsBucket = {'squat', 'hinge', 'single', 'calves', 'hamcurl', 'abductor', 'adductor'};

/// The kind of a day from its moves' patterns: push, pull or legs when
/// that bucket has at least 60% of the bucketed moves (core and other
/// patterns are not counted); upper when push and pull have at least 80%
/// and there are no legs; else full.
String dayKindOf(List<CatalogExercise> moves) {
  var push = 0, pull = 0, legs = 0;
  for (final m in moves) {
    if (_pushBucket.contains(m.pattern)) push++;
    if (_pullBucket.contains(m.pattern)) pull++;
    if (_legsBucket.contains(m.pattern)) legs++;
  }
  final n = push + pull + legs;
  if (n == 0) return 'full';
  // No legs, both push and pull: an upper day, before the 60% rule.
  if (legs == 0 && push > 0 && pull > 0) return 'upper';
  if (push >= 0.6 * n) return 'push';
  if (pull >= 0.6 * n) return 'pull';
  if (legs >= 0.6 * n) return 'legs';
  if (legs == 0 && push + pull >= 0.8 * n) return 'upper';
  return 'full';
}

/// One day of the plan.
class PlanDay {
  const PlanDay({required this.id, this.kind, this.name, this.exercises});

  /// Unique in the plan (`d1`, `d2` ...). A workout's `from` points to it.
  final String id;

  /// One of [dayKinds], or null: no kind (a label only).
  final String? kind;

  /// The lifter's own name for the day; null: the kind's text.
  final String? name;

  /// The day's exercise ids (its template), in order. Null or empty: an
  /// empty day.
  final List<String>? exercises;

  PlanDay copyWith({String? kind, String? name, List<String>? exercises, bool clearExercises = false, bool clearKind = false}) => PlanDay(
        id: id,
        kind: clearKind ? null : kind ?? this.kind,
        name: name ?? this.name,
        exercises: clearExercises ? null : exercises ?? this.exercises,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        if (kind != null) 'kind': kind,
        if (name != null) 'name': name,
        // Always written ([] for an empty day).
        'exercises': exercises ?? const <String>[],
      };

  static PlanDay? tryParse(Object? j) {
    if (j is! Map || j['id'] is! String) return null;
    final ex = j['exercises'];
    return PlanDay(
      id: j['id'] as String,
      kind: j['kind'] is! String ? null : dayKinds.contains(j['kind']) ? j['kind'] as String : 'full',
      name: j['name'] is String ? j['name'] as String : null,
      exercises: ex is List ? [for (final e in ex) if (e is String) e] : null,
    );
  }
}

/// The training plan: a cycle of days, with no limit (D531).
class Plan {
  Plan(List<PlanDay> days) : days = List.unmodifiable(days);

  final List<PlanDay> days;

  PlanDay? dayById(String id) => days.where((d) => d.id == id).firstOrNull;

  /// A day id not in the plan yet and not in [used] (for example the
  /// plan day ids of the quest history).
  String newDayId({Iterable<String> used = const []}) {
    final taken = {...days.map((d) => d.id), ...used};
    var n = 1;
    while (taken.contains('d$n')) {
      n++;
    }
    return 'd$n';
  }

  /// The plan with day [d] put in place of the day with its id.
  Plan withDay(PlanDay d) => Plan([for (final x in days) x.id == d.id ? d : x]);

  Map<String, Object?> toJson() => {'days': [for (final d in days) d.toJson()]};

  factory Plan.fromJson(Map<String, dynamic> j) {
    final seen = <String>{};
    return Plan([
      for (final d in (j['days'] is List ? j['days'] as List : const []).map(PlanDay.tryParse))
        if (d != null && seen.add(d.id)) d,
    ]);
  }
}
