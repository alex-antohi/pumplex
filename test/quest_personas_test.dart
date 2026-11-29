// Simulated users over 21 days: plan cycle, quests, paste, reroll, backup.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/game/paste.dart';
import 'package:gym_app/game/plan.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/store.dart';

Profile _profile(String c, String m) => Profile(
      character: const Character(sex: 'female', height: 80, muscle: 100, fat: 0),
      classId: c,
      difficultyId: m,
      areaId: 'gainsgard',
    );

/// A store on one prefs object with a clock that moves. [open] simulates an app restart.
class Sim {
  Sim._(this.prefs, this.now);
  final SharedPreferences prefs;
  DateTime now;
  late LogStore s;

  static Future<Sim> create(String c, String m) async {
    SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile(c, m).toJson())});
    final sim = Sim._(await SharedPreferences.getInstance(), DateTime(2026, 11, 1, 10));
    sim.open();
    return sim;
  }

  LogStore open() => s = LogStore(prefs, clock: () => now);

  /// Day [n] (1 based, November) at [hour]:[min]; restarts the app.
  LogStore day(int n, {int hour = 10, int min = 0}) {
    now = DateTime(2026, 11, n, hour, min);
    return open();
  }

  void sets(Iterable<String> ids, int n) {
    for (final id in ids.toList()) {
      for (var i = 0; i < n; i++) {
        s.addSet(id);
      }
    }
  }
}

void main() {
  setUpAll(() {
    exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync());
    I18n.instance.useJson({for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()});
  });

  test('Ioana: Scrapper, Sofa, BUILD ME ONE, trains 1 4 6, skips 10 days, 17 20', () async {
    final sim = await Sim.create('scrapper', 'sofa');
    var s = sim.s;
    s.setPlan(Plan(starterCycle('scrapper', 0)));
    s.setPlanAsked();
    expect(s.plan!.days.map((d) => d.kind), ['fullA', 'fullB']);
    final trained = {1, 4, 6, 17, 20};
    var k = 0, lastXp = 0;
    for (var d = 1; d <= 21; d++) {
      s = sim.day(d);
      final want = 'd${k % 2 + 1}';
      expect(s.questOptions, isNotEmpty, reason: 'day $d');
      expect(s.nextPlanDay!.id, want, reason: 'day $d (rest days keep the pointer)');
      expect(s.questOptions.first.id, want);
      expect(s.totalXp, greaterThanOrEqualTo(lastXp), reason: 'day $d');
      lastXp = s.totalXp;
      if (!trained.contains(d)) continue;
      expect(s.todayIds, isEmpty);
      s.acceptQuest(want);
      expect(s.todayIds.length, daySize(0));
      expect(s.questToday!.id, want);
      var n = 2;
      for (final id in s.todayIds.toList()) {
        for (var i = 0; i < n; i++) {
          s.addSet(id);
        }
        n = n == 2 ? 3 : 2;
      }
      final xp = s.totalXp;
      expect(xp, greaterThan(lastXp));
      s.completeQuest();
      expect(s.questDoneToday, isTrue);
      expect(s.totalXp, xp, reason: 'no quest-done bonus');
      lastXp = xp;
      k++;
    }
    expect(k, 5);
    expect(sim.day(21).nextPlanDay!.id, 'd2'); // 5 trained days: d1 d2 d1 d2 d1 -> d2
  });

  test('Radu: Paladin Pain, pasted upper/lower plan, off-plan day, swap + KEEP, backup', () async {
    final sim = await Sim.create('paladin', 'pain');
    var s = sim.s;
    const text = '''
Upper A
Bench Press 4x8
Barbell Row 4x8
Overhead Press 3x10
Lat Pulldown 3x10
Bicep Curl 3x12
Tricep Pushdown 3x12

Lower A
Back Squat 4x6
Romanian Deadlift 3x8
Lunges 3x10
Leg Curl 3x12
Calf Raise 4x15
Plank 3x60s

Upper B
Incline Dumbbell Press 4x10
Pull Up 4x8
Dumbbell Shoulder Press 3x10
Seated Cable Row 3x10
Lateral Raise 3x15
Hammer Curl 3x12

Lower B
Deadlift 3x5
Front Squat 3x8
Bulgarian Split Squat 3x10
Hip Thrust 3x10
Seated Calf Raise 4x15
Hanging Leg Raise 3x12
''';
    final parsed = parsePlanText(text, fits: s.fitsMyGear);
    expect(parsed.map((p) => p.title), ['Upper A', 'Lower A', 'Upper B', 'Lower B']);
    for (final p in parsed) {
      expect(p.unmatched, isEmpty, reason: '${p.title} ${p.unmatched}');
      expect(p.ids.length, 6, reason: '${p.title}');
    }
    s.setPlan(Plan([
      for (final (i, p) in parsed.indexed)
        PlanDay(id: 'd${i + 1}', kind: dayKindOf([for (final id in p.ids) exerciseCatalog.byId[id]!]), name: p.title, exercises: p.ids),
    ]));
    s.setPlanAsked();
    for (final (i, p) in parsed.indexed) {
      expect(s.questTemplate(s.plan!.days[i]), p.ids, reason: 'template ${p.title}');
    }
    // Mon Tue Thu Fri for 3 weeks; day 9 is off plan.
    final dates = [1, 2, 4, 5, 8, 9, 11, 12, 15, 16, 18, 19];
    var k = 0; // trained plan days so far
    List<String>? kept;
    for (final d in dates) {
      s = sim.day(d);
      if (d == 9) {
        final before = s.nextPlanDay!.id;
        s.acceptSideQuest();
        expect(s.todayIds, isNotEmpty);
        sim.sets(s.todayIds, 2);
        s.completeQuest();
        expect(s.questToday, isNull);
        expect(s.nextPlanDay!.id, before);
        expect(sim.day(10).nextPlanDay!.id, 'd${k % 4 + 1}', reason: 'off-plan day did not move the pointer');
        continue;
      }
      final want = 'd${k % 4 + 1}';
      expect(s.nextPlanDay!.id, want, reason: 'day $d');
      s.acceptQuest(want);
      expect(s.todayIds, s.questTemplate(s.questToday!));
      if (d == 16) {
        expect(want, 'd1');
        final out = s.todayIds[1];
        s.removeFromToday(out);
        final inn = s.sideQuest.firstWhere((x) => !s.todayIds.contains(x) && x != out, orElse: () => '');
        expect(inn, isNotEmpty);
        s.addToToday(inn);
        expect(s.todayDiffersFromQuest, isTrue);
        sim.sets(s.todayIds, 2);
        kept = s.todayIds;
        s.completeQuest();
        s.keepTodayInQuest();
        expect(s.todayDiffersFromQuest, isFalse);
        expect(s.questToday!.exercises, kept);
      } else {
        sim.sets(s.todayIds, 2);
        s.completeQuest();
      }
      k++;
    }
    expect(k, 11);
    // 11 trained days: d1..d4, d1..d3 (4 days), d4, d1 (kept), d2, d3 -> d4 next, then d1.
    s = sim.day(22);
    expect(s.nextPlanDay!.id, 'd4');
    s.acceptQuest('d4');
    sim.sets(s.todayIds, 1);
    s = sim.day(23);
    expect(s.nextPlanDay!.id, 'd1');
    s.acceptQuest('d1');
    expect(s.todayIds, kept, reason: 'KEEP changed the next time d1 comes');
    expect(s.plan!.days.first.exercises, isNot(parsed.first.ids));
    sim.sets(s.todayIds, 1);
    // Backup export -> import into a fresh store.
    final raw = s.backupJson();
    SharedPreferences.setMockInitialValues({});
    final prefs2 = await SharedPreferences.getInstance();
    final fresh = LogStore(prefs2, clock: () => sim.now);
    await fresh.importBackup(raw);
    expect(jsonEncode(fresh.plan!.toJson()), jsonEncode(s.plan!.toJson()));
    expect(fresh.questDays, s.questDays);
    expect(fresh.nextPlanDay!.id, s.nextPlanDay!.id);
    expect(fresh.totalXp, s.totalXp);
    // Quest done survives for a day that was marked.
    sim.now = DateTime(2026, 11, 16, 12);
    final f16 = LogStore(prefs2, clock: () => sim.now);
    expect(f16.questDoneToday, isTrue);
    expect(f16.questToday?.id, 'd1');
  });

  test('Mihai: no plan, LAST TIME, SIDE QUEST, reroll, saveTodayAsDay', () async {
    final sim = await Sim.create('cablemancer', 'sweat');
    var s = sim.s;
    s.setPlanAsked();
    s = sim.day(1);
    expect(s.questOptions, isEmpty);
    expect(s.lastDayQuest, isNull);
    s.acceptSideQuest();
    expect(s.todayIds.length, daySize(2));
    sim.sets(s.todayIds, 2);
    s = sim.day(3);
    expect(s.todayIds, isEmpty);
    final last = s.lastDayQuest;
    expect(last, isNotNull);
    s.copyDay(last!.date);
    expect(s.todayIds.length, last.moves.length);
    // Reroll the first card many times.
    var cur = s.todayIds.first;
    final pat = exerciseCatalog.byId[cur]!.pattern;
    final seen = <String>{cur};
    for (var i = 0; i < 12; i++) {
      expect(s.rerollCard(cur), isTrue, reason: 'reroll $i');
      cur = s.todayIds.first;
      expect(s.fitsMyGear(exerciseCatalog.byId[cur]!), isTrue, reason: cur);
      expect(exerciseCatalog.byId[cur]!.pattern, pat);
      expect(s.todayIds.length, last.moves.length);
      expect({for (final x in s.todayIds) exerciseCatalog.groupKeyOf(x)}.length, s.todayIds.length, reason: 'duplicate after reroll $i');
      seen.add(cur);
    }
    expect(seen.length, greaterThan(2));
    s.addSet(cur);
    expect(s.rerollCard(cur), isFalse);
    expect(s.todayIds.contains(cur), isTrue);
    // Save as a day: creates a plan.
    sim.sets(s.todayIds, 1);
    final d = s.saveTodayAsDay('full');
    expect(d, isNotNull);
    expect(s.plan!.days.length, 1);
    expect(s.questToday!.id, d!.id);
    expect(s.todayDiffersFromQuest, isFalse);
    s = sim.day(5);
    expect(s.todayIds, isEmpty);
    expect(s.nextPlanDay!.id, d.id);
    expect(s.questOptions.first.id, d.id);
    s.acceptQuest(s.nextPlanDay!.id);
    expect(s.todayIds, s.plan!.days.first.exercises);
    // 8 saves on one day (max 7 days).
    s = sim.day(7);
    s.acceptSideQuest();
    var ok = 0;
    for (var i = 0; i < 8; i++) {
      if (s.saveTodayAsDay('full') != null) ok++;
    }
    expect(ok, 6); // 1 existing + 6 = 7
    expect(s.plan!.days.length, 7);
    expect({for (final x in s.plan!.days) x.id}.length, 7);
    expect(s.saveTodayAsDay('full'), isNull);
  });

  group('Edge', () {
    test('user from before plans: no crash, LAST TIME works, seed does nothing', () async {
      final sim = await Sim.create('bruiser', 'warmup');
      var s = sim.s;
      sim.sets(s.sideQuest, 2);
      s = sim.day(2);
      sim.sets(s.sideQuest.take(3), 3);
      expect(sim.prefs.containsKey('plan_v1'), isFalse);
      expect(sim.prefs.containsKey('quest_days_v1'), isFalse);
      s = sim.day(5);
      expect(s.plan, isNull);
      expect(s.planAsked, isFalse);
      expect(s.nextPlanDay, isNull);
      expect(s.questOptions, isEmpty);
      expect(s.questToday, isNull);
      expect(s.todayDiffersFromQuest, isFalse);
      expect(s.lastDayQuest, isNotNull);
      s.seedStarterToday();
      expect(s.todayIds, isEmpty);
      s.copyDay(s.lastDayQuest!.date);
      expect(s.todayIds, isNotEmpty);
      s.keepTodayInQuest();
      s.completeQuest();
      expect(s.questDoneToday, isFalse);
      expect(() => s.backupJson(), returnsNormally);
    });

    test('seedStarterToday on a brand new user fills a full day', () async {
      final sim = await Sim.create('paladin', 'pain');
      sim.s.seedStarterToday();
      expect(sim.s.todayIds.length, daySize(3));
    });

    test('midnight: quest at 23:59 with sets, then the next day', () async {
      final sim = await Sim.create('scrapper', 'sweat');
      var s = sim.s;
      s.setPlan(Plan(starterCycle('scrapper', 2)));
      s = sim.day(3, hour: 23, min: 59);
      s.acceptQuest('d1');
      sim.sets(s.todayIds, 2);
      s.completeQuest();
      final xp = s.totalXp;
      s = sim.day(4, hour: 0, min: 1);
      expect(s.todayIds, isEmpty);
      expect(s.questToday, isNull);
      expect(s.questDoneToday, isFalse);
      expect(s.nextPlanDay!.id, 'd2');
      expect(s.questOptions, isNotEmpty);
      expect(s.totalXp, xp);
      s.acceptQuest('d2');
      expect(s.todayIds, isNotEmpty);
      expect(s.questDays.keys.toList()..sort(), ['2026-11-03', '2026-11-04']);
      // Clock passes midnight while the store stays open (no restart).
      sim.now = DateTime(2026, 11, 4, 23, 59);
      sim.sets(s.todayIds, 1);
      sim.now = DateTime(2026, 11, 5, 0, 0, 1);
      expect(s.todayIds, isEmpty);
      expect(s.nextPlanDay!.id, 'd1');
    });

    test('plan day with fake ids is built from its kind', () async {
      final sim = await Sim.create('paladin', 'sweat');
      var s = sim.s;
      s.setPlan(Plan(const [
        PlanDay(id: 'd1', kind: 'upper', exercises: ['fake_1', 'fake_2']),
        PlanDay(id: 'd2', kind: 'lower', exercises: []),
      ]));
      s = sim.day(2);
      for (final d in s.plan!.days) {
        expect(s.questTemplate(d).length, daySize(2));
      }
      s.acceptQuest('d1');
      expect(s.todayIds.length, daySize(2));
      expect(s.todayDiffersFromQuest, isFalse);
      sim.sets(s.todayIds, 1);
      s.keepTodayInQuest();
      expect(s.plan!.days.first.exercises, s.todayIds);
    });

    test('setPlan(null) after quests', () async {
      final sim = await Sim.create('paladin', 'pain');
      var s = sim.s;
      s.setPlan(Plan(starterCycle('paladin', 3)));
      s = sim.day(2);
      s.acceptQuest('d1');
      sim.sets(s.todayIds, 2);
      s.completeQuest();
      s.setPlan(null);
      expect(s.plan, isNull);
      expect(s.questToday, isNull);
      expect(s.nextPlanDay, isNull);
      expect(s.questOptions, isEmpty);
      expect(s.todayDiffersFromQuest, isFalse);
      expect(s.todayIds, isNotEmpty);
      expect(s.questDoneToday, isTrue);
      s.keepTodayInQuest();
      s = sim.day(3);
      expect(s.plan, isNull);
      expect(s.lastDayQuest, isNotNull);
      expect(s.lastDayQuest!.label, isNotEmpty);
      s.acceptSideQuest();
      sim.sets(s.todayIds, 1);
      expect(s.saveTodayAsDay('push'), isNotNull);
      // Old quest days point to d1, now reused by the new plan: the pointer must not crash.
      expect(s.nextPlanDay, isNotNull);
      expect(s.backupJson(), contains('quest_days_v1'));
    });
  });
}
