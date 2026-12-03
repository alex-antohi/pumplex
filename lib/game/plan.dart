// TODAY IS NEVER EMPTY: the training plan and its day builder.
//
// A plan is a cycle of up to 7 days (push, pull, legs and so on). Each
// day has a kind: an ordered list of movement patterns ([dayPatterns]).
// [buildDay] fills a day from the exercise list: for each pattern, the
// most common move (lowest rank) that fits the gear, one variant per move.
// The store (lib/store.dart) keeps the plan (`plan_v1`) and which plan
// day was the quest of each date (`quest_days_v1`). Pure code: no store,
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
    'hinge', 'vpush', 'vpull', 'single', 'flex', 'rear', 'hamcurl', 'raise', //
    'hpush', 'hpull', 'squat', 'biceps', 'triceps', 'rotation', 'plyo',
  ],
  'push': [
    'hpush', 'vpush', 'triceps', 'raise', 'hpush', 'fly', 'triceps', 'antiext', //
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
    'squat', 'hinge', 'single', 'calves', 'hamcurl', 'antiext', 'flex', 'abductor', //
    'hinge', 'squat', 'plyo', 'adductor', 'rotation',
  ],
};

/// The moves of a day by difficulty index 0 Sofa .. 5 Nightmare (D33).
const daySizes = [3, 3, 4, 5, 6, 8];

int daySize(int difficulty) => daySizes[difficulty.clamp(0, daySizes.length - 1)];

/// A plan has at most this many days.
const maxPlanDays = 7;

/// The moves (cards) that [buildDay] may pick: the list's real moves, not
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
      if (!v.made && !v.id.startsWith('custom_') && fits(v)) v,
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

/// A day from a pattern list: for each pattern in order, the most common
/// move of that pattern not used yet that fits the gear, at most [size]
/// moves. When the list ends short, it runs again (a second move of a
/// pattern) while that still adds moves. [avoid] holds exercise ids or move
/// keys that must not be picked. Never two variants of one move.
List<String> buildFromPatterns(List<String> patterns,
    {required int size,
    required int difficulty,
    required bool Function(CatalogExercise) fits,
    Set<String> avoid = const {},
    ExerciseCatalog? catalog}) {
  final cat = catalog ?? exerciseCatalog;
  final pool = _pool(cat);
  final used = <String>{
    for (final a in avoid) cat.groupOf(cat.resolveId(a))?.key ?? a,
  };
  final out = <String>[];
  var added = true;
  while (out.length < size && added) {
    added = false;
    for (final p in patterns) {
      if (out.length >= size) break;
      for (final g in pool) {
        if (g.pattern != p || used.contains(g.key)) continue;
        final v = dayVariant(g, difficulty: difficulty, fits: fits);
        if (v == null) continue;
        used.add(g.key);
        out.add(v.id);
        added = true;
        break;
      }
    }
  }
  return out;
}

/// A day of kind [kind] ([dayPatterns]; an unknown kind is `full`) for
/// difficulty [difficulty] (its size: [daySize]), with the moves that
/// [fits] the gear. Deterministic.
List<String> buildDay(String kind,
        {required int difficulty,
        required bool Function(CatalogExercise) fits,
        Set<String> avoid = const {},
        ExerciseCatalog? catalog}) =>
    buildFromPatterns(dayPatterns[kind] ?? dayPatterns['full']!,
        size: daySize(difficulty), difficulty: difficulty, fits: fits, avoid: avoid, catalog: catalog);

/// The first plan of a class and mode: Scrapper trains full body A/B; the
/// others by mode: Sofa and Warm-up full body A/B, Sweat and Pain upper /
/// lower, Brutal and Nightmare push / pull / legs. Each day holds its moves
/// ([buildDay] for [difficulty] and the gear [fits]).
List<PlanDay> starterCycle(String classId, int difficulty, {bool Function(CatalogExercise)? fits}) {
  final kinds = classId == 'scrapper' || difficulty <= 1
      ? ['fullA', 'fullB']
      : difficulty <= 3
          ? ['upper', 'lower']
          : ['push', 'pull', 'legs'];
  return [
    for (final (i, k) in kinds.indexed)
      PlanDay(id: 'd${i + 1}', kind: k, exercises: buildDay(k, difficulty: difficulty, fits: fits ?? (_) => true)),
  ];
}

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

  /// Unique in the plan (`d1`, `d2` ...). quest_days_v1 points to it.
  final String id;

  /// One of [dayKinds], or null: no kind (a label only).
  final String? kind;

  /// The lifter's own name for the day; null: the kind's text.
  final String? name;

  /// The day's exercise ids (its template), in order. Null or empty: an
  /// empty day (an old saved day with null is filled once on load).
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
        // Always written ([] for an empty day): a missing list is an old
        // saved day, filled once on load (LogStore).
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

/// The training plan: a cycle of 1 to [maxPlanDays] days.
class Plan {
  Plan(List<PlanDay> days) : days = List.unmodifiable(days.take(maxPlanDays));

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
