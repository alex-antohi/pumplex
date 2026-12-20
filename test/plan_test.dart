// TODAY IS NEVER EMPTY: the plan, the day builder and the quests.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/chalk.dart';
import 'fixtures/started.dart';
import 'package:gym_app/game/content.dart';
import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/game/plan.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/labels.dart';
import 'package:gym_app/store.dart';

Profile _profile(String classId, String mode) => Profile(
      character: const Character(sex: 'female', height: 80, muscle: 100, fat: 0),
      classId: classId,
      difficultyId: mode,
      areaId: 'gainsgard',
    );

var _now = DateTime(2026, 11, 21, 10);

void main() {
  setUpAll(() {
    exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync());
    I18n.instance.useJson({for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()});
  });
  setUp(() => _now = DateTime(2026, 11, 21, 10));

  final made = <LogStore>[];
  setUp(made.clear);

  Future<(LogStore, SharedPreferences)> store([String classId = 'paladin', String mode = 'brutal']) async {
    SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile(classId, mode).toJson())});
    final prefs = await SharedPreferences.getInstance();
    final s = LogStore(prefs, clock: () => _now);
    made.add(s);
    return (s, prefs);
  }

  // A new day: the workout of the day before ends (FINISH; with no set it
  // saves nothing). The date alone ends no session (D150).
  void nextDay([int days = 1]) {
    for (final s in made) {
      s.finishWorkout();
    }
    _now = _now.add(Duration(days: days));
  }

  bool Function(CatalogExercise) fitsClass(String c) {
    final lit = MyGear.none.lit(c);
    return (e) => fitsGear(e, lit);
  }

  test('dayVariant: the rack default (as CHALK shows it); a HARD one falls back to an easier variant', () {
    for (final c in ['scrapper', 'bruiser', 'paladin', 'cablemancer']) {
      final lit = MyGear.none.lit(c);
      bool fits(CatalogExercise e) => fitsGear(e, lit);
      for (final g in exerciseCatalog.groups) {
        if (!g.variants.any((v) => !v.made && fits(v))) continue;
        final home = rackDefault(g, lit);
        if (!fits(home)) continue; // no lit tool: CHALK opens the card's first tool, a day skips it
        if (home.mods['type'] == 'Ab Wheel') continue; // the builder skips the ab wheel (P6)
        // Nightmare: nothing is HARD, so the day takes the rack default.
        expect(dayVariant(g, difficulty: 5, fits: fits), home, reason: '$c ${g.key}');
        // Sofa: a HARD rack default gives way to a variant that is not HARD, when one fits.
        final sofa = dayVariant(g, difficulty: 0, fits: fits)!;
        final easy = g.variants.where((v) => !v.made && fits(v) && !isHardFor(v, 0));
        if (isHardFor(home, 0) && easy.isNotEmpty) {
          expect(isHardFor(sofa, 0), isFalse, reason: '$c ${g.key} sofa');
        } else if (!isHardFor(home, 0)) {
          expect(sofa, home, reason: '$c ${g.key} sofa');
        }
      }
    }
  });

  test('buildDay: the mode size, one variant per move, the class gear, every class, mode and kind', () {
    for (final c in classGear.keys) {
      final fits = fitsClass(c);
      for (var d = 0; d < difficulties.length; d++) {
        for (final k in dayKinds) {
          final ids = buildDay(k, difficulty: d, fits: fits);
          final why = '$c $d $k';
          expect(ids.length, daySize(d), reason: why);
          expect({for (final id in ids) exerciseCatalog.groupKeyOf(id)}.length, ids.length, reason: why);
          for (final id in ids) {
            final e = exerciseCatalog.byId[id]!;
            expect(fits(e), isTrue, reason: '$why $id');
            expect(id.startsWith('custom_') || e.made, isFalse, reason: '$why $id');
          }
          expect(buildDay(k, difficulty: d, fits: fits), ids, reason: 'deterministic $why');
        }
      }
    }
    expect(daySizes, [3, 3, 4, 5, 6, 8]);
  });

  test('buildDay: the kind leads with its patterns; avoid skips a move', () {
    final fits = fitsClass('paladin');
    String pat(String id) => exerciseCatalog.byId[id]!.pattern!;
    expect(buildDay('push', difficulty: 2, fits: fits).map(pat), ['hpush', 'vpush', 'triceps', 'raise']);
    expect(buildDay('legs', difficulty: 2, fits: fits).map(pat), ['squat', 'hinge', 'single', 'calves']);
    expect(buildDay('fullA', difficulty: 0, fits: fits).map(pat), ['squat', 'hpush', 'hpull']);
    expect(buildDay('fullB', difficulty: 0, fits: fits).map(pat), ['hinge', 'hpull', 'antiext']); // D169 head; Q9: a niche HARD vpull gives way to a row; P5: Dead Bug, not the HARD Crunch
    final first = buildDay('push', difficulty: 0, fits: fits).first;
    final other = buildDay('push', difficulty: 0, fits: fits, avoid: {first}).first;
    expect(exerciseCatalog.groupKeyOf(other), isNot(exerciseCatalog.groupKeyOf(first)));
    expect(pat(other), 'hpush');
  });

  test('starterCycle by class and mode', () {
    List<String> kinds(String c, int d) => [for (final x in starterCycle(c, d)) x.kind!];
    for (var d = 0; d < 6; d++) {
      expect(kinds('scrapper', d), ['fullA', 'fullB']);
    }
    for (final c in ['bruiser', 'paladin', 'cablemancer']) {
      expect([for (var d = 0; d < 6; d++) kinds(c, d)], [
        ['fullA', 'fullB'],
        ['fullA', 'fullB'],
        ['upper', 'lower'],
        ['upper', 'lower'],
        ['push', 'pull', 'legs'],
        ['push', 'pull', 'legs'],
      ]);
    }
    final ids = [for (final x in starterCycle('paladin', 5)) x.id];
    expect(ids.toSet().length, 3);
    // BUILD ME ONE: every day holds its moves (no kind fallback).
    expect(starterCycle('paladin', 5).every((x) => x.exercises!.length == daySize(5)), isTrue);
  });

  group('buildPlan (D169, D168)', () {
    String pat(String id) => exerciseCatalog.byId[id]!.pattern!;
    String part(String id) => bodyPartOf(exerciseCatalog.byId[id]!.muscle)!.id;
    List<String> all(List<PlanDay> p) => [for (final d in p) ...d.exercises!];
    const classes = ['scrapper', 'bruiser', 'paladin', 'cablemancer'];

    test('starterCycle is buildPlan with no focus', () {
      final fits = fitsClass('paladin');
      for (var d = 0; d < 6; d++) {
        final a = starterCycle('paladin', d, fits: fits);
        final b = buildPlan(classId: 'paladin', difficulty: d, fits: fits);
        expect([for (final x in a) x.exercises], [for (final x in b) x.exercises]);
      }
    });

    test('new list heads: Full B and Lower', () {
      expect(dayPatterns['fullB']!.take(5), ['hinge', 'vpull', 'flex', 'vpush', 'single']);
      expect(dayPatterns['lower']!.take(5), ['squat', 'hinge', 'single', 'antiext', 'calves']);
    });

    test('every cycle has legs, push, pull and core', () {
      const legs = {'squat', 'hinge', 'single', 'calves', 'hamcurl', 'abductor', 'adductor'};
      const push = {'hpush', 'vpush', 'triceps', 'fly', 'raise'};
      const pull = {'hpull', 'vpull', 'biceps', 'rear', 'shrug', 'forearms'};
      const core = {'flex', 'antiext', 'rotation'};
      for (final c in classes) {
        for (var d = 0; d < 6; d++) {
          final pats = all(buildPlan(classId: c, difficulty: d, fits: fitsClass(c))).map(pat).toSet();
          for (final (name, set) in [('legs', legs), ('push', push), ('pull', pull), ('core', core)]) {
            expect(pats.intersection(set), isNotEmpty, reason: '$c $d $name');
          }
        }
      }
    });

    test('HARD rule: not HARD first; else one step HARD at most; else the slot is left out', () {
      for (final c in classes) {
        final fits = fitsClass(c);
        for (var d = 0; d < 6; d++) {
          for (final id in all(buildPlan(classId: c, difficulty: d, fits: fits))) {
            expect((exerciseCatalog.byId[id]!.score ?? 0) <= d + 2, isTrue, reason: '$c $d $id');
          }
        }
      }
      // Only HARD variants (score 3 at Sofa, two steps): the slot is left out.
      final hard = buildFromPatterns(['hpush', 'hpull'], size: 2, difficulty: 0, fits: (e) => (e.score ?? 0) >= 3);
      expect(hard, isEmpty);
      // One step HARD (score 2 at Sofa) is taken when nothing easier fits.
      final one = buildFromPatterns(['hpush', 'hpull', 'squat'], size: 3, difficulty: 0, fits: (e) => e.score == 2);
      expect(one, isNotEmpty);
      expect(one.every((id) => exerciseCatalog.byId[id]!.score == 2), isTrue);
      // A move with a not-HARD variant wins over an earlier, more common one that is HARD.
      final fits = fitsClass('scrapper');
      for (final id in buildFromPatterns(['squat', 'hpush', 'hpull', 'hinge'], size: 4, difficulty: 0, fits: fits)) {
        final g = exerciseCatalog.groupOf(id)!;
        final easy = g.variants.any((v) => fits(v) && !isHardFor(v, 0));
        if (easy) expect(isHardFor(exerciseCatalog.byId[id]!, 0), isFalse, reason: id);
      }
    });

    test('FOCUS adds 1 move per day, fits the gear, not already in the day', () {
      final fits = fitsClass('paladin');
      for (var d = 0; d < 6; d++) {
        final base = buildPlan(classId: 'paladin', difficulty: d, fits: fits);
        final f = buildPlan(classId: 'paladin', difficulty: d, fits: fits, focus: {'arms'});
        for (final (i, day) in f.indexed) {
          expect(day.exercises!.length, base[i].exercises!.length + 1, reason: 'd$d day $i');
          expect(day.exercises!.take(base[i].exercises!.length), base[i].exercises);
          final extra = day.exercises!.last;
          expect(part(extra), 'arms');
          expect(fits(exerciseCatalog.byId[extra]!), isTrue);
          expect({for (final x in day.exercises!) exerciseCatalog.groupKeyOf(x)}.length, day.exercises!.length);
        }
      }
    });

    test('FOCUS with more parts than days: the parts take turns', () {
      final fits = fitsClass('paladin');
      final p = buildPlan(classId: 'paladin', difficulty: 4, fits: fits, focus: {'arms', 'core'});
      expect([for (final d in p) part(d.exercises!.last)], ['arms', 'core', 'arms']);
      final two = buildPlan(classId: 'paladin', difficulty: 2, fits: fits, focus: {'chest', 'back', 'arms'});
      expect([for (final d in two) part(d.exercises!.last)], ['chest', 'back']);
    });

    test('Sofa day with a focus has 4 moves', () {
      for (final c in classes) {
        final p = buildPlan(classId: c, difficulty: 0, fits: fitsClass(c), focus: {'shoulders'});
        expect([for (final d in p) d.exercises!.length], [4, 4], reason: c);
      }
    });

    test('D168: a rebuild at Sweat keeps the first 2 moves of each day', () {
      for (final c in classes) {
        final fits = fitsClass(c);
        final sweat = difficultyIndex('sweat');
        final first = buildPlan(classId: c, difficulty: sweat, fits: fits, focus: {'arms'});
        final again = buildPlan(classId: c, difficulty: sweat, fits: fits, focus: {'arms'}, previous: first);
        for (final (i, day) in again.indexed) {
          expect(day.exercises!.take(2), first[i].exercises!.take(2), reason: '$c day $i');
        }
      }
    });

    test('rebuild with previous changes something and keeps the first K moves of each day', () {
      for (final c in ['scrapper', 'bruiser', 'paladin']) {
        for (var d = 0; d < 6; d++) {
          final fits = fitsClass(c);
          final first = buildPlan(classId: c, difficulty: d, fits: fits, focus: {'arms'});
          final again = buildPlan(classId: c, difficulty: d, fits: fits, focus: {'arms'}, previous: first);
          final k = d < 2 ? 1 : 2;
          for (final (i, day) in again.indexed) {
            expect(day.exercises!.take(k), first[i].exercises!.take(k), reason: '$c $d day $i');
            expect(day.exercises!.length, first[i].exercises!.length, reason: '$c $d day $i');
          }
          if (c != 'scrapper' || d >= 2) {
            expect(all(again), isNot(all(first)), reason: '$c $d changes');
          }
          // New moves are common: rank <= 60 (a kept move may be rarer).
          for (final (i, day) in again.indexed) {
            for (final id in day.exercises!.skip(k)) {
              final old = first[i].exercises!.contains(id);
              if (!old) expect(exerciseCatalog.groupOf(id)!.rank <= 60, isTrue, reason: '$c $d $id');
            }
          }
        }
      }
      // Without previous the build is the same every time.
      final fits = fitsClass('paladin');
      expect(all(buildPlan(classId: 'paladin', difficulty: 4, fits: fits)), all(buildPlan(classId: 'paladin', difficulty: 4, fits: fits)));
    });

    // ---- coach check round 5 (docs/moodboard/build-me-one/debate/round5-coach-check.md)
    int hardCount(List<PlanDay> p, int d) => all(p).where((id) => isHardFor(exerciseCatalog.byId[id]!, d)).length;
    int scoreSum(List<PlanDay> p) => all(p).fold(0, (a, id) => a + (exerciseCatalog.byId[id]!.score ?? 0));
    const coreSet = {'flex', 'antiext', 'rotation'};

    test('P1: a rebuild is never harder than the plan it replaces (HARD count and total score)', () {
      for (final c in classes) {
        for (var d = 0; d < 6; d++) {
          for (final f in [<String>{}, {'arms', 'core'}]) {
            final fits = fitsClass(c);
            final first = buildPlan(classId: c, difficulty: d, fits: fits, focus: f);
            final again = buildPlan(classId: c, difficulty: d, fits: fits, focus: f, previous: first);
            expect(hardCount(again, d), lessThanOrEqualTo(hardCount(first, d)), reason: '$c $d $f');
            expect(scoreSum(again), greaterThanOrEqualTo(scoreSum(first) - 0), reason: '$c $d $f');
          }
        }
      }
      // The Sofa cablemancer keeps Assisted Machine Pull-Up (1): no Lat Pulldown (2, HARD).
      final fits = fitsClass('cablemancer');
      final first = buildPlan(classId: 'cablemancer', difficulty: 0, fits: fits, focus: {'arms', 'core'});
      final again = buildPlan(classId: 'cablemancer', difficulty: 0, fits: fits, focus: {'arms', 'core'}, previous: first);
      expect(hardCount(again, 0), lessThanOrEqualTo(hardCount(first, 0)));
      expect(all(again).map((id) => exerciseCatalog.byId[id]!.name), isNot(contains('Lat Pulldown')));
    });

    test('P2: a rebuild at Sweat and up never swaps a move for an easier one', () {
      final fits = fitsClass('cablemancer');
      final first = buildPlan(classId: 'cablemancer', difficulty: 2, fits: fits);
      final again = buildPlan(classId: 'cablemancer', difficulty: 2, fits: fits, previous: first);
      // The Lower day keeps its loaded hinge (no Glute Bridge, score 1).
      final lower = [for (final id in again[1].exercises!) exerciseCatalog.byId[id]!];
      expect(lower.where((e) => e.pattern == 'hinge').every((e) => (e.score ?? 0) >= 2), isTrue);
      expect(lower.any((e) => e.pattern == 'hinge'), isTrue);
      for (final c in classes) {
        for (var d = 2; d < 6; d++) {
          final f = fitsClass(c);
          final a = buildPlan(classId: c, difficulty: d, fits: f);
          final b = buildPlan(classId: c, difficulty: d, fits: f, previous: a);
          expect(scoreSum(b), greaterThanOrEqualTo(scoreSum(a)), reason: '$c $d');
        }
      }
    });

    test('P3: a focus move is of the part\'s patterns and is no near-duplicate of a move in the day', () {
      for (final c in classes) {
        for (var d = 0; d < 6; d++) {
          for (final p in focusPatterns.keys) {
            final fits = fitsClass(c);
            final base = buildPlan(classId: c, difficulty: d, fits: fits);
            final plan = buildPlan(classId: c, difficulty: d, fits: fits, focus: {p});
            for (final (i, day) in plan.indexed) {
              final extra = exerciseCatalog.byId[day.exercises!.last]!;
              if (day.exercises!.length == base[i].exercises!.length) continue; // no move fits
              expect(focusPatterns[p], contains(extra.pattern), reason: '$c $d $p ${extra.name}');
            }
          }
        }
      }
      // A day with two curls gets no third one: the day has fewest triceps moves, so triceps first.
      final pull = buildPlan(classId: 'paladin', difficulty: 4, fits: fitsClass('paladin'), focus: {'arms'})[1];
      expect(pat(pull.exercises!.last), isNot('biceps'));
      // Arms: curls, triceps moves or dips, never a bench press or a push-up.
      for (final c in classes) {
        for (final d in [0, 2, 4]) {
          for (final day in buildPlan(classId: c, difficulty: d, fits: fitsClass(c), focus: {'arms'})) {
            expect({'biceps', 'triceps', 'forearms'}, contains(pat(day.exercises!.last)), reason: '$c $d');
          }
        }
      }
    });

    test('P5: at Sofa no core move is HARD while an easy one fits (Dead Bug, not Crunch)', () {
      for (final c in classes) {
        final p = buildPlan(classId: c, difficulty: 0, fits: fitsClass(c));
        for (final day in p) {
          for (final id in day.exercises!.where((id) => coreSet.contains(pat(id)))) {
            expect(isHardFor(exerciseCatalog.byId[id]!, 0), isFalse, reason: '$c $id');
          }
        }
        expect(p[1].exercises!.map((id) => exerciseCatalog.byId[id]!.name), contains('Dead Bug'));
      }
    });

    test('P7: core moves are at the end of every day, with a focus too', () {
      for (final c in classes) {
        for (var d = 0; d < 6; d++) {
          final p = buildPlan(classId: c, difficulty: d, fits: fitsClass(c));
          for (final day in p) {
            final pats = [for (final id in day.exercises!) coreSet.contains(pat(id))];
            final firstCore = pats.indexOf(true);
            if (firstCore >= 0) expect(pats.skip(firstCore).every((x) => x), isTrue, reason: '$c $d ${day.exercises}');
          }
        }
      }
    });

    test('P8: the push list has fly before a second hpush; Brutal push has one push-up style move in 6', () {
      final push = dayPatterns['push']!;
      expect(push.indexOf('fly'), lessThan(push.lastIndexOf('hpush')));
      for (final c in ['bruiser', 'paladin', 'cablemancer']) {
        final day = buildPlan(classId: c, difficulty: 4, fits: fitsClass(c))[0];
        expect(day.exercises!.where((id) => pat(id) == 'hpush').length, 1, reason: c);
      }
    });

    test('P9: a rebuild swaps one move per pattern in a day (no two new curls)', () {
      for (final c in ['bruiser', 'paladin', 'cablemancer']) {
        for (var d = 2; d < 6; d++) {
          final fits = fitsClass(c);
          final first = buildPlan(classId: c, difficulty: d, fits: fits);
          final again = buildPlan(classId: c, difficulty: d, fits: fits, previous: first);
          for (final (i, day) in again.indexed) {
            final fresh = day.exercises!.where((id) => !first[i].exercises!.contains(id));
            for (final p in ['biceps', 'hpull', 'triceps']) {
              expect(fresh.where((id) => pat(id) == p).length, lessThanOrEqualTo(1), reason: '$c $d day $i $p');
            }
          }
        }
      }
    });

    test('P10: the two Scrapper days share no move after the first K', () {
      for (var d = 2; d < 6; d++) {
        final fits = fitsClass('scrapper');
        final first = buildPlan(classId: 'scrapper', difficulty: d, fits: fits);
        for (final p in [first, buildPlan(classId: 'scrapper', difficulty: d, fits: fits, previous: first)]) {
          final a = p[0].exercises!.skip(2).map(exerciseCatalog.groupKeyOf).toSet();
          final b = p[1].exercises!.skip(2).map(exerciseCatalog.groupKeyOf).toSet();
          expect(a.intersection(b).where((k) => k.contains('Lunge') || k.contains('Step-Up')), isEmpty, reason: 'd$d');
        }
      }
    });
  });

  test('dayKindOf', () {
    final fits = fitsClass('paladin');
    List<CatalogExercise> of(List<String> ids) => [for (final id in ids) exerciseCatalog.byId[id]!];
    for (final k in ['push', 'pull', 'legs', 'upper']) {
      expect(dayKindOf(of(buildDay(k, difficulty: 5, fits: fits))), k, reason: k);
    }
    // No legs with push and pull is upper, before the 60% rule.
    expect(dayKindOf(of(buildDay('upper', difficulty: 3, fits: fits))), 'upper');
    expect(dayKindOf(of(buildDay('full', difficulty: 5, fits: fits))), 'full');
    expect(dayKindOf(const []), 'full');
    // Core does not count: one push and a crunch is a push day.
    final push = buildDay('push', difficulty: 0, fits: fits).first;
    final flex = buildFromPatterns(['flex'], size: 1, difficulty: 0, fits: fits).first;
    expect(dayKindOf(of([push, flex])), 'push');
  });

  test('Plan JSON round-trip, at most 7 days, unique ids', () {
    final p = Plan([
      const PlanDay(id: 'd1', kind: 'push', name: 'Chest'),
      const PlanDay(id: 'd2', kind: 'legs', exercises: ['a', 'b']),
    ]);
    final back = Plan.fromJson(jsonDecode(jsonEncode(p.toJson())) as Map<String, dynamic>);
    expect([for (final d in back.days) d.toJson()], [for (final d in p.days) d.toJson()]);
    expect(back.days.first.exercises, isEmpty);
    // No kind: a label only; it saves and loads as null. DAY n.
    final none = Plan.fromJson(jsonDecode(jsonEncode(Plan(const [PlanDay(id: 'd1'), PlanDay(id: 'd2')]).toJson())) as Map<String, dynamic>);
    expect(none.days.map((d) => d.kind), [null, null]);
    expect(planDayLabel(none.days.last, none), 'DAY 2');
    expect(Plan([for (var i = 0; i < 12; i++) PlanDay(id: 'd$i', kind: 'full')]).days.length, 12, reason: 'no cap (D531)');
    expect(Plan([for (var i = 1; i <= 12; i++) PlanDay(id: 'd$i')]).newDayId(), 'd13');
    expect(p.newDayId(), 'd3');
    expect(planDayLabel(p.days.first), 'Chest');
    expect(planDayLabel(p.days.last, p), 'DAY ${p.days.length}');
  });

  test('nextPlanDay: a trained quest day moves on; a missed week and an untrained quest do not', () async {
    final (s, _) = await store();
    expect(s.nextPlanDay, isNull);
    expect(s.questOptions, isEmpty);
    s.setPlan(Plan(starterCycle('paladin', 4))); // push, pull, legs
    final days = s.plan!.days;
    expect(s.nextPlanDay?.id, days[0].id);
    expect([for (final d in s.questOptions) d.id], [for (final d in days) d.id]);

    s.openCard(days[0].id);
    logSet(s, s.todayIds.first);
    expect(s.questToday?.id, days[0].id);
    expect(s.nextPlanDay?.id, days[0].id); // today does not count
    nextDay();
    expect(s.questToday, isNull);
    expect(s.nextPlanDay?.id, days[1].id);
    expect([for (final d in s.questOptions) d.id], [days[1].id, days[2].id, days[0].id]);

    nextDay(8); // a missed week: the same day
    expect(s.nextPlanDay?.id, days[1].id);

    s.openCard(days[1].id); // accepted, never trained
    nextDay();
    expect(s.nextPlanDay?.id, days[1].id);

    s.openCard(days[2].id);
    logSet(s, s.todayIds.first);
    nextDay();
    expect(s.nextPlanDay?.id, days[0].id); // wraps
  });

  test('a plan day card: days have no moves from the kind; ids resolve, unknown ones go', () async {
    final (s, _) = await store('bruiser', 'sweat');
    final upper = buildDay('upper', difficulty: s.difficulty, fits: s.fitsMyGear);
    s.setPlan(Plan([
      PlanDay(id: 'd1', kind: 'upper', exercises: upper),
      const PlanDay(id: 'd2', kind: 'legs', exercises: ['no_such_exercise']),
      const PlanDay(id: 'd3', kind: 'push', exercises: ['no_such_exercise', 'Barbell_Bench_Press_-_Medium_Grip']),
      const PlanDay(id: 'd4', kind: 'legs'),
    ]));
    s.openCard('d1');
    expect(s.todayIds, upper);
    expect(s.pickedCard, s.todayIds.first);
    // A kind gives no moves: an unknown-only day and a day with none are empty.
    expect(s.questTemplate(s.plan!.dayById('d2')!), isEmpty);
    expect(s.questTemplate(s.plan!.dayById('d4')!), isEmpty);
    final bench = exerciseCatalog.resolveId('Barbell_Bench_Press_-_Medium_Grip');
    if (exerciseCatalog.byId.containsKey(bench)) {
      // The unknown id is padded back with a push move (2 saved, 2 now).
      final got = s.questTemplate(s.plan!.dayById('d3')!);
      expect(got.first, bench);
      expect(got.length, 2);
    }
  });

  test('an empty day counts for NEXT UP and the quest options (D426)', () async {
    final (s, _) = await store();
    final push = buildDay('push', difficulty: s.difficulty, fits: s.fitsMyGear);
    s.setPlan(Plan([const PlanDay(id: 'd1'), PlanDay(id: 'd2', kind: 'push', exercises: push), const PlanDay(id: 'd3', exercises: [])]));
    expect(s.nextPlanDay?.id, 'd1');
    expect([for (final d in s.questOptions) d.id], ['d1', 'd2', 'd3']);
    s.openCard('d2');
    logSet(s, s.todayIds.first);
    nextDay();
    expect(s.nextPlanDay?.id, 'd3'); // an empty day is next too
    s.setPlan(Plan(const [PlanDay(id: 'd1'), PlanDay(id: 'd2', kind: 'legs')]));
    expect(s.nextPlanDay?.id, isNotNull);
    expect(s.questOptions.length, 2);
    s.setPlan(null);
    expect(s.nextPlanDay, isNull);
    expect(s.questOptions, isEmpty);
  });

  test('a plan day with no move list is an empty day: nothing is filled or written on load', () async {
    final plan = jsonEncode({
      'days': [
        {'id': 'd1', 'kind': 'push'},
        {'id': 'd2', 'kind': 'legs', 'exercises': <String>[]},
      ],
    });
    SharedPreferences.setMockInitialValues({
      'profile_v1': jsonEncode(_profile('paladin', 'brutal').toJson()),
      LogStore.planKey: plan,
    });
    final prefs = await SharedPreferences.getInstance();
    final s = LogStore(prefs, clock: () => _now);
    for (final d in s.plan!.days) {
      expect(s.questTemplate(d), isEmpty, reason: d.id);
    }
    expect(prefs.getString(LogStore.planKey), plan);
  });

  test('a card edit writes the plan day; saveTodayAsDay', () async {
    final (s, _) = await store();
    s.setPlan(Plan(starterCycle('paladin', 4)));
    final d1 = s.plan!.days.first.id;
    s.openCard(d1);
    final extra = buildFromPatterns(['carry'], size: 1, difficulty: 4, fits: s.fitsMyGear, avoid: s.todayIds.toSet()).first;
    s.addToToday(extra);
    logSet(s, s.todayIds.first);
    expect(s.plan!.dayById(d1)!.exercises, s.todayIds);
    expect(s.plan!.days.length, 3);

    // SAVE AS DAY with no plan makes one.
    final (t, _) = await store();
    openSideQuest(t);
    logSet(t, t.todayIds.first);
    expect(t.questToday, isNull);
    final d = t.saveTodayAsDay('push', name: 'MY PUSH')!;
    expect(t.plan!.days.single.id, d.id);
    expect(d.exercises, t.todayIds);
    expect(t.questToday?.id, d.id);
    expect(planDayLabel(d), 'MY PUSH');
    for (var i = 1; i < 12; i++) {
      expect(t.saveTodayAsDay('full'), isNotNull);
    }
    expect(t.plan!.days.length, 12, reason: 'no cap (D531)');
    expect({for (final d in t.plan!.days) d.id}.length, 12, reason: 'ids stay unique');
  });

  test('sideQuest: never-trained core patterns first, size by mode', () async {
    final (s, _) = await store('paladin', 'sweat');
    String pat(String id) => exerciseCatalog.byId[id]!.pattern!;
    expect(s.sideQuest.map(pat), corePatterns.take(4));
    // Train hpush and vpush: they go last, oldest of them first.
    for (final p in ['vpush', 'hpush']) {
      final id = buildFromPatterns([p], size: 1, difficulty: 2, fits: s.fitsMyGear).first;
      logSet(s, id);
      nextDay();
    }
    final q = s.sideQuest.map(pat).toList();
    expect(q.length, 4);
    expect(q, corePatterns.where((p) => p != 'hpush' && p != 'vpush').take(4));
    openSideQuest(s);
    expect(s.todayIds, s.sideQuest);
    expect(s.questToday, isNull);
  });

  test('lastDayQuest: the plan day label when it had a quest, else the kind of its moves', () async {
    final (s, _) = await store();
    expect(s.lastDayQuest, isNull);
    s.setPlan(Plan([PlanDay(id: 'd1', kind: 'legs', name: 'HEAVY LEGS', exercises: buildDay('legs', difficulty: s.difficulty, fits: s.fitsMyGear))]));
    s.openCard('d1');
    logSet(s, s.todayIds.first);
    nextDay();
    var last = s.lastDayQuest!;
    expect((last.date, last.label, last.kind), ('2026-11-21', 'HEAVY LEGS', 'legs'));
    expect(last.moves.length, 1);
    for (final id in buildDay('push', difficulty: 0, fits: s.fitsMyGear)) {
      logSet(s, id);
    }
    nextDay();
    last = s.lastDayQuest!;
    expect((last.date, last.label, last.kind), ('2026-11-22', 'PUSH DAY', 'push'));
  });

  test('backup: the plan goes in and comes back; a file with no plan has none; the question stays on the phone', () async {
    final (s, prefs) = await store();
    s.setPlan(Plan(starterCycle('paladin', 4)));
    s.setPlanAsked();
    s.openCard(s.plan!.days.first.id);
    logSet(s, s.todayIds.first);
    final file = s.backupJson();
    final data = jsonDecode(file) as Map;
    expect(data['version'], 9);
    expect(data.keys, containsAll(['plan_v1', 'sessions_v4', 'open_session_v1']));
    expect(data.containsKey('plan_asked_v1'), isFalse);

    final (t, tp) = await store();
    await t.importBackup(file);
    expect(t.plan!.toJson(), s.plan!.toJson());
    expect(t.openSession?.from?.planDayId, s.openSession!.from!.planDayId);
    expect(tp.getString('plan_v1'), prefs.getString('plan_v1'));

    // A load replaces everything: a file with no plan leaves none (D421).
    t.setPlanAsked();
    final bare = Map.of(data)..remove('plan_v1');
    await t.importBackup(jsonEncode(bare));
    expect(t.plan, isNull);
    expect(tp.containsKey('plan_v1'), isFalse);
    expect(t.planAsked, isTrue);
  });

  test('new plan day ids never reuse a plan or quest-history id', () async {
    expect(Plan(const [PlanDay(id: 'd2', kind: 'full')]).newDayId(used: {'d1', 'd3'}), 'd4');
    final (s, _) = await store();
    s.setPlan(Plan(starterCycle('paladin', 4))); // d1 d2 d3
    s.openCard('d1');
    logSet(s, s.todayIds.first);
    nextDay();
    // No plan, then SAVE AS DAY: not d1 (the history points at d1).
    s.setPlan(null);
    openSideQuest(s);
    final d = s.saveTodayAsDay('full')!;
    expect(d.id, isNot('d1'));
    expect(s.freshPlanDayId(), isNot(anyOf('d1', d.id)));
    // A preset again (d1 d2 d3): the new days get fresh ids, so the old
    // history does not move the pointer.
    nextDay();
    s.setPlan(null);
    s.setPlan(Plan(starterCycle('paladin', 4)));
    expect(s.plan!.days.map((x) => x.id), isNot(contains('d1')));
    expect(s.nextPlanDay?.id, s.plan!.days.first.id);
    // A day only moved or with a new kind keeps its id.
    final ids = s.plan!.days.map((x) => x.id).toList();
    s.setPlan(Plan([...s.plan!.days.reversed.map((x) => x.copyWith(kind: 'full', clearExercises: true))]));
    expect(s.plan!.days.map((x) => x.id), ids.reversed);
  });

  test('questTemplate pads a day with unknown ids back to its saved count', () async {
    final (s, _) = await store();
    final full = buildDay('push', difficulty: s.difficulty, fits: s.fitsMyGear);
    expect(full.length, 6);
    s.setPlan(Plan([PlanDay(id: 'd1', kind: 'push', exercises: [...full.take(4), 'no_such_1', 'no_such_2'])]));
    final got = s.questTemplate(s.plan!.days.single);
    expect(got.length, 6);
    expect(got.take(4), full.take(4));
    expect(got.toSet().length, 6);
  });

  test('an old empty plan day still shows; save does nothing on an empty card (D486)', () async {
    final (s, _) = await store();
    s.setPlan(Plan([...starterCycle('paladin', 4).skip(1), const PlanDay(id: 'd1', kind: 'push', exercises: [])]));
    s.openCard('d1');
    expect(s.todayIds, isEmpty);
    expect(s.questToday, isNull);
    expect(s.started, isFalse); // an emptied draft: no workout
    expect(s.plan!.dayById('d1')!.exercises, isEmpty);
    final before = jsonEncode(s.plan!.toJson());
    expect(s.saveTodayAsDay('full'), isNull);
    expect(jsonEncode(s.plan!.toJson()), before);
  });

  test('backup: a broken plan refuses the whole file; old quest keys in a file are not read', () async {
    final (s, prefs) = await store();
    s.setPlan(Plan(starterCycle('paladin', 4)));
    s.openCard('d1');
    logSet(s, s.todayIds.first);
    final plan = prefs.getString('plan_v1');
    final file = jsonDecode(s.backupJson()) as Map<String, dynamic>;
    for (final bad in <Object?>[
      {'days': 5},
      {'days': [1, 'x', null]},
      5,
      'x',
      [1],
    ]) {
      await expectLater(s.importBackup(jsonEncode({...file, LogStore.planKey: bad})), throwsFormatException, reason: '$bad');
      expect(prefs.getString('plan_v1'), plan, reason: '$bad');
      expect(s.questToday?.id, 'd1', reason: '$bad');
    }
    await s.importBackup(jsonEncode({
      ...file,
      'quest_days_v1': {'2026-11-21': 'd2'},
      'quest_done_v1': ['2026-11-21'],
    }));
    expect(prefs.containsKey('quest_days_v1'), isFalse);
    expect(prefs.containsKey('quest_done_v1'), isFalse);
    expect(s.questToday?.id, 'd1');
  });

  group('round 6 coach picks (Q7, Q9, Q5)', () {
    final lit = const MyGear(added: {'dumbbell'}).lit('scrapper');
    bool fits(CatalogExercise e) => fitsGear(e, lit);
    String keyOf(String id) => exerciseCatalog.groupOf(exerciseCatalog.resolveId(id))!.key;

    test('Q7: the Squeeze bench variants are chest, and the CHEST card opens on Dumbbell Bench Press', () {
      final bench = exerciseCatalog.byKey['move:bench press']!;
      final squeeze = bench.variants.where((v) => v.mods['type'] == 'Squeeze').toList();
      expect(squeeze, isNotEmpty);
      for (final v in squeeze) {
        expect(v.muscle, 'chest', reason: v.id);
        expect(v.score, 3, reason: v.id);
      }
      expect(rackDefault(bench, lit).id, 'Dumbbell_Bench_Press');
    });

    test('Q9: Warm-up has no Scapular Pull-Up; day 1 has Push-Up and day 2 has a Pull-Up card move', () {
      final plan = buildPlan(classId: 'scrapper', difficulty: 1, fits: fits);
      for (final d in plan) {
        expect(d.exercises!.where((a) => a.contains('Scapular')), isEmpty, reason: d.id);
      }
      expect(plan[0].exercises!.map(keyOf), contains('move:push-up'));
      expect(plan[1].exercises!.map(keyOf), contains('move:pull-up'));
    });

    test('Q5: JUMP, CARRY and CARDIO are no focus: the plan builder adds nothing for them (owner, 20 Dec 2026)', () {
      List<List<String>> days(Set<String> focus) => [
            for (final d in buildPlan(classId: 'scrapper', difficulty: 1, fits: fits, focus: focus)) d.exercises!,
          ];
      final base = days(const {});
      for (final w in ['jump', 'carry', 'cardio']) {
        expect(days({w}), base, reason: w);
      }
      // With a body part too, only the part adds a move.
      expect(days({'arms', 'cardio'}), days({'arms'}));
      expect(focusPatterns.keys, unorderedEquals(['arms', 'core', 'chest', 'back', 'shoulders', 'legs']));
    });
  });
}
