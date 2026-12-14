// The two weight dials (lifting buddy ticket 06, D237): the left dial is
// 10 kg a notch, the right one 2.5 kg (0 / 2.5 / 5 / 7.5, it wraps into the
// left one). The total shows big between them with LAST under it; a tap on
// the total opens the keypad (D101). Only a drag turns a dial: round it,
// 1/12 of a turn a notch; a touch that starts on a dial is the dial's.
import 'dart:convert';
import 'dart:math';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/store.dart';
import 'package:gym_app/views/weight_dials.dart';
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

  testWidgets('ticket 09 layout: 84 dp dial boxes (76 dp faces) at the strip\'s height, the total between them, a 52 dp reps slider, the strip 122 dp', (t) async {
    await _open(t);
    final big = t.getRect(_k('dial-big')), fine = t.getRect(_k('dial-fine')), total = t.getRect(_k('log-kg-value'));
    expect(big.width, 84);
    expect(fine.width, 84);
    expect(big.height, 88);
    expect(t.getSize(_k('log-reps-slider')).width, 52);
    expect(total.left, greaterThanOrEqualTo(big.right - 0.5));
    expect(total.right, lessThanOrEqualTo(fine.left + 0.5));
    // 44 dp number box (owner fix: close target) leaves 58 dp: "102.5" fits scaled down.
    expect(total.width, greaterThanOrEqualTo(56), reason: 'room for "102.5"');
    expect(t.getSize(_k('log-strip')).height, 122); // ticket 05: the history line and the footer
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

  testWidgets('a touch that starts on a dial is the dial\'s: a sideways drag across it turns it and never scrolls the list (D66, D456)', (t) async {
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
    double offset() =>
        t.state<ScrollableState>(find.descendant(of: _k('exercise-list'), matching: find.byType(Scrollable)).first).position.pixels;
    expect(store.pickedCard, id, reason: 'the open exercise stays');
    expect(offset(), 0);
    expect(_kg(store, id), lessThan(20));
    // Left to right over the big dial: clockwise, more.
    final kg = _kg(store, id);
    await t.dragFrom(dialCentre(t, 'dial-big') + const Offset(-20, -14), const Offset(40, 0));
    await _frames(t, 10);
    expect(store.pickedCard, id);
    expect(offset(), 0);
    expect(_kg(store, id), greaterThan(kg));
    // A drag that starts on a title, off the dials, still scrolls the list.
    await t.drag(inSection(id, 'exercise-title-area'), const Offset(0, -150));
    await _frames(t, 10);
    expect(offset(), greaterThan(0));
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

  testWidgets('a tap on a dial does nothing; no wall at 150 kg; a notch below 0 is refused (no clamp)', (t) async {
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
    expect(_kg(store, id), 5, reason: '5 − 10 is refused: the 5 stays');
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
    // The last day had 1 set: a second row, so one stays open after set 1.
    // (ONE MORE SET is not there before a logged set, D447.)
    store.addPlannedSet(id);
    await _frames(t, 4);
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
    // Every planned row is logged: ONE MORE SET opens a row again (D454).
    await t.ensureVisible(_k('set-more'));
    await t.tap(_k('set-more'));
    await _frames(t, 4);
    expect(t.widget<Text>(_k('log-kg-last')).data, 'LAST 17.5');
    expect(t.takeException(), isNull);
  });

  group('ticket 09 (D241)', () {
    List<String> hapticLog(WidgetTester t) {
      final log = <String>[];
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'HapticFeedback.vibrate') log.add((call.arguments as String).replaceFirst('HapticFeedbackType.', ''));
        return null;
      });
      addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
      return log;
    }

    test('dialStep: 2.5 and 10 kg notches; a refused step at 0 and the top; off-grid values go to the grid first', () {
      expect(dialStep(40, 2.5), 42.5);
      expect(dialStep(7.5, -10), isNull);
      expect(dialStep(0, -2.5), isNull);
      expect(dialStep(995, 10), isNull);
      expect(dialStep(61.5, 2.5), 62.5);
      expect(dialStep(61.5, -2.5), 60);
      expect(dialStep(61.5, 10), 70);
    });

    testWidgets('haptics: light for 10 kg, a click for 2.5 kg, medium on a carry and on LAST, one heavy at a wall', (t) async {
      final (store, id) = await _open(t, lastKg: 47.5);
      final log = hapticLog(t);
      store.setNextSetLog(id, kg: 40);
      await _frames(t, 2);
      await _notch(t, 'dial-big'); // 50
      await _notch(t, 'dial-fine', sign: -1); // 47.5: a carry (50 -> 47.5) and LAST
      await _notch(t, 'dial-fine', sign: -1); // 45
      expect(_kg(store, id), 45);
      expect(log, ['lightImpact', 'mediumImpact', 'selectionClick']);
      log.clear();
      store.setNextSetLog(id, kg: 5);
      await _frames(t, 2);
      await turnDial(t, 'dial-big', -90); // three refused notches: one heavy
      expect(_kg(store, id), 5);
      expect(log, ['heavyImpact']);
    });

    testWidgets('a delta badge over the total while a dial is held; it clears on release', (t) async {
      final (store, id) = await _open(t);
      store.setNextSetLog(id, kg: 40);
      await _frames(t, 2);
      final c = dialCentre(t, 'dial-big');
      const r = 26.0;
      Offset at(double deg) => c + Offset(cos(deg * pi / 180), sin(deg * pi / 180)) * r;
      final g = await t.startGesture(at(-90));
      for (var i = 1; i <= 20; i++) {
        await g.moveTo(at(-90 + 3.0 * i)); // 60°: two notches
        await t.pump(const Duration(milliseconds: 16));
      }
      expect(find.text('+20'), findsOneWidget);
      final badge = t.getRect(_k('dial-delta')), total = t.getRect(_k('log-kg-value'));
      expect(badge.top, lessThanOrEqualTo(total.top + 14), reason: 'over the total');
      await g.up();
      await _frames(t, 4);
      expect(_k('dial-delta'), findsNothing);
      expect(_kg(store, id), 60);
    });

    testWidgets('the LAST line turns lime on LAST; the faces show LAST\'s ghost notch', (t) async {
      final (store, id) = await _open(t, lastKg: 42.5);
      store.setNextSetLog(id, kg: 40);
      await _frames(t, 2);
      final faces = t.widgetList<CustomPaint>(find.descendant(of: _k('dial-fine'), matching: find.byType(CustomPaint))).map((c) => c.painter).whereType<DialFacePainter>();
      expect(faces.single.ghost, 17 % 12, reason: '42.5 is notch 17 of the fine dial');
      Color? chip() => t.widget<Container>(find.ancestor(of: _k('log-kg-last'), matching: find.byType(Container)).first).color;
      expect(chip(), isNull);
      await _notch(t, 'dial-fine');
      expect(_kg(store, id), 42.5);
      expect(chip(), isNotNull);
    });

    testWidgets('a turn on a done set: no new set mark, saved to disk once at the end of the drag', (t) async {
      final (store, id) = await _open(t);
      store.addSet(id);
      store.setSetLog(id, 0, kg: 40, reps: 8);
      await _frames(t, 4);
      await t.tap(_k('set-row-0')); // the strip now edits set 1
      await _frames(t, 4);
      final mark = store.openSession!.lastMarkAt;
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(LogStore.openSessionKey);
      final c = dialCentre(t, 'dial-big');
      const r = 26.0;
      Offset at(double deg) => c + Offset(cos(deg * pi / 180), sin(deg * pi / 180)) * r;
      final g = await t.startGesture(at(-90));
      for (var i = 1; i <= 20; i++) {
        await g.moveTo(at(-90 + 3.0 * i));
        await t.pump(const Duration(milliseconds: 16));
      }
      expect(store.setLogs(id).first.kg, 60);
      expect(prefs.getString(LogStore.openSessionKey), saved, reason: 'not saved during the drag');
      await g.up();
      await _frames(t, 2);
      expect(prefs.getString(LogStore.openSessionKey), isNot(saved), reason: 'saved at the end');
      expect(store.openSession!.lastMarkAt, mark, reason: 'a log edit is no set mark');
    });

    testWidgets('semantics: a slider with "40 kilograms, step 10", increase and decrease', (t) async {
      final h = t.ensureSemantics();
      final (store, id) = await _open(t);
      store.setNextSetLog(id, kg: 40);
      await _frames(t, 2);
      final node = t.getSemantics(_k('dial-big'));
      expect(node.value, '40 kilograms, step 10');
      expect(node.increasedValue, '50 kilograms, step 10');
      expect(node.decreasedValue, '30 kilograms, step 10');
      expect(node.flagsCollection.isSlider, isTrue);
      t.semantics.performAction(find.semantics.byValue('40 kilograms, step 10'), SemanticsAction.increase);
      await _frames(t, 2);
      expect(_kg(store, id), 50);
      expect(_k('dial-delta'), findsNothing, reason: 'no badge without a drag');
      h.dispose();
    });

    test('paint: the tick ends sit on the device pixel grid at 3x', () {
      for (final (a, b) in dialTicks(const Size.square(dialSize), 3)) {
        for (final v in [a.dx, a.dy, b.dx, b.dy]) {
          expect((v * 3 - (v * 3).round()).abs(), lessThan(1e-6), reason: '$v');
        }
      }
    });
  });
}
