// The chip census (D106): on the owner's phone (360 x 790 dp), which cards
// of the catalog show all their modifier chips with no scroll, in English
// and in Romanian, with no set on the card (A) and while the lifter trains
// (B: 2 sets with weight and reps, so the strip shows its trail of set
// pips). It prints the numbers; it asserts only that Barbell Squat fits in
// English with no set.
//
// The app is pumped once per language and state, for the chip area's real
// width and height. Each card is then measured with ChipFlow, the same code
// the card lays out its chips with (one check below: the measured height of
// Barbell Squat is the height of its real chips).

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/i18n.dart';
import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/store.dart';
import 'package:gym_app/views/workout.dart';
import 'package:gym_app/views/workout_layout.dart';

const _squat = 'Barbell_Squat';

/// One old chip row (before D106): the gap, the row name, the chips.
const _oldRow = 10 + 10.5 * 1.35 + 4 + 27 + 2;

Future<void> _loadAppFonts() async {
  Future<ByteData> font(String file) async => ByteData.sublistView(File('assets/fonts/$file').readAsBytesSync());
  await (FontLoader('Anton')..addFont(font('Anton-Regular.ttf'))).load();
  await (FontLoader('Space Mono')
        ..addFont(font('SpaceMono-Regular.ttf'))
        ..addFont(font('SpaceMono-Bold.ttf')))
      .load();
}

void main() {
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync());
    await _loadAppFonts();
  });

  for (final lang in I18n.languages) {
    testWidgets('chip census ($lang): the cards whose chips fit on a 360 x 790 dp phone (D106)', (t) async {
      I18n.instance.useJson(langFiles, lang: lang);
      t.view.physicalSize = const Size(1080, 2372); // the owner's phone
      t.view.devicePixelRatio = 3;
      t.view.padding = const FakeViewPadding(top: 100); // the phone bars are hidden (D81)
      addTearDown(t.view.reset);
      final profile = const Profile(
        character: Character(sex: 'female', height: 80, muscle: 100, fat: 0),
        classId: 'paladin',
        difficultyId: 'sweat',
        areaId: 'riptide',
      );
      SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(profile.toJson())});
      final store = LogStore(await SharedPreferences.getInstance(), clock: () => DateTime(2026, 11, 21, 10));
      store.addToToday(_squat);
      store.selectExercise(_squat);
      await t.pumpWidget(GymApp(store: store));
      for (var i = 0; i < 20; i++) {
        await t.pump(const Duration(milliseconds: 50));
      }
      final area = find.byKey(const ValueKey('mod-area'));
      final squatCard = exerciseCatalog.groups.firstWhere((g) => g.variants.any((v) => v.id == _squat));

      // The chip area in state A, then B.
      final sizes = <String, Size>{'A': t.getSize(area)};
      final context = t.element(area);
      // Check: ChipFlow measures what the card draws.
      final real = t.getSize(find.descendant(of: area, matching: find.byType(LayoutBuilder)).first).height;
      expect(ChipFlow.of(context, squatCard.axesFor(exerciseCatalog.byId[_squat]!), sizes['A']!.width).height,
          moreOrLessEquals(real, epsilon: 0.01));
      store.setNextSetLog(_squat, kg: 60, reps: 8);
      store.addSet(_squat);
      store.addSet(_squat);
      for (var i = 0; i < 20; i++) {
        await t.pump(const Duration(milliseconds: 50));
      }
      expect(find.byKey(const ValueKey('log-trail')), findsOneWidget);
      sizes['B'] = t.getSize(area);

      for (final MapEntry(key: state, value: size) in sizes.entries) {
        final misses = <String>[];
        var fit = 0, oldFit = 0;
        for (final g in exerciseCatalog.groups) {
          // The variant the app shows by default (LogStore.variantFor with no
          // pick, favorite or set): the simplest.
          final axes = g.axesFor(g.variants.first);
          if (axes.isEmpty) {
            // No chips: the info line, as before. It always fits.
            fit++;
            oldFit++;
            continue;
          }
          final flow = ChipFlow.of(context, axes, size.width);
          final fits = flow.height <= size.height;
          if (fits) {
            fit++;
          } else {
            misses.add(g.name);
          }
          // The old layout: one block per group, each row on one line,
          // scrolled sideways when wider than the area.
          final rowsShow = axes.length * _oldRow <= size.height;
          final rowsFit = flow.groups.every((gs) => gs.chips.fold(0.0, (s, w) => s + w) + chipGap * (gs.chips.length - 1) <= size.width - 28);
          if (rowsShow && rowsFit) oldFit++;
        }
        final n = exerciseCatalog.groups.length;
        // ignore: avoid_print
        print('CENSUS $lang $state (chip area ${size.width.toStringAsFixed(0)} x ${size.height.toStringAsFixed(1)} dp): '
            'new $fit/$n fit, old $oldFit/$n fit. Not fitting (new): ${misses.isEmpty ? '-' : misses.join(', ')}');
        // Barbell Squat (not the card's default variant): 4 groups.
        final squat = ChipFlow.of(context, squatCard.axesFor(exerciseCatalog.byId[_squat]!), size.width).height;
        // ignore: avoid_print
        print('CENSUS $lang $state Barbell Squat: needs ${squat.toStringAsFixed(1)} dp, '
            '${squat <= size.height ? 'fits' : 'misses by ${(squat - size.height).toStringAsFixed(1)} dp'}');
        if (lang == 'en' && state == 'A') expect(squat, lessThanOrEqualTo(size.height), reason: 'Barbell Squat fits in English');
      }
      expect(t.takeException(), isNull);
    });
  }
}
