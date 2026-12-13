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
/// null: any pattern. [part]: only variants that train that body part.
/// Returns the variant and its move.
(CatalogExercise, ExerciseGroup)? _pick(List<ExerciseGroup> pool, String? pattern, Set<String> used,
    {required int difficulty,
    required bool Function(CatalogExercise) fits,
    String? part,
    bool Function(CatalogExercise, ExerciseGroup)? reject}) {
  (CatalogExercise, ExerciseGroup)? soft;
  final f = part == null ? fits : (CatalogExercise v) => fits(v) && bodyPartOf(v.muscle)?.id == part;
  for (final g in pool) {
    if ((pattern != null && g.pattern != pattern) || used.contains(g.key)) continue;
    final v = dayVariant(g, difficulty: difficulty, fits: f);
    if (v == null || (reject != null && reject(v, g))) continue;
    if (!isHardFor(v, difficulty)) return (v, g);
    // A common move one step HARD beats a niche move (rank > 60) that is not HARD.
    if (soft != null && g.rank > 60) break;
    if (soft == null && (v.score ?? 0) <= difficulty.clamp(0, 5) + 2) soft = (v, g);
  }
  return soft;
}

/// The pick of [_pick] with a swap: another move than the [shun] ones when
/// one with rank <= 60 is left, else the plain pick. A swap is never harder
/// than the plain pick (P1): it is not HARD when the plain pick is not, and
/// has no higher score when both are HARD. From Sweat on (mode 2) it is not
/// easier than the plain pick (P2: no loaded lift for a
/// bodyweight one).
(CatalogExercise, ExerciseGroup)? _pickSwap(List<ExerciseGroup> pool, String? pattern, Set<String> used, Set<String> shun,
    {required int difficulty,
    required bool Function(CatalogExercise) fits,
    String? part,
    bool Function(CatalogExercise, ExerciseGroup)? reject}) {
  final plain = _pick(pool, pattern, used, difficulty: difficulty, fits: fits, part: part, reject: reject);
  if (shun.isEmpty || plain == null) return plain;
  final m = _pick(pool, pattern, {...used, ...shun}, difficulty: difficulty, fits: fits, part: part, reject: reject);
  if (m == null || m.$2.rank > 60) return plain;
  final ms = m.$1.score ?? 0, ps = plain.$1.score ?? 0;
  if (isHardFor(m.$1, difficulty) && (!isHardFor(plain.$1, difficulty) || ms > ps)) return plain;
  if (difficulty >= 2 && ms < ps) return plain;
  return m;
}

const _coreSet = {'flex', 'antiext', 'rotation'};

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
  final pats = <String>[];
  final swapped = <String>{};
  var added = true;
  while (out.length < size && added) {
    added = false;
    for (final p in patterns) {
      if (out.length >= size) break;
      // P9: one move of a pattern is swapped per day; later slots of that
      // pattern keep the plain pick.
      final shunHere = swapped.contains(p) ? const <String>{} : shunned;
      var m = _pickSwap(pool, p, used, shunHere, difficulty: difficulty, fits: fits);
      if (m != null && shunHere.isNotEmpty && m.$2.key != _pick(pool, p, used, difficulty: difficulty, fits: fits)?.$2.key) {
        swapped.add(p);
      }
      // P5: flex and antiext are one core slot: a HARD pick gives way to a
      // not HARD move of the other pattern.
      if (m != null && isHardFor(m.$1, difficulty) && (p == 'flex' || p == 'antiext')) {
        final alt = _pickSwap(pool, p == 'flex' ? 'antiext' : 'flex', used, shunned, difficulty: difficulty, fits: fits);
        if (alt != null && !isHardFor(alt.$1, difficulty)) m = alt;
      }
      // A vertical pull that is missing or a HARD niche drill gives way to a row.
      if (p == 'vpull' && (m == null || (m.$2.rank > 60 && isHardFor(m.$1, difficulty)))) {
        final alt = _pickSwap(pool, 'hpull', used, shunned, difficulty: difficulty, fits: fits);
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

/// The movement patterns of each focus body part (P3), best first.
const focusPatterns = <String, List<String>>{
  'arms': ['biceps', 'triceps', 'forearms'],
  'core': ['flex', 'antiext', 'rotation'],
  'chest': ['fly', 'hpush'],
  'back': ['hpull', 'vpull', 'rear'],
  'shoulders': ['raise', 'vpush', 'rear'],
  'legs': ['single', 'hamcurl', 'calves', 'squat', 'hinge'],
  'jump': ['plyo', 'power'],
  'carry': ['carry'],
  'cardio': ['cardio'],
};

/// Whole-body focus words (D178): patterns, not body parts.
const planWholeBodyWords = ['jump', 'carry', 'cardio'];

/// The focus move of [part] for a [day]: the part's patterns, the one the
/// day has least first; no move of the same pattern and muscle as a move
/// already in the day (a near-duplicate) when another one is left.
(CatalogExercise, ExerciseGroup)? _focusPick(
    List<ExerciseGroup> pool, String part, List<String> day, Set<String> used, Set<String> shun, ExerciseCatalog cat,
    {required int difficulty, required bool Function(CatalogExercise) fits}) {
  final moves = [for (final a in day) cat.byId[cat.resolveId(a)]].whereType<CatalogExercise>().toList();
  final pats = [...?focusPatterns[part]];
  int count(String p) => moves.where((m) => m.pattern == p).length;
  final order = {for (final (i, p) in pats.indexed) p: i};
  pats.sort((a, b) => count(a) != count(b) ? count(a) - count(b) : order[a]! - order[b]!);
  bool dup(CatalogExercise v, ExerciseGroup g) => moves.any((m) => m.pattern == g.pattern && m.muscle == v.muscle);
  for (final reject in <bool Function(CatalogExercise, ExerciseGroup)?>[dup, null]) {
    for (final p in pats) {
      final m = _pickSwap(pool, p, used, shun, difficulty: difficulty, fits: fits, part: bodyPartById(part) == null ? null : part, reject: reject);
      if (m != null) return m;
    }
  }
  return null;
}

/// The plan builder (D169, D168). First all base days ([buildDay] for
/// [difficulty] and the gear [fits]). Then each day gets 1 more move that
/// trains a [focus] body part (ids of [bodyParts]; fits the gear, not in
/// the day yet); with more parts than days the parts take turns.
/// [previous] (the plan of the same answers): the moves after the first K
/// of each day are swapped for a less common move where one is left; K is
/// 1 at Sofa and Warm-up, 2 from Sweat (index 2) on (D168). Deterministic.
List<PlanDay> buildPlan(
    {required String classId,
    required int difficulty,
    required bool Function(CatalogExercise) fits,
    Set<String> focus = const {},
    List<PlanDay>? previous}) {
  final kinds = cycleKinds(classId, difficulty);
  final keep = difficulty < 2 ? 1 : 2;
  final cat = exerciseCatalog;
  final parts = [
    for (final b in bodyParts) if (focus.contains(b.id)) b.id,
    for (final w in planWholeBodyWords) if (focus.contains(w)) w,
  ];
  final pool = parts.isEmpty ? const <ExerciseGroup>[] : _pool(cat);
  final days = <List<String>>[];
  // P10: the moves of the earlier days after their first K are shunned in
  // the next day, so two days do not share a single-leg or an accessory move.
  Set<String> shunOf(int i) => {
        if (previous != null && i < previous.length) for (final a in (previous[i].exercises ?? const <String>[]).skip(keep)) _keyOf(cat, a),
        for (final d in days) for (final a in d.skip(keep)) _keyOf(cat, a),
      };
  for (final (i, k) in kinds.indexed) {
    days.add(buildDay(k, difficulty: difficulty, fits: fits, shun: shunOf(i)));
  }
  var turn = 0;
  for (final (i, day) in days.indexed) {
    if (parts.isEmpty) break;
    final used = {for (final a in day) _keyOf(cat, a)};
    final shun = previous != null && i < previous.length
        ? {for (final a in (previous[i].exercises ?? const <String>[]).skip(keep)) _keyOf(cat, a)}
        : const <String>{};
    for (var t = 0; t < parts.length; t++) {
      final part = parts[(turn + t) % parts.length];
      final m = _focusPick(pool, part, day, used, shun, cat, difficulty: difficulty, fits: fits);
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
