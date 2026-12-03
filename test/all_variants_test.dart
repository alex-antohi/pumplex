// R3: every combination of a move's modifiers is open. A chip sets its value
// and keeps every other one; a combination the list lacks is a made-up
// variant, kept only when it is used (Today or a set), in the backup, and
// dropped when the list gets the id.

import 'open_chalk_helper.dart';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/exercises.dart';
import 'fixtures/started.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/pumplex.dart';
import 'package:gym_app/store.dart';
import 'package:gym_app/views/exercise_edit.dart';

const _profile = Profile(
  character: Character(sex: 'female', height: 80, muscle: 100, fat: 0),
  classId: 'scrapper',
  difficultyId: 'pain',
  areaId: 'gainsgard',
);

Future<void> _frames(WidgetTester t, [int n = 20]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  final catalogJson = File(ExerciseCatalog.asset).readAsStringSync();
  setUp(() {
    I18n.instance.useJson(langFiles);
    exerciseCatalog = ExerciseCatalog.parse(catalogJson);
  });

  const key = 'move:overhead triceps extension';
  const cableRope = 'Cable_Rope_Overhead_Triceps_Extension';
  const madeId = 'overhead triceps extension|dumbbell|rope';
  // The chips show only the selected tool's rows (R2 of the variation
  // fixes), so a chip makes up a missing mix of one tool: Kneeling + Rope.
  const madeChipId = 'overhead triceps extension|cable|kneeling|rope';

  Future<(LogStore, SharedPreferences)> newStore([Map<String, Object> more = const {}]) async {
    SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile.toJson()), ...more});
    final prefs = await SharedPreferences.getInstance();
    return (LogStore(prefs, clock: () => DateTime(2026, 11, 21, 10)), prefs);
  }

  // A new tool keeps the lift (B1 of the variation fixes): the Rope goes
  // on a dumbbell, so the chip gives a real variant; the record tests make
  // the mix directly.
  CatalogExercise dumbbellRope() {
    final g = exerciseCatalog.byKey[key]!;
    return madeUpVariant(g, {'equip': 'Dumbbell', 'attach': 'Rope'},
        look: I18n.instance.lookup, nearest: g.variants.firstWhere((v) => v.id == cableRope));
  }

  test('a missing combination is made up with the exact mods, the id of the catalog scheme, and the nearest variant data', () {
    final g = exerciseCatalog.byKey[key]!;
    final cable = g.variants.firstWhere((v) => v.id == cableRope);
    final v = dumbbellRope();
    expect(v.made, isTrue);
    expect(v.id, madeId);
    expect(v.mods, {'equip': 'Dumbbell', 'attach': 'Rope'});
    expect(v.equipment, 'dumbbell');
    expect((v.muscle, v.category, v.pattern, v.score, v.rank), (cable.muscle, cable.category, cable.pattern, cable.score, cable.rank));
    expect(v.base, cable.base);
    expect(v.name, contains('Dumbbell'));
    expect(v.name, contains('Rope'));
    expect(g.variants.any((x) => x.id == madeId), isFalse); // not in the list until used
    expect(exerciseCatalog.byId.containsKey(madeId), isFalse);
    // The Dumbbell chip from the cable rope lift: the standing dumbbell lift
    // (Standing is the cable's word and a dumbbell value; no rope, B1).
    expect(chipVariant(g, cable, 'equip', 'Dumbbell').id, 'Standing_Dumbbell_Triceps_Extension');
    // Back to Cable from the seated dumbbell lift (the normal): the cable's normal.
    expect(chipVariant(g, g.variants.firstWhere((v) => v.id == 'Seated_Triceps_Press'), 'equip', 'Cable').id, cableRope);
    final chip = chipVariant(g, cable, 'position', 'Kneeling', look: I18n.instance.lookup);
    expect((chip.made, chip.id), (true, madeChipId));
    expect(chip.mods, {'equip': 'Cable', 'position': 'Kneeling', 'attach': 'Rope'});
  });

  test('a combination the list has is the real exercise, and the other values stay', () {
    final g = exerciseCatalog.byKey[key]!;
    final cable = g.variants.firstWhere((v) => v.id == cableRope);
    final kneeling = chipVariant(g, g.variants.firstWhere((v) => v.id == 'Kneeling_Cable_Triceps_Extension'), 'position', null);
    expect(kneeling.made, isTrue); // cable, no position, no attachment: not in the list
    expect(kneeling.mods, {'equip': 'Cable'});
    expect(chipVariant(g, cable, 'equip', 'Cable').id, cableRope);
    final rope = chipVariant(g, g.variants.firstWhere((v) => v.id == 'Kneeling_Cable_Triceps_Extension'), 'attach', 'Rope');
    expect(rope.mods, {'equip': 'Cable', 'position': 'Kneeling', 'attach': 'Rope'});
  });

  test('the made-up variant is saved only when it is used, and it survives a reload', () async {
    final (store, prefs) = await newStore();
    final v = dumbbellRope();
    expect(store.madeVariants, isEmpty);
    expect(prefs.getString(LogStore.madeKey), isNull);
    // Looking at it saves nothing.
    store.selectExercise(cableRope);
    expect(store.madeVariants, isEmpty);
    // Add to Today: saved, and it is in the list.
    addCard(store, store.useVariant(v).id);
    expect(store.madeVariants.map((m) => m.id), [madeId]);
    expect(store.madeVariants.single.from, cableRope);
    expect(store.madeVariants.single.mods, {'equip': 'Dumbbell', 'attach': 'Rope'});
    expect(store.inToday(madeId), isTrue);
    expect(exerciseCatalog.byId[madeId]!.made, isTrue);
    expect(exerciseCatalog.byKey[key]!.variants.any((x) => x.id == madeId), isTrue);
    expect(exerciseCatalog.groupOf(madeId)!.key, key);
    expect(exerciseCatalog.byKey[key]!.variants.first.made, isFalse);
    expect(displayName(exerciseCatalog.byId[madeId]!).toLowerCase(), allOf(contains('dumbbell'), contains('rope')));
    expect(store.isWeighted(madeId), isTrue);
    expect(jsonDecode(prefs.getString(LogStore.madeKey)!), [
      {'id': madeId, 'from': cableRope, 'mods': {'equip': 'Dumbbell', 'attach': 'Rope'}},
    ]);
    // A new store (a restart) with a fresh list rebuilds it.
    exerciseCatalog = ExerciseCatalog.parse(catalogJson);
    final again = LogStore(prefs, clock: () => DateTime(2026, 11, 21, 10));
    expect(exerciseCatalog.byId[madeId]!.mods, {'equip': 'Dumbbell', 'attach': 'Rope'});
    expect(again.inToday(madeId), isTrue);
    expect(again.chalkCards({}).any((g) => g.variants.any((x) => x.id == madeId)), isTrue);
  });

  test('removed from Today: the record goes with no sets, stays with sets in history', () async {
    final (store, prefs) = await newStore();
    startWorkout(store, ['Barbell_Squat']); // another card: the session stays open
    store.addToToday(store.useVariant(dumbbellRope()).id);
    store.removeFromToday(madeId);
    expect(store.madeVariants, isEmpty);
    expect(exerciseCatalog.byId.containsKey(madeId), isFalse);
    expect(prefs.getString(LogStore.madeKey), '[]');
    // With a set: a session of an earlier day keeps it.
    final (s2, p2) = await newStore();
    startWorkout(s2, ['Barbell_Squat']);
    s2.addToToday(s2.useVariant(dumbbellRope()).id);
    s2.addSet(madeId);
    expect(s2.setsToday(madeId), 1);
    s2.removeFromToday(madeId); // takes today's sets with it
    expect(s2.madeVariants, isEmpty);
    // A past day with a set keeps the record even when Today does not have it.
    final past = jsonEncode({
      '2026-11-10': Session(
        date: '2026-11-10',
        classId: 'scrapper',
        difficultyId: 'pain',
        areaId: 'gainsgard',
        exercises: const [SessionExercise(exerciseId: madeId, sets: 2)],
      ).toJson(),
    });
    final (s3, _) = await newStore({
      LogStore.madeKey: jsonEncode([
        {'id': madeId, 'from': cableRope, 'mods': {'equip': 'Dumbbell', 'attach': 'Rope'}},
      ]),
      'sessions_v3': past,
    });
    expect(s3.madeVariants.map((m) => m.id), [madeId]);
    expect(exerciseCatalog.byId.containsKey(madeId), isTrue);
    expect(p2, isNotNull);
  });

  test('a record that the list covers now is dropped, and a record with no use is not kept', () async {
    final (store, prefs) = await newStore({
      LogStore.madeKey: jsonEncode([
        {'id': 'Kettlebell_Overhead_Triceps_Extension', 'from': cableRope, 'mods': {'equip': 'Kettlebell'}},
        {'id': madeId, 'from': cableRope, 'mods': {'equip': 'Dumbbell', 'attach': 'Rope'}},
      ]),
    });
    expect(store.madeVariants, isEmpty); // the first: in the list; the second: no Today place, no sets
    expect(exerciseCatalog.byId['Kettlebell_Overhead_Triceps_Extension']!.made, isFalse);
    expect(prefs.getString(LogStore.madeKey), '[]');
  });

  test('backup: the records are in the file and come back; a file without them keeps the phone\'s', () async {
    final (store, _) = await newStore();
    addCard(store, store.useVariant(dumbbellRope()).id);
    logSet(store, madeId);
    final file = store.backupJson();
    expect(jsonDecode(file)[LogStore.madeKey], [
      {'id': madeId, 'from': cableRope, 'mods': {'equip': 'Dumbbell', 'attach': 'Rope'}},
    ]);
    // Restore on another phone.
    exerciseCatalog = ExerciseCatalog.parse(catalogJson);
    final (other, _) = await newStore();
    await other.importBackup(file);
    expect(other.madeVariants.map((m) => m.id), [madeId]);
    expect(exerciseCatalog.byId[madeId]!.mods, {'equip': 'Dumbbell', 'attach': 'Rope'});
    // A file without the key: the records on the phone stay.
    final old = jsonDecode(file) as Map<String, dynamic>..remove(LogStore.madeKey);
    await other.importBackup(jsonEncode(old));
    expect(other.madeVariants.map((m) => m.id), [madeId]);
  });

  testWidgets('the EDIT sheet: every chip is open, the big name, the swap icon and DONE', (t) async {
    final (store, _) = await newStore();
    final g = exerciseCatalog.byKey[key]!;
    final cable = g.variants.firstWhere((v) => v.id == cableRope);
    addCard(store, cableRope);
    final picked = <String>[];
    await t.pumpWidget(MaterialApp(
      theme: pumplexTheme(Brightness.light),
      home: Scaffold(
        body: ExerciseEditSheet(
          store: store,
          entry: TodayEntry(cable, g),
          onPick: (id) {
            picked.add(id);
            store.changeVariant(cableRope, id);
          },
          onAct: (_) {},
        ),
      ),
    ));
    expect(find.byKey(const ValueKey('edit-name')), findsOneWidget);
    final name = t.widget<Text>(find.byKey(const ValueKey('edit-name')));
    expect(name.maxLines, 2);
    expect(name.style!.fontSize, 22);
    expect(find.text('EDIT EXERCISE'), findsNothing);
    final swap = find.byKey(const ValueKey('edit-swap'));
    expect(find.descendant(of: swap, matching: find.byType(PxIcon)), findsOneWidget);
    expect(find.descendant(of: swap, matching: find.byType(Text)), findsNothing);
    expect(t.getSize(swap).shortestSide, greaterThanOrEqualTo(44));
    expect(find.bySemanticsLabel('SWAP EXERCISE'), findsOneWidget);
    expect(find.byKey(const ValueKey('edit-done')), findsOneWidget);
    // Every chip of the cable's rows is there and none is greyed (R2: the
    // rows of the selected tool).
    for (final (axis, values) in g.axesFor(cable)) {
      for (final value in values) {
        final chip = find.byKey(ValueKey('mod-${axis.id}-${value ?? 'none'}'));
        expect(chip, findsOneWidget);
        expect(find.descendant(of: chip, matching: find.byType(Opacity)), findsNothing);
      }
    }
    expect(find.byKey(const ValueKey('mod-side-One Arm')), findsNothing); // a dumbbell row
    // Kneeling: the Rope attachment stays, the exercise is made up and saved.
    final kneel = find.byKey(const ValueKey('mod-position-Kneeling'));
    await t.ensureVisible(kneel);
    await t.tap(kneel);
    await t.pump();
    expect(picked, [madeChipId]);
    expect(store.madeVariants.map((m) => m.id), [madeChipId]);
    expect(store.inToday(madeChipId), isTrue);
    expect(store.inToday(cableRope), isFalse);
    expect(t.takeException(), isNull);
  });

  testWidgets('the EDIT sheet: DONE closes it', (t) async {
    final (store, _) = await newStore();
    addCard(store, cableRope);
    await t.pumpWidget(MaterialApp(
      theme: pumplexTheme(Brightness.light),
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            key: const ValueKey('open'),
            onPressed: () => showExerciseEdit(context, store, store.carousel.firstWhere((e) => e.id == cableRope), onPick: (_) {}),
            child: const Text('open'),
          ),
        ),
      ),
    ));
    await t.tap(find.byKey(const ValueKey('open')));
    await _frames(t, 10);
    expect(find.byKey(const ValueKey('edit-done')), findsOneWidget);
    await t.ensureVisible(find.byKey(const ValueKey('edit-done')));
    await t.tap(find.byKey(const ValueKey('edit-done')));
    await _frames(t, 20);
    expect(find.byKey(const ValueKey('edit-done')), findsNothing);
  });

  testWidgets('CHALK card: every chip is open, a made-up variant shows the hammer and is saved by ADD TO TODAY', (t) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 2.75;
    t.view.padding = const FakeViewPadding(top: 110, bottom: 146);
    addTearDown(t.view.reset);
    final (store, _) = await newStore();
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
    await openChalkSheet(t);
    await _frames(t, 10);
    final word = find.byKey(const ValueKey('chalk-move.extension'));
    await t.ensureVisible(word);
    await t.pump();
    await t.tap(word);
    await _frames(t, 20);
    final inCard = find.byKey(const ValueKey('chalk-card-$key'));
    final list = find.descendant(of: find.byKey(const ValueKey('chalk-results-scroll')), matching: find.byType(Scrollable));
    await t.scrollUntilVisible(inCard, 80, scrollable: list);
    await t.pump();
    Future<void> tapChip(String id) async {
      final chip = find.descendant(of: inCard, matching: find.byKey(ValueKey(id)), skipOffstage: false);
      await t.ensureVisible(chip);
      await t.pump();
      await t.tap(chip, warnIfMissed: false);
      await _frames(t, 4);
    }

    final g = exerciseCatalog.byKey[key]!;
    expect(find.descendant(of: inCard, matching: find.byKey(const ValueKey('chalk-made-icon'))), findsNothing);
    await tapChip('mod-equip-Cable');
    await tapChip('mod-attach-Rope');
    expect(find.byKey(const ValueKey('chalk-result-add-$cableRope')), findsOneWidget);
    expect(find.descendant(of: inCard, matching: find.byKey(const ValueKey('chalk-made-icon'))), findsNothing);
    // Every chip of the cable's rows is there and open (R2: the selected tool's rows).
    for (final (axis, values) in g.axesFor(g.variants.firstWhere((v) => v.id == cableRope))) {
      for (final value in values) {
        final chip = find.descendant(of: inCard, matching: find.byKey(ValueKey('mod-${axis.id}-${value ?? 'none'}')), skipOffstage: false);
        expect(chip, findsOneWidget);
        expect(find.descendant(of: chip, matching: find.byType(Opacity), skipOffstage: false), findsNothing);
      }
    }
    await tapChip('mod-position-Kneeling');
    // Rope stays selected: the made-up variant, the hammer, nothing saved yet.
    const madeId = madeChipId;
    expect(find.byKey(const ValueKey('chalk-result-add-$madeId')), findsOneWidget);
    final icon = find.descendant(of: inCard, matching: find.byKey(const ValueKey('chalk-made-icon')));
    expect(icon, findsOneWidget);
    expect(t.getSize(icon), const Size(14, 14));
    expect(store.madeVariants, isEmpty);
    await t.tap(find.byKey(const ValueKey('chalk-result-add-$madeId')));
    await _frames(t, 10);
    expect(store.madeVariants.map((m) => m.id), [madeId]);
    expect(store.inToday(madeId), isTrue);
    // Added (D144): CHALK stays on the list, the same card shows IN TODAY.
    expect(store.chalk, isNotEmpty);
    expect(find.byKey(const ValueKey('chalk-results-view')), findsOneWidget);
    expect(find.byKey(const ValueKey('chalk-result-today-$madeId')), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
