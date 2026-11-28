// Card gestures at the owner's phone size (360 x 790 dp), with the real app
// and the real fonts (D106, D100, D107):
// 1. a sideways swipe that starts on the chip area moves to the next or
//    previous exercise of Today; a tap on a chip still picks that chip.
// 2. Bench Press: its chips do not fit, so the chip area scrolls up and down
//    and the card keeps its exercise.
// 3. The - and + steppers of the weight strip and of reps: a step per tap, a
//    tap box of at least 48 x 44 dp, a tap near the box edge still works.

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

const _squat = 'Barbell_Squat';
const _bench = 'Barbell_Bench_Press_-_Medium_Grip';
const _dumbbell = 'Dumbbell_Bicep_Curl';
// Bench Press with dumbbells: its chips need 186 dp, the area has 177 dp.
const _benchDb = 'Dumbbell_Bench_Press';

Future<void> _loadAppFonts() async {
  Future<ByteData> font(String file) async => ByteData.sublistView(File('assets/fonts/$file').readAsBytesSync());
  await (FontLoader('Anton')..addFont(font('Anton-Regular.ttf'))).load();
  await (FontLoader('Space Mono')
        ..addFont(font('SpaceMono-Regular.ttf'))
        ..addFont(font('SpaceMono-Bold.ttf')))
      .load();
}

Future<void> _frames(WidgetTester t, [int n = 20]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync());
    await _loadAppFonts();
  });

  /// The real app on the owner's phone, with [today] added to Today and the
  /// first one picked.
  Future<LogStore> pumpApp(WidgetTester t, List<String> today) async {
    I18n.instance.useJson(langFiles, lang: 'en');
    t.view.physicalSize = const Size(1080, 2372);
    t.view.devicePixelRatio = 3;
    t.view.padding = const FakeViewPadding(top: 100);
    addTearDown(t.view.reset);
    const profile = Profile(
      character: Character(sex: 'female', height: 80, muscle: 100, fat: 0),
      classId: 'paladin',
      difficultyId: 'sweat',
      areaId: 'riptide',
    );
    SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(profile.toJson())});
    final store = LogStore(await SharedPreferences.getInstance(), clock: () => DateTime(2026, 11, 21, 10));
    for (final id in today) {
      store.addToToday(id);
    }
    store.selectExercise(today.first);
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
    return store;
  }

  final area = find.byKey(const ValueKey('mod-area'));
  // Every chip of the card (keys mod-<axis>-<value>), not the row or label keys.
  final chips = find.descendant(
    of: area,
    matching: find.byWidgetPredicate((w) {
      final k = w.key;
      return w is GestureDetector &&
          k is ValueKey<String> &&
          k.value.startsWith('mod-') &&
          !k.value.startsWith('mod-row-') &&
          !k.value.startsWith('mod-label-');
    }),
  );

  testWidgets('a sideways swipe that starts on a chip moves to the next / previous exercise', (t) async {
    final store = await pumpApp(t, [_squat, _bench, _dumbbell]);
    expect(store.pickedCard, _squat);
    expect(chips, findsWidgets);
    final onChip = t.getCenter(chips.first);
    expect(t.getRect(area).contains(onChip), isTrue, reason: 'the drag starts on a chip, inside mod-area');

    await t.dragFrom(onChip, const Offset(-200, 0));
    await _frames(t);
    expect(store.pickedCard, _bench, reason: 'swipe left on a chip: the next exercise of Today');

    await t.dragFrom(t.getCenter(chips.first), const Offset(200, 0));
    await _frames(t);
    expect(store.pickedCard, _squat, reason: 'swipe right on a chip: the one before');
    expect(t.takeException(), isNull);
  });

  testWidgets('a plain tap on a chip still picks that chip (no swipe)', (t) async {
    final store = await pumpApp(t, [_squat, _bench]);
    final v = exerciseCatalog.byId[_squat]!;
    final g = exerciseCatalog.groups.firstWhere((g) => g.variants.any((x) => x.id == _squat));
    String? key;
    String? want;
    for (final (axis, values) in g.axesFor(v)) {
      for (final value in values) {
        if (v.mods[axis.id] == value) continue;
        final target = chipTarget(g, v, axis.id, value);
        if (target != null && key == null) {
          key = 'mod-${axis.id}-${value ?? 'none'}';
          want = target.v.id;
        }
      }
    }
    expect(key, isNotNull, reason: 'Barbell Squat has a chip that can be picked');
    final chip = find.descendant(of: area, matching: find.byKey(ValueKey(key!)));
    expect(chip, findsOneWidget);
    await t.tap(chip);
    await _frames(t);
    expect(store.pickedCard, want, reason: 'the tap picked the chip target');
    expect(store.pickedCard, isNot(_squat));
    expect(t.takeException(), isNull);
  });

  testWidgets('Bench Press (dumbbell, the card whose chips do not fit): the chip area scrolls up and down; the card keeps its exercise', (t) async {
    final store = await pumpApp(t, [_benchDb, _squat]);
    expect(store.pickedCard, _benchDb);
    final areaRect = t.getRect(area);
    // The chip that lies lowest.
    final all = chips.evaluate().toList();
    expect(all, isNotEmpty);
    double bottomOf(Element e) => t.getBottomLeft(find.byElementPredicate((x) => x == e)).dy;
    final lowest = all.reduce((a, b) => bottomOf(a) >= bottomOf(b) ? a : b);
    final lowestFinder = find.byElementPredicate((x) => x == lowest);
    expect(t.getBottomLeft(lowestFinder).dy, greaterThan(areaRect.bottom),
        reason: 'the last chip line is not fully visible at first (area ${areaRect.height} dp)');

    // A vertical drag inside the area brings it into view.
    await t.dragFrom(areaRect.center, const Offset(0, -250));
    await _frames(t);
    expect(t.getBottomLeft(lowestFinder).dy, lessThanOrEqualTo(areaRect.bottom + 0.5),
        reason: 'after the drag up the last chip line is in view');
    expect(store.pickedCard, _benchDb, reason: 'a vertical drag does not change the exercise');

    // And back down.
    await t.dragFrom(areaRect.center, const Offset(0, 250));
    await _frames(t);
    expect(t.getBottomLeft(lowestFinder).dy, greaterThan(areaRect.bottom));
    expect(store.pickedCard, _benchDb);
    expect(t.takeException(), isNull);
  });

  for (final withSet in [false, true]) {
    testWidgets(
        'weight and reps steppers (${withSet ? 'set 1 done, trail shown' : 'coming set'}): a step per tap, 48 x 44 dp box, edge tap works',
        (t) async {
      final store = await pumpApp(t, [_squat, _bench]);
      if (withSet) {
        store.setNextSetLog(_squat, kg: 60, reps: 8);
        store.addSet(_squat);
        await _frames(t);
        expect(find.byKey(const ValueKey('log-pip-0')), findsOneWidget);
      }
      expect(find.byKey(const ValueKey('log-strip')), findsOneWidget);
      SetLog now() => withSet ? store.setLogs(_squat)[0] : store.nextSetLog(_squat);
      Finder f(String id) => find.byKey(ValueKey(id));

      for (final id in ['log-kg-minus', 'log-kg-plus', 'log-reps-minus', 'log-reps-plus']) {
        final size = t.getSize(f(id));
        expect(size.width, greaterThanOrEqualTo(48), reason: '$id tap box width');
        expect(size.height, greaterThanOrEqualTo(44), reason: '$id tap box height');
      }

      final kg0 = now().kg ?? 0, reps0 = now().reps ?? 0;
      // A tap in the middle.
      await t.tap(f('log-kg-plus'));
      await _frames(t, 2);
      expect(now().kg, kg0 + 2.5, reason: 'kg + steps 2.5');
      await t.tap(f('log-kg-plus'));
      await _frames(t, 2);
      expect(now().kg, kg0 + 5);
      await t.tap(f('log-kg-minus'));
      await _frames(t, 2);
      expect(now().kg, kg0 + 2.5, reason: 'kg - steps 2.5');
      await t.tap(f('log-reps-plus'));
      await _frames(t, 2);
      expect(now().reps, reps0 + 1, reason: 'reps + steps 1');
      await t.tap(f('log-reps-minus'));
      await _frames(t, 2);
      expect(now().reps, reps0, reason: 'reps - steps 1');

      // A tap near the box corner, outside the 34 dp visual button (it sits
      // 7 dp from the sides and 5 dp from the top and bottom of the box).
      for (final topLeft in [true, false]) {
        for (final (id, field) in [
          ('log-kg-plus', 'kg'),
          ('log-kg-minus', 'kg'),
          ('log-reps-plus', 'reps'),
          ('log-reps-minus', 'reps'),
        ]) {
          final r = t.getRect(f(id));
          final p = topLeft ? r.topLeft + const Offset(2, 2) : r.bottomRight - const Offset(2, 2);
          final num before = (field == 'kg' ? now().kg : now().reps) ?? 0;
          await t.tapAt(p);
          await _frames(t, 2);
          final num after = (field == 'kg' ? now().kg : now().reps) ?? 0;
          final step = field == 'kg' ? 2.5 : 1;
          expect(after, before + (id.endsWith('plus') ? step : -step), reason: 'edge tap (${topLeft ? 'top left' : 'bottom right'}) on $id');
        }
      }
      expect(t.takeException(), isNull);
    });
  }
}
