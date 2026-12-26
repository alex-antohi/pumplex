// The exercise cards for the tests. The exercise a card opens on is
// `rackDefault(card)`: the normal one of its usual tool.

import 'package:gym_app/game/chalk.dart';
import 'package:gym_app/game/exercises.dart';

/// Every card with the words of [line], the most common first, then by name.
/// ADD EXERCISE has this order when it has no lead cards.
List<ExerciseGroup> allCards([Iterable<String> line = const []]) => ChalkIndex.of(exerciseCatalog).search(line);
