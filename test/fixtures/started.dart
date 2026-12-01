// The shared test helper for the workout state (D150, docs/data-schema.md
// §7.2): a workout is STARTED only when a session is open. Before D150 the
// tests put moves in Today (or logged a set) and had a started workout; these
// helpers keep that set-up short: they open a session first when none is.

import 'package:gym_app/store.dart';

/// Puts [store] in STARTED with the cards [moves] (each once) and, for each
/// entry of [sets], that many sets of that exercise. A session that is
/// already open keeps its cards and gets the new ones at the end.
void startWorkout(LogStore store, [List<String> moves = const [], Map<String, int> sets = const {}]) {
  final ids = [...moves, for (final id in sets.keys) if (!moves.contains(id)) id];
  if (!store.started) {
    // The real path: the moves are picked on HOME, then START WORKOUT.
    for (final id in ids) {
      store.addToToday(id);
    }
    store.startPicked();
  } else {
    for (final id in ids) {
      store.addToToday(id);
    }
  }
  for (final e in sets.entries) {
    for (var k = 0; k < e.value; k++) {
      store.addSet(e.key);
    }
  }
}

/// One set of exercise [id]: opens a session with it first when none is
/// open (a tap on the world needs a started workout).
void logSet(LogStore store, String id) {
  if (!store.started) startWorkout(store, [id]);
  store.addSet(id);
}

/// Exercise [id] joins the workout's cards: opens a session with it first
/// when none is open (before D150 a card in Today was a started workout).
void addCard(LogStore store, String id) {
  if (!store.started) {
    startWorkout(store, [id]);
    store.setPickedCard(id);
  } else {
    store.addToToday(id);
  }
}

/// FINISH and yes, in the store: the open session becomes a past session
/// (with a set) or goes (with none).
bool finishWorkout(LogStore store) => store.finishWorkout();
