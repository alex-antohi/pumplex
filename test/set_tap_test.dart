// A bigger, louder set tap (docs/tickets/set-logging, option A of
// docs/set-logging-options.md): the hit zone, the press-down, the haptics
// per kind of set and the −1 SET sign on a delete (D446).
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/area_art.dart';
import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/store.dart';
import 'package:gym_app/views/area_scene.dart';
import 'fixtures/started.dart';
import 'flows/support.dart' show inSection, setReps;

const _profile = Profile(
  character: Character(sex: 'female', height: 80, muscle: 100, fat: 0),
  classId: 'paladin',
  difficultyId: 'sweat',
  areaId: 'gainsgard',
);

Future<(LogStore, String)> _open(WidgetTester t) async {
  t.view.physicalSize = const Size(392 * 2.75, 2340);
  t.view.devicePixelRatio = 2.75;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile.toJson())});
  final prefs = await SharedPreferences.getInstance();
  final store = LogStore(prefs, clock: () => DateTime(2026, 11, 21, 10));
  final ids = store.chalkCards(const {}).take(3).map((g) => store.variantFor(g).id).toList();
  startWorkout(store, ids);
  for (var i = 0; i < 3; i++) {
    logSet(store, ids.first);
  }
  store.selectExercise(ids.first);
  await t.pumpWidget(GymApp(store: store));
  await t.pump(const Duration(seconds: 1));
  return (store, ids.first);
}

Finder get _obj => find.byKey(const ValueKey('world-object'));
Finder get _done => find.byKey(const ValueKey('dialogue-done'));
Finder get _undoText => find.byKey(const ValueKey('undo-text'));

Future<void> _wait(WidgetTester t) async {
  await t.pump(const Duration(milliseconds: 400));
  await t.pump(const Duration(milliseconds: 400));
}

/// Records the haptic kinds the app asks for.
List<String> _haptics(WidgetTester t) {
  final log = <String>[];
  t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'HapticFeedback.vibrate') log.add(call.arguments as String);
    return null;
  });
  addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
  return log;
}

/// LOG SET on the 4th planned set of [id], then a tap on its row: the logged
/// set is open, with the trash (D445, D446).
Future<void> _logAndOpen(WidgetTester t, LogStore store, String id, {List<String>? haptics}) async {
  store.addPlannedSet(id);
  await _wait(t);
  await setReps(t);
  haptics?.clear(); // the keypad's own clicks
  await t.tap(_done);
  await _wait(t);
  expect(store.setsToday(id), 4);
  if (haptics != null) {
    expect(haptics, isNotEmpty);
    expect(haptics.first, anyOf('HapticFeedbackType.mediumImpact', 'HapticFeedbackType.heavyImpact'));
    expect(haptics, isNot(contains('HapticFeedbackType.lightImpact')));
  }
  expect(_undoText, findsNothing);
  final row = inSection(id, 'set-row-3');
  await t.ensureVisible(row);
  await t.pump();
  await t.tap(row);
  await _wait(t);
  await t.ensureVisible(find.byKey(const ValueKey('set-trash')));
  await t.pump();
  haptics?.clear();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  setUp(() => I18n.instance.useJson(langFiles));
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));

  group('hit zone (ticket 01)', () {
    for (final a in areaArt.values) {
      test('${a.id}: holds the hit box, inside the scene, right of the lifter', () {
        final z = hitZone(a);
        final scene = Offset.zero & sceneSize;
        expect(z.contains(a.hitBox.topLeft) && z.contains(a.hitBox.bottomRight - const Offset(0.01, 0.01)), isTrue);
        expect(z.left, greaterThanOrEqualTo(0));
        expect(z.top, greaterThanOrEqualTo(0));
        expect(z.right, lessThanOrEqualTo(scene.right));
        expect(z.bottom, lessThanOrEqualTo(scene.bottom));
        expect(z.left, greaterThanOrEqualTo(a.lifterPos.dx + 52));
        // Bigger than the box: 12 art px on each side, where room allows.
        expect(z.width * z.height, greaterThan(a.hitBox.width * a.hitBox.height));
      });
    }
  });

  testWidgets('a tap on the object spot adds no set; the object does not sink (D229)', (t) async {
    final (store, id) = await _open(t);
    double dy() => t.widget<Transform>(find.byKey(const ValueKey('world-object-sprite'))).transform.getTranslation().y;
    final g = await t.startGesture(t.getCenter(_obj));
    await t.pump(const Duration(milliseconds: 50));
    expect(dy(), 0);
    await g.up();
    await _wait(t);
    expect(store.setsToday(id), 3);
  });

  test('setHaptic: heavy for a critical or the first set, medium for a normal one, selection past the cap (ticket 03)', () {
    expect(setHaptic(critical: true, first: false, capped: false), SetHaptic.heavy);
    expect(setHaptic(critical: false, first: true, capped: false), SetHaptic.heavy);
    expect(setHaptic(critical: false, first: false, capped: false), SetHaptic.medium);
    expect(setHaptic(critical: false, first: false, capped: true), SetHaptic.selection);
  });

  testWidgets('a set asks for a strong haptic; a delete for the light one (ticket 03, D446)', (t) async {
    final (store, id) = await _open(t);
    final log = _haptics(t);
    await _logAndOpen(t, store, id, haptics: log);
    await t.tap(find.byKey(const ValueKey('set-trash')));
    await _wait(t);
    expect(log, ['HapticFeedbackType.lightImpact']);
  });

  testWidgets('a delete shows −1 SET for a short time; a set does not (ticket 04, D446)', (t) async {
    final (store, id) = await _open(t);
    await _logAndOpen(t, store, id);
    await t.tap(find.byKey(const ValueKey('set-trash')));
    await t.pump(const Duration(milliseconds: 100));
    expect(store.setsToday(id), 3);
    expect(_undoText, findsOneWidget);
    expect(t.widget<Text>(_undoText).data, '−1 SET');
    await t.pump(const Duration(seconds: 1));
    await t.pump();
    expect(_undoText, findsNothing);
  });
}
