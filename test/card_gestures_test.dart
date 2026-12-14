// Card gestures at the owner's phone size (360 x 790 dp), with the real app
// and the real fonts (D106, D100, D107):
// 1. a sideways swipe that starts on the chip area moves to the next or
//    previous exercise of Today; a tap on a chip still picks that chip.
// 2. Bench Press: its chips do not fit, so the chip area scrolls up and down
//    and the card keeps its exercise.
// 3. The weight dials of the strip: a notch per drag, a tap does nothing, a
//    tap box of at least 48 x 44 dp.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/i18n.dart';
import 'fixtures/dial.dart';
import 'fixtures/started.dart';
import 'flows/support.dart' show inSection;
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
        'weight dials (${withSet ? 'set 1 done and picked on its row' : 'coming set'}): a notch per drag, a tap does nothing, 48 x 44 dp box (reps: the slider, reps_slider_test)',
        (t) async {
      final store = await pumpApp(t, [_squat, _bench]);
      if (withSet) {
        store.setNextSetLog(_squat, kg: 60, reps: 8);
        logSet(store, _squat);
        await _frames(t);
        expect(inSection(_squat, 'set-row-0'), findsOneWidget);
        // The strip sets the coming set (D236): pick set 1 on its row to fix it.
        await t.tap(inSection(_squat, 'set-row-0'));
        await _frames(t, 2);
      }
      expect(find.byKey(const ValueKey('log-strip')), findsOneWidget);
      SetLog now() => withSet ? store.setLogs(_squat)[0] : store.nextSetLog(_squat);
      Finder f(String id) => find.byKey(ValueKey(id));

      for (final id in ['dial-big', 'dial-fine']) {
        final size = t.getSize(f(id));
        expect(size.width, greaterThanOrEqualTo(48), reason: '$id tap box width');
        expect(size.height, greaterThanOrEqualTo(44), reason: '$id tap box height');
      }

      final kg0 = now().kg ?? 0;
      // The weight dials (D237): 1/12 of a turn on the fine dial is 2.5 kg,
      // on the big dial 10 kg; back takes it off; a tap does nothing.
      Future<void> notch(String id, int sign) async {
        await notches(t, id, sign);
        await _frames(t, 2);
      }

      await notch('dial-fine', 1);
      expect(now().kg, kg0 + 2.5, reason: 'fine dial up: 2.5');
      await notch('dial-fine', 1);
      expect(now().kg, kg0 + 5);
      await notch('dial-fine', -1);
      expect(now().kg, kg0 + 2.5, reason: 'fine dial down: 2.5');
      await notch('dial-big', 1);
      expect(now().kg, kg0 + 12.5, reason: 'big dial up: 10');
      for (final id in ['dial-big', 'dial-fine']) {
        await t.tap(f(id));
        await _frames(t, 2);
        expect(now().kg, kg0 + 12.5, reason: 'a tap on $id does nothing');
      }
      expect(t.takeException(), isNull);
    });
  }
}
