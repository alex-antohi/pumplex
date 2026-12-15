// The dialogue bar at the bottom, under the card (lifting buddy tickets 01, 08;
// D229, D238; buddy hub ticket 06, D275, D276, D280): one row, LOG SET the
// whole width (D441). LOG SET is the only way to log a set; the trash on an
// open logged set takes it back (D446). ONE MORE SET is on the list (D277,
// D447); TIP and HISTORY are a tap on the Buddy (D279, D452).
// A tap or a hold on the world object does nothing for sets.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/buddy.dart';
import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/pumplex.dart';
import 'package:gym_app/store.dart';
import 'package:gym_app/views/area_life.dart' show LifterFx;
import 'package:gym_app/views/dialogue_bar.dart';
import 'package:gym_app/views/workout_layout.dart';
import 'fixtures/started.dart';
import 'flows/support.dart' show bubble, trashSet, setReps;

const _profile = Profile(
  character: Character(sex: 'female', height: 80, muscle: 100, fat: 0),
  classId: 'paladin',
  difficultyId: 'sweat',
  areaId: 'gainsgard',
);

/// The app on a 360 x 780 dp phone, in a workout with 3 cards; the first
/// card has [sets] sets.
Future<(LogStore, List<String>)> _open(WidgetTester t, {int sets = 3}) async {
  t.view.physicalSize = const Size(360 * 3, 780 * 3);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile.toJson())});
  final prefs = await SharedPreferences.getInstance();
  final store = LogStore(prefs, clock: () => DateTime(2026, 11, 21, 10));
  final ids = store.chalkCards(const {}).take(3).map((g) => store.variantFor(g).id).toList();
  startWorkout(store, ids);
  for (final id in ids) {
    while (store.plannedSets(id) < 3) {
    store.addPlannedSet(id);
  } // a new exercise plans one row (D505): these plan 3
  }
  for (var i = 0; i < sets; i++) {
    logSet(store, ids.first); // the level-ups (and their intro cards) happen here
  }
  store.addToToday(ids.first);
  await t.pumpWidget(GymApp(store: store));
  await t.pump(const Duration(seconds: 1));
  return (store, ids);
}

Future<void> _settle(WidgetTester t) async {
  await t.pump();
  await t.pump(const Duration(milliseconds: 400));
  await t.pump(const Duration(milliseconds: 400));
}

Finder _k(String k) => find.byKey(ValueKey(k));

/// [key] in the section of exercise [id] (D441).
Finder _in(String id, String key) => find.descendant(of: _k('section-$id'), matching: _k(key));

/// A tap on row [at] of exercise [id]: that exercise is open (D443).
Future<void> _openRow(WidgetTester t, String id, int at) async {
  await t.ensureVisible(_in(id, 'set-row-$at'));
  await t.pump();
  await t.tap(_in(id, 'set-row-$at'));
  await _settle(t);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  setUp(() => I18n.instance.useJson(langFiles));
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));

  testWidgets('the bar is one row under the list (D276): a LOG SET the whole width; no NEXT, UNDO, TIP, HISTORY or ONE MORE SET in it', (t) async {
    await _open(t);
    final front = t.getRect(_k('stage-front'));
    final card = t.getRect(_k('exercise-part'));
    final log = t.getRect(_k('dialogue-done'));
    final view = t.getRect(find.byType(MaterialApp));
    expect(front.top, greaterThanOrEqualTo(card.bottom - 0.01), reason: 'the bar is under the list');
    expect(front.height, 63);
    expect(find.text('LOG SET'), findsOneWidget);
    expect(log.height, greaterThanOrEqualTo(48));
    expect(log.left - view.left, lessThan(12));
    expect(view.right - log.right, lessThan(12));
    expect(view.bottom - log.bottom, lessThan(12));
    for (final k in ['dialogue-next', 'dialogue-tip', 'dialogue-history', 'dialogue-more', 'dialogue-undo']) {
      expect(_k(k), findsNothing, reason: k);
    }
  });

  testWidgets('DONE adds one set to the open exercise', (t) async {
    final (store, ids) = await _open(t);
    store.addPlannedSet(ids.first); // ONE MORE SET: its row is the open one
    await _settle(t);
    await setReps(t);
    await t.tap(_k('dialogue-done'));
    await _settle(t);
    expect(store.setsToday(ids.first), 4);
  });

  testWidgets('DONE fires the buddy\'s lift once; a delete does not (D232)', (t) async {
    final (store, ids) = await _open(t);
    final before = LifterFx.lift.value;
    store.addPlannedSet(ids.first);
    await _settle(t);
    await setReps(t);
    await t.tap(_k('dialogue-done'));
    await _settle(t);
    expect(LifterFx.lift.value, before + 1);
    await trashSet(t, 3, id: ids.first);
    expect(store.setsToday(ids.first), 3);
    expect(LifterFx.lift.value, before + 1);
  });

  testWidgets('the trash takes one set back; at 0 sets there is no trash (D446)', (t) async {
    final (store, ids) = await _open(t, sets: 1);
    await trashSet(t, 0, id: ids.first);
    expect(store.setsToday(ids.first), 0);
    expect(_k('set-trash'), findsNothing);
    await _openRow(t, ids.first, 0); // a ghost row has none
    expect(_k('set-trash'), findsNothing);
    expect(store.setsToday(ids.first), 0);
  });

  testWidgets('a tap and a hold on the world object add and take back nothing', (t) async {
    final (store, ids) = await _open(t);
    await t.tap(_k('world-object'), warnIfMissed: false);
    await _settle(t);
    expect(store.setsToday(ids.first), 3);
    await t.longPress(_k('world-object'), warnIfMissed: false);
    await _settle(t);
    expect(store.setsToday(ids.first), 3);
  });

  testWidgets('a Buddy tap and the ONE MORE SET row log nothing (D229)', (t) async {
    final (store, ids) = await _open(t);
    final xp = store.totalXp;
    await t.tap(_k('workout-character'));
    await t.longPress(_k('workout-character'));
    await t.ensureVisible(_in(ids.first, 'set-more'));
    await t.pump();
    await t.tap(_in(ids.first, 'set-more'));
    await _settle(t);
    expect((store.setsToday(ids.first), store.totalXp), (3, xp));
  });

  testWidgets('HOME with nothing to start: LOG SET off; no NEXT, no hub buttons (D379)', (t) async {
    t.view.physicalSize = const Size(360 * 3, 780 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile.toJson())});
    final store = LogStore(await SharedPreferences.getInstance(), clock: () => DateTime(2026, 11, 21, 10));
    await t.pumpWidget(GymApp(store: store));
    await t.pump(const Duration(seconds: 1));
    expect(store.started, isFalse);
    for (final k in ['dialogue-next', 'dialogue-start', 'dialogue-new', 'dialogue-edit', 'dialogue-history', 'dialogue-more', 'dialogue-undo']) {
      expect(_k(k), findsNothing, reason: k);
    }
    final sem = t.widget<Semantics>(find.descendant(of: _k('dialogue-done'), matching: find.byType(Semantics)).first);
    expect(sem.properties.enabled, isFalse);
  });

  testWidgets('360 x 780 dp: the bar and the list fit, no overflow', (t) async {
    await _open(t);
    expect(t.takeException(), isNull);
    expect(t.getRect(_k('dialogue-done')).bottom, lessThanOrEqualTo(780));
    final list = t.getRect(_k('exercise-list')), strip = t.getRect(_k('log-strip'));
    expect(strip.top, greaterThanOrEqualTo(list.top - 0.01), reason: 'the open row is in view');
    expect(strip.bottom, lessThanOrEqualTo(list.bottom + 0.01), reason: 'the open row is in view');
    expect(list.bottom, lessThanOrEqualTo(t.getRect(_k('dialogue-done')).top));
  });

  testWidgets('the coach bubble says the line for the open exercise, DONE, a delete, ONE MORE SET, the next one and the last move (D231, D461)', (t) async {
    final (store, ids) = await _open(t, sets: 1);
    String line() => bubble(t);
    Future<void> tap(String k) async {
      if (k == 'trash') {
        await trashSet(t, 1, id: ids.first); // the newest set
      } else {
        final key = k == 'more' ? _in(ids.first, 'set-more') : _k('dialogue-$k');
        if (k == 'done') await setReps(t);
        await t.ensureVisible(key);
        await t.pump();
        await t.tap(key);
        await _settle(t);
      }
      // A level-up card closes by itself; a tap would only close it.
      if (_k('intro-card').evaluate().isNotEmpty) await t.pump(const Duration(seconds: 3));
      await _settle(t);
    }

    expect(_k('coach-bubble'), findsOneWidget);
    expect(line(), startsWith('Set 2.')); // the set plan of the card in front
    await tap('done');
    expect(store.setsToday(ids.first), 2);
    expect(line(), 'Good set. My turn.');
    await t.pump(const Duration(seconds: 30)); // the line stays until the next one
    expect(line(), 'Good set. My turn.');
    await tap('trash');
    expect(store.setsToday(ids.first), 1);
    expect(line(), 'Set 2 taken back.');
    // ONE MORE SET shows with the open row on the last planned set (D447).
    expect(_in(ids.first, 'set-more'), findsNothing);
    await tap('done');
    await tap('more');
    expect(line(), 'One more set added.');
    // The last planned sets (4 with the one more): the open row goes on to the
    // next exercise by itself, and the buddy names it when the hit ends.
    for (var i = 0; i < 2; i++) {
      await tap('done');
    }
    expect(store.setsToday(ids.first), 4);
    await t.pump(const Duration(seconds: 2));
    await _settle(t);
    expect(line(), 'Next up: ${displayName(exerciseCatalog.byId[ids[1]]!)}.');
    // The last exercise. At its target (3 sets, no history) DONE says the last move.
    for (var i = 0; i < 3; i++) {
      logSet(store, ids[1]);
    }
    logSet(store, ids[2]);
    logSet(store, ids[2]);
    await _settle(t);
    await _openRow(t, ids[2], 2);
    await tap('done');
    expect(store.setsToday(ids[2]), 3);
    expect(line(), 'Last exercise. FINISH when you are done.');
    expect(t.takeException(), isNull);
  });

  testWidgets('a Buddy tap puts a cue of the open exercise\'s pattern in the bubble; the next tap shows the next one; no profile (D234, D279)', (t) async {
    final (store, ids) = await _open(t);
    store.addPlannedSet(ids.first); // the first exercise keeps the open row
    await _settle(t);
    String line() => bubble(t);
    final keys = buddyTipKeys(exerciseCatalog.byId[ids.first]!.pattern);
    await t.tap(_k('workout-character'));
    await _settle(t);
    expect(line(), I18n.instance.t(keys[0]));
    expect(_k('profile'), findsNothing); // the profile did not open
    await t.tap(_k('workout-character'));
    await _settle(t);
    expect(line(), I18n.instance.t(keys[1 % keys.length]));
    expect(line(), isNot(I18n.instance.t(keys[0])));
    expect(store.setsToday(ids.first), 3); // TIP logs nothing
    // The level bar still opens the profile.
    await t.tap(_k('top-level'));
    await _settle(t);
    expect(_k('profile'), findsOneWidget);
  });

  testWidgets('a Buddy tap (D452): last time, then the best, then HISTORY; a move with no history gives its tips only; the card has no history box', (t) async {
    t.view.physicalSize = const Size(360 * 3, 780 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile.toJson())});
    var now = DateTime(2026, 11, 20, 10);
    final store = LogStore(await SharedPreferences.getInstance(), clock: () => now);
    final all = store.chalkCards(const {}).take(3).map((g) => store.variantFor(g).id).toList();
    final ids = all.take(2).toList();
    // Yesterday: three sets of the first move.
    startWorkout(store, [ids.first], {ids.first: 3});
    for (final (i, (kg, reps)) in [(80.0, 8), (80.0, 8), (77.5, 7)].indexed) {
      store.setSetLog(ids.first, i, kg: kg, reps: reps);
    }
    expect(finishWorkout(store), isTrue);
    now = DateTime(2026, 11, 21, 10);
    startWorkout(store, ids, {all[2]: 1}); // a workout: the tap is about the exercise (D461)
    store.addToToday(ids.first);
    await t.pumpWidget(GymApp(store: store));
    await t.pump(const Duration(seconds: 1));
    String line() => bubble(t);
    Future<void> tap(String k) async {
      await t.tap(_k(k == 'buddy' ? 'workout-character' : 'dialogue-$k'));
      await _settle(t);
    }


    Future<void> ask(String start) async {
      for (var i = 0; i < 10; i++) {
        await tap('buddy');
        if (line().startsWith(start)) return;
      }
      fail('no "$start" line, the bubble says "${line()}"');
    }

    expect(_k('last-best'), findsNothing);
    expect(find.descendant(of: _k('exercise-list'), matching: find.text('LAST TIME')), findsNothing);
    await ask('Last time');
    expect(line(), 'Last time: 80 kg × 8, 8; 77.5 kg × 7.');
    await tap('buddy');
    expect(line(), 'Your best: 80 kilos for 8 reps.');
    await tap('buddy');
    expect(line(), '20 Nov: 80 kg × 8, 8; 77.5 kg × 7');
    // The count is kept per exercise: the second move has no history, so tips only.
    await _openRow(t, ids[1], 0);
    for (var i = 0; i < 6; i++) {
      await tap('buddy');
      expect(line(), isNot(anyOf(startsWith('Last time'), startsWith('Your best'), startsWith('20 Nov'))));
    }
    expect(store.setsToday(ids.first), 0); // a tap logs nothing
    expect(t.takeException(), isNull);
  });

  // The bar takes its buttons from a set (buddy hub ticket 01, D273, D276).
  Future<Rect> pumpBar(WidgetTester t, BarSet set) async {
    await t.pumpWidget(MaterialApp(
      theme: pumplexTheme(Brightness.dark),
      home: Align(alignment: Alignment.topLeft, child: SizedBox(width: 360, child: DialogueBar(key: const ValueKey('bar'), set: set))),
    ));
    return t.getRect(_k('bar'));
  }

  testWidgets('a two-row set: the small buttons over the big one, as high as the set says', (t) async {
    final taps = <String>[];
    final set = BarSet(
      small: [BarButton(key: 'a', label: 'NEW', onTap: () => taps.add('a')), const BarButton(key: 'b', label: 'PLAN')],
      big: BarButton(key: 'big', label: 'START', onTap: () => taps.add('big')),
    );
    final bar = await pumpBar(t, set);
    expect(set.height, 117);
    expect(bar.height, 114); // the stage front draws the 3 dp edge
    expect(t.getRect(_k('a')).bottom, lessThan(t.getRect(_k('big')).top));
    expect(t.getRect(_k('big')).width, 360);
    await t.tap(_k('a'));
    await t.tap(_k('b'), warnIfMissed: false); // no action: off
    await t.tap(_k('big'));
    expect(taps, ['a', 'big']);
  });

  testWidgets('a one-row set: the small button, then the big one wider at the right; 63 dp', (t) async {
    final set = BarSet(
      oneRow: true,
      small: [BarButton(key: 'next', label: 'NEXT', onTap: () {})],
      big: BarButton(key: 'log', label: 'LOG SET', onTap: () {}),
    );
    final bar = await pumpBar(t, set);
    expect(set.height, 63);
    expect(bar.height, 60);
    final next = t.getRect(_k('next')), log = t.getRect(_k('log'));
    expect(log.center.dy, next.center.dy);
    expect(log.left, greaterThan(next.right));
    expect(log.width, greaterThan(next.width * 1.5));
    expect(log.right, 360);
    expect(t.takeException(), isNull);
  });

  testWidgets('a set with no big button is one row of small ones', (t) async {
    final set = BarSet(small: [BarButton(key: 'a', label: 'BACK HOME', onTap: () {}), BarButton(key: 'b', label: 'SEE SESSION', onTap: () {})]);
    final bar = await pumpBar(t, set);
    expect(set.height, 59);
    expect(bar.height, 56);
    expect(t.getRect(_k('a')).center.dy, t.getRect(_k('b')).center.dy);
  });

  test('the scene window stays; a shorter bar\'s height goes to the exercise part (D276, D473)', () {
    for (final view in const [Size(360, 539), Size(360, 660), Size(360, 679), Size(412, 814)]) {
      final two = workoutFrame(view, 0, dialogueBarHeight), one = workoutFrame(view, 0, 63);
      expect(one.front, Rect.fromLTWH(0, view.height - 63, view.width, 63), reason: '$view');
      expect(one.scale, two.scale, reason: '$view');
      final saved = (one.front.top - one.scene.bottom) - (two.front.top - two.scene.bottom);
      expect(saved + one.scene.bottom - two.scene.bottom, dialogueBarHeight - 63, reason: '$view');
      // On a view with room for the window, the scene does not move at all.
      if (view.height - 220 - dialogueBarHeight >= sceneWindowHeight) expect(one.scene, two.scene, reason: '$view');
    }
  });
}
