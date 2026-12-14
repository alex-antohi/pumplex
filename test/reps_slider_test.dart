// The vertical reps slider (lifting buddy ticket 05, D236): 1 rep per notch
// (1 to 30), a selection click per notch, a ghost mark at last time's reps.
// Its value is the reps of the next DONE; a done row picked on the card is
// fixed instead.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/store.dart';
import 'package:gym_app/views/reps_slider.dart';
import 'fixtures/started.dart';
import 'flows/support.dart' show inSection;
import 'fixtures/v4.dart';

const _profile = Profile(
  character: Character(sex: 'female', height: 80, muscle: 100, fat: 0),
  classId: 'paladin',
  difficultyId: 'sweat',
  areaId: 'gainsgard',
);

const _bench = 'Barbell_Bench_Press_-_Medium_Grip';
const _squat = 'Barbell_Squat';

/// A past session on 18 Nov: bench 60 x 8, 62.5 x 6, 62.5 x 5.
final _past = jsonEncode({
  '2026-11-18': {
    'exercises': [
      {'exerciseId': _bench, 'sets': 3, 'log': [{'kg': 60, 'reps': 8}, {'kg': 62.5, 'reps': 6}, {'kg': 62.5, 'reps': 5}]},
    ],
  },
});

/// The app on a 360 x 780 dp phone in a workout with the bench and the
/// squat (3 squat sets first: the level-up cards come before the app).
Future<LogStore> _open(WidgetTester t, {String first = _bench}) async {
  t.view.physicalSize = const Size(360 * 3, 780 * 3);
  t.view.devicePixelRatio = 3;
  t.view.padding = const FakeViewPadding(top: 120);
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile.toJson()), 'sessions_v4': v4(_past)});
  final store = LogStore(await SharedPreferences.getInstance(), clock: () => DateTime(2026, 11, 21, 10));
  startWorkout(store, [first, _squat], {_squat: 3});
  store.selectExercise(first);
  await t.pumpWidget(GymApp(store: store));
  await _settle(t);
  return store;
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 10; i++) {
    await t.pump(const Duration(milliseconds: 80));
  }
}

Finder _k(String k) => find.byKey(ValueKey(k));

/// A tap on [key], then time for a level-up card (it holds a few seconds).
Future<void> _press(WidgetTester t, String key) async {
  await t.tap(_k(key));
  await t.pump(const Duration(seconds: 5));
  await t.pump(const Duration(seconds: 5));
  await _settle(t);
}

/// Drags the ruler by [notches] (up: more reps) and lets go.
Future<void> _drag(WidgetTester t, double notches) async {
  await t.drag(_k('log-reps-slider'), Offset(0, -notches * repsNotch));
  await _settle(t);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  setUp(() => I18n.instance.useJson(langFiles));
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));

  testWidgets('a drag of 3 notches up adds 3 reps, one click per notch; DONE logs that value', (t) async {
    final store = await _open(t);
    var clicks = 0;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate' && call.arguments == 'HapticFeedbackType.selectionClick') clicks++;
      return null;
    });
    addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    expect(store.nextSetLog(_bench).reps, 8, reason: 'set 1 of the last day');
    await _drag(t, 3);
    expect(store.nextSetLog(_bench), const SetLog(kg: 60, reps: 11, repsTyped: true));
    expect(clicks, 3);
    expect(store.setsToday(_bench), 0, reason: 'the slider logs nothing');
    await _press(t, 'dialogue-done');
    expect(store.setLogs(_bench).single.reps, 11);
  });

  testWidgets('down for fewer reps; the range stops at 1 and 30', (t) async {
    final store = await _open(t);
    await _drag(t, -2);
    expect(store.nextSetLog(_bench).reps, 6);
    await _drag(t, -20);
    expect(store.nextSetLog(_bench).reps, repsMin);
    await _drag(t, 40);
    expect(store.nextSetLog(_bench).reps, repsMax);
  });

  testWidgets('after DONE the slider sets the next set; the ghost mark is last time\'s reps of that set', (t) async {
    final store = await _open(t);
    RepsSlider slider() => t.widget<RepsSlider>(find.byType(RepsSlider));
    expect((slider().value, slider().ghost), (8, 8));
    await _press(t, 'dialogue-done');
    // Set 2 comes: the last day's set 2 is 6 reps.
    expect((slider().value, slider().ghost), (6, 6));
    await _drag(t, 1.4); // a drag starts past the 18 dp touch slop
    expect(store.nextSetLog(_bench).reps, 7);
    expect(store.setLogs(_bench).single.reps, 8, reason: 'set 1 stays');
    // The open row on the card shows the value (D277).
    expect(slider().value, 7);
    await _press(t, 'dialogue-done');
    expect(store.setLogs(_bench).map((l) => l.reps), [8, 7]);
  });

  testWidgets('a done row picked on the card: the slider fixes that set; a second tap goes back to the next set', (t) async {
    final store = await _open(t);
    await _press(t, 'dialogue-done');
    Future<void> pressRow() async {
      await t.ensureVisible(inSection(_bench, 'set-row-0'));
      await t.pump();
      await t.tap(inSection(_bench, 'set-row-0'));
      await _settle(t);
    }

    await pressRow();
    expect(t.widget<RepsSlider>(find.byType(RepsSlider)).value, 8);
    await _drag(t, -2);
    expect(store.setLogs(_bench).single.reps, 6);
    await pressRow();
    await _drag(t, 2);
    expect(store.setLogs(_bench).single.reps, 6, reason: 'set 1 is let go');
    expect(store.nextSetLog(_bench).reps, 8, reason: 'the next set: 6 + 2');
  });

  testWidgets('a tap over the marker adds one rep, under it takes one off', (t) async {
    final store = await _open(t);
    final r = t.getRect(_k('log-reps-slider'));
    await t.tapAt(r.topCenter + const Offset(0, 8));
    await _settle(t);
    expect(store.nextSetLog(_bench).reps, 9);
    await t.tapAt(r.bottomCenter - const Offset(0, 8));
    await t.pump();
    await t.tapAt(r.bottomCenter - const Offset(0, 8));
    await _settle(t);
    expect(store.nextSetLog(_bench).reps, 7);
  });

  testWidgets('a tap on the number still opens the keypad (D101)', (t) async {
    final store = await _open(t);
    await t.tap(_k('log-reps-value'));
    await _settle(t);
    await t.tap(_k('pad-del'));
    await t.tap(_k('pad-1'));
    await t.tap(_k('pad-2'));
    await t.tap(_k('pad-ok'));
    await _settle(t);
    expect(store.nextSetLog(_bench).reps, 12);
  });

  testWidgets('a bodyweight move has the slider too', (t) async {
    final id = exerciseCatalog.all.firstWhere((e) => e.equipment == 'body only' && e.category != 'cardio').id;
    final store = await _open(t, first: id);
    expect(find.byType(RepsSlider), findsOneWidget);
    await _drag(t, 2);
    expect(store.nextSetLog(id).reps, isNotNull);
    expect(t.takeException(), isNull);
  });
}
