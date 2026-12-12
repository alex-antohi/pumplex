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

  /// DONE – YOUR TURN logged a set.
  done,

  /// NEXT MOVE moved to the next card.
  next,

  /// ONE MORE SET added a planned set.
  more,

  /// UNDO took a set back.
  undo,
}

/// A coach line: the i18n [key] and its values. Kilos are [double]s.
typedef BuddyLine = ({String key, Map<String, Object> args});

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
    case BuddyEvent.undo:
      return (key: 'buddy.undo', args: {'n': sets + 1});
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
