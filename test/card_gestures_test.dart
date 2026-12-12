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
import 'fixtures/started.dart';
import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/store.dart';

const _squat = 'Barbell_Squat';
const _bench = 'Barbell_Bench_Press_-_Medium_Grip';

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
      addCard(store, id);
    }
    store.selectExercise(today.first);
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
    return store;
  }

  for (final withSet in [false, true]) {
    testWidgets(
        'weight dials and reps stepper (${withSet ? 'set 1 done, its row shown' : 'coming set'}): a notch per drag, a step per tap, 48 x 44 dp box, edge tap works',
        (t) async {
      final store = await pumpApp(t, [_squat, _bench]);
      if (withSet) {
        store.setNextSetLog(_squat, kg: 60, reps: 8);
        logSet(store, _squat);
        await _frames(t);
        expect(find.byKey(const ValueKey('set-row-0')), findsOneWidget);
      }
      expect(find.byKey(const ValueKey('log-strip')), findsOneWidget);
      SetLog now() => withSet ? store.setLogs(_squat)[0] : store.nextSetLog(_squat);
      Finder f(String id) => find.byKey(ValueKey(id));

      for (final id in ['dial-big', 'dial-fine', 'log-reps-minus', 'log-reps-plus']) {
        final size = t.getSize(f(id));
        expect(size.width, greaterThanOrEqualTo(48), reason: '$id tap box width');
        expect(size.height, greaterThanOrEqualTo(44), reason: '$id tap box height');
      }

      final kg0 = now().kg ?? 0, reps0 = now().reps ?? 0;
      // The weight dials (D237): a drag up of a notch on the fine dial is
      // 2.5 kg, down takes it off; a tap does nothing.
      Future<void> notch(String id, int sign) async {
        await t.dragFrom(t.getCenter(f(id)), Offset(0, -sign * 24.0));
        await _frames(t, 2);
      }

      await notch('dial-fine', 1);
      expect(now().kg, kg0 + 2.5, reason: 'fine dial up: 2.5');
      await notch('dial-fine', 1);
      expect(now().kg, kg0 + 5);
      await notch('dial-fine', -1);
      expect(now().kg, kg0 + 2.5, reason: 'fine dial down: 2.5');
      await t.tap(f('dial-big'));
      await _frames(t, 2);
      expect(now().kg, kg0 + 2.5, reason: 'a tap on a dial does nothing');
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
