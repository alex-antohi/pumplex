// TODAY (D79, D81, D82): the lifter's list for one day, one entry per
// exercise (variation), not per card. The first set, the CHALK "+", FORGE
// IT and COPY add an exercise; a CHALK row only selects it (D81); the
// carousel shows only Today, plus a selected exercise as a preview (D82);
// the delete button removes an exercise and its sets; the list ends with the
// day; COPY A PAST DAY copies the variations done, not the sets. The old
// Today (card keys) changes to exercises once.

import 'open_chalk_helper.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/i18n.dart';
import 'fixtures/started.dart';
import 'flows/support.dart' show inSection, kPrefix, section, setReps, titleAction;
import 'package:gym_app/game/chalk.dart';
import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/game/rules.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/store.dart';

/// The cards of the class and mode, in the Suggested order: the cards the
/// carousel keeps (D82). The old filter list (store.cards) is gone.
List<ExerciseGroup> _cards(LogStore s) => s.chalkCards(const {}); // every card, my gear first (D89)

const _profile = Profile(
  character: Character(sex: 'female', height: 80, muscle: 100, fat: 0),
  classId: 'paladin',
  difficultyId: 'sweat',
  areaId: 'gainsgard',
);

/// A chip of the card [g] (selected [from]) that picks another variation:
/// its key and the id the pick gives.
({String chip, String id}) _chipFrom(ExerciseGroup g, CatalogExercise from) {
  for (final (axis, values) in g.axesFor(from)) {
    for (final value in values) {
      if (from.mods[axis.id] == value) continue;
      final tgt = chipVariant(g, from, axis.id, value);
      if (!tgt.made && tgt.id != from.id) return (chip: 'mod-${axis.id}-${value ?? 'none'}', id: tgt.id);
    }
  }
  throw StateError('no chip on ${g.key}');
}

Future<void> _frames(WidgetTester t, [int n = 20]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

/// The first exercise of card [g] (what a fresh store shows on it).
String _first(ExerciseGroup g) => g.variants.first.id;

void main() {
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  setUp(() => I18n.instance.useJson(langFiles));
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));

  var now = DateTime(2026, 11, 21, 10);
  Future<(LogStore, SharedPreferences)> newStore([Map<String, Object> more = const {}]) async {
    now = DateTime(2026, 11, 21, 10);
    SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile.toJson()), ...more});
    final prefs = await SharedPreferences.getInstance();
    return (LogStore(prefs, clock: () => now), prefs);
  }

  ExerciseGroup bench() => exerciseCatalog.byKey['move:bench press']!;

  /// The first exercises of the cards that are not Bench Press.
  List<String> others(LogStore store) => [for (final g in _cards(store)) if (g.key != bench().key) _first(g)];

  test('the first set adds that exercise; a CHALK row only selects; one exercise once; kept on the phone', () async {
    final (store, prefs) = await newStore();
    expect(store.todayIds, isEmpty);
    final a = _first(_cards(store)[3]), b = _first(_cards(store)[7]);
    logSet(store, a);
    logSet(store, a);
    expect(store.todayIds, [a]);
    addCard(store, b);
    addCard(store, a); // already there
    expect(store.todayIds, [a, b]);
    expect(store.pickedCard, a);
    // Saved in the open session (D150).
    expect(jsonDecode(prefs.getString(LogStore.openSessionKey)!)['moves'], [a, b]);
    // Taking the sets back does not drop it (no remove gesture). With no set
    // left it is a draft again (D422); a one-off draft is not kept (D455).
    store.removeSet(a);
    store.removeSet(a);
    expect(store.todayIds, [a, b]);
    expect(store.started, isFalse);
    expect(prefs.containsKey(LogStore.openSessionKey), isFalse);
    final again = LogStore(prefs, clock: () => now);
    expect(again.todayIds, isEmpty);
  });

  test('two variations of one move are both in Today, each its own carousel card; sets and critical stay per move, every set earns (D491)', () async {
    final (store, _) = await newStore();
    final g = bench(), x = g.variants[0].id, y = g.variants[1].id;
    addCard(store, x);
    addCard(store, y);
    expect(store.todayIds, [x, y]);
    expect(store.inToday(x) && store.inToday(y), isTrue);
    expect(store.inToday(g.variants[2].id), isFalse);
    expect(store.carousel.map((e) => e.id), [x, y]);
    expect(store.carousel.map((e) => e.card.key), [g.key, g.key]);
    // Sets go to each variation; the card count of the move is the sum.
    for (var i = 0; i < 7; i++) {
      logSet(store, x);
    }
    for (var i = 0; i < 6; i++) {
      logSet(store, y);
    }
    expect((store.setsToday(x), store.setsToday(y), store.groupSetsToday(g.key)), (7, 6, 13));
    // No cap (D491): each set of each card pays.
    expect(store.xpToday(x) + store.xpToday(y), store.groupXpToday(g.key));
    expect(store.xpToday(x), greaterThanOrEqualTo(7 * 10));
    expect(store.xpToday(y), greaterThanOrEqualTo(6 * 10));
    logSet(store, y);
    expect(store.lastSetCritical(y), isCritical(store.openSession!.id, g.key, 14)); // set 14 of the move
  });

  test('"+" on one variation marks only that one; the others stay out of Today', () async {
    final (store, _) = await newStore();
    store.setChalk({'pattern.pull', 'move.fly'});
    final rows = ChalkIndex.of(exerciseCatalog).results(store.chalk);
    final card = rows.first.card;
    final same = rows.where((r) => r.card.key == card.key).toList();
    expect(same.length, greaterThan(1), reason: 'pull + fly gives several variations of one move');
    addCard(store, same[1].exercise.id);
    expect([for (final r in rows) store.inToday(r.exercise.id)], [for (final r in rows) r.exercise.id == same[1].exercise.id]);
  });

  test('FORGE IT adds the forged move to the workout; from HOME it is picked (D152)', () async {
    final (store, _) = await newStore();
    final move = store.forge({'tool.kettlebell', 'move.pulldown'}, 'lats', null);
    expect(store.started, isFalse);
    expect(store.todayIds, [move.id]);
    startWorkout(store, [others(store)[0]]);
    final again = store.forge({'tool.kettlebell', 'move.press'}, 'lats', null);
    expect(store.todayIds.last, again.id);
    expect(store.carousel.last.id, again.id);
  });

  test('the carousel (D82): only the Today exercises, with all their card\'s exercises; no catalog, filters or search after them', () async {
    final (store, _) = await newStore();
    expect(store.carousel, isEmpty);
    final cards = _cards(store).map((g) => g.key).toList();
    final a = _first(_cards(store)[5]), b = _first(_cards(store)[2]);
    addCard(store, a);
    addCard(store, b);
    expect(store.carousel.map((e) => e.card.key), [cards[5], cards[2]]);
    // A CHALK search changes nothing.
    store.setChalk({'move.press', 'tool.barbell'});
    expect(store.carousel.map((e) => e.id), [a, b]);
    // A card keeps all the exercises of its move: none is greyed by class (D89).
    final mine = exerciseCatalog.byKey[cards[5]]!;
    expect(store.carousel.first.card.variants.map((e) => e.id), mine.variants.map((e) => e.id));
  });

  test('delete (D82): the exercise leaves Today; with sets, its sets and their XP go too; another variation keeps its sets', () async {
    final (store, prefs) = await newStore();
    final a = others(store)[0], b = others(store)[1];
    final g = bench(), x = g.variants[0].id, y = g.variants[1].id;
    addCard(store, a);
    addCard(store, b);
    addCard(store, x);
    addCard(store, y);
    // No sets: straight out; the carousel goes to the card in its place.
    store.addToToday(b);
    store.setPickedCard(b); // the lifter taps its row (before the first set an add keeps the open set, D500)
    store.removeExercise(b);
    expect(store.todayIds, [a, x, y]);
    expect(store.pickedCard, x);
    // With sets: only that variation's sets go, and their XP.
    logSet(store, a);
    logSet(store, x);
    final xp = store.totalXp;
    logSet(store, y);
    logSet(store, y);
    expect(store.totalXp, greaterThan(xp));
    store.addToToday(y);
    store.removeExercise(y);
    expect(store.todayIds, [a, x]);
    expect((store.setsToday(y), store.setsToday(x), store.setsToday(a)), (0, 1, 1));
    expect(store.totalXp, xp);
    expect(store.pickedCard, x); // the one before
    // Saved: a new app has the same Today.
    expect(LogStore(prefs, clock: () => now).todayIds, [a, x]);
    // The last ones: the workout goes, no XP from today, no card picked. HOME
    // shows the draft of the picks again (D151).
    store.removeExercise(x);
    store.removeExercise(a);
    expect(store.started, isFalse);
    expect(store.todayIds, isEmpty); // the one-off card is not kept (D455)
    expect(store.openSession, isNull);
    expect(store.totalXp, 0);
    expect(store.pickedCard, isNull);
  });

  test('the date ends nothing: the next day the workout is still open; FINISH, then LAST TIME AGAIN opens the moves done, no sets', () async {
    final (store, prefs) = await newStore();
    final a = others(store)[0], b = others(store)[1];
    final g = bench(), x = g.variants[0].id, y = g.variants[1].id;
    logSet(store, a);
    addCard(store, b); // 0 sets
    logSet(store, x);
    logSet(store, y);
    logSet(store, y);
    expect(store.todayIds, [a, b, x, y]);
    now = DateTime(2026, 11, 22, 7); // the next day (Q37)
    expect(store.todayIds, [a, b, x, y]);
    expect(LogStore(prefs, clock: () => now).todayIds, [a, b, x, y]);
    store.finishWorkout();
    // HOME opens LAST TIME as a draft (no plan, D375).
    expect(store.started, isFalse);
    expect(store.cardKey, LogStore.lastKey);
    final s = store.history.single;
    expect(s.date, '2026-11-21');
    expect(store.sessionMoves(s).map((e) => e.id), [a, x, y]); // b had no sets; both bench variations
    store.openCard(LogStore.lastKey);
    expect(store.todayIds, [a, x, y]);
    expect(store.openSession, isNull); // no sets copied
    expect(store.history.single.totalSets, 4); // the past session is untouched
    expect(store.carousel.map((e) => e.id), [a, x, y]);
    expect(store.pickedCard, a);
  });

  test('the old Today (today_v1, today_v2) and the old sessions by day are not read', () async {
    final g = bench(), done = exerciseCatalog.byKey['move:squat']!.variants[1].id;
    final old = <String, Object>{
      'sessions_v3': jsonEncode({
        '2026-11-21': {
          'exercises': [
            {'exerciseId': done, 'sets': 2},
          ],
        },
      }),
      'today_v1': jsonEncode({'date': '2026-11-21', 'cards': [g.key]}),
      'today_v2': jsonEncode({'date': '2026-11-21', 'exercises': [done]}),
    };
    now = DateTime(2026, 11, 21, 10);
    SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile.toJson()), ...old});
    final prefs = await SharedPreferences.getInstance();
    final store = LogStore(prefs, clock: () => now);
    expect(store.started, isFalse);
    expect(store.history, isEmpty);
    expect(store.todayIds, isEmpty);
    expect(store.totalXp, 0);
    for (final MapEntry(:key, :value) in old.entries) {
      expect(prefs.getString(key), value, reason: key);
    }
  });

  testWidgets('the TRAS + FLUTURĂRI bug: "+" on one fly marks only that row TODAY; its card shows that variation', (t) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 2.75;
    t.view.padding = const FakeViewPadding(top: 110, bottom: 146);
    addTearDown(t.view.reset);
    final (store, _) = await newStore();
    // CHALK from a started workout (from HOME an add only picks, D152).
    final x0 = others(store)[0];
    startWorkout(store, [x0]);
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
    store.setChalk({'pattern.pull', 'move.fly'});
    await t.pump();
    await openChalkSheet(t);
    await _frames(t, 10);
    final rows = ChalkIndex.of(exerciseCatalog).results(store.chalk);
    final card = rows.first.card;
    final same = rows.where((r) => r.card.key == card.key).toList();
    expect(same.length, greaterThan(1));
    final hopA = _chipFrom(card, card.variants.first), pick = hopA.id;
    final add = find.byKey(ValueKey('chalk-add-${card.key}'));
    // A chip tap selects the variation; the card button adds that one.
    final chipA = find.descendant(of: find.byKey(ValueKey('chalk-card-${card.key}')), matching: find.byKey(ValueKey(hopA.chip)));
    await t.ensureVisible(chipA);
    await t.pump();
    await t.tap(chipA);
    await _frames(t, 4);
    expect(find.byKey(ValueKey('chalk-result-add-$pick')), findsOneWidget);
    await t.ensureVisible(add);
    await t.pump();
    await t.tap(add);
    await _frames(t, 6);
    expect(store.todayIds, [x0, pick]);
    // Added (D144): CHALK stays on the list, the same card shows IN TODAY.
    expect(store.chalk, {'pattern.pull', 'move.fly'});
    expect(find.byKey(const ValueKey('chalk-results-view')), findsOneWidget);
    expect(find.byKey(ValueKey('chalk-result-today-$pick')), findsOneWidget);
    expect(find.byKey(ValueKey('chalk-result-add-$pick')), findsNothing);
    // A second variation of the same move: both in Today.
    final hopB = _chipFrom(card, card.variants.firstWhere((v) => v.id == pick)), also = hopB.id;
    await t.tap(find.descendant(of: find.byKey(ValueKey('chalk-card-${card.key}')), matching: find.byKey(ValueKey(hopB.chip))));
    await _frames(t, 4);
    expect(find.byKey(ValueKey('chalk-result-add-$also')), findsOneWidget);
    await t.tap(add);
    await _frames(t, 6);
    expect(store.todayIds, [x0, pick, also]);
    expect(t.takeException(), isNull);
  });

  testWidgets('a CHALK chip selects a variation (not in Today); ADD adds it and the sheet stays; DONE closes; TODAY mark after a set', (t) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 2.75;
    t.view.padding = const FakeViewPadding(top: 110, bottom: 146);
    addTearDown(t.view.reset);
    final (store, _) = await newStore();
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
    store.setChalk({'move.press', 'tool.dumbbell'});
    await t.pump();
    await openChalkSheet(t);
    await _frames(t, 10);
    final cards = ChalkIndex.of(exerciseCatalog).search(store.chalk);
    final g = cards.firstWhere((c) => c.variants.length > 1), hopC = _chipFrom(g, g.variants.first), id = hopC.id;
    final chipC = find.descendant(of: find.byKey(ValueKey('chalk-card-${g.key}')), matching: find.byKey(ValueKey(hopC.chip)));
    await t.ensureVisible(chipC);
    await t.pump();
    await t.tap(chipC);
    await _frames(t, 4);
    expect(store.todayIds, isEmpty); // selected, not added
    expect(find.byKey(ValueKey('chalk-result-today-$id')), findsNothing);
    // The first set puts it in Today (D79): the button shows the state.
    logSet(store, id);
    await _frames(t, 4);
    expect(store.todayIds, [id]);
    expect(find.byKey(ValueKey('chalk-result-today-$id')), findsOneWidget);
    // DONE closes the sheet.
    await t.tap(find.byKey(const ValueKey('chalk-back-today')));
    await _frames(t, 20);
    expect(find.byKey(const ValueKey('chalk-results')), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('moves added from HOME do not start a workout: the draft card of the picks; LOG SET starts it (D152, D422)', (t) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 2.75;
    t.view.padding = const FakeViewPadding(top: 110, bottom: 146);
    addTearDown(t.view.reset);
    final (store, prefs) = await newStore();
    final a = _first(_cards(store)[0]), b = _first(_cards(store)[4]);
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
    // NO PLAN, ADD EXERCISE: CHALK; two moves are added there (the CHALK
    // "+" is LogStore.addToToday), then DONE.
    await t.ensureVisible(find.byKey(const ValueKey('today-open-chalk')));
    await t.tap(find.byKey(const ValueKey('today-open-chalk')));
    await _frames(t, 10);
    expect(find.byKey(const ValueKey('chalk-back-today')), findsOneWidget);
    store.addToToday(a);
    store.addToToday(b);
    await t.pump();
    await t.tap(find.byKey(const ValueKey('chalk-back-today')));
    await _frames(t, 20);
    // HOME: not started; the draft card holds the picked moves.
    expect(store.started, isFalse);
    expect(prefs.containsKey(LogStore.openSessionKey), isFalse);
    expect(store.todayIds, [a, b]);
    // No plan and no history: the picks are DAY 1 of a plan (D455).
    expect(t.widget<Text>(find.byKey(const ValueKey('day-title'))).data, 'DAY 1');
    expect(store.plan!.days.single.exercises, [a, b]);
    expect(find.byKey(const ValueKey('today-empty-card')), findsNothing);
    for (final id in [a, b]) {
      expect(section(id), findsOneWidget, reason: id);
      expect(inSection(id, 'set-rows'), findsOneWidget, reason: id);
    }
    expect(find.byKey(const ValueKey('today-open-chalk')), findsOneWidget); // the end of the list (D451)
    expect(find.byKey(const ValueKey('complete-quest')), findsNothing);
    // LOG SET: the workout with the picked moves and 1 set.
    await setReps(t);
    await t.tap(find.byKey(const ValueKey('dialogue-done')));
    await _frames(t, 70);
    expect(store.started, isTrue);
    expect(store.todayIds, [a, b]);
    expect(store.openSession!.totalSets, 1);
    expect(find.byKey(const ValueKey('complete-quest')), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  Future<LogStore> openApp(WidgetTester t, [void Function(LogStore store)? seed]) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 2.75;
    t.view.padding = const FakeViewPadding(top: 110, bottom: 146);
    addTearDown(t.view.reset);
    final (store, _) = await newStore();
    seed?.call(store);
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
    if (find.byKey(const ValueKey('intro-card')).evaluate().isNotEmpty) {
      await t.pump(const Duration(milliseconds: 4100)); // a tap would go through it: wait
      await _frames(t, 4);
    }
    return store;
  }

  testWidgets('an empty Today (D82): no catalog card, OPEN CHALK opens CHALK; no tag row', (t) async {
    final store = await openApp(t);
    // No plan, no workouts: the empty one-off card (D375).
    expect(find.byKey(const ValueKey('today-empty-card')), findsOneWidget);
    expect(find.byKey(const ValueKey('today-build-plan')), findsOneWidget);
    expect(find.byKey(const ValueKey('today-open-chalk')), findsOneWidget);
    expect(kPrefix('section-'), findsNothing, reason: 'no exercise of the catalog ${_cards(store).first.key}');
    expect(find.byKey(const ValueKey('world-object')), findsNothing); // nothing to add a set to
    // No floor band: the panel takes all the room under the world, like a
    // full card (at least the 240 px the layout keeps for it).
    expect(t.getRect(find.byKey(const ValueKey('exercise-part'))).height, greaterThanOrEqualTo(240));
    for (final k in ['filter-body', 'filter-favorites', 'class-label', 'workout-filters']) {
      expect(find.byKey(ValueKey(k)), findsNothing, reason: k);
    }
    await t.tap(find.byKey(const ValueKey('today-open-chalk')));
    await _frames(t, 10);
    expect(find.byKey(const ValueKey('chalk-back-today')), findsOneWidget); // the CHALK sheet
    expect(t.takeException(), isNull);
  });

  testWidgets('the list ends with + ADD EXERCISE, after the exercises; its button opens CHALK', (t) async {
    late String a, b;
    final store = await openApp(t, (s) {
      a = _first(_cards(s)[0]);
      b = _first(_cards(s)[1]);
      addCard(s, a);
      addCard(s, b);
      s.addToToday(a);
    });
    final add = find.byKey(const ValueKey('today-open-chalk'));
    expect(find.byKey(const ValueKey('filter-chalk')), findsNothing);
    expect(add, findsOneWidget);
    expect(t.getRect(add).top, greaterThan(t.getRect(section(b)).bottom));
    expect(find.byKey(const ValueKey('card-counter')), findsNWidgets(2)); // one per exercise, none on the end
    expect(find.byKey(const ValueKey('today-sq-0')), findsNothing); // no dots (D277)
    // A card (D504): the one line, the same width as an exercise card.
    expect(find.descendant(of: add, matching: find.text('TAP FOR NEW EXERCISE')), findsOneWidget);
    expect(find.text('+ ADD EXERCISE'), findsNothing);
    expect(find.descendant(of: add, matching: find.byType(Text)), findsOneWidget, reason: 'no second line');
    expect(t.getRect(add).width, t.getRect(find.byKey(const ValueKey('exercise-card')).first).width + 20, reason: 'frame of an exercise card, with its room');
    await t.ensureVisible(add);
    await t.pump();
    await t.tap(add);
    await _frames(t, 10);
    expect(find.byKey(const ValueKey('chalk-sheet')), findsOneWidget);
    expect(store.todayIds, [a, b]);
    expect(t.takeException(), isNull);
  });

  testWidgets('Today shows only its exercises: the list, then + ADD EXERCISE, no catalog after them', (t) async {
    late List<String> ids;
    final store = await openApp(t, (s) {
      ids = [_first(_cards(s)[3]), _first(_cards(s)[8])];
      for (final id in ids) {
        addCard(s, id);
      }
      s.addToToday(ids.first);
    });
    expect(kPrefix('section-'), findsNWidgets(2));
    expect(find.byKey(const ValueKey('today-empty-card')), findsNothing);
    final end = find.byKey(const ValueKey('today-open-chalk'));
    expect(end, findsOneWidget);
    expect(t.getRect(section(ids[1])).top, moreOrLessEquals(t.getRect(section(ids[0])).bottom, epsilon: 1));
    expect(t.getRect(end).top, greaterThan(t.getRect(section(ids[1])).bottom));
    expect(store.carousel.length, 2);
    expect(t.takeException(), isNull);
  });

  testWidgets('two variations of one move: two cards, each with its own sets (D490)', (t) async {
    final g = bench(), x = g.variants[0].id, y = g.variants[1].id;
    final store = await openApp(t, (s) {
      addCard(s, x);
      addCard(s, y);
      s.addToToday(x);
    });
    expect(find.descendant(of: section(x), matching: find.text('1 / 2')), findsOneWidget);
    expect(find.descendant(of: section(y), matching: find.text('2 / 2')), findsOneWidget);
    await t.ensureVisible(inSection(y, 'set-row-0'));
    await t.pump();
    await t.tap(inSection(y, 'set-row-0')); // the second one is open (D443)
    await _frames(t, 10);
    expect(store.pickedCard, y);
    // LOG SET adds the set to the open exercise.
    await setReps(t);
    await t.tap(find.byKey(const ValueKey('dialogue-done')));
    await _frames(t, 70);
    expect(store.todayIds, [x, y]);
    expect((store.setsToday(x), store.setsToday(y)), (0, 1));
    expect(t.takeException(), isNull);
  });

  testWidgets('remove (D479): no sets, straight out; with sets, a dialog first (KEEP keeps all, REMOVE takes the sets and XP)', (t) async {
    late String a, b;
    final store = await openApp(t, (s) {
      a = _first(_cards(s)[0]);
      b = _first(_cards(s)[1]);
      addCard(s, a);
      addCard(s, b);
      s.addToToday(b);
    });
    final handle = t.ensureSemantics();
    // b has no sets and is not the only one: no question.
    expect(await titleAction(t, b, 'REMOVE'), isTrue);
    await _frames(t, 10);
    expect(find.byKey(const ValueKey('today-remove-dialog')), findsNothing);
    expect(store.todayIds, [a]);
    expect(section(a), findsOneWidget);
    expect(section(b), findsNothing);
    // a has 2 sets: the dialog asks.
    final xp0 = store.totalXp;
    logSet(store, a);
    logSet(store, a);
    await _frames(t, 4);
    expect(store.setsToday(a), 2);
    expect(await titleAction(t, a, 'REMOVE'), isTrue);
    await _frames(t, 10);
    expect(find.byKey(const ValueKey('today-remove-dialog')), findsOneWidget);
    expect(find.text('ITS 2 SETS GO TOO.'), findsOneWidget);
    // KEEP is the secondary button: readable night ink on sky, in both themes.
    final keep = find.byKey(const ValueKey('today-remove-cancel'));
    final keepText = t.widget<Text>(find.descendant(of: keep, matching: find.byType(Text)));
    final style = DefaultTextStyle.of(t.element(find.descendant(of: keep, matching: find.byType(Text)))).style.merge(keepText.style);
    final fill = (t.widget<AnimatedContainer>(find.descendant(of: keep, matching: find.byType(AnimatedContainer))).decoration! as BoxDecoration).color!;
    final l1 = fill.computeLuminance(), l2 = style.color!.computeLuminance();
    expect((max(l1, l2) + 0.05) / (min(l1, l2) + 0.05), greaterThan(4.5));
    await t.tap(find.byKey(const ValueKey('today-remove-cancel')));
    await _frames(t, 10);
    expect(store.todayIds, [a]);
    expect(store.setsToday(a), 2);
    expect(await titleAction(t, a, 'REMOVE'), isTrue);
    await _frames(t, 10);
    await t.tap(find.byKey(const ValueKey('today-remove-confirm')));
    await _frames(t, 10);
    expect(find.byKey(const ValueKey('today-remove-dialog')), findsNothing);
    expect(store.setsToday(a), 0);
    expect(store.totalXp, xp0);
    // The last card gone: the session ended like CANCEL; the one-off card is
    // empty again (D151, D455).
    expect(store.started, isFalse);
    expect(store.todayIds, isEmpty);
    expect(section(a), findsNothing);
    expect(find.byKey(const ValueKey('complete-quest')), findsNothing);
    handle.dispose();
    expect(t.takeException(), isNull);
  });
}
