// Plans with real exercises for the tests. The app builds no plan (owner,
// 26 Dec 2026): the lifter makes every day.

import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/plan.dart';

/// A day of kind [kind] ([dayPatterns]) in the size of [difficulty].
/// Deterministic.
List<String> buildDay(String kind, {required int difficulty, Set<String> avoid = const {}, ExerciseCatalog? catalog}) =>
    buildFromPatterns(dayPatterns[kind] ?? dayPatterns['full']!,
        size: daySize(difficulty), difficulty: difficulty, avoid: avoid, catalog: catalog);

/// A plan for a class and mode: full body A / B, upper / lower, or push /
/// pull / legs, with the ids d1, d2 ...
List<PlanDay> starterCycle(String classId, int difficulty, {ExerciseCatalog? catalog}) {
  final kinds = classId == 'scrapper' || difficulty <= 1
      ? ['fullA', 'fullB']
      : difficulty <= 3
          ? ['upper', 'lower']
          : ['push', 'pull', 'legs'];
  return [
    for (final (i, kind) in kinds.indexed)
      PlanDay(id: 'd${i + 1}', kind: kind, exercises: buildDay(kind, difficulty: difficulty, catalog: catalog)),
  ];
}
