// Ticket 09 (D241): the weight dials own their touches. These tests pin the
// gestures: a fling or a sloppy corner start on a dial never scrolls the
// list or changes the open exercise (D456), a second finger cannot change
// the open exercise while a dial is held,
// one finger counts per dial, arcs across 9 o'clock and through the centre,
// and refused notches at the bounds.
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/store.dart';
import 'fixtures/dial.dart';
import 'fixtures/started.dart';
import 'flows/support.dart' show inSection;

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

/// The app on a 360 x 790 dp phone with a dumbbell card (in front) and a
/// barbell card, the coming set at [kg].
Future<(LogStore, String, String)> _open(WidgetTester t, {double kg = 20}) async {
  t.view.physicalSize = const Size(360 * 3, 790 * 3);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile.toJson())});
  final store = LogStore(await SharedPreferences.getInstance(), clock: () => DateTime(2026, 11, 21, 10));
  final id = exerciseCatalog.all.firstWhere((e) => e.equipment == 'dumbbell' && e.category != 'cardio').id;
  final other = exerciseCatalog.all.firstWhere((e) => e.equipment == 'barbell' && e.category != 'cardio').id;
  addCard(store, id);
  addCard(store, other);
  store.selectExercise(id);
  store.setNextSetLog(id, kg: kg);
  await t.pumpWidget(GymApp(store: store));
  await _frames(t, 20);
  if (_k('intro-card').evaluate().isNotEmpty) {
    await t.pump(const Duration(milliseconds: 4100));
    await _frames(t, 4);
  }
  expect(store.pickedCard, id);
  return (store, id, other);
}

double _kg(LogStore s, String id) => s.nextSetLog(id).kg ?? 0;

/// How far the exercise list is scrolled.
double _offset(WidgetTester t) =>
    t.state<ScrollableState>(find.descendant(of: _k('exercise-list'), matching: find.byType(Scrollable)).first).position.pixels;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  setUp(() => I18n.instance.useJson(langFiles));
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));

  testWidgets('a fling that starts on a dial leaves the list; a drag on the title scrolls it (control)', (t) async {
    final (store, id, _) = await _open(t);
    for (final key in ['dial-big', 'dial-fine']) {
      for (final move in const [Offset(-220, 0), Offset(220, 0), Offset(0, -220), Offset(0, 220)]) {
        await t.flingFrom(dialCentre(t, key) + const Offset(0, 10), move, 1500);
        await _frames(t, 10);
        expect(store.pickedCard, id, reason: '$key $move');
        expect(_offset(t), 0, reason: '$key $move');
      }
    }
    await t.drag(inSection(id, 'exercise-title-area'), const Offset(0, -150));
    await _frames(t, 10);
    expect(_offset(t), greaterThan(0));
  });

  testWidgets('a sloppy start in a corner of the dial box turns the dial and does not move the page', (t) async {
    final (store, id, _) = await _open(t);
    final box = t.getRect(_k('dial-big'));
    // Top-left corner, a sideways drag to the right: clockwise round the top.
    final kg0 = _kg(store, id);
    await t.dragFrom(box.topLeft + const Offset(2, 2), Offset(box.width - 4, 0));
    await _frames(t, 10);
    expect(store.pickedCard, id);
    expect(_offset(t), 0);
    expect(_kg(store, id), greaterThan(kg0), reason: 'the dial turned');
    // Bottom-right corner of the fine dial, a fling to the left.
    final fine = t.getRect(_k('dial-fine'));
    await t.flingFrom(fine.bottomRight - const Offset(2, 2), const Offset(-200, 0), 1500);
    await _frames(t, 10);
    expect(store.pickedCard, id);
    expect(_offset(t), 0);
  });

  testWidgets('finger 1 holds a dial while finger 2 flings a title: the open exercise stays', (t) async {
    final (store, id, _) = await _open(t);
    final hold = await t.startGesture(dialCentre(t, 'dial-big') + const Offset(0, -20), pointer: 1);
    await t.pump(const Duration(milliseconds: 50));
    await t.flingFrom(t.getCenter(inSection(id, 'exercise-title-area')), const Offset(-220, 0), 1500);
    await _frames(t, 4);
    await hold.up();
    await _frames(t, 10);
    expect(store.pickedCard, id);
  });

  testWidgets('two fingers on one dial: only the first counts', (t) async {
    final (store, id, _) = await _open(t, kg: 40);
    final c = dialCentre(t, 'dial-fine');
    const r = 26.0;
    Offset at(double deg) => c + Offset(cos(deg * pi / 180), sin(deg * pi / 180)) * r;
    final a = await t.startGesture(at(-90), pointer: 1);
    final b = await t.startGesture(at(90), pointer: 2);
    for (var i = 1; i <= 10; i++) {
      await a.moveTo(at(-90 + 3.0 * i)); // +30°: one notch
      await b.moveTo(at(90 + 3.0 * i)); // the second finger also +30°
      await t.pump(const Duration(milliseconds: 16));
    }
    await a.up();
    await b.up();
    await _frames(t, 4);
    expect(_kg(store, id), 42.5);
  });

  testWidgets('arcs: across 9 o\'clock, from 3 o\'clock, and a path through the centre gives nothing', (t) async {
    final (store, id, _) = await _open(t, kg: 40);
    await turnDial(t, 'dial-fine', 60, from: 150); // through 180° (9 o'clock)
    expect(_kg(store, id), 45);
    await turnDial(t, 'dial-fine', -60, from: 210);
    expect(_kg(store, id), 40);
    await turnDial(t, 'dial-big', 90, from: 0); // from 3 o'clock
    expect(_kg(store, id), 70);
    // Straight through the centre, left to right: the angle flips in the
    // dead zone, so no notch.
    final c = dialCentre(t, 'dial-big');
    final g = await t.startGesture(c + const Offset(-30, 0));
    for (var x = -27.0; x <= 30; x += 3) {
      await g.moveTo(c + Offset(x, 0));
      await t.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await _frames(t, 4);
    expect(_kg(store, id), 70);
  });

  testWidgets('bounds: at 0 a back notch keeps 0; at 7.5 the big dial back keeps 7.5 (no clamp)', (t) async {
    final (store, id, _) = await _open(t, kg: 0);
    await notches(t, 'dial-fine', -1);
    await _frames(t, 2);
    expect(_kg(store, id), 0);
    store.setNextSetLog(id, kg: 7.5);
    await _frames(t, 2);
    await notches(t, 'dial-big', -1);
    await _frames(t, 2);
    expect(_kg(store, id), 7.5);
  });
}
