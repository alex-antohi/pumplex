// Composed variations (D80): a move's grid of axes makes the variations,
// their names are composed from translated parts, old ids keep working.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/chalk.dart';
import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/pumplex.dart';
import 'package:gym_app/store.dart';
import 'package:gym_app/views/exercise_edit.dart';

/// The words of a name that carry meaning (filler words out, the first five
/// letters, so "înclinat" and "înclinate" are one word).
const _fill = {
  'with', 'the', 'a', 'on', 'of', 'medium', 'grip', 'standing', 'two', 'la', 'cu', 'pe', 'de', 'priză', 'medie', 'și', 'din', //
  'în', 'version', 'attachment', 'flat', 'bench',
};
const _syn = {'single': 'one', 'alternate': 'alter', '1': 'un', 'curls': 'curl', 'dumbbells': 'dumbb', 'db': 'dumbb', 'dips': 'dip'};
Set<String> _stems(String s) => {
      for (final w in s.toLowerCase().replaceAll(RegExp(r'[-,()]'), ' ').split(RegExp(r'\s+')))
        if (w.isNotEmpty && !_fill.contains(w)) _syn[w] ?? (w.length > 5 ? w.substring(0, 5) : w),
    };

/// Names the variation fixes changed on purpose (docs/variation-fixes-plan.md),
/// so the old words may be gone: a default is not in the name (S2: Seated
/// on a dumbbell press, Lying on the leg curl machine, Kneeling on the high
/// pulley row), a non-default position is (B4: Standing), merged cards (Q7:
/// Crossover is Fly), new words (S4: Skipping, Carioca; Q6: Tuck Jump) and
/// old special names that became search words (R6: Split Jump).
const _renamed = {
  'Carioca_Quick_Step', 'Fast_Skipping', 'Cross_Over_-_With_Bands', 'Single-Arm_Cable_Crossover', 'Knee_Tuck_Jump', //
  'Kneeling_High_Pulley_Row', 'Kneeling_Single-Arm_High_Pulley_Row', 'Lying_Leg_Curls', 'Lying_T-Bar_Row',
  'Seated_Dumbbell_Press', 'Split_Jump', 'Dumbbell_One-Arm_Shoulder_Press', 'Standing_Dumbbell_Press', 'Standing_Leg_Curl',
};

/// The id of a grid variation: the move and its modifier values, lower case
/// (tools/exercise_names.mjs variationId).
String _variationId(CatalogExercise e) =>
    [e.base, for (final a in modifierAxes) if (e.mods[a.id] != null) e.mods[a.id]!].join('|').toLowerCase();

void main() {
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  final legacy = (jsonDecode(File('test/legacy_exercise_names.json').readAsStringSync()) as Map<String, dynamic>)
      .map((k, v) => MapEntry(k, (v as List).cast<String>()));
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));

  String label(String id, String lang) {
    I18n.instance.useJson(langFiles, lang: lang);
    return exerciseLabel(id, exerciseName(id));
  }

  test('old ids keep their exercise, their move and a name close to the old one', () {
    expect(legacy.length, greaterThan(250));
    for (final MapEntry(key: id, value: old) in legacy.entries) {
      // A merged or removed exercise (D90): its id is an alias of the kept one.
      final alias = exerciseCatalog.aliasOf[id];
      if (alias != null) {
        expect(exerciseCatalog.byId[alias], isNotNull, reason: id);
        expect(exerciseCatalog.groupKeyOf(id), exerciseCatalog.groupKeyOf(alias), reason: id);
        continue;
      }
      final e = exerciseCatalog.byId[id];
      expect(e, isNotNull, reason: id); // saved sets and favorites still find it
      expect(exerciseCatalog.groupKeyOf(id), 'move:${e!.base.toLowerCase()}', reason: id);
      if (_renamed.contains(id)) continue;
      for (final (lang, before) in [('en', old[0]), ('ro', old[1])]) {
        final now = label(id, lang);
        expect(_stems(now).containsAll(_stems(before)), isTrue, reason: '$id $lang: $before -> $now');
        expect(now.length <= 32 || now.length <= before.length, isTrue, reason: '$id $lang: $now');
      }
    }
    // Old names: composed where a rule makes them (D90 step 4), else special names.
    expect(label('Chin-Up', 'en'), 'Chin-Up');
    expect(label('Running_Treadmill', 'ro'), 'Alergare pe bandă');
    expect(label('Seated_Palms-Down_Barbell_Wrist_Curl', 'ro'), 'Extensii încheieturi cu halteră');
    // R6 of the variation fixes: names come from the parts; the old name is a search word.
    expect(label('Butterfly', 'en'), 'Machine Fly');
    expect(File('assets/i18n/search_en.json').readAsStringSync().contains('"butterfly"'), isTrue);
    for (final id in ['Running_Treadmill', 'Seated_Palms-Down_Barbell_Wrist_Curl', 'Feet-Elevated_Inverted_Row']) {
      expect(langFiles.values.any((f) => f.contains('"exercise.$id"')), isFalse, reason: id);
    }
    // Ids dropped from the list (D67, the variation audit) keep their names.
    expect(label('Bodyweight_Flyes', 'en'), 'Bodyweight Fly');
  });

  test('composed names: English is the list name; the parts follow the language', () {
    final en = I18n.parse(langFiles['en']!);
    for (final e in exerciseCatalog.all) {
      if (en.containsKey('exercise.${e.id}')) continue;
      expect(composeName(e, exerciseCatalog.groupOf(e.id)!, (k) => en[k]), e.name, reason: e.id);
    }
    expect(label('Knee_Push-Up', 'en'), 'Knee Push-Up');
    expect(label('push-up|bodyweight|knee|close grip', 'en'), 'Close-Grip Knee Push-Up');
    expect(label('push-up|bodyweight|knee|close grip', 'ro'), 'Flotări din genunchi priză îngustă');
    expect(label('push-up|bodyweight|decline|wide grip', 'ro'), 'Flotări declinate priză largă'); // plural form
    expect(label('Incline_Dumbbell_Press', 'ro'), 'Împins înclinat cu gantere'); // short move word, neuter form
    expect(label('Barbell_Squat', 'en'), 'Barbell Squat'); // more than one equipment: it shows
    expect(label('Pushups', 'en'), 'Push-Up'); // one equipment, Medium Grip: no parts
    // Names are unique on each card, in every language.
    for (final lang in I18n.languages) {
      for (final g in exerciseCatalog.groups) {
        final names = [for (final v in g.variants) label(v.id, lang).toLowerCase()];
        expect(names.toSet().length, names.length, reason: '$lang ${g.key} $names');
      }
    }
  });

  test('Romanian names agree with the form of their move', () {
    final ro = I18n.parse(langFiles['ro']!);
    // The agreeing parts: masculine sg, feminine sg, masculine pl, feminine pl.
    const agree = {
      'Incline': ['înclinat', 'înclinată', 'înclinați', 'înclinate'],
      'Decline': ['declinat', 'declinată', 'declinați', 'declinate'],
      'Band Assisted': ['asistat', 'asistată', 'asistați', 'asistate'],
      'Plyo': ['pliometric', 'pliometrică', 'pliometrici', 'pliometrice'],
      'Squeeze': ['strâns', 'strânsă', 'strânși', 'strânse'],
      'Bulgarian': ['bulgăresc', 'bulgărească', 'bulgărești', 'bulgărești'],
    };
    for (final MapEntry(key: v, value: forms) in agree.entries) {
      expect(ro['name.$v']!.split('|').map((p) => p.split(' ').first), forms, reason: v);
    }
    // Every part with forms has all four.
    for (final MapEntry(:key, :value) in ro.entries) {
      if (value.contains('|')) expect(value.split('|').length, 4, reason: key);
    }
    // Every move has its form; a few checked by hand.
    for (final k in ro.keys.where((k) => k.startsWith('move.'))) {
      expect(['ms', 'fs', 'ns', 'mp', 'fp', 'np'], contains(ro['name.form.${k.substring(5)}']), reason: k);
    }
    for (final (b, f) in [('dip', 'fp'), ('shoulder press', 'fs'), ('bench press', 'ns'), ('crunch', 'np'), ('reverse snow angel', 'mp')]) {
      expect(ro['name.form.$b'], f, reason: b);
    }
    // Every Romanian name with an agreeing value uses the move's form (special names too).
    var checked = 0;
    for (final e in exerciseCatalog.all) {
      final name = label(e.id, 'ro').toLowerCase();
      final words = name.split(RegExp(r'[\s,]+')).toSet();
      final want = nameForm(ro['name.form.${e.base.toLowerCase()}']);
      for (final v in e.mods.values.where(agree.containsKey)) {
        final forms = agree[v]!;
        final used = [for (var i = 0; i < 4; i++) if (words.contains(forms[i])) i];
        if (used.isEmpty) continue; // the move word says it ("Fandări bulgărești", "Tracțiuni supinate")
        expect(used.map((i) => forms[i]).toSet(), {forms[want]}, reason: '${e.id}: $name');
        checked++;
      }
    }
    expect(checked, greaterThan(40));
    expect(label('dip|bodyweight|band assisted', 'ro'), 'Dips asistate cu bandă');
    expect(label('Incline_Cable_Chest_Press', 'ro'), 'Presă piept înclinată la cablu');
    expect(label('Decline_Crunch', 'ro'), 'Abdomene declinate');
    expect(label('lunge|barbell|bulgarian split squat', 'ro'), 'Fandări bulgărești cu halteră'); // a Lunge type now (B4, B2)
    // A move word per value: the chin-up of the pull-up grid.
    expect(label('pull-up|bodyweight|weighted|medium grip|reverse grip', 'en'), 'Weighted Chin-Up');
    expect(label('pull-up|bodyweight|weighted|medium grip|reverse grip', 'ro'), 'Tracțiuni supinate cu greutate');
  });

  test('grid variations: a stable id, no name to translate, sensible levels', () {
    final grid = [for (final e in exerciseCatalog.all) if (e.id.contains('|')) e];
    expect(grid.length, greaterThanOrEqualTo(40));
    for (final e in grid) {
      expect(e.id, _variationId(e), reason: e.id);
      expect(langFiles.values.any((f) => f.contains('"exercise.${e.id}"')), isFalse, reason: e.id);
    }
    int score(String id) => exerciseCatalog.byId[id]!.score!; // D91: 1-6
    expect(score('push-up|bodyweight|knee|close grip'), 2); // Knee lowers, Close Grip raises
    expect(score('push-up|bodyweight|decline|close grip'), 4);
    expect(score('pull-up|bodyweight|band assisted|medium grip|reverse grip'), 2);
    expect(score('pull-up|bodyweight|weighted|medium grip|reverse grip'), 5);
    // Bargain Bruiser gear for 3 moves: lit for the class (D89).
    for (final (id, en, ro) in [
      ('face pull|bands', 'Band Face Pull', 'Face Pull cu bandă'),
      ('hip abduction|bands', 'Band Hip Abduction', 'Abducții cu bandă'),
      ('sumo deadlift|kettlebell', 'Kettlebell Sumo Deadlift', 'Îndreptări sumo cu kettlebell'),
    ]) {
      expect(score(id), 2, reason: id);
      expect((label(id, 'en'), label(id, 'ro')), (en, ro), reason: id);
      expect(fitsGear(exerciseCatalog.byId[id]!, MyGear.none.lit('bruiser')), isTrue, reason: id);
    }
    // The completed grids of the owner's example.
    final push = exerciseCatalog.byKey['move:push-up']!;
    for (final mods in [
      {'type': 'Knee', 'width': 'Close Grip'},
      {'type': 'Knee', 'width': 'Wide Grip'},
      {'angle': 'Decline', 'width': 'Close Grip'},
      {'angle': 'Decline', 'width': 'Wide Grip'},
    ]) {
      expect(push.variants.where((v) => mods.entries.every((m) => v.mods[m.key] == m.value)), isNotEmpty, reason: '$mods');
    }
  });

  test('no nonsense combinations', () {
    bool any(String move, bool Function(Map<String, String> m) bad) =>
        exerciseCatalog.byKey['move:$move']!.variants.any((v) => bad(v.mods));
    expect(any('push-up', (m) => m['type'] == 'Knee' && m['angle'] != null), isFalse); // no knee incline or decline
    expect(any('pull-up', (m) => m['width'] == 'Wide Grip' && m['hand'] != null), isFalse); // no wide chin-up
    expect(any('pull-up', (m) => m['load'] != null && m['width'] == 'Close Grip'), isFalse); // loads: medium or wide (D90 step 3)
    expect(any('bench press', (m) => m['type'] == 'Squeeze' && (m['hand'] != null || m['angle'] == 'Decline')), isFalse);
    // Dumbbells and kettlebells have no grip width (D57).
    expect(exerciseCatalog.all.where((e) => {'Dumbbell', 'Kettlebell'}.contains(e.mods['equip']) && e.mods['width'] != null),
        isEmpty);
    // One variation per set of modifiers.
    for (final g in exerciseCatalog.groups) {
      final keys = [for (final v in g.variants) jsonEncode(v.mods)];
      expect(keys.toSet().length, keys.length, reason: g.key);
    }
  });

  test('every variation has a chip for each of its values, and setting a value it has changes nothing (D57, R3)', () {
    for (final g in exerciseCatalog.groups) {
      final axes = {for (final (a, values) in g.axes) a.id: values};
      for (final v in g.variants) {
        for (final a in modifierAxes) {
          if (axes[a.id] != null) expect(axes[a.id], contains(v.mods[a.id]), reason: '${v.id} ${a.id}');
        }
        for (final (axis, _) in g.axes) {
          expect(chipVariant(g, v, axis.id, v.mods[axis.id]).id, v.id, reason: '${v.id} ${axis.id}');
        }
      }
    }
  });

  // R2 of the variation fixes: the rows are the selected tool's (they were
  // the same for every tool before).
  testWidgets('the EDIT sheet chips are the selected tool\'s rows (Overhead Triceps Extension)', (t) async {
    I18n.instance.useJson(langFiles);
    SharedPreferences.setMockInitialValues({});
    final store = LogStore(await SharedPreferences.getInstance());
    final g = exerciseCatalog.byKey['move:overhead triceps extension']!;
    final cable = g.variants.firstWhere((v) => v.id == 'Cable_Rope_Overhead_Triceps_Extension');
    final dumbbell = g.variants.firstWhere((v) => v.id == 'Seated_Triceps_Press');
    Future<List<String>> chips(CatalogExercise v) async {
      await t.pumpWidget(MaterialApp(
        theme: pumplexTheme(Brightness.light),
        home: Scaffold(body: ExerciseEditSheet(store: store, entry: TodayEntry(v, g), onPick: (_) {}, onAct: (_) {})),
      ));
      return [
        for (final e in find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('mod-')).evaluate())
          (e.widget.key! as ValueKey<String>).value,
      ];
    }

    List<String> rows(CatalogExercise v) => [
          for (final (axis, values) in g.axesFor(v)) ...[
            'mod-row-${axis.id}',
            for (final x in values) 'mod-${axis.id}-${x ?? 'none'}',
          ],
        ];
    final a = await chips(cable), b = await chips(dumbbell);
    expect(a.where((k) => !k.startsWith('mod-label-')).toList(), rows(cable));
    expect(b.where((k) => !k.startsWith('mod-label-')).toList(), rows(dumbbell));
    expect(a, contains('mod-attach-Rope'));
    expect(b, isNot(contains('mod-attach-Rope')));
    expect(b, contains('mod-side-One Arm'));
  });

  // A tool chip keeps the lift, not the data values (B1 of the variation
  // fixes), so only the other chips keep every other value.
  test('every chip of every group is open: it sets its value and keeps every other one (R3)', () {
    for (final g in exerciseCatalog.groups) {
      for (final v in g.variants) {
        for (final (axis, values) in g.axes) {
          for (final value in values) {
            final tgt = chipVariant(g, v, axis.id, value);
            if (axis.id == 'equip') {
              expect(tgt.mods['equip'], value, reason: '${g.key} ${v.id} equip=$value');
              continue;
            }
            final want = {...v.mods}..remove(axis.id);
            if (value != null) want[axis.id] = value;
            expect(tgt.mods, want, reason: '${g.key} ${v.id} ${axis.id}=$value');
            // Real when the combination exists, else made up from a real variant of the group.
            expect(tgt.made || g.variants.contains(tgt), isTrue);
            if (tgt.made) expect(g.variants.any((x) => x.id == tgt.madeFrom), isTrue);
          }
        }
      }
    }
  });
}
