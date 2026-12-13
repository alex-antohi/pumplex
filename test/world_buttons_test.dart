// The workout buttons in the world (D163, D164, D165): the sign strip with
// EXIT and FINISH, the stage front with the one-row bar, the UNDO plate under
// the scene, no trash on the card; the layout maths and its fallback.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/area_art.dart' show sceneSize;
import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/pumplex.dart' show contrastRatio;
import 'package:gym_app/store.dart';
import 'package:gym_app/views/area_signs.dart';
import 'package:gym_app/views/dialogue_bar.dart';
import 'package:gym_app/views/workout.dart';
import 'package:gym_app/views/workout_layout.dart';
import 'fixtures/started.dart';

Profile _profile(String areaId) => Profile(
      character: const Character(sex: 'female', height: 80, muscle: 100, fat: 0),
      classId: 'paladin',
      difficultyId: 'sweat',
      areaId: areaId,
    );

Future<void> _frames(WidgetTester t, [int n = 20]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

/// The scale rule from before the sign strip (D75), to check the scene keeps it.
int _oldScale(Size view) {
  final byWidth = (view.width / sceneSize.width).floor().clamp(1, 99);
  final world = [sceneSize.height * byWidth + 8, view.height - 240].reduce((a, b) => a < b ? a : b);
  final s = [view.width / sceneSize.width, world / sceneSize.height].reduce((a, b) => a < b ? a : b).floor();
  return s < 1 ? 1 : s;
}

void main() {
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  setUp(() => I18n.instance.useJson(langFiles));
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));

  group('layout (D163, D164)', () {
    // The workout view of each phone: the screen less about 101 dp of top
    // bar (the status bar, the app bar and its 6 dp line), no bottom inset
    // (the phone's bars are hidden, D81).
    const phones = {
      '360 x 640': Size(360, 539),
      '360 x 720': Size(360, 619),
      '360 x 780': Size(360, 679),
      '412 x 915': Size(412, 814),
    };
    for (final MapEntry(key: name, value: view) in phones.entries) {
      test('$name: the scale of before, the strip, the scene, the stage front, the exercise part', () {
        final f = workoutFrame(view);
        expect(f.scale, _oldScale(view), reason: 'the scene keeps its scale');
        // With the one-row bar (D276) only 360 x 720 has no room for the strip.
        final strip = view.height >= workoutStripMinHeight(f.scale);
        final saved = dialogueBarHeight - stageFrontHeight; // the one-row bar's room went to the world (D276)
        expect(f.signsOnScene, !strip, reason: 'the strip fits');
        expect(strip, name != '360 x 720');
        expect(f.strip, Rect.fromLTWH(0, 0, view.width, signStripHeight));
        expect(f.scene.top, lessThanOrEqualTo((view.height >= workoutStripMinHeight(f.scale, dialogueBarHeight) ? signStripHeight : thinSkyHeight) + saved));
        if (strip) expect(f.scene.top, greaterThanOrEqualTo(signStripHeight));
        expect(f.scene.size, sceneSize * f.scale.toDouble());
        expect(f.scene.center.dx, view.width / 2);
        expect(f.front, Rect.fromLTWH(0, view.height - stageFrontHeight, view.width, stageFrontHeight), reason: 'the bar at the bottom (D238)');
        expect(f.front.top - f.scene.bottom, greaterThanOrEqualTo(220), reason: 'the exercise part keeps its least room');
        expect(workoutWorld(view), Rect.fromLTRB(0, 0, view.width, f.scene.bottom));
        expect(workoutLayout(view), (f.scene, f.scale));
      });
    }

    test('the scales and the exercise part of the four phones', () {
      expect([for (final v in phones.values) workoutScale(v)], [1, 2, 2, 2]);
      expect([for (final v in phones.values) workoutFrame(v).front.top - workoutFrame(v).scene.bottom], [224, 220, 254, 349]);
    });

    test('the strip needs 48 + scene + 63 + 220 dp; scale 2: 631 dp', () {
      expect(stageFrontHeight, 63);
      expect(workoutStripMinHeight(2), 631);
      expect(workoutStripMinHeight(1), 481);
      expect(workoutHasStrip(const Size(360, 631)), isTrue);
      expect(workoutHasStrip(const Size(360, 630)), isFalse);
      // The bottom inset counts.
      expect(workoutHasStrip(const Size(360, 660), 30), isFalse);
    });

    test('fallback: too short for the strip, the sky is 8 dp and the signs sit over the scene; the stage front stays', () {
      const view = Size(360, 620);
      final f = workoutFrame(view);
      expect(f.scale, 2);
      expect(f.signsOnScene, isTrue);
      expect(f.scene.top, 37);
      expect(f.strip.overlaps(f.scene), isTrue);
      expect(f.front.bottom, view.height);
      expect(f.front.height, stageFrontHeight);
      expect(f.front.top - f.scene.bottom, 220);
    });

    test('fallback: shorter still, the scale stays, the exercise part keeps 220 dp and the scene top is cut off', () {
      const view = Size(360, 579);
      final f = workoutFrame(view);
      expect(f.scale, _oldScale(view));
      expect(f.scale, 2);
      expect(f.signsOnScene, isTrue);
      expect(f.front.top - f.scene.bottom, 220);
      expect(f.scene.top, -4);
    });

    test('every view from 400 to 1000 dp high: the old scale, the stage front at the bottom (D238), 220 dp for the exercise part', () {
      for (final w in [320.0, 360.0, 412.0]) {
        for (var h = 400.0; h <= 1000; h += 7) {
          final view = Size(w, h);
          final f = workoutFrame(view);
          expect(f.scale, _oldScale(view), reason: '$view');
          expect(f.front.bottom, view.height, reason: '$view');
          expect(f.front.top - f.scene.bottom, greaterThanOrEqualTo(220 - 0.001), reason: '$view');
          // The signs sit over the scene only when its top is in their strip.
          expect(f.signsOnScene, f.scene.top < signStripHeight, reason: '$view');
          expect(f.scene.top, lessThanOrEqualTo(signStripHeight + dialogueBarHeight - stageFrontHeight), reason: '$view');
          expect(workoutStage(view).bottom, lessThanOrEqualTo(f.scene.bottom), reason: 'the lifter stands in the scene');
          expect(f.scene.contains(workoutArena(view).center), isTrue, reason: '$view');
        }
      }
    });
  });

  group('sign looks (D163)', () {
    for (final id in ['arcade', 'riptide', 'gainsgard', 'rustbelt', 'frostbite', 'no-such-area']) {
      test('$id: the sign texts are readable (4.5:1 or more)', () {
        for (final exit in [true, false]) {
          final ink = signInk(id, exit: exit);
          expect(contrastRatio(ink.fg, ink.bg), greaterThanOrEqualTo(4.5), reason: exit ? 'EXIT' : 'FINISH');
        }
      });
    }

    test('an unknown area gets the arcade look', () {
      expect(signInk('no-such-area', exit: true), signInk('arcade', exit: true));
      expect(signInk('no-such-area', exit: false), signInk('arcade', exit: false));
    });

    test('both languages have the EXIT word and the EDIT label', () {
      for (final lang in I18n.languages) {
        final m = jsonDecode(langFiles[lang]!) as Map;
        expect(m['workout.exit'], lang == 'en' ? 'EXIT' : 'IEȘIRE');
        expect(m['today.edit'], isNotEmpty);
        for (final k in ['workout.editShort', 'workout.favAdd', 'workout.favRemove', 'workout.hard']) {
          expect(m.containsKey(k), isFalse, reason: k); // the star, HARD and EDIT-word texts are gone
        }
      }
    });
  });

  /// The app on a 360 x 780 dp phone in [areaId], a started workout with
  /// three cards and [sets] sets on the first one.
  Future<LogStore> open(WidgetTester t, {String areaId = 'gainsgard', int sets = 0, double scale = 1}) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    if (scale != 1) {
      t.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    }
    SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile(areaId).toJson())});
    final store = LogStore(await SharedPreferences.getInstance(), clock: () => DateTime(2026, 11, 21, 10));
    final ids = store.chalkCards(const {}).take(3).map((g) => store.variantFor(g).id).toList();
    startWorkout(store, ids, {if (sets > 0) ids.first: sets});
    store.selectExercise(ids.first);
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
    if (find.byKey(const ValueKey('intro-card')).evaluate().isNotEmpty) {
      await t.pump(const Duration(milliseconds: 4100));
      await _frames(t, 4);
    }
    return store;
  }

  Rect rect(WidgetTester t, String key) => t.getRect(find.byKey(ValueKey(key)));

  for (final id in ['arcade', 'riptide', 'gainsgard', 'rustbelt', 'frostbite']) {
    for (final scale in [1.0, 1.6]) {
      testWidgets('$id at 360 x 780, text scale $scale: EXIT and FINISH in the strip, the coach bubble under it; the card, then the bar at the bottom (D238); no overflow', (t) async {
        final store = await open(t, areaId: id, sets: 2, scale: scale);
        final view = t.getRect(find.byType(WorkoutView));
        final f = workoutFrame(view.size);
        expect(f.signsOnScene, isFalse);
        final strip = f.strip.shift(view.topLeft), front = f.front.shift(view.topLeft);
        expect(find.byType(ExitSign), findsOneWidget);
        expect(find.byType(FinishSign), findsOneWidget);
        final exit = rect(t, 'cancel-workout'), finish = rect(t, 'complete-quest'), bubble = rect(t, 'coach-bubble');
        expect(exit.size, exitSignSize);
        expect(exit.left, view.left + 8);
        expect(finish.width, 120);
        expect(finish.height, lessThanOrEqualTo(44));
        expect(finish.right, view.right - 8);
        for (final r in [exit, finish]) {
          expect(r.top, greaterThanOrEqualTo(strip.top));
          expect(r.bottom, lessThanOrEqualTo(strip.bottom));
        }
        // The coach bubble (D231): under the signs, inside the world, over the stage front.
        expect(bubble.top, greaterThan(strip.bottom));
        expect(bubble.left, greaterThanOrEqualTo(view.left + 8));
        expect(bubble.right, lessThanOrEqualTo(view.right - 8));
        expect(bubble.bottom, lessThan(front.top));
        expect(find.byKey(const ValueKey('sky-hint')), findsNothing);
        // The stage front and the dialogue bar on it (D229, D230), at the bottom (D238).
        expect(rect(t, 'stage-front'), front);
        expect(front.bottom, moreOrLessEquals(view.bottom));
        for (final k in ['dialogue-done', 'dialogue-next']) {
          final r = rect(t, k);
          expect(r.top, greaterThanOrEqualTo(front.top - 0.01), reason: k);
          expect(r.bottom, lessThanOrEqualTo(front.bottom + 0.01), reason: k);
          expect(r.left, greaterThanOrEqualTo(view.left), reason: k);
          expect(r.right, lessThanOrEqualTo(view.right), reason: k);
        }
        expect(find.byKey(const ValueKey('favorite-star')), findsNothing); // D190
        // EDIT is a pencil at the right end of the title row (D191), inside the view.
        final edit = rect(t, 'today-edit'), title = rect(t, 'exercise-title-area');
        expect(edit.width, greaterThanOrEqualTo(44));
        expect(edit.height, greaterThanOrEqualTo(44));
        expect(edit.left, greaterThanOrEqualTo(title.right - 0.01));
        expect(edit.right, lessThanOrEqualTo(view.right));
        expect((edit.top - title.top).abs(), lessThan(1));
        expect(edit.top, greaterThanOrEqualTo(f.scene.shift(view.topLeft).bottom));
        // The card has the title and the pencil, and no other buttons.
        expect(find.byKey(const ValueKey('today-remove')), findsNothing);
        expect(rect(t, 'exercise-part').top, moreOrLessEquals(f.scene.shift(view.topLeft).bottom));
        expect(rect(t, 'exercise-part').bottom, moreOrLessEquals(front.top));
        // Every card done: the sign turns loud; still no overflow.
        for (final x in store.todayIds) {
          if (store.setsToday(x) == 0) logSet(store, x);
        }
        await _frames(t);
        expect(t.widget<Text>(find.byKey(const ValueKey('today-day-bar-text'))).data, endsWith('✓'));
        expect(t.takeException(), isNull);
      });
    }
  }

  testWidgets('short screen: the signs sit over the top of the scene; the card under it, the stage front at the bottom', (t) async {
    await open(t, sets: 1); // the signs show after a set
    t.view.physicalSize = const Size(1080, 1980); // 360 x 660 dp
    await _frames(t);
    final view = t.getRect(find.byType(WorkoutView));
    final f = workoutFrame(view.size);
    expect(f.signsOnScene, isTrue, reason: 'view ${view.size}');
    final scene = f.scene.shift(view.topLeft);
    expect(rect(t, 'cancel-workout').overlaps(scene), isTrue);
    expect(rect(t, 'complete-quest').bottom, lessThanOrEqualTo(view.top + signStripHeight));
    expect(rect(t, 'exercise-part').top, moreOrLessEquals(scene.bottom));
    expect(rect(t, 'stage-front').bottom, moreOrLessEquals(view.bottom));
    expect(t.takeException(), isNull);
  });

  testWidgets('EXIT opens the cancel dialog; FINISH opens the finish dialog', (t) async {
    final store = await open(t, sets: 1);
    expect(find.text('EXIT'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('cancel-workout')));
    await _frames(t, 6);
    expect(find.byKey(const ValueKey('cancel-dialog')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('cancel-cancel')));
    await _frames(t, 6);
    expect(store.started, isTrue);
    await t.tap(find.byKey(const ValueKey('complete-quest')));
    await _frames(t, 6);
    expect(find.byKey(const ValueKey('finish-dialog')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('finish-cancel')));
    await _frames(t, 6);
    expect(store.started, isTrue);
    expect(t.takeException(), isNull);
  });

  testWidgets('the signs say what they do to a screen reader', (t) async {
    final handle = t.ensureSemantics();
    final store = await open(t, sets: 1);
    expect(find.bySemanticsLabel('CANCEL'), findsOneWidget);
    final n = store.todayIds.length;
    expect(find.bySemanticsLabel(RegExp('^FINISH, .*1/$n\$')), findsOneWidget);
    handle.dispose();
  });

  testWidgets('UNDO: off at 0 sets (no tap), takes the set back at 1; no count plate (D229)', (t) async {
    final store = await open(t);
    final id = store.todayIds.first;
    final undo = find.byKey(const ValueKey('undo-plate'));
    expect(undo, findsOneWidget);
    expect(t.widget<Opacity>(find.descendant(of: undo, matching: find.byType(Opacity))).opacity, 0.35);
    expect(find.byKey(const ValueKey('card-set-count')), findsNothing);
    await t.tap(undo, warnIfMissed: false);
    await _frames(t, 4);
    expect(store.setsToday(id), 0);
    await t.tap(find.byKey(const ValueKey('dialogue-done')));
    await _frames(t, 40);
    if (find.byKey(const ValueKey('intro-card')).evaluate().isNotEmpty) {
      // The first set can level up and show an intro card that covers the plates.
      await t.pump(const Duration(milliseconds: 4100));
      await _frames(t, 4);
    }
    expect(store.setsToday(id), 1);
    expect(t.widget<Opacity>(find.descendant(of: undo, matching: find.byType(Opacity))).opacity, 1);
    expect(find.byKey(const ValueKey('card-set-count')), findsNothing);
    await t.tap(undo);
    await _frames(t, 4);
    expect(store.setsToday(id), 0);
    expect(find.byKey(const ValueKey('card-set-count')), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('no trash on the card; REMOVE in the EDIT sheet still removes the move', (t) async {
    final store = await open(t);
    final ids = [...store.todayIds];
    expect(find.byKey(const ValueKey('today-remove')), findsNothing);
    await t.tap(find.byKey(const ValueKey('today-edit')));
    await _frames(t, 10);
    final remove = find.byKey(const ValueKey('edit-remove'));
    await t.ensureVisible(remove);
    await t.tap(remove);
    await _frames(t, 10);
    expect(find.byKey(const ValueKey('today-remove-dialog')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('today-remove-confirm')));
    await _frames(t, 10);
    expect(store.todayIds, ids.skip(1).toList());
    expect(t.takeException(), isNull);
  });

  testWidgets('EDIT pencil (D191): named EDIT, opens the sheet; the name itself opens nothing', (t) async {
    final store = await open(t);
    final handle = t.ensureSemantics();
    expect(find.bySemanticsLabel('Edit this exercise'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('exercise-title')));
    await _frames(t, 10);
    expect(find.byKey(const ValueKey('edit-swap')), findsNothing);
    await t.tap(find.byKey(const ValueKey('today-edit')));
    await _frames(t, 10);
    expect(find.byKey(const ValueKey('edit-swap')), findsOneWidget);
    expect(store.todayIds.length, 3);
    handle.dispose();
    expect(t.takeException(), isNull);
  });

  testWidgets('UNDO of the last set keeps the card; the next set gets the undone values (D193)', (t) async {
    final store = await open(t);
    final id = store.todayIds.first;
    store.setNextSetLog(id, kg: 40, reps: 8);
    await t.tap(find.byKey(const ValueKey('dialogue-done')));
    await _frames(t, 40);
    if (find.byKey(const ValueKey('intro-card')).evaluate().isNotEmpty) {
      await t.pump(const Duration(milliseconds: 4100));
      await _frames(t, 4);
    }
    store.setSetLog(id, 0, kg: 45, reps: 6);
    await t.tap(find.byKey(const ValueKey('undo-plate')));
    await _frames(t, 10);
    expect(store.setsToday(id), 0);
    expect(store.todayIds.first, id); // the card stays
    expect(find.byKey(ValueKey('exercise-${exerciseCatalog.groupKeyOf(id)}')), findsOneWidget);
    expect(store.nextSetLog(id).kg, 45);
    expect(store.nextSetLog(id).reps, 6);
    expect(t.takeException(), isNull);
  });

  testWidgets('an exercise added from CHALK slides in from the right (D194)', (t) async {
    final store = await open(t);
    final old = store.todayIds.first;
    final used = {for (final id in store.todayIds) exerciseCatalog.groupKeyOf(id)};
    final added = exerciseCatalog.all.firstWhere((e) => !used.contains(exerciseCatalog.groupKeyOf(e.id))).id;
    // A stale direction: the last move was a step back (a swipe to the right).
    final card = find.byKey(const ValueKey('exercise-card'));
    await t.fling(card, const Offset(-300, 0), 1000);
    await _frames(t, 20);
    await t.fling(card, const Offset(300, 0), 1000);
    await _frames(t, 20);
    expect(store.pickedCard, old);
    final oldKey = ValueKey('exercise-${exerciseCatalog.groupKeyOf(old)}'), newKey = ValueKey('exercise-${exerciseCatalog.groupKeyOf(added)}');
    expect(find.byKey(oldKey), findsOneWidget);
    store.addToToday(added); // what the CHALK "+" calls
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    // Mid-slide both cards are there: the new one comes from the right.
    expect(find.byKey(oldKey), findsOneWidget);
    expect(find.byKey(newKey), findsOneWidget);
    expect(t.getRect(find.byKey(newKey)).left, greaterThan(t.getRect(find.byKey(oldKey)).left));
    await _frames(t, 30);
    expect(find.byKey(oldKey), findsNothing);
    expect(find.byKey(newKey), findsOneWidget);
    expect(store.pickedCard, added);
    expect(t.takeException(), isNull);
  });

  testWidgets('no dots in a workout: the title says "n / m" and follows the swipe (D277)', (t) async {
    final store = await open(t);
    expect(store.todayIds.length, 3);
    expect(find.byKey(const ValueKey('exercise-counter')), findsNothing);
    expect(find.text('1 / 3'), findsOneWidget);
    await t.fling(find.byKey(const ValueKey('exercise-card')), const Offset(-300, 0), 1000);
    await _frames(t, 20);
    expect(find.text('2 / 3'), findsOneWidget);
    expect(store.pickedCard, store.todayIds[1]);
    expect(t.takeException(), isNull);
  });
}
