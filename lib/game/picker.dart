// What the ADD EXERCISE picker knows (docs/tickets/tool-on-card/SPEC.md,
// parts 3 and 7): which tool a card shows. Pure code: no store, no UI.

import 'chalk.dart';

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
