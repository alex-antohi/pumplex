// A workout is a session (D150, D151, D160, docs/data-schema.md §7.2,
// §7.8): START WORKOUT opens one, FINISH makes it a past session, CANCEL
// deletes it with its sets. The calendar date does not end it.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/exercises.dart';
import 'fixtures/started.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/game/plan.dart';
import 'package:gym_app/game/rules.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/store.dart';

const _profile = Profile(character: Character(), classId: 'cablemancer', difficultyId: 'sofa', areaId: 'gainsgard');

void main() {
  setUpAll(() {
    exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync());
    I18n.instance.useJson({for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()});
  });

  late SharedPreferences prefs;
  late DateTime now;
  late List<String> ids;

  LogStore open() => LogStore(prefs, clock: () => now);

  setUp(() async {
    SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile.toJson())});
    prefs = await SharedPreferences.getInstance();
    now = DateTime(2026, 11, 30, 10);
    // Three moves of three different cards (the set cap counts per card).
    final seen = <String>{};
    ids = [
      for (final e in exerciseCatalog.all)
        if (seen.add(exerciseCatalog.groupKeyOf(e.id))) e.id,
    ].take(3).toList();
  });

  test('NOT STARTED: an empty draft, nothing saved; the first set starts the workout, its UNDO goes back (D374, D380)', () {
    final store = open();
    expect(store.started, isFalse);
    expect(store.todayIds, isEmpty);
    expect(store.openSession, isNull);
    expect(prefs.containsKey(LogStore.openSessionKey), isFalse);
    store.addSet(ids[0]);
    expect(store.started, isTrue);
    expect(prefs.containsKey(LogStore.openSessionKey), isTrue);
    store.undoNewestSet();
    expect(store.started, isFalse);
    expect(store.totalXp, 0);
    expect(prefs.containsKey(LogStore.openSessionKey), isFalse);
  });

  test('FINISH: the session becomes a past session; a new workout the same day starts with 0 sets', () {
    final store = open();
    startWorkout(store, [ids[0], ids[1]], {ids[0]: 2, ids[1]: 1});
    expect(store.started, isTrue);
    expect(prefs.containsKey(LogStore.openSessionKey), isTrue);
    final xp = store.totalXp;
    expect(store.finishWorkout(), isTrue);
    expect(store.started, isFalse);
    expect(store.cardKey, LogStore.lastKey); // the draft of LAST TIME (no plan)
    expect(store.todayIds, [ids[0], ids[1]]);
    expect(prefs.containsKey(LogStore.openSessionKey), isFalse);
    expect(store.history.single.totalSets, 3);
    expect(store.history.single.endedAt, isNotNull);
    expect(store.totalXp, xp);
    // After a restart: not started, the past session stays.
    final again = open();
    expect(again.started, isFalse);
    expect(again.history.single.totalSets, 3);
    // The same day again: the cards open with no sets (D150).
    now = now.add(const Duration(hours: 1));
    startWorkout(again, [ids[0]]);
    expect(again.setsToday(ids[0]), 0);
    again.addSet(ids[0]);
    expect(again.openSession!.totalSets, 1);
    expect(again.history.single.totalSets, 3);
  });

  test('FINISH with no set saves nothing (Q35)', () {
    final store = open();
    startWorkout(store, [ids[0]]);
    expect(store.finishWorkout(), isFalse);
    expect(store.started, isFalse);
    expect(store.history, isEmpty);
    expect(prefs.containsKey(LogStore.sessionsKey), isFalse);
  });

  test('CANCEL deletes only the open session and its XP; a finished workout of the day stays (D151)', () {
    final store = open();
    startWorkout(store, [ids[0]], {ids[0]: 3});
    store.finishWorkout();
    final xp = store.totalXp;
    now = now.add(const Duration(hours: 2));
    startWorkout(store, [ids[1]], {ids[1]: 4});
    expect(store.totalXp, greaterThan(xp));
    store.cancelWorkout();
    expect(store.started, isFalse);
    expect(store.totalXp, xp);
    expect(store.history.single.totalSets, 3);
  });

  test('CANCEL keeps the picked moves: HOME shows their card again (Q22)', () {
    final store = open();
    store.addToToday(ids[0]);
    store.addToToday(ids[1]);
    expect(store.started, isFalse); // a pick from HOME starts nothing (D152)
    expect(store.pickedMoves, [ids[0], ids[1]]);
    store.openCard(LogStore.freeKey);
    expect(store.todayIds, [ids[0], ids[1]]);
    store.addSet(ids[0]);
    expect(store.openSession!.from?.kind, 'picked');
    store.cancelWorkout();
    expect(store.pickedMoves, [ids[0], ids[1]]);
    expect(store.totalXp, 0);
    // FINISH with a set: nothing is picked any more.
    store.openCard(LogStore.freeKey);
    store.addSet(ids[0]);
    store.finishWorkout();
    expect(store.pickedMoves, isEmpty);
    expect(prefs.containsKey(LogStore.pickedMovesKey), isFalse);
  });

  test('the picked moves survive a restart', () {
    final store = open();
    store.addToToday(ids[0]);
    expect(open().pickedMoves, [ids[0]]);
    expect(open().started, isFalse);
  });

  test('CANCEL after a level up: the level goes back; earned again it is a level up again (Q21, Q41)', () {
    final store = open();
    startWorkout(store, [ids[0], ids[1], ids[2]]);
    final before = levelFor(store.totalXp).level;
    var n = 0;
    while (levelFor(store.totalXp).level == before) {
      store.addSet(ids[n++ % 3]);
    }
    expect(levelFor(store.totalXp).level, before + 1);
    store.cancelWorkout();
    expect(levelFor(store.totalXp).level, before);
    startWorkout(store, [ids[0], ids[1], ids[2]]);
    while (levelFor(store.totalXp).level == before) {
      store.addSet(ids[n++ % 3]);
    }
    expect(levelFor(store.totalXp).level, before + 1);
  });

  test('D160: each session gets +50 for its first set and its own 10-set cap', () {
    final store = open();
    startWorkout(store, [ids[0]], {ids[0]: 12});
    store.finishWorkout();
    now = now.add(const Duration(hours: 3));
    startWorkout(store, [ids[0]], {ids[0]: 12});
    store.finishWorkout();
    final sessions = store.history;
    expect(sessions.length, 2);
    expect(sessions.map((s) => s.date).toSet(), {'2026-11-30'});
    expect(store.xpEvents.where((e) => e.source == 'session').length, 2);
    // Set 11 and 12 give 0 in each session (xpForSet is 0 past the cap).
    final ten = <int>[];
    for (final s in sessions) {
      var xp = 0;
      for (var k = 1; k <= 12; k++) {
        xp += xpForSet(setNumber: k, critical: isCritical(s.id, exerciseCatalog.groupKeyOf(ids[0]), k));
      }
      ten.add(xp + xpFirstSetOfSession);
      expect(store.xpOfSession(s), xp + xpFirstSetOfSession);
    }
    expect(store.totalXp, ten[0] + ten[1]);
  });

  test('a session over midnight stays open after a restart and shows under its start day (Q37, Q38)', () {
    now = DateTime(2026, 11, 30, 23, 50);
    final store = open();
    startWorkout(store, [ids[0]], {ids[0]: 1});
    now = DateTime(2026, 12, 1, 0, 10);
    final next = open();
    expect(next.started, isTrue);
    expect(next.todayIds, [ids[0]]);
    expect(next.setsToday(ids[0]), 1);
    next.addSet(ids[0]);
    expect(next.setsToday(ids[0]), 2);
    next.finishWorkout();
    expect(next.history.single.date, '2026-11-30');
    expect(next.history.single.totalSets, 2);
  });

  test('the trash on the last card ends the session like CANCEL, with no confirm', () {
    final store = open();
    startWorkout(store, [ids[0], ids[1]], {ids[0]: 2, ids[1]: 1});
    store.removeFromToday(ids[0]);
    expect(store.started, isTrue);
    expect(store.setsToday(ids[1]), 1);
    store.removeFromToday(ids[1]);
    expect(store.started, isFalse);
    expect(store.totalXp, 0);
    expect(store.history, isEmpty);
    expect(prefs.containsKey(LogStore.openSessionKey), isFalse);
  });

  test('the trash on the only card with sets takes the workout back to a draft (D374)', () {
    final store = open();
    startWorkout(store, [ids[0], ids[1]], {ids[0]: 2});
    store.removeFromToday(ids[0]);
    expect(store.started, isFalse);
    expect(store.todayIds, [ids[1]]);
    expect(store.totalXp, 0);
    expect(prefs.containsKey(LogStore.openSessionKey), isFalse);
  });

  test('the app dies between the two writes of FINISH: the next start drops the open key; no set counts twice', () {
    final store = open();
    startWorkout(store, [ids[0]], {ids[0]: 2});
    final openText = prefs.getString(LogStore.openSessionKey)!;
    store.finishWorkout();
    final xp = store.totalXp;
    // As if the open key were never deleted.
    prefs.setString(LogStore.openSessionKey, openText);
    final again = open();
    expect(again.started, isFalse);
    expect(prefs.containsKey(LogStore.openSessionKey), isFalse);
    expect(again.totalXp, xp);
    expect(again.history.single.totalSets, 2);
  });

  test('after FINISH, NEXT UP is the plan day after the one just done', () {
    final store = open();
    store.setPlan(Plan(starterCycle('cablemancer', 0)));
    final days = store.plan!.days;
    store.openCard(days[0].id);
    store.addSet(store.todayIds.first);
    expect(store.openSession!.from?.planDayId, days[0].id);
    expect(store.nextPlanDay?.id, days[0].id); // the open session does not count
    store.finishWorkout();
    expect(store.nextPlanDay?.id, days[1].id);
    expect(store.questOptions.first.id, days[1].id);
  });

  test('UNDO (D155): the newest set of any move goes, in the order logged; the order survives a restart', () {
    final store = open();
    startWorkout(store, [ids[0], ids[1]]);
    store.addSet(ids[0]);
    store.addSet(ids[1]);
    store.addSet(ids[0]);
    store.addSet(ids[1]);
    expect(store.openSession!.setOrder, [ids[0], ids[1], ids[0], ids[1]]);
    expect(store.newestSetId, ids[1]);
    // A restart (or a visit to PROFILE) keeps the order: it is saved.
    final again = open();
    expect(again.newestSetId, ids[1]);
    expect(again.undoNewestSet(), ids[1]);
    expect(again.undoNewestSet(), ids[0]);
    expect((again.setsToday(ids[0]), again.setsToday(ids[1])), (1, 1));
    expect(again.openSession!.setOrder, [ids[0], ids[1]]);
    // The hold on one card takes that card's last set, and the order follows.
    again.removeSet(ids[0]);
    expect(again.openSession!.setOrder, [ids[1]]);
    expect(again.undoNewestSet(), ids[1]);
    expect(again.undoNewestSet(), isNull);
    // UNDO of the only set: a draft again, with its cards (D380).
    expect(again.started, isFalse);
    expect(again.todayIds, [ids[0], ids[1]]);
    expect(prefs.containsKey(LogStore.openSessionKey), isFalse);
  });

  test('two sessions on one day are two rows of PAST SESSIONS, newest first', () {
    final store = open();
    startWorkout(store, [ids[0]], {ids[0]: 1});
    store.finishWorkout();
    now = now.add(const Duration(minutes: 30));
    startWorkout(store, [ids[1]], {ids[1]: 2});
    store.finishWorkout();
    final h = store.history;
    expect(h.length, 2);
    expect(h.first.totalSets, 2);
    expect(h.first.id, isNot(h.last.id));
    expect(store.sessionById(h.last.id)!.totalSets, 1);
  });
}
