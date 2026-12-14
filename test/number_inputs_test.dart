// The open row's inputs, W1 and R1 (home list H5, D463): last time's value
// prefilled and big with "LAST n" under it. Weight: −10 / −2.5 / +2.5 / +10,
// reps: − / +, all with hold to repeat (faster after about 0.5 s). A tap on a
// number opens the arcade keypad. The buttons stay on the 2.5 kg grid; the
// keypad keeps the typed weight, to 0.5 kg; reps are 1 to 99 (D465). They set
// the coming set, or the done set picked on its row. A drag on the open row
// scrolls the list.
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
import 'package:gym_app/views/number_inputs.dart';
import 'package:gym_app/views/set_rows.dart' show openRowHeight;

import 'fixtures/started.dart';
import 'fixtures/v4.dart';
import 'flows/support.dart' show inSection, setReps;

const _profile = Profile(
  character: Character(sex: 'female', height: 80, muscle: 100, fat: 0),
  classId: 'paladin',
  difficultyId: 'sweat',
  areaId: 'gainsgard',
);

const _bench = 'Barbell_Bench_Press_-_Medium_Grip';
const _squat = 'Barbell_Squat';

/// A past session on 18 Nov: bench 60 x 8, 62.5 x 6.
final _past = jsonEncode({
  '2026-11-18': {
    'exercises': [
      {'exerciseId': _bench, 'sets': 2, 'log': [{'kg': 60, 'reps': 8}, {'kg': 62.5, 'reps': 6}]},
    ],
  },
});

final _langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};

Finder _k(String k) => find.byKey(ValueKey(k));

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 10; i++) {
    await t.pump(const Duration(milliseconds: 80));
  }
}

/// The app on a phone with real insets, in a workout with the bench and then
/// [more] (3 squat sets by default).
Future<LogStore> _open(
  WidgetTester t, {
  String first = _bench,
  List<String> more = const [_squat],
  double height = 780,
}) async {
  t.view.physicalSize = Size(360 * 3, height * 3);
  t.view.devicePixelRatio = 3;
  t.view.padding = const FakeViewPadding(top: 108, bottom: 144);
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile.toJson()), 'sessions_v4': v4(_past)});
  final store = LogStore(await SharedPreferences.getInstance(), clock: () => DateTime(2026, 11, 21, 10));
  startWorkout(store, [first, ...more], {for (final id in more) id: 3});
  store.selectExercise(first);
  await t.pumpWidget(GymApp(store: store));
  await _settle(t);
  return store;
}

Future<void> _tap(WidgetTester t, String key) async {
  if (key == 'dialogue-done') await setReps(t);
  await t.tap(_k(key));
  await t.pump(const Duration(milliseconds: 100));
}

String _text(WidgetTester t, String key) => t.widget<Text>(_k(key)).data!;

List<String> _clicks(WidgetTester t) {
  final log = <String>[];
  t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'HapticFeedback.vibrate') log.add(call.arguments as String);
    return null;
  });
  addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
  return log;
}

double _offset(WidgetTester t) =>
    t.state<ScrollableState>(find.descendant(of: _k('exercise-list'), matching: find.byType(Scrollable)).first).position.pixels;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => I18n.instance.useJson(_langFiles));
  setUpAll(() async {
    exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync());
    // The app's fonts: the real text sizes, so a real overflow shows.
    Future<ByteData> font(String f) async => ByteData.sublistView(File('assets/fonts/$f').readAsBytesSync());
    await (FontLoader('Anton')..addFont(font('Anton-Regular.ttf'))).load();
    await (FontLoader('Space Mono')
          ..addFont(font('SpaceMono-Regular.ttf'))
          ..addFont(font('SpaceMono-Bold.ttf')))
        .load();
  });

  test('a weight step goes from the exact value (D472); below 0 and over the top are refused', () {
    expect(stepKg(40, 2.5), 42.5);
    expect(stepKg(40, -10), 30);
    expect(stepKg(22, 10), 32);
    expect(stepKg(22, -2.5), 19.5);
    expect(stepKg(61.5, 2.5), 64);
    expect(stepKg(2.5, -2.5), 0);
    expect(stepKg(7.5, -10), isNull);
    expect(stepKg(1, -2.5), isNull);
    expect(stepKg(0, -2.5), isNull);
    expect(stepKg(995, 10), isNull);
    expect(typedKg(22), 22);
    expect(typedKg(24), 24);
    expect(typedKg(22.3), 22.5);
    expect(typedKg(5000), 999);
  });

  testWidgets('last time\'s weight and reps are prefilled, with LAST under each', (t) async {
    final store = await _open(t);
    expect(_text(t, 'log-kg-number'), '60');
    expect(_text(t, 'log-kg-last'), 'LAST 60');
    expect(_text(t, 'log-reps-number'), '8');
    expect(_text(t, 'log-reps-last'), 'LAST 8');
    // Set 2 comes: the last day's set 2.
    await _tap(t, 'dialogue-done');
    await t.pump(const Duration(seconds: 5));
    await _settle(t);
    expect(store.setsToday(_bench), 1);
    expect(_text(t, 'log-kg-last'), 'LAST 62.5');
    expect(_text(t, 'log-reps-last'), 'LAST 6');
  });

  testWidgets('one LAST on the open row: the LAST n under each number, no row line (D464)', (t) async {
    await _open(t);
    Finder lasts() => find.descendant(of: _k('log-strip'), matching: find.textContaining('LAST'));
    expect(lasts(), findsNWidgets(2), reason: 'coming set');
    expect(_k('set-last'), findsNothing);
    await _tap(t, 'dialogue-done');
    await t.pump(const Duration(seconds: 5));
    await _settle(t);
    await t.ensureVisible(inSection(_bench, 'set-row-0'));
    await t.pump();
    await t.tap(inSection(_bench, 'set-row-0'));
    await _settle(t);
    expect(lasts(), findsNWidgets(2), reason: 'a done set open');
    expect(_k('set-last'), findsNothing);
  });

  testWidgets('the buttons set the coming set, a click each; LOG SET logs it', (t) async {
    final store = await _open(t);
    final clicks = _clicks(t);
    await _tap(t, 'kg-up');
    expect(store.nextSetLog(_bench).kg, 62.5);
    await _tap(t, 'kg-up-big');
    expect(store.nextSetLog(_bench).kg, 72.5);
    await _tap(t, 'kg-down');
    expect(store.nextSetLog(_bench).kg, 70);
    await _tap(t, 'kg-down-big');
    expect(store.nextSetLog(_bench).kg, 60);
    await _tap(t, 'reps-up');
    await _tap(t, 'reps-up');
    await _tap(t, 'reps-down');
    expect(store.nextSetLog(_bench), const SetLog(kg: 60, reps: 9, kgTyped: true, repsTyped: true));
    expect(clicks, List.filled(7, 'HapticFeedbackType.selectionClick'));
    expect(_text(t, 'log-reps-number'), '9');
    expect(store.setsToday(_bench), 0, reason: 'the inputs log nothing');
    await _tap(t, 'dialogue-done');
    expect(store.setLogs(_bench).single.reps, 9);
  });

  testWidgets('reps stop at 99; an older, higher count steps down into the range (D465)', (t) async {
    final store = await _open(t);
    store.setNextSetLog(_bench, reps: 98);
    await _settle(t);
    await _tap(t, 'reps-up');
    await _tap(t, 'reps-up');
    expect(store.nextSetLog(_bench).reps, 99);
    store.setNextSetLog(_bench, reps: 120);
    await _settle(t);
    await _tap(t, 'reps-down');
    expect(store.nextSetLog(_bench).reps, 99);
  });

  testWidgets('reps stop at 1; weight stops at 0', (t) async {
    final store = await _open(t);
    store.setNextSetLog(_bench, kg: 2.5, reps: 2);
    await _settle(t);
    for (var i = 0; i < 3; i++) {
      await _tap(t, 'reps-down');
      await _tap(t, 'kg-down');
    }
    expect((store.nextSetLog(_bench).kg, store.nextSetLog(_bench).reps), (0, 1));
    await _tap(t, 'kg-down-big');
    expect(store.nextSetLog(_bench).kg, 0);
  });

  testWidgets('hold to repeat: nothing extra before 0.5 s, then it repeats and gets faster; release stops', (t) async {
    final store = await _open(t);
    int reps() => store.nextSetLog(_bench).reps!;
    final g = await t.startGesture(t.getCenter(_k('reps-up')));
    Future<void> wait(int ms) async {
      for (var i = 0; i < ms; i += 10) {
        await t.pump(const Duration(milliseconds: 10));
      }
    }

    await wait(450);
    expect(reps(), 8, reason: 'not yet');
    await wait(150);
    expect(reps(), 9, reason: 'the hold took hold');
    await wait(600);
    final early = reps() - 9;
    await wait(600);
    final late = reps() - 9 - early;
    expect(early, greaterThanOrEqualTo(3));
    expect(late, greaterThan(early), reason: 'faster');
    await g.up();
    final at = reps();
    await wait(1000);
    expect(reps(), at, reason: 'release stops, and adds no step');
  });

  testWidgets('a drag that starts on the open row scrolls the list and changes nothing', (t) async {
    final store = await _open(t);
    final before = store.nextSetLog(_bench);
    final position = t.state<ScrollableState>(find.descendant(of: _k('exercise-list'), matching: find.byType(Scrollable)).first).position;
    final start = position.pixels;
    for (final key in ['kg-up', 'kg-down-big', 'reps-up', 'log-kg-value', 'log-reps-value', 'log-strip']) {
      position.jumpTo(start);
      await t.pump();
      await t.drag(_k(key), const Offset(0, -80));
      await t.pump(const Duration(seconds: 1));
      expect(_offset(t), greaterThan(start), reason: key);
      expect(store.nextSetLog(_bench), before, reason: key);
      expect(_k('arcade-keypad'), findsNothing, reason: key);
    }
    expect(store.pickedCard, _bench);
  });

  testWidgets('a tap on a number opens the keypad; a typed weight stays as typed, reps go 1 to 99 (D465)', (t) async {
    final store = await _open(t);
    Future<void> type(String key, List<String> digits) async {
      await t.tap(_k(key));
      await _settle(t);
      expect(_k('arcade-keypad'), findsOneWidget);
      for (final d in digits) {
        await t.tap(_k('pad-$d'));
      }
      await t.tap(_k('pad-ok'));
      await _settle(t);
    }

    await type('log-kg-value', ['2', '2']);
    expect(store.nextSetLog(_bench).kg, 22);
    await type('log-kg-value', ['2', '4']);
    expect(store.nextSetLog(_bench).kg, 24);
    await type('log-reps-value', ['1', '2']);
    expect(store.nextSetLog(_bench).reps, 12);
    await type('log-reps-value', ['1', '5', '0']);
    expect(store.nextSetLog(_bench).reps, 99);
    await type('log-reps-value', ['0']);
    expect(store.nextSetLog(_bench).reps, 1);
  });

  testWidgets('OK on the keypad with no change keeps an old weight off the grid', (t) async {
    final store = await _open(t);
    store.setNextSetLog(_bench, kg: 22);
    await _settle(t);
    await t.tap(_k('log-kg-value'));
    await _settle(t);
    await t.tap(_k('pad-ok'));
    await _settle(t);
    expect(store.nextSetLog(_bench).kg, 22);
  });

  testWidgets('a done set picked on its row: the buttons fix it, save it, and leave the coming set', (t) async {
    final store = await _open(t);
    await _tap(t, 'dialogue-done');
    await t.pump(const Duration(seconds: 5));
    await _settle(t);
    final coming = store.nextSetLog(_bench);
    await t.ensureVisible(inSection(_bench, 'set-row-0'));
    await t.pump();
    await t.tap(inSection(_bench, 'set-row-0'));
    await _settle(t);
    final mark = store.openSession!.lastMarkAt;
    await _tap(t, 'kg-up-big');
    await _tap(t, 'reps-down');
    expect((store.setLogs(_bench).single.kg, store.setLogs(_bench).single.reps), (70, 7));
    expect(store.nextSetLog(_bench), coming);
    expect(store.openSession!.lastMarkAt, mark, reason: 'a log edit is no set mark');
    final again = LogStore(await SharedPreferences.getInstance(), clock: () => DateTime(2026, 11, 21, 10));
    expect((again.setLogs(_bench).single.kg, again.setLogs(_bench).single.reps), (70, 7));
  });

  testWidgets('a held step on a done set is saved even when the row closes before the finger lifts', (t) async {
    final store = await _open(t);
    await _tap(t, 'dialogue-done');
    await t.pump(const Duration(seconds: 5));
    await _settle(t);
    Future<void> pickRow() async {
      await t.ensureVisible(inSection(_bench, 'set-row-0'));
      await t.pump();
      await t.tap(inSection(_bench, 'set-row-0'), pointer: 7);
      await _settle(t);
    }

    await pickRow();
    final g = await t.startGesture(t.getCenter(_k('kg-up')), pointer: 1);
    for (var i = 0; i < 70; i++) {
      await t.pump(const Duration(milliseconds: 10));
    }
    final held = store.setLogs(_bench).single.kg!;
    expect(held, greaterThan(60));
    await pickRow(); // closes the row: the buttons set the coming set now
    await g.up();
    await _settle(t);
    final again = LogStore(await SharedPreferences.getInstance(), clock: () => DateTime(2026, 11, 21, 10));
    expect(again.setLogs(_bench).single.kg, greaterThanOrEqualTo(held));
  });

  testWidgets('a screen reader hears the unit of a weight step', (t) async {
    final h = t.ensureSemantics();
    await _open(t);
    expect(t.getSemantics(_k('kg-up-big')).label, '+10 KG');
    h.dispose();
  });

  testWidgets('an open done set of a bodyweight move: its number and its trash are full targets (D446)', (t) async {
    final id = exerciseCatalog.all.firstWhere((e) => e.equipment == 'body only' && e.category != 'cardio').id;
    await _open(t, first: id);
    await _tap(t, 'dialogue-done');
    await t.pump(const Duration(seconds: 5));
    await _settle(t);
    await t.ensureVisible(inSection(id, 'set-row-0'));
    await t.pump();
    await t.tap(inSection(id, 'set-row-0'));
    await _settle(t);
    for (final target in [inSection(id, 'set-row-0'), _k('set-trash')]) {
      expect(t.getSize(target).height, greaterThanOrEqualTo(44), reason: '$target');
    }
    expect(t.takeException(), isNull);
  });

  testWidgets('a bodyweight move shows the weight greyed: no tap, no hold, no keypad; the reps work (D466)', (t) async {
    final h = t.ensureSemantics();
    final id = exerciseCatalog.all.firstWhere((e) => e.equipment == 'body only' && e.category != 'cardio').id;
    final store = await _open(t, first: id);
    final clicks = _clicks(t);
    expect(_text(t, 'log-kg-number'), '—');
    expect(_text(t, 'log-kg-last'), 'LAST —');
    double dim(String key) => t.widget<Opacity>(find.ancestor(of: _k(key), matching: find.byType(Opacity)).first).opacity;
    for (final key in ['log-kg-value', 'kg-down-big', 'kg-down', 'kg-up', 'kg-up-big']) {
      expect(_k(key), findsOneWidget, reason: key);
      expect(dim(key), lessThan(0.5), reason: key);
      await t.tap(_k(key));
      await _settle(t);
      expect(_k('arcade-keypad'), findsNothing, reason: key);
    }
    final g = await t.startGesture(t.getCenter(_k('kg-up')));
    for (var i = 0; i < 100; i++) {
      await t.pump(const Duration(milliseconds: 10));
    }
    await g.up();
    await _settle(t);
    expect(store.nextSetLog(id), const SetLog(kg: 0, reps: 8));
    expect(clicks, isEmpty);
    expect(t.getSemantics(_k('kg-up')).flagsCollection.isEnabled, isFalse);
    // The same height as a weighted row: the list does not jump.
    expect(t.getSize(_k('log-strip')).height, openRowHeight);
    await _tap(t, 'reps-up');
    expect(store.nextSetLog(id).repsTyped, isTrue);
    await _tap(t, 'dialogue-done');
    await t.pump(const Duration(seconds: 5));
    await _settle(t);
    expect(store.setLogs(id).single.kg, 0);
    expect(inSection(id, 'set-row-kg-0'), findsNothing, reason: 'a logged bodyweight set shows no weight');
    expect(t.takeException(), isNull);
    h.dispose();
  });

  for (final (lang, scale, height) in [('en', 1.0, 780.0), ('en', 1.0, 791.0), ('ro', 1.6, 780.0), ('ro', 1.6, 791.0)]) {
    testWidgets('every input is a full target and nothing overflows: $lang $scale, 360 x $height', (t) async {
      I18n.instance.useJson(_langFiles, lang: lang);
      t.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final store = await _open(t, height: height);
      store.setNextSetLog(_bench, kg: 297.5, reps: 100);
      await _settle(t);
      final strip = t.getRect(_k('log-strip'));
      final rects = <Rect>[];
      for (final k in ['log-kg-value', 'kg-down-big', 'kg-down', 'kg-up', 'kg-up-big', 'reps-down', 'log-reps-value', 'reps-up']) {
        final r = t.getRect(_k(k));
        expect(r.width, greaterThanOrEqualTo(48), reason: k);
        expect(r.height, greaterThanOrEqualTo(48), reason: k);
        expect(strip.contains(r.topLeft) && strip.contains(r.bottomRight - const Offset(0.1, 0.1)), isTrue, reason: k);
        for (final o in rects) {
          expect(r.overlaps(o.deflate(0.1)), isFalse, reason: k);
        }
        rects.add(r);
      }
      // The whole open row shows between the world and the bar.
      final list = t.getRect(_k('exercise-list'));
      expect(strip.top, greaterThanOrEqualTo(list.top - 0.5));
      expect(strip.bottom, lessThanOrEqualTo(list.bottom + 0.5));
      // With its exercise's title over it: the lifter sees what they log.
      final title = t.getRect(inSection(_bench, 'exercise-title-area'));
      expect(title.top, greaterThanOrEqualTo(list.top - 0.5));
      // Each number sits between its own buttons.
      final kg = t.getRect(_k('log-kg-value')), reps = t.getRect(_k('log-reps-value'));
      expect(t.getRect(_k('kg-down')).right, lessThanOrEqualTo(kg.left), reason: 'kg −');
      expect(t.getRect(_k('kg-up')).left, greaterThanOrEqualTo(kg.right), reason: 'kg +');
      expect(t.getRect(_k('reps-down')).right, lessThanOrEqualTo(reps.left), reason: 'reps −');
      expect(t.getRect(_k('reps-up')).left, greaterThanOrEqualTo(reps.right), reason: 'reps +');
      expect(t.takeException(), isNull);
    });
  }
}
