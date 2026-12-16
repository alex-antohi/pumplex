// The scene window (home cards, D473): the scene keeps its whole-number pixel
// scale and only its top is cut, so the header, the scene and the 44 dp day
// title row end near the middle of the screen.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/area_art.dart';
import 'package:gym_app/views/area_scene.dart';
import 'package:gym_app/views/coach_bubble.dart';
import 'package:gym_app/views/sprite.dart';
import 'package:gym_app/views/workout.dart';
import 'package:gym_app/views/workout_layout.dart';

import 'support.dart';

/// The day title row under the scene (D474, ticket 05).
const titleRow = 44.0;

/// The app on a 360 x [height] dp phone with real insets, in [areaId].
Future<Phone> open(WidgetTester t, double height, {String areaId = 'gainsgard'}) async {
  final p = await phone(t, plan: threeDays(), profile: paladin.copyWith(areaId: areaId));
  t.view.physicalSize = Size(1080, height * 3);
  t.view.padding = const FakeViewPadding(top: 108, bottom: 72); // 36 and 24 dp
  t.view.viewPadding = const FakeViewPadding(top: 108, bottom: 72);
  await p.open();
  return p;
}

/// The part of the screen the scene shows in: from the view's top down to the list.
Rect window(WidgetTester t) {
  final view = t.getRect(find.byType(WorkoutView));
  return Rect.fromLTRB(view.left, view.top, view.right, t.getRect(k('exercise-part')).top);
}

void expectInside(Rect outer, Rect r, String what) {
  expect(r.top, greaterThanOrEqualTo(outer.top - 0.01), reason: '$what is cut at the top: $r in $outer');
  expect(r.bottom, lessThanOrEqualTo(outer.bottom + 0.01), reason: '$what is cut at the bottom: $r in $outer');
  expect(r.left, greaterThanOrEqualTo(outer.left - 0.01), reason: what);
  expect(r.right, lessThanOrEqualTo(outer.right + 0.01), reason: what);
}

/// The window, the character, the floor, the bubble and the marks.
void expectWindow(WidgetTester t, double height) {
  final scene = t.getRect(find.byType(AreaScene));
  final w = t.widget<AreaScene>(find.byType(AreaScene));
  expect(w.scale, 2, reason: 'the whole-number scale');
  expect(scene.size, const Size(350, 300), reason: 'cut, not scaled');
  final shown = window(t);
  expect(shown.height, moreOrLessEquals(250, epsilon: 0.5));
  expect(scene.top, lessThan(shown.top), reason: 'cut from the top');
  expect(scene.bottom, moreOrLessEquals(shown.bottom), reason: 'the floor is in view');
  expect((shown.bottom + titleRow) / height, inInclusiveRange(0.45, 0.55), reason: 'near the middle');
  // The body: the 52 x 64 art cell at 3x, its feet on art line 137.
  final feet = scene.top + 137 * 2;
  final lifter = t.getRect(find.byType(CharacterSprite));
  expect(lifter.bottom, moreOrLessEquals(feet, epsilon: 0.5));
  expectInside(shown, Rect.fromLTRB(lifter.left, feet - 192, lifter.right, feet), 'the character');
  expectInside(shown, t.getRect(find.byType(CoachBubble)), 'the Buddy bubble');
  final marks = markBox(w.art, scene, w.scale.toInt());
  expectInside(shown, marks, 'the marks of ${w.art.id}');
  if (w.art.ledRect case final led?) {
    expectInside(shown, Rect.fromLTWH(scene.left + led.left * 2, scene.top + led.top * 2, led.width * 2, led.height * 2), 'the counter');
  }
}

void main() {
  flowSetUp();

  for (final ro in [false, true]) {
    for (final height in [780.0, 791.0]) {
      testWidgets('${ro ? 'RO at 1.6' : 'EN'}, 360 x ${height.round()}: the scene is a window of 250 dp, the same with any number of sets', (t) async {
        if (ro) bigRomanian(t);
        await open(t, height);
        expectWindow(t, height);
        final shown = window(t), lifter = t.getRect(find.byType(CharacterSprite));
        // Past the mark spots: the set badge shows, whole (D440, D461).
        for (var i = 0; i < 2; i++) {
          await logSet(t);
        }
        for (var i = 0; i < areaArt['gainsgard']!.markPositions.length; i++) {
          await tapOn(t, inSection(squat, 'set-more'));
          await logSet(t);
        }
        expect(window(t), shown);
        expect(t.getRect(find.byType(CharacterSprite)), lifter);
        expectInside(shown, t.getRect(k('scene-count')), 'the set badge');
        expect(t.takeException(), isNull);
      });
    }
  }

  for (final ro in [false, true]) {
    testWidgets('the result lines stay in the window, beside the Buddy, ${ro ? 'RO at 1.6' : 'EN'}', (t) async {
      if (ro) bigRomanian(t);
      await open(t, 780);
      await logSet(t);
      await finishAndSave(t);
      final box = t.getRect(k('coach-bubble')), buddy = t.getRect(k('workout-character'));
      expectInside(window(t), box, 'the result bubble');
      expect(box.left, greaterThanOrEqualTo(buddy.right - 14.5), reason: 'beside the buddy: $box, $buddy');
      expect(t.takeException(), isNull);
    });
  }

  // B2 (emulator re-test 2): the bubble never hides the arcade counter.
  for (final ro in [false, true]) {
    for (final height in [780.0, 791.0]) {
      testWidgets('arcade: the bubble leaves the PUNCH-O-TRON counter whole, ${ro ? 'RO at 1.6' : 'EN'}, 360 x ${height.round()}', (t) async {
        if (ro) bigRomanian(t);
        await open(t, height, areaId: 'arcade');
        void check(String when) {
          final scene = t.getRect(find.byType(AreaScene));
          final led = areaArt['arcade']!.ledRect!;
          final counter = Rect.fromLTWH(scene.left + led.left * 2, scene.top + led.top * 2, led.width * 2, led.height * 2);
          final box = t.getRect(find.byType(CoachBubble));
          expect(box.overlaps(counter), isFalse, reason: '$when: the bubble $box covers the counter $counter');
          expectInside(window(t), box, '$when: the bubble');
        }

        check('the first line');
        await logSet(t);
        check('after a set');
        await finishAndSave(t);
        check('the result lines');
        expect(t.takeException(), isNull);
      });
    }
  }

  for (final id in areaArt.keys) {
    testWidgets('$id: the marks, the counter and the character are in the window', (t) async {
      await open(t, 780, areaId: id);
      expectWindow(t, 780);
      expect(t.takeException(), isNull);
    });
  }

  test('a bigger pixel scale gets a taller window, so the character stays whole', () {
    const view = Size(600, 900);
    final f = workoutFrame(view);
    expect(f.scale, 3);
    expect(f.scene.bottom, 375);
    expect(workoutStage(view).bottom - 64 * workoutLifterScale(3), greaterThanOrEqualTo(0));
  });

  test('a view too short for the window keeps 220 dp for the list', () {
    const view = Size(360, 400);
    final f = workoutFrame(view);
    expect(view.height - f.scene.bottom, 220);
    expect(f.scene.bottom, lessThan(250));
  });
}
