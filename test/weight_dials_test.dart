// The two weight dials (lifting buddy ticket 06, D237): the left dial is
// 10 kg a notch, the right one 2.5 kg (0 / 2.5 / 5 / 7.5, it wraps into the
// left one). The total shows big between them with LAST under it; a tap on
// the total opens the keypad (D101). Only a drag turns a dial: round it,
// 1/12 of a turn a notch; a touch that starts on a dial is the dial's.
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
import 'fixtures/dial.dart';
import 'fixtures/started.dart';

const _profile = Profile(
  character: Character(sex: 'female', height: 80, muscle: 100, fat: 0),
  classId: 'paladin',
  difficultyId: 'sweat',
  areaId: 'gainsgard',
);

Finder _k(String k) => find.byKey(ValueKey(k));

Future<void> _frames(WidgetTester t, [int n = 10]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

String _dumbbell() => exerciseCatalog.all.firstWhere((e) => e.equipment == 'dumbbell' && e.category != 'cardio').id;

/// The app on the owner's phone (360 x 790 dp) with one dumbbell card and
/// no set yet; with [lastKg], a finished day of that move first.
Future<(LogStore, String)> _open(WidgetTester t, {double? lastKg}) async {
  t.view.physicalSize = const Size(360 * 3, 790 * 3);
  t.view.devicePixelRatio = 3;
  t.view.padding = const FakeViewPadding(top: 120);
  addTearDown(t.view.reset);
  var now = DateTime(2026, 11, 20, 10);
  SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile.toJson())});
  final store = LogStore(await SharedPreferences.getInstance(), clock: () => now);
  final id = _dumbbell();
  if (lastKg != null) {
    logSet(store, id);
    store.setSetLog(id, 0, kg: lastKg, reps: 8);
    store.finishWorkout();
    now = DateTime(2026, 11, 21, 10);
  }
  addCard(store, id);
  store.selectExercise(id);
  await t.pumpWidget(GymApp(store: store));
  await _frames(t, 20);
  if (find.byKey(const ValueKey('intro-card')).evaluate().isNotEmpty) {
    await t.pump(const Duration(milliseconds: 4100));
    await _frames(t, 4);
  }
  return (store, id);
}

/// One notch on dial [key] ([sign] -1: back): 1/12 of a turn round it.
Future<void> _notch(WidgetTester t, String key, {int sign = 1}) async {
  await notches(t, key, sign);
  await _frames(t, 2);
}

double _kg(LogStore s, String id) => s.nextSetLog(id).kg ?? 0;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  setUp(() => I18n.instance.useJson(langFiles));
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));

  testWidgets('the dials are 61 dp (owner: about 17 % over the first 52), the total between them, the strip 88 dp (the reps slider sets it, ticket 05)', (t) async {
    await _open(t);
    final big = t.getRect(_k('dial-big')), fine = t.getRect(_k('dial-fine')), total = t.getRect(_k('log-kg-value'));
    expect(big.width, 61);
    expect(fine.width, 61);
    expect(total.left, greaterThanOrEqualTo(big.right - 0.5));
    expect(total.right, lessThanOrEqualTo(fine.left + 0.5));
    expect(total.width, greaterThanOrEqualTo(60), reason: 'room for "102.5"');
    expect(t.getSize(_k('log-strip')).height, 88);
    expect(t.takeException(), isNull);
  });

  testWidgets('one notch of the left dial adds 10 kg; one back takes 10 off', (t) async {
    final (store, id) = await _open(t);
    final kg0 = _kg(store, id);
    await _notch(t, 'dial-big');
    expect(_kg(store, id), kg0 + 10);
    expect(store.nextSetLog(id).kgTyped, isTrue);
    await _notch(t, 'dial-big', sign: -1);
    expect(_kg(store, id), kg0);
  });

  testWidgets('four notches of the right dial add 10 kg in all: 2.5 a notch, it wraps into the left dial', (t) async {
    final (store, id) = await _open(t);
    store.setNextSetLog(id, kg: 20);
    await _frames(t, 2);
    for (var i = 1; i <= 4; i++) {
      await _notch(t, 'dial-fine');
      expect(_kg(store, id), 20 + 2.5 * i, reason: 'notch $i');
    }
    expect(find.descendant(of: _k('log-kg-value'), matching: find.text('30')), findsOneWidget);
  });

  testWidgets('a touch that starts on a dial is the dial\'s: a sideways drag across it turns it and never moves the card (D66)', (t) async {
    final (store, id) = await _open(t);
    final other = exerciseCatalog.all.firstWhere((e) => e.equipment == 'barbell' && e.category != 'cardio').id;
    addCard(store, other);
    store.selectExercise(id);
    await _frames(t, 4);
    store.setNextSetLog(id, kg: 20);
    await _frames(t, 2);
    // A straight sideways swipe over the top half of the fine dial, right to
    // left: round the top, so the hand goes back (anticlockwise).
    final c = dialCentre(t, 'dial-fine');
    await t.flingFrom(c + const Offset(20, -14), const Offset(-40, 0), 1200);
    await _frames(t, 10);
    expect(store.pickedCard, id, reason: 'the card did not move');
    expect(_kg(store, id), lessThan(20));
    // Left to right over the big dial: clockwise, more.
    final kg = _kg(store, id);
    await t.dragFrom(dialCentre(t, 'dial-big') + const Offset(-20, -14), const Offset(40, 0));
    await _frames(t, 10);
    expect(store.pickedCard, id);
    expect(_kg(store, id), greaterThan(kg));
    // A swipe that starts on the card, off the dials, still moves the card.
    final strip = t.getRect(_k('log-strip'));
    await t.flingFrom(Offset(strip.center.dx, strip.top - 30), const Offset(-220, 0), 1200);
    await _frames(t, 10);
    expect(store.pickedCard, other);
  });

  testWidgets('1/12 of a turn is exactly one notch, both ways, a haptic each; a small wobble is none', (t) async {
    final (store, id) = await _open(t);
    final log = <String>[];
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate') log.add(call.arguments as String);
      return null;
    });
    addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    store.setNextSetLog(id, kg: 40);
    await _frames(t, 2);
    for (final (from, deg, kg) in [(-90.0, 30.0, 42.5), (0.0, -30.0, 40.0), (90.0, 30.0, 42.5), (180.0, -30.0, 40.0)]) {
      await turnDial(t, 'dial-fine', deg, from: from);
      expect(_kg(store, id), kg, reason: 'from $from by $deg');
    }
    expect(log, List.filled(4, 'HapticFeedbackType.selectionClick'));
    await turnDial(t, 'dial-big', 12);
    await turnDial(t, 'dial-big', -12);
    expect(_kg(store, id), 40, reason: 'a wobble');
    // A whole turn: 12 notches.
    await turnDial(t, 'dial-big', 360);
    expect(_kg(store, id), 160);
  });

  testWidgets('a tap on a dial does nothing; no wall at 150 kg; never below 0', (t) async {
    final (store, id) = await _open(t);
    store.setNextSetLog(id, kg: 150);
    await _frames(t, 2);
    await t.tap(_k('dial-big'));
    await t.tap(_k('dial-fine'));
    await _frames(t, 2);
    expect(_kg(store, id), 150);
    await _notch(t, 'dial-big');
    expect(_kg(store, id), 160);
    store.setNextSetLog(id, kg: 5);
    await _frames(t, 2);
    await _notch(t, 'dial-big', sign: -1);
    expect(_kg(store, id), 0);
  });

  testWidgets('a haptic tick on every notch', (t) async {
    final (_, _) = await _open(t);
    final log = <String>[];
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate') log.add(call.arguments as String);
      return null;
    });
    addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await _notch(t, 'dial-fine');
    expect(log, ['HapticFeedbackType.selectionClick']);
  });

  testWidgets('DONE logs the total the dials set', (t) async {
    final (store, id) = await _open(t);
    store.setNextSetLog(id, kg: 0);
    await _frames(t, 2);
    await _notch(t, 'dial-big');
    await _notch(t, 'dial-big');
    await _notch(t, 'dial-fine');
    expect(_kg(store, id), 22.5);
    await t.tap(_k('dialogue-done'));
    await _frames(t, 20);
    expect(store.setLogs(id).single.kg, 22.5);
  });

  testWidgets('after a set the dials edit the coming set (D236), and DONE logs it with the total shown (spec rule 1)', (t) async {
    final (store, id) = await _open(t, lastKg: 10);
    store.setNextSetLog(id, kg: 20, reps: 8);
    await t.tap(_k('dialogue-done'));
    await _frames(t, 20);
    if (find.byKey(const ValueKey('intro-card')).evaluate().isNotEmpty) {
      await t.pump(const Duration(milliseconds: 4100));
      await _frames(t, 4);
    }
    expect(store.setLogs(id).single.kg, 20);
    await _notch(t, 'dial-fine');
    expect(store.setLogs(id).single.kg, 20, reason: 'the set just done stays');
    expect(store.nextSetLog(id).kg, 22.5, reason: 'the dials edit the coming set');
    await t.tap(_k('dialogue-done'));
    await _frames(t, 20);
    expect(store.setLogs(id).map((l) => (l.kg, l.reps)), [(20, 8), (22.5, 8)], reason: 'not the last day\'s 10 kg');
  });

  testWidgets('a tap on the total opens the keypad (D101); OK sets the weight', (t) async {
    final (store, id) = await _open(t);
    await t.tap(_k('log-kg-value'));
    await _frames(t, 10);
    expect(_k('arcade-keypad'), findsOneWidget);
    for (final d in ['4', '2']) {
      await t.tap(_k('pad-$d'));
    }
    await t.tap(_k('pad-ok'));
    await _frames(t, 10);
    expect(_kg(store, id), 42);
  });

  testWidgets('LAST shows last time\'s weight under the total; past that day\'s sets, its last set', (t) async {
    final (store, id) = await _open(t, lastKg: 17.5);
    expect(t.widget<Text>(_k('log-kg-last')).data, 'LAST 17.5');
    // Past the sets of the last day (it had 1): its last set.
    for (var i = 0; i < 3; i++) {
      store.addSet(id);
    }
    await _frames(t, 4);
    expect(store.setsToday(id), 3);
    expect(t.widget<Text>(_k('log-kg-last')).data, 'LAST 17.5');
    expect(t.takeException(), isNull);
  });
}
