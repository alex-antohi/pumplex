// The shared test helper for the workout state (D374, D422): the open card
// is a draft until its first set, which starts the workout. These helpers
// keep the set-up short: they open the one-off card and put moves on it.

import 'package:gym_app/store.dart';

/// Puts the cards [moves] (each once) on the one-off card of [store] and, for
/// each entry of [sets], logs that many sets of that exercise (the first set
/// starts the workout). With a card already open in a workout, its cards stay
/// and the new ones join at the end. With no set, nothing is STARTED.
void startWorkout(LogStore store, [List<String> moves = const [], Map<String, int> sets = const {}]) {
  final ids = [...moves, for (final id in sets.keys) if (!moves.contains(id)) id];
  if (!store.started && store.cardKey != LogStore.freeKey) store.openCard(LogStore.freeKey);
  for (final id in ids) {
    store.addToToday(id);
  }
  if (ids.isNotEmpty) store.setPickedCard(ids.first);
  for (final e in sets.entries) {
    for (var k = 0; k < e.value; k++) {
      store.addSet(e.key);
    }
  }
}

/// One set of exercise [id] on the card: the first one starts the workout.
/// An exercise not on the draft card gets a one-off card of its own.
void logSet(LogStore store, String id) {
  if (!store.started && !store.inToday(id)) startWorkout(store, [id]);
  store.addSet(id);
}

/// Exercise [id] joins the open card (with no workout, the one-off card).
void addCard(LogStore store, String id) {
  if (!store.started) {
    startWorkout(store, [id]);
  } else {
    store.addToToday(id);
  }
}

/// The one-off card with the SIDE QUEST's exercises (the app has no button
/// for it any more).
void openSideQuest(LogStore store) => startWorkout(store, store.sideQuest);

/// FINISH and yes, in the store: the open session becomes a past session
/// (with a set) or goes (with none).
bool finishWorkout(LogStore store) => store.finishWorkout();
