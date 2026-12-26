// Plans with real exercises for the tests. The app builds no plan (owner,
// 26 Dec 2026): the lifter makes every day.

import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/plan.dart';

/// A day of kind [kind] ([dayPatterns]) in the size of [difficulty], with
/// moves that [fits] the gear. Deterministic.
List<String> buildDay(String kind,
        {required int difficulty, required bool Function(CatalogExercise) fits, Set<String> avoid = const {}}) =>
    buildFromPatterns(dayPatterns[kind] ?? dayPatterns['full']!,
        size: daySize(difficulty), difficulty: difficulty, fits: fits, avoid: avoid);

/// A plan for a class and mode: full body A / B, upper / lower, or push /
/// pull / legs, with the ids d1, d2 ...
List<PlanDay> starterCycle(String classId, int difficulty, {bool Function(CatalogExercise)? fits}) {
  final kinds = classId == 'scrapper' || difficulty <= 1
      ? ['fullA', 'fullB']
      : difficulty <= 3
          ? ['upper', 'lower']
          : ['push', 'pull', 'legs'];
  return [
    for (final (i, kind) in kinds.indexed)
      PlanDay(id: 'd${i + 1}', kind: kind, exercises: buildDay(kind, difficulty: difficulty, fits: fits ?? (_) => true)),
  ];
}
