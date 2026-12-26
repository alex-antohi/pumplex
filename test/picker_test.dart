// The tool that a card of ADD EXERCISE shows, on the real exercise list
// (docs/tickets/tool-on-card/SPEC.md, part 3).

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/chalk.dart';
import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/picker.dart';

const _bench = 'move:bench press', _squat = 'move:squat', _curl = 'move:bicep curl';
const _barbellBench = 'Barbell_Bench_Press_-_Medium_Grip', _dumbbellBench = 'Dumbbell_Bench_Press', _smithBench = 'Smith_Machine_Bench_Press';

void main() {
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));

  ChalkIndex index() => ChalkIndex.of(exerciseCatalog);
  List<String> tools(String card, [Set<String> line = const {}]) => cardTools(exerciseCatalog.byKey[card]!, line, index());
  ToolMemory memory({List<List<String>> workouts = const [], List<String> page = const [], List<String> planned = const []}) =>
      ToolMemory(index(), workouts: workouts, page: page, planned: planned);
  String? shows(ToolMemory m, String card, {Set<String> line = const {}, String? picked}) => m.tool(card, tools(card, line), picked: picked);

  /// The first exercise of [card] with [tool].
  String id(String card, String tool) => exerciseCatalog.byKey[card]!.variants.firstWhere((v) => !v.made && chalkToolOf(v) == tool).id;

  test('nothing known: the usual tool', () {
    final m = memory();
    expect(shows(m, _bench), 'barbell');
    expect(shows(m, _curl), 'ezbar');
    expect(m.left, isEmpty);
  });

  test('line 1: the tool picked in this sheet wins; a focus that hides it gives the next line', () {
    final m = memory(page: [_dumbbellBench]);
    expect(shows(m, _bench, picked: 'smith'), 'smith');
    expect(shows(memory(), _bench, line: {'focus.triceps'}, picked: 'dumbbell'), 'barbell');
  });

  test('line 2: the last tool on the open page, else in the last logged set, else on another plan day', () {
    final page = [_dumbbellBench, _smithBench];
    final workouts = [
      [_smithBench],
      [_barbellBench, id(_bench, 'ezbar')],
    ];
    final planned = [_dumbbellBench, _smithBench];
    expect(shows(memory(page: page, workouts: workouts, planned: planned), _bench), 'smith');
    expect(shows(memory(workouts: workouts, planned: planned), _bench), 'ezbar');
    expect(shows(memory(planned: planned), _bench), 'smith');
    // Only the tools that the card shows now.
    final triceps = {'focus.triceps'};
    expect(shows(memory(page: [_dumbbellBench], workouts: [[_smithBench, _dumbbellBench]]), _bench, line: triceps), 'smith');
  });

  test('left: the usual tool of an exercise where another was used, and that tool was never used', () {
    expect(memory(workouts: [[_dumbbellBench]]).left, {'barbell'});
    expect(memory(page: [_dumbbellBench]).left, {'barbell'});
    expect(memory(planned: [_dumbbellBench]).left, {'barbell'});
    // One barbell exercise, of any card, brings the barbell back.
    expect(memory(workouts: [[_dumbbellBench]], planned: [id(_squat, 'barbell')]).left, isEmpty);
    // A lifter who logged a barbell bench press and a cable curl.
    final regular = memory(workouts: [[_barbellBench, id(_curl, 'cable')]]);
    expect(regular.left, {'ezbar'});
    expect(shows(regular, _squat), 'barbell');
  });

  test('first day: a dumbbell bench press on the page changes the barbell cards, not the curl', () {
    final m = memory(page: [_dumbbellBench]);
    for (final card in [_squat, 'move:shoulder press', 'move:deadlift', 'move:romanian deadlift']) {
      expect(shows(m, card), 'dumbbell', reason: card);
    }
    expect(shows(m, _curl), 'ezbar');
  });

  test('line 3: a left usual tool gives the tool logged most, else the first not left, else the usual', () {
    // Squat was never used. Cables: two workouts. Dumbbells: one.
    final squat = tools(_squat);
    expect(squat, containsAll(['barbell', 'dumbbell', 'smith']));
    final workouts = [
      [id(_curl, 'cable')],
      [_dumbbellBench, id(_bench, 'smith')],
      [id(_curl, 'cable')],
    ];
    final most = memory(workouts: [...workouts, [_smithBench]]);
    expect(most.left, containsAll(['barbell', 'ezbar']));
    expect(shows(most, _squat), 'smith');
    // Page and plan days do not count for "logged most": the first not left.
    expect(shows(memory(page: [_smithBench], planned: [_smithBench]), _squat), 'dumbbell');
    // All tools of a card are left: the usual one.
    expect(memory(page: [_dumbbellBench]).tool(_squat, ['barbell']), 'barbell');
  });

  test('line 3 looks only at the tools shown; left looks at the whole card', () {
    // No dumbbell bench press trains the triceps, but it makes the barbell left.
    final m = memory(page: [_dumbbellBench]);
    expect(shows(m, _bench, line: {'focus.triceps'}), 'smith');
  });

  test('old ids are resolved, unknown ids are skipped, and a made-up variant is no memory', () {
    final old = exerciseCatalog.aliasOf.entries.firstWhere((e) {
      final v = exerciseCatalog.byId[exerciseCatalog.resolveId(e.key)];
      if (v == null || v.made) return false;
      final card = exerciseCatalog.groupOf(v.id)!.key;
      return chalkToolOf(v) != null && chalkToolOf(v) != tools(card).firstOrNull;
    });
    final v = exerciseCatalog.byId[exerciseCatalog.resolveId(old.key)]!;
    final card = exerciseCatalog.groupOf(v.id)!.key;
    for (final m in [memory(workouts: [['no_such_move', old.key]]), memory(planned: ['no_such_move', old.key])]) {
      expect(shows(m, card), chalkToolOf(v), reason: old.key);
    }
    final bench = exerciseCatalog.byKey[_bench]!;
    final dumbbell = exerciseCatalog.byId[_dumbbellBench]!;
    final cat = catalogWithMade(exerciseCatalog, [MadeVariant('made_bench', _dumbbellBench, dumbbell.mods)]);
    expect(cat.byId['made_bench']!.made, isTrue);
    expect(cat.groupOf('made_bench')!.key, bench.key);
    expect(chalkToolOf(cat.byId['made_bench']!), 'dumbbell');
    final m = ToolMemory(ChalkIndex(cat), workouts: [['made_bench']], page: ['made_bench'], planned: ['made_bench']);
    expect(m.left, isEmpty);
  });
}
