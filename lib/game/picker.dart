// What the ADD EXERCISE picker knows (docs/tickets/tool-on-card/SPEC.md,
// parts 3, 4 and 7): which tool a card shows, and in which order the cards
// are. Pure code: no store, no UI.

import 'chalk.dart';
import 'exercises.dart';
import 'plan.dart';

/// The tool memory of one moment, from the log, the plan and the open page.
/// Nothing of it is saved. Old ids are resolved; ids that the list does not
/// have and made-up variants are no memory.
class ToolMemory {
  /// [workouts]: the exercises with a logged set of each logged workout, the
  /// oldest first, the open one too. [page]: the exercises of the open page.
  /// [planned]: the exercises of the other plan days. Each in its own order.
  ToolMemory(this.index, {Iterable<Iterable<String>> workouts = const [], Iterable<String> page = const [], Iterable<String> planned = const []}) {
    final log = <(String, String)>[];
    for (final workout in workouts) {
      final uses = _uses(workout);
      log.addAll(uses);
      for (final tool in {for (final (_, tool) in uses) tool}) {
        _workouts[tool] = (_workouts[tool] ?? 0) + 1;
      }
    }
    // A later entry wins: the other plan days, then the log, then the page.
    final uses = [..._uses(planned), ...log, ..._uses(page)];
    for (final (place, list) in [_uses(page), log, _uses(planned)].indexed) {
      for (final (card, tool) in list) {
        (_last[card] ??= [[], [], []])[place].add(tool);
      }
    }
    final used = {for (final (_, tool) in uses) tool};
    for (final (card, tool) in uses) {
      final usual = cardTools(index.catalog.byKey[card]!, const {}, index).firstOrNull;
      if (usual != null && usual != tool && !used.contains(usual)) _left.add(usual);
    }
  }

  final ChalkIndex index;

  /// The logged workouts of each tool.
  final _workouts = <String, int>{};

  /// The tools of each card: on the page, in the log, on another plan day.
  final _last = <String, List<List<String>>>{};
  final _left = <String>{};

  /// The tools that the lifter left: on an exercise where it was the usual
  /// tool the lifter used another one, and never used it.
  Set<String> get left => _left;

  /// The (card, tool) of each exercise of [ids] that has one.
  List<(String, String)> _uses(Iterable<String> ids) => [
        for (final id in ids)
          if (index.catalog.byId[index.catalog.resolveId(id)] case final e? when !e.made)
            if (chalkToolOf(e) case final tool?) (index.catalog.groupOf(e.id)!.key, tool),
      ];

  /// The tool that card [card] shows. [shown] is the tools it has now, the
  /// usual one first ([cardTools] with the lit focus). First: the tool
  /// [picked] on it in this sheet. Then its last tool: on the open page, else
  /// in the last logged set, else on another plan day. Then the usual tool;
  /// if the lifter left it, the one logged in the most workouts, else the
  /// first one not left.
  String? tool(String card, List<String> shown, {String? picked}) {
    if (shown.contains(picked)) return picked;
    for (final tools in _last[card] ?? const <List<String>>[]) {
      final last = tools.lastWhere(shown.contains, orElse: () => '');
      if (last.isNotEmpty) return last;
    }
    if (shown.isEmpty || !_left.contains(shown.first)) return shown.firstOrNull;
    String? most;
    for (final tool in shown) {
      if ((_workouts[tool] ?? 0) > (_workouts[most] ?? 0)) most = tool;
    }
    return most ?? shown.where((t) => !_left.contains(t)).firstOrNull ?? shown.first;
  }
}

/// The card order of one visit to ADD EXERCISE: up to 5 lead cards for
/// movements that the day does not have, then all other cards, the most
/// common first, then by name. Made when the sheet opens, and not again: an
/// add moves no card.
class SmartOrder {
  /// [memory], [page] (the exercises of the open page) and [planned] (those of
  /// the other plan days) are as of the open.
  SmartOrder(this.memory, {Iterable<String> page = const [], Iterable<String> planned = const []})
      : missing = _missing(memory.index.catalog, page, planned);

  final ToolMemory memory;

  /// The patterns that the day lacks, the most wanted first.
  final List<String> missing;

  /// With exercises on the page: the first 8 patterns of its day kind (the
  /// later ones are fallbacks) that the page does not have. On an empty page:
  /// the core patterns that the other plan days do not have. Else none.
  static List<String> _missing(ExerciseCatalog catalog, Iterable<String> page, Iterable<String> planned) {
    List<CatalogExercise> moves(Iterable<String> ids) => [for (final id in ids) ?catalog.byId[catalog.resolveId(id)]];
    final today = moves(page), others = moves(planned);
    final wanted = today.isNotEmpty
        ? dayPatterns[dayKindOf(today)]!.take(8).toSet()
        : others.isNotEmpty
            ? corePatterns
            : const <String>[];
    final have = {for (final e in today.isNotEmpty ? today : others) e.pattern};
    return [for (final p in wanted) if (!have.contains(p)) p];
  }

  /// The lead cards with the words of [line]: for each missing pattern the
  /// most common card that matches, has rank 60 or better and does not show a
  /// tool that the lifter left. At most 5. HARD exercises count too.
  List<ExerciseGroup> lead(ChalkIndex index, Iterable<String> line) => _lead(index, index.search(line), line.toSet());

  /// All cards of [line], the lead cards first. None is lost or doubled.
  List<ExerciseGroup> cards(ChalkIndex index, Iterable<String> line) {
    final common = index.search(line);
    final first = _lead(index, common, line.toSet());
    return [...first, for (final g in common) if (!first.contains(g)) g];
  }

  List<ExerciseGroup> _lead(ChalkIndex index, List<ExerciseGroup> common, Set<String> line) {
    bool fits(ExerciseGroup g) {
      final card = index.catalog.byKey[g.key]!;
      return !memory.left.contains(memory.tool(g.key, cardTools(card, line, index)));
    }

    return [
      for (final p in missing) ?common.where((g) => g.pattern == p && g.rank <= 60 && fits(g)).firstOrNull,
    ].take(5).toList();
  }
}
