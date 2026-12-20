// The set rows' boxes, WEIGHT and REPS (home list H5, D463, owner 20 Dec 2026):
// last time's value prefilled. There are no + and - buttons (owner, 17 Dec
// 2026): a tap on a box opens the arcade keypad, the only way to set it. The
// keypad keeps the typed weight, to 0.5 kg; reps are 1 to 99 (D465). A box
// sets its own row: the coming set, a planned row, or a logged set. A drag on
// a row scrolls the list.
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
import 'package:gym_app/views/set_rows.dart' show setRowHeight;

import 'fixtures/started.dart';
import 'fixtures/v4.dart';
import 'package:gym_app/views/set_log.dart' show pipText;
import 'flows/support.dart' show inSection, openKgBox, openKgText, openRepsBox, openRepsText, openSwipe;
import 'swipe_log.dart';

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
  store.addToToday(first);
  await t.pumpWidget(GymApp(store: store));
  await _settle(t);
  return store;
}

/// The check of the open set.
Future<void> _log(WidgetTester t) async {
  await swipeLog(t, settle: false);
  await t.pump(const Duration(milliseconds: 100));
}

/// The open row's box for the old names `log-kg-value` and `log-reps-value`.
Finder _box(String key) => switch (key) {
  'log-kg-value' => openKgBox,
  'log-reps-value' => openRepsBox,
  _ => _k(key),
};

/// A tap on box [key] (a Finder, or an old name), [digits] on the keypad, OK.
Future<void> _type(WidgetTester t, Object key, List<String> digits) async {
  await t.tap(key is Finder ? key : _box(key as String));
  await _settle(t);
  expect(_k('arcade-keypad'), findsOneWidget);
  for (final d in digits) {
    await t.tap(_k(d == '.' ? 'pad-point' : 'pad-$d'));
  }
  await t.tap(_k('pad-ok'));
  await _settle(t);
}

String _text(WidgetTester t, String key) => t.widget<Text>(switch (key) {
  'log-kg-number' => openKgText,
  'log-reps-number' => openRepsText,
  _ => _k(key),
}).data!;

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

  test('a typed weight stays on the 0.5 kg grid, 0 to 999 (D465)', () {
    expect(typedKg(22), 22);
    expect(typedKg(24), 24);
    expect(typedKg(22.3), 22.5);
    expect(typedKg(5000), 999);
  });

  testWidgets('last time\'s weight and reps are prefilled, with no LAST line (D527)', (t) async {
    final store = await _open(t);
    expect(_text(t, 'log-kg-number'), '60');
    expect(_k('log-kg-last'), findsNothing);
    expect(_text(t, 'log-reps-number'), '8');
    expect(_k('log-reps-last'), findsNothing);
    // Set 2 comes: the last day's set 2.
    await _log(t);
    await t.pump(const Duration(seconds: 5));
    await _settle(t);
    expect(store.setsToday(_bench), 1);
  });

  testWidgets('no LAST on the open row: none under the numbers, no row line (D527)', (t) async {
    await _open(t);
    Finder lasts() => find.descendant(of: inSection(_bench, 'set-rows'), matching: find.textContaining('LAST'));
    expect(lasts(), findsNothing, reason: 'coming set');
    expect(_k('set-last'), findsNothing);
    await _log(t);
    await t.pump(const Duration(seconds: 5));
    await _settle(t);
    expect(lasts(), findsNothing, reason: 'a logged set');
    expect(_k('set-last'), findsNothing);
  });

  testWidgets('the keypad sets the coming set and logs nothing; the check logs it', (t) async {
    final store = await _open(t);
    await _type(t, 'log-kg-value', ['7', '0']);
    await _type(t, 'log-reps-value', ['9']);
    expect(store.nextSetLog(_bench), const SetLog(kg: 70, reps: 9, kgTyped: true, repsTyped: true));
    expect(_text(t, 'log-reps-number'), '9');
    expect(store.setsToday(_bench), 0, reason: 'the inputs log nothing');
    await _log(t);
    expect(store.setLogs(_bench).single.reps, 9);
  });

  testWidgets('keypad rules: the start value is selected and the first digit replaces it; weight steps of 0.5, max 999', (t) async {
    final store = await _open(t);
    await t.tap(openKgBox);
    await _settle(t);
    expect(t.widget<Text>(_k('pad-value')).data, '60');
    await t.tap(_k('pad-9'));
    await t.pump();
    expect(t.widget<Text>(_k('pad-value')).data, '9', reason: 'the first digit replaces the start value');
    await t.tap(_k('pad-9'));
    await t.tap(_k('pad-9'));
    await t.tap(_k('pad-ok'));
    await _settle(t);
    expect(store.nextSetLog(_bench).kg, 999);
    await _type(t, 'log-kg-value', ['5', '.', '2']);
    expect(store.nextSetLog(_bench).kg, 5, reason: '5.2 goes to the 0.5 grid');
    await _type(t, 'log-kg-value', ['1', '2', '3', '4']);
    expect(store.nextSetLog(_bench).kg, 999, reason: 'max 999');
  });

  testWidgets('a reps count over the top comes down to 99 on OK; 0 goes to 1 (D465)', (t) async {
    final store = await _open(t);
    store.setNextSetLog(_bench, reps: 120);
    await _settle(t);
    await t.tap(openRepsBox);
    await _settle(t);
    await t.tap(_k('pad-ok'));
    await _settle(t);
    expect(store.nextSetLog(_bench).reps, 99);
    await _type(t, 'log-reps-value', ['0']);
    expect(store.nextSetLog(_bench).reps, 1);
  });

  testWidgets('a drag that starts on the open row scrolls the list and changes nothing', (t) async {
    final store = await _open(t);
    final before = store.nextSetLog(_bench);
    final position = t.state<ScrollableState>(find.descendant(of: _k('exercise-list'), matching: find.byType(Scrollable)).first).position;
    final start = position.pixels;
    for (final box in [openKgBox, openRepsBox, _k('open-set')]) {
      final key = box.toString();
      position.jumpTo(start);
      await t.pump();
      await t.drag(box, const Offset(0, -80));
      await t.pump(const Duration(seconds: 1));
      expect(_offset(t), greaterThan(start), reason: key);
      expect(store.nextSetLog(_bench), before, reason: key);
      expect(_k('arcade-keypad'), findsNothing, reason: key);
    }
    expect(store.pickedCard, _bench);
  });

  testWidgets('a tap on a number opens the keypad; a typed weight stays as typed, reps go 1 to 99 (D465)', (t) async {
    final store = await _open(t);
    await _type(t, 'log-kg-value', ['2', '2']);
    expect(store.nextSetLog(_bench).kg, 22);
    await _type(t, 'log-kg-value', ['2', '4']);
    expect(store.nextSetLog(_bench).kg, 24);
    await _type(t, 'log-reps-value', ['1', '2']);
    expect(store.nextSetLog(_bench).reps, 12);
    await _type(t, 'log-reps-value', ['1', '5', '0']);
    expect(store.nextSetLog(_bench).reps, 99);
    await _type(t, 'log-reps-value', ['0']);
    expect(store.nextSetLog(_bench).reps, 1);
  });

  testWidgets('OK on the keypad with no change keeps an old weight off the grid', (t) async {
    final store = await _open(t);
    store.setNextSetLog(_bench, kg: 22);
    await _settle(t);
    await t.tap(openKgBox);
    await _settle(t);
    await t.tap(_k('pad-ok'));
    await _settle(t);
    expect(store.nextSetLog(_bench).kg, 22);
  });

  testWidgets('the boxes of a logged set: the keypad fixes it, saves it, leaves it logged and leaves the coming set', (t) async {
    final store = await _open(t);
    await _log(t);
    await t.pump(const Duration(seconds: 5));
    await _settle(t);
    final coming = store.nextSetLog(_bench);
    await t.ensureVisible(inSection(_bench, 'set-kg-0'));
    await t.pump();
    final mark = store.openSession!.lastMarkAt;
    await _type(t, inSection(_bench, 'set-kg-0'), ['7', '0']);
    await _type(t, inSection(_bench, 'set-reps-0'), ['7']);
    expect(store.setsToday(_bench), 1, reason: 'the set stays logged');
    expect((store.setLogs(_bench).single.kg, store.setLogs(_bench).single.reps), (70, 7));
    expect(store.nextSetLog(_bench), coming);
    expect(store.openSession!.lastMarkAt, mark, reason: 'a log edit is no set mark');
    final again = LogStore(await SharedPreferences.getInstance(), clock: () => DateTime(2026, 11, 21, 10));
    expect((again.setLogs(_bench).single.kg, again.setLogs(_bench).single.reps), (70, 7));
  });

  testWidgets('a logged set of a bodyweight move: its check is a full target, with no trash (D511)', (t) async {
    final id = exerciseCatalog.all.firstWhere((e) => e.equipment == 'body only' && e.category != 'cardio').id;
    await _open(t, first: id);
    await _log(t);
    await t.pump(const Duration(seconds: 5));
    await _settle(t);
    await t.ensureVisible(inSection(id, 'set-check-0'));
    await t.pump();
    expect(t.getSize(inSection(id, 'set-row-0')).height, greaterThanOrEqualTo(44));
    expect(t.getSize(inSection(id, 'set-check-0')).shortestSide, greaterThanOrEqualTo(44));
    expect(_k('set-trash'), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('a bodyweight move has a live weight: grey "—" until kg is typed; 0 or cleared is "—" again', (t) async {
    final h = t.ensureSemantics();
    final id = exerciseCatalog.all.firstWhere((e) => e.equipment == 'body only' && e.category != 'cardio').id;
    final store = await _open(t, first: id);
    expect(_text(t, 'log-kg-number'), '—');
    expect(openKgBox, findsOneWidget);
    expect(t.getSemantics(openKgBox).flagsCollection.isEnabled, isTrue);
    // The same height as any row: the list does not jump.
    expect(t.getSize(inSection(id, 'set-row-0')).height, setRowHeight);
    await _type(t, 'log-kg-value', ['1', '0']);
    expect(_text(t, 'log-kg-number'), '10');
    expect(store.nextSetLog(id).kg, 10);
    await _type(t, 'log-reps-value', ['9']);
    await _log(t);
    await t.pump(const Duration(seconds: 5));
    await _settle(t);
    expect(store.setLogs(id).single.kg, 10);
    expect(pipText(store.setLogs(id).single), '10×9');
    expect(t.widget<Text>(inSection(id, 'set-row-kg-0')).data, '10', reason: 'a typed weight shows like any weight');
    // 0 gives "—" again.
    await t.ensureVisible(inSection(id, 'set-kg-0'));
    await t.pump();
    await _type(t, inSection(id, 'set-kg-0'), ['0']);
    expect(store.setLogs(id).single.kg, 0);
    expect(t.widget<Text>(inSection(id, 'set-row-kg-0')).data, '—');
    expect(pipText(store.setLogs(id).single), '×9');
    // So does a cleared box.
    await t.ensureVisible(inSection(id, 'set-kg-0'));
    await _type(t, inSection(id, 'set-kg-0'), ['6']);
    expect(store.setLogs(id).single.kg, 6);
    await t.tap(inSection(id, 'set-kg-0'));
    await _settle(t);
    await t.tap(_k('pad-del'));
    await t.tap(_k('pad-ok'));
    await _settle(t);
    expect(store.setLogs(id).single.kg, 0);
    expect(t.widget<Text>(inSection(id, 'set-row-kg-0')).data, '—');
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
      final strip = t.getRect(_k('open-set'));
      final rects = <Rect>[];
      for (final f in [openKgBox, openRepsBox, openSwipe]) {
        final k = f.toString();
        final r = t.getRect(f);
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
      // The set number is left of the numbers, the check right of them.
      final kg = t.getRect(openKgBox), reps = t.getRect(openRepsBox);
      final number = t.getRect(find.descendant(of: _k('open-set'), matching: _k('set-row-0')));
      expect(number.left, lessThan(kg.left), reason: 'the set number is at the left of the row');
      expect(t.getRect(openSwipe).left, greaterThanOrEqualTo(reps.right));
      expect(t.takeException(), isNull);
    });
  }
}
