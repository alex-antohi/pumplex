// The bottom bar goes, ticket 07 (docs/tickets/swipe-log, D508, D515; spec
// stories 39-43): Home has no dialogue bar and no LOG SET; the list runs to
// the bottom edge and under the system bar. Real phone insets: a top one of
// 36 dp and a bottom one of 24 dp, at 360 x 780 and 360 x 791 dp, EN 1.0 and
// RO 1.6.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/views/workout_layout.dart';

import 'support.dart';

const _inset = 24.0;

Future<Phone> open(WidgetTester t, {Size size = const Size(360, 780), Map<String, int>? past}) async {
  final p = await phone(t, plan: threeDays());
  pastWorkout(p, past ?? {squat: 3, bench: 3}, day: 'd3');
  t.view.physicalSize = size * 3;
  t.view.padding = const FakeViewPadding(top: 108, bottom: _inset * 3);
  t.view.viewPadding = const FakeViewPadding(top: 108, bottom: _inset * 3);
  await p.open();
  return p;
}

Rect rect(WidgetTester t, String key) => t.getRect(k(key));

/// Scrolls the list to its end with the finger, as the lifter does.
Future<void> scrollToEnd(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.dragFrom(t.getCenter(k('exercise-part')), const Offset(0, -300));
    await frames(t, 6);
  }
}

void main() {
  flowSetUp();

  for (final size in const [Size(360, 780), Size(360, 791)]) {
    for (final ro in [false, true]) {
      group('${size.width.toInt()} x ${size.height.toInt()} ${ro ? 'RO 1.6' : 'EN 1.0'}', () {
        Future<Phone> start(WidgetTester t) async {
          if (ro) {
            bigRomanian(t);
          }
          return open(t, size: size);
        }

        testWidgets('no dialogue bar, no LOG SET, no stage front (story 39)', (t) async {
          await start(t);
          expect(k('dialogue-done'), findsNothing);
          expect(k('stage-front'), findsNothing);
          expect(k('open-set'), findsOneWidget, reason: 'the open set is still there to swipe');
        });

        testWidgets('the list runs to the bottom edge (stories 40, 42)', (t) async {
          await start(t);
          expect(rect(t, 'exercise-part').bottom, size.height, reason: 'the list background is under the bottom inset');
        });

        testWidgets('the last row scrolls above the bottom inset, FINISH and ADD EXERCISE stay at the end (stories 42, 43)', (t) async {
          final p = await start(t);
          await logSet(t); // starts the workout: FINISH shows
          expect(p.store.started, isTrue);
          await scrollToEnd(t);
          expect(k('today-open-chalk'), findsOneWidget);
          expect(k('complete-quest'), findsOneWidget);
          expect(rect(t, 'complete-quest').bottom, lessThanOrEqualTo(size.height - _inset), reason: 'FINISH is above the inset');
          expect(rect(t, 'today-open-chalk').bottom, lessThan(rect(t, 'complete-quest').top), reason: 'ADD EXERCISE is above FINISH (D504)');
        });

        testWidgets('the open set stays fully above the inset with a margin while the list follows it (story 42, D444, D515)', (t) async {
          await start(t);
          for (var i = 0; i < 6; i++) {
            expect(k('open-set').hitTestable(), findsOneWidget);
            expect(rect(t, 'open-set').bottom, lessThanOrEqualTo(size.height - _inset - 4), reason: 'swipe $i: a margin over the inset');
            await logSet(t);
          }
        });
      });
    }
  }

  test('the scene keeps its fixed height with no front (story 41, D440, D473)', () {
    for (final h in [780.0, 791.0]) {
      final f = workoutFrame(Size(360, h - 100), 24);
      expect(f.scene.bottom, sceneWindowHeight, reason: 'a tall view: the scene window');
    }
    // Only a view too short for 220 dp of list takes from the scene (D75).
    expect(workoutFrame(const Size(360, 400), 0).scene.bottom, 180);
  });
}
