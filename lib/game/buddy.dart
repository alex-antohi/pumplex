// The lifting buddy's coach lines (D231, spec rule 7): one pure function
// picks the line for an event from the state. Coach talk only: set plan,
// my turn, last time, next move. No jokes, no filler praise (owner rule).
//
// The function gives an i18n key and its values, not the text: the view
// fills the text (kilos with the language's decimal mark), and the tests
// need no language files.

import 'model.dart' show SetLog;

/// What happened in the dialogue bar or the carousel.
enum BuddyEvent {
  /// A card with a move came into view.
  show,

  /// LOG SET logged a set.
  done,

  /// NEXT MOVE moved to the next card.
  next,

  /// ONE MORE SET added a planned set.
  more,

  /// UNDO took a set back.
  undo,

  /// A tap on the Buddy in a workout: tips, facts, HISTORY (D452).
  tap,
}

/// The form cues per movement pattern (D69, D234): `buddy.tip.<pattern>.<n>`,
/// n from 1. `any` is for a card with no pattern (or one not here), and it
/// follows the cues of each pattern, so TIP always steps.
const buddyTips = <String, int>{
  'hpush': 2, 'vpush': 2, 'hpull': 2, 'vpull': 2, 'squat': 2, 'hinge': 2, //
  'single': 1, 'calves': 1, 'biceps': 1, 'triceps': 1, 'rear': 1, 'flex': 1, 'antiext': 1,
  'forearms': 1, 'abductor': 1, 'adductor': 1, 'fly': 1, 'raise': 1, 'shrug': 1, 'hamcurl': 1,
  'rotation': 1, 'plyo': 1, 'power': 1, 'carry': 1, 'cardio': 1, 'any': 1,
};

/// The i18n keys of the form cues of [pattern], in order.
List<String> buddyTipKeys(String? pattern) {
  final p = buddyTips.containsKey(pattern) ? pattern! : 'any';
  return [
    for (var n = 1; n <= buddyTips[p]!; n++) 'buddy.tip.$p.$n',
    if (p != 'any')
      for (var n = 1; n <= buddyTips['any']!; n++) 'buddy.tip.any.$n',
  ];
}

/// A coach line: the i18n [key] and its values. Kilos are [double]s.
typedef BuddyLine = ({String key, Map<String, Object> args});

/// One past workout of an exercise, for HISTORY: its [date] in words, the log
/// of each set and the set count.
typedef PastWorkout = ({String date, List<SetLog> log, int sets});

/// The sets a move is planned for with no history (no targets in the app, D52).
const buddyDefaultTarget = 3;

/// The planned set count of a move: last time's set count, else [buddyDefaultTarget].
int buddyTarget(int? lastTimeSets) => lastTimeSets == null || lastTimeSets <= 0 ? buddyDefaultTarget : lastTimeSets;

/// The coach line for [event] on the card of the move [name].
///
/// - [sets]: the sets of the move today, after the event.
/// - [next]: the values the coming set starts with (show, next).
/// - [done]: the set DONE just logged.
/// - [lastTime]: last time's log of this move, one entry per set.
/// - [loaded]: the move takes a weight (a bar, dumbbells); a 0 kg set of a
///   move with no load reads as a bodyweight set.
/// - [lastCard]: the card is the last move of the day; [target] its planned sets.
/// - [firstWorkout]: no workout before; the first card adds the working-set rule.
/// - [pattern], [historyLast], [historyLastSets], [best], [past], [tapStep]:
///   a tap on the Buddy (D452): the [tapStep]th line (from 0, round and round)
///   of the cues of the card's pattern, then last time's sets (null: no last
///   time) and their count, the best set ever, and HISTORY, the [past]
///   workouts, newest first. A part with no data is skipped.
/// - [undone]: undo names this set (1 = the first), the one a hold removed
///   (D278); null: the newest.
BuddyLine? buddyLine(
  BuddyEvent event, {
  required String name,
  required int sets,
  SetLog next = const SetLog(),
  SetLog? done,
  List<SetLog> lastTime = const [],
  bool loaded = true,
  bool lastCard = false,
  int target = buddyDefaultTarget,
  bool firstWorkout = false,
  String? pattern,
  int tapStep = 0,
  List<SetLog>? historyLast,
  int historyLastSets = 0,
  SetLog? best,
  List<PastWorkout> past = const [],
  int? undone,
}) {
  switch (event) {
    case BuddyEvent.show:
      final plan = _plan(sets + 1, next, loaded);
      if (!firstWorkout || sets > 0) return plan;
      return (key: 'buddy.firstSet', args: {'plan': plan});
    case BuddyEvent.next:
      return (key: 'buddy.nextMove', args: {'name': name});
    case BuddyEvent.more:
      return (key: 'buddy.oneMore', args: const {});
    case BuddyEvent.tap:
      final lines = <BuddyLine>[
        for (final key in buddyTipKeys(pattern)) (key: key, args: const {}),
        if (historyLast != null)
          historyLast.every((l) => l.isEmpty)
              ? (key: 'buddy.history.lastCount', args: {'count': historyLastSets})
              : (key: 'buddy.history.last', args: {'sets': historyLast}),
        if (best != null && best.reps != null)
          best.kg == null || best.kg == 0
              ? (key: 'buddy.history.bestBw', args: {'reps': best.reps!})
              : (key: 'buddy.history.best', args: {'kg': best.kg!, 'reps': best.reps!}),
        if (past.isNotEmpty)
          (
            key: 'buddy.history.list',
            args: {
              'lines': <BuddyLine>[
                for (final w in past)
                  w.log.every((l) => l.isEmpty)
                      ? (key: 'buddy.history.dayCount', args: {'date': w.date, 'count': w.sets})
                      : (key: 'buddy.history.day', args: {'date': w.date, 'sets': w.log}),
              ],
            },
          ),
      ];
      return lines[tapStep % lines.length];
    case BuddyEvent.undo:
      return (key: 'buddy.undo', args: {'n': undone ?? sets + 1});
    case BuddyEvent.done:
      // The last move of the day at its target: the day is done.
      if (lastCard && sets >= target) return (key: 'buddy.lastMove', args: const {});
      final last = sets - 1 < lastTime.length ? lastTime[sets - 1] : null;
      final kg = done?.kg, lastKg = last?.kg;
      if (kg != null && lastKg != null && kg > 0 && kg > lastKg) {
        return (key: 'buddy.beatLast', args: {'kg': kg, 'lastKg': lastKg});
      }
      if (done != null && last != null && !done.isEmpty && done.kg == last.kg && done.reps == last.reps) {
        return (key: 'buddy.sameAsLast', args: const {});
      }
      return (key: 'buddy.myTurn', args: const {});
  }
}

/// "Set {n}. {kg} kilos for {reps}." (bodyweight: "{reps} reps").
BuddyLine _plan(int n, SetLog next, bool loaded) {
  final kg = next.kg, reps = next.reps;
  if (reps == null) return (key: 'buddy.setOnly', args: {'n': n});
  if (kg == null || (kg == 0 && !loaded)) return (key: 'buddy.setPlanBw', args: {'n': n, 'reps': reps});
  return (key: 'buddy.setPlan', args: {'n': n, 'kg': kg, 'reps': reps});
}

/// The open day of HOME's ladder (D272): today's plan day; another day (a
/// plan day or LAST TIME, with a plan); LAST TIME with no plan; the picked
/// moves with a plan ([oneOff]) or without one ([picked]); NO PLAN with
/// nothing picked.
enum HubDay { today, other, last, oneOff, picked, noPlan }

/// The heaviest set of [log], then the one with the most reps; null with no
/// set that has values.
SetLog? topSet(List<SetLog> log) {
  SetLog? best;
  for (final l in log) {
    if (l.isEmpty) continue;
    final kg = l.kg ?? 0, reps = l.reps ?? 0, b = best;
    if (b == null || kg > (b.kg ?? 0) || (kg == (b.kg ?? 0) && reps > (b.reps ?? 0))) best = l;
  }
  return best;
}

/// The fact lines of HOME about the open day [name] (D271, D279): the first
/// is shown; a tap on the Buddy gives the next one, round and round.
/// [today]: today's day name; [row]: the open row's name when it is not
/// [name] (LAST TIME), for the "instead" line. [daysAgo]: since the day was
/// last done (null: never); [lastSets]: the sets of that workout. [tops]:
/// the top set last time of each move that has one.
List<BuddyLine> hubFacts(
  HubDay day, {
  String name = '',
  String? row,
  String today = '',
  int moves = 0,
  int? daysAgo,
  int lastSets = 0,
  List<({String name, SetLog set})> tops = const [],
}) {
  if (day == HubDay.noPlan) return const [(key: 'buddy.hub.noPlan', args: {})];
  final ago = switch (daysAgo) {
    null => null,
    <= 0 => (key: 'buddy.hub.agoToday', args: const <String, Object>{}),
    1 => (key: 'buddy.hub.yesterday', args: const <String, Object>{}),
    final n => (key: 'buddy.hub.ago', args: <String, Object>{'days': n}),
  };
  BuddyLine when(String last, String never) => ago == null
      ? (key: never, args: {'day': name, 'moves': moves})
      : (key: last, args: {'day': name, 'moves': moves, 'ago': ago});
  final BuddyLine instead = (key: 'buddy.hub.other', args: {'today': today, 'day': row ?? name});
  final BuddyLine picked = (key: 'buddy.hub.picked', args: {'moves': moves});
  return [
    ...switch (day) {
      HubDay.today => [when('buddy.hub.todayLast', 'buddy.hub.todayNew')],
      HubDay.other => [instead, when('buddy.hub.dayLast', 'buddy.hub.dayNew')],
      HubDay.last => [when('buddy.hub.dayLast', 'buddy.hub.dayNew')],
      HubDay.oneOff => [instead, picked],
      _ => [picked],
    },
    if (lastSets > 0) (key: 'buddy.hub.lastSets', args: {'day': name, 'count': lastSets}),
    for (final (name: move, :set) in tops)
      if (set.reps case final reps?)
        set.kg == null || set.kg == 0
            ? (key: 'buddy.hub.topBw', args: {'name': move, 'reps': reps})
            : (key: 'buddy.hub.top', args: {'name': move, 'kg': set.kg!, 'reps': reps}),
  ];
}

/// HISTORY on HOME: how many workouts ([count]) of plan day [day] (null:
/// of all), and the [date] and [sets] of the newest.
BuddyLine hubHistory({String? day, required int count, String date = '', int sets = 0}) {
  if (count == 0) {
    return day == null ? (key: 'buddy.hub.historyEmpty', args: const {}) : (key: 'buddy.hub.historyNone', args: {'day': day});
  }
  final args = <String, Object>{'times': count, 'date': date, 'count': sets};
  return day == null ? (key: 'buddy.hub.historyAll', args: args) : (key: 'buddy.hub.history', args: {'day': day, ...args});
}

/// One move of the finished workout, for [resultLines]: its sets, and the
/// sets of every workout [before] it.
typedef ResultMove = ({String name, bool bodyweight, List<SetLog> log, List<SetLog> before});

/// The result lines of a saved workout (D378): the sets done and how they
/// compare with [lastSets] (null: no last time), the exercises and the [xp]
/// (null: none), one line per new best weight (D282), then the next plan day
/// [next] (null: no plan). A new best
/// is a top weight above the best before; a bodyweight move, or a move never
/// done with a weight, has none.
List<BuddyLine> resultLines({required String day, required int sets, int? lastSets, List<ResultMove> moves = const [], int? xp, String? next}) {
  double top(List<SetLog> log) => topSet(log)?.kg ?? 0;
  final diff = lastSets == null ? 0 : sets - lastSets;
  return [
    (
      key: lastSets == null ? 'buddy.result.sets' : (diff > 0 ? 'buddy.result.more' : (diff < 0 ? 'buddy.result.fewer' : 'buddy.result.same')),
      args: {'day': day, 'count': sets, if (diff != 0) 'n': diff.abs()},
    ),
    if (xp != null) (key: 'buddy.result.meta', args: {'moves': moves.length, 'xp': xp}),
    for (final m in moves)
      if (!m.bodyweight && top(m.before) > 0 && top(m.log) > top(m.before)) (key: 'buddy.result.best', args: {'name': m.name, 'kg': top(m.log)}),
    if (next != null) (key: 'buddy.result.next', args: {'day': next}),
  ];
}
