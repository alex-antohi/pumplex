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
    'hinge', 'vpull', 'flex', 'vpush', 'single', 'rear', 'hamcurl', 'raise', //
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
    'squat', 'hinge', 'single', 'antiext', 'calves', 'hamcurl', 'flex', 'abductor', //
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

/// The move of a pattern (D169): the most common move not in [used] whose
/// variant is not HARD for the mode; else the first one at most one step
/// HARD (score <= mode + 2); else null (the slot is left out). [pattern]
/// null: any pattern. [part]: only variants that train that body part.
/// Returns the variant and its move.
(CatalogExercise, ExerciseGroup)? _pick(List<ExerciseGroup> pool, String? pattern, Set<String> used,
    {required int difficulty, required bool Function(CatalogExercise) fits, String? part}) {
  (CatalogExercise, ExerciseGroup)? soft;
  final f = part == null ? fits : (CatalogExercise v) => fits(v) && bodyPartOf(v.muscle)?.id == part;
  for (final g in pool) {
    if ((pattern != null && g.pattern != pattern) || used.contains(g.key)) continue;
    final v = dayVariant(g, difficulty: difficulty, fits: f);
    if (v == null) continue;
    if (!isHardFor(v, difficulty)) return (v, g);
    if (soft == null && (v.score ?? 0) <= difficulty.clamp(0, 5) + 2) soft = (v, g);
  }
  return soft;
}

/// The pick of [_pick] with a swap: another move than the [shun] ones when
/// one with rank <= 60 is left, else the plain pick.
(CatalogExercise, ExerciseGroup)? _pickSwap(List<ExerciseGroup> pool, String? pattern, Set<String> used, Set<String> shun,
    {required int difficulty, required bool Function(CatalogExercise) fits, String? part}) {
  var m = shun.isEmpty ? null : _pick(pool, pattern, {...used, ...shun}, difficulty: difficulty, fits: fits, part: part);
  if (m == null || m.$2.rank > 60) m = _pick(pool, pattern, used, difficulty: difficulty, fits: fits, part: part);
  return m;
}

/// A day from a pattern list: for each pattern in order, the most common
/// move of that pattern not used yet that fits the gear ([_pick]: not HARD,
/// else one step HARD, else the slot is left out), at most [size] moves.
/// When the list ends short, it runs again (a second move of a pattern)
/// while that still adds moves. [avoid] holds exercise ids or move keys
/// that must not be picked. [shun] holds ids or keys to swap out: a pattern
/// takes another move when one with rank <= 60 is left, else it keeps the
/// shunned one. Never two variants of one move.
List<String> buildFromPatterns(List<String> patterns,
    {required int size,
    required int difficulty,
    required bool Function(CatalogExercise) fits,
    Set<String> avoid = const {},
    Set<String> shun = const {},
    ExerciseCatalog? catalog}) {
  final cat = catalog ?? exerciseCatalog;
  final pool = _pool(cat);
  final used = <String>{for (final a in avoid) _keyOf(cat, a)};
  final shunned = <String>{for (final a in shun) _keyOf(cat, a)};
  final out = <String>[];
  var added = true;
  while (out.length < size && added) {
    added = false;
    for (final p in patterns) {
      if (out.length >= size) break;
      final m = _pickSwap(pool, p, used, shunned, difficulty: difficulty, fits: fits);
      if (m == null) continue;
      used.add(m.$2.key);
      out.add(m.$1.id);
      added = true;
    }
  }
  return out;
}

String _keyOf(ExerciseCatalog cat, String a) => cat.groupOf(cat.resolveId(a))?.key ?? a;

/// A day of kind [kind] ([dayPatterns]; an unknown kind is `full`) for
/// difficulty [difficulty] (its size: [daySize]), with the moves that
/// [fits] the gear. Deterministic.
List<String> buildDay(String kind,
        {required int difficulty,
        required bool Function(CatalogExercise) fits,
        Set<String> avoid = const {},
        Set<String> shun = const {},
        ExerciseCatalog? catalog}) =>
    buildFromPatterns(dayPatterns[kind] ?? dayPatterns['full']!,
        size: daySize(difficulty), difficulty: difficulty, fits: fits, avoid: avoid, shun: shun, catalog: catalog);

/// The cycle of day kinds of a class and mode: Scrapper trains full body
/// A/B; the others by mode: Sofa and Warm-up full body A/B, Sweat and Pain
/// upper / lower, Brutal and Nightmare push / pull / legs.
List<String> cycleKinds(String classId, int difficulty) => classId == 'scrapper' || difficulty <= 1
    ? ['fullA', 'fullB']
    : difficulty <= 3
        ? ['upper', 'lower']
        : ['push', 'pull', 'legs'];

/// The plan builder (D169, D168). First all base days ([buildDay] for
/// [difficulty] and the gear [fits]). Then each day gets 1 more move that
/// trains a [focus] body part (ids of [bodyParts]; fits the gear, not in
/// the day yet); with more parts than days the parts take turns.
/// [previous] (the plan of the same answers): the moves after the first K
/// of each day are swapped for a less common move where one is left; K is
/// 1 up to Sweat's index 2, else 2. Deterministic.
List<PlanDay> buildPlan(
    {required String classId,
    required int difficulty,
    required bool Function(CatalogExercise) fits,
    Set<String> focus = const {},
    List<PlanDay>? previous}) {
  final kinds = cycleKinds(classId, difficulty);
  final keep = difficulty <= 2 ? 1 : 2;
  final cat = exerciseCatalog;
  final parts = [for (final b in bodyParts) if (focus.contains(b.id)) b.id];
  final pool = parts.isEmpty ? const <ExerciseGroup>[] : _pool(cat);
  Set<String> shunOf(int i) => previous != null && i < previous.length
      ? {for (final a in (previous[i].exercises ?? const <String>[]).skip(keep)) _keyOf(cat, a)}
      : const {};
  final days = <List<String>>[
    for (final (i, k) in kinds.indexed) buildDay(k, difficulty: difficulty, fits: fits, shun: shunOf(i)),
  ];
  var turn = 0;
  for (final (i, day) in days.indexed) {
    if (parts.isEmpty) break;
    final used = {for (final a in day) _keyOf(cat, a)};
    for (var t = 0; t < parts.length; t++) {
      final part = parts[(turn + t) % parts.length];
      final m = _pickSwap(pool, null, used, shunOf(i), difficulty: difficulty, fits: fits, part: part);
      if (m == null) continue;
      day.add(m.$1.id);
      turn += t + 1;
      break;
    }
  }
  return [for (final (i, k) in kinds.indexed) PlanDay(id: 'd${i + 1}', kind: k, exercises: days[i])];
}

/// The first plan of a class and mode ([buildPlan] with no focus).
List<PlanDay> starterCycle(String classId, int difficulty, {bool Function(CatalogExercise)? fits}) =>
    buildPlan(classId: classId, difficulty: difficulty, fits: fits ?? (_) => true);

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
