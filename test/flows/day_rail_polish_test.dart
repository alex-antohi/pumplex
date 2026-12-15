// Day rail polish (day rail ticket 04; D536, D621, D622, D623): the rail days and
// the held day are cut copies of the real day page, DAY n names follow the
// spot, long names are never cut, today keeps its lime outline, the held day
// stays inside the screen, the drop slides the day into the spot before the
// rail goes down, and reduced motion moves nothing. Expected values come from
// the spec (docs/tickets/day-rail/SPEC.md) and the ticket, not from the code.

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/plan.dart';
import 'package:gym_app/views/exercise_card.dart' show ExerciseCard;
import 'package:gym_app/views/lift.dart' show railSlots;

import 'support.dart';

/// [n] plan days d1..dn with no name; day [named] gets [name].
Plan days(int n, {int? named, String? name}) => Plan([
      for (var i = 0; i < n; i++)
        PlanDay(id: 'd${i + 1}', kind: 'push', name: i == named ? name : null, exercises: [
          [squat, bench],
          [row, curl],
          [deadlift],
        ][i % 3]),
    ]);

Future<Phone> open(WidgetTester t, {int n = 6, double height = 780, bool ro = false, Plan? plan}) async {
  if (ro) bigRomanian(t);
  final p = await phone(t, plan: plan ?? days(n));
  t.view.physicalSize = Size(1080, height * 3);
  t.view.padding = const FakeViewPadding(top: 108, bottom: 72);
  t.view.viewPadding = const FakeViewPadding(top: 108, bottom: 72);
  await p.open();
  return p;
}

List<String> order(Phone p) => [for (final d in p.store.plan!.days) d.id];

/// The middle of slot [slot] (0..2) of a sliding rail, on its middle line.
Offset slotAt(WidgetTester t, int slot) {
  final rail = t.getRect(k('day-rail'));
  final s = railSlots(6, rail.width);
  return Offset(rail.left + s.xs[slot] + s.placeWidth / 2, rail.center.dy);
}

Finder inRail(int i, Finder f) => find.descendant(of: k('rail-day-$i'), matching: f);
Finder inHeld(Finder f) => find.descendant(of: k('lift-float'), matching: f);

/// The four corners of the held day on the screen, its tilt and size counted.
List<Offset> corners(WidgetTester t) {
  final f = k('lifted-cut');
  return [t.getTopLeft(f), t.getTopRight(f), t.getBottomLeft(f), t.getBottomRight(f)];
}

void main() {
  flowSetUp();

  for (final height in [780.0, 791.0]) {
    for (final ro in [false, true]) {
      final where = '${ro ? 'RO at 1.6' : 'EN'}, 360 x ${height.round()}';
      group(where, () {
        testWidgets('rail days and the held day are the real day page: name and exercise cards, not greyed (D621, D536)', (t) async {
          final p = await open(t, height: height, ro: ro);
          final thumb = await longPress(t, k('day-edit'));
          // d2 (row, curl) right of the spot: its real exercise cards.
          expect(inRail(1, find.byType(ExerciseCard)), findsNWidgets(2));
          expect(inRail(1, find.text(nameOf(row))), findsOneWidget);
          expect(inRail(1, find.text(dayName(p, 'd2'))), findsOneWidget);
          // Not greyed: no faded card (D496 does not apply in the rail).
          final faded = find.byWidgetPredicate((w) => w is Opacity && w.opacity < 1);
          expect(inRail(1, faded), findsNothing);
          expect(inRail(2, faded), findsNothing);
          // The held day: d1's page, its cards too.
          expect(inHeld(find.text(nameOf(squat))), findsOneWidget);
          expect(t.takeException(), isNull);
          await release(t, thumb);
        });

        testWidgets('the held day stays inside the screen: at the left edge at the lift, and near LOG SET', (t) async {
          await open(t, height: height, ro: ro);
          final name = t.getRect(k('day-edit'));
          final at = Offset(name.left + 2, name.center.dy);
          final thumb = await t.startGesture(at);
          await frames(t, 12);
          for (final c in corners(t)) {
            expect(c.dx, greaterThanOrEqualTo(0), reason: 'not past the left edge at the lift');
          }
          // Down to the bottom right corner of the rail, over LOG SET's top.
          final rail = t.getRect(k('day-rail'));
          await dragTo(t, thumb, Offset(rail.right - 2, rail.bottom - 2), from: at);
          for (final c in corners(t)) {
            expect(c.dx, lessThanOrEqualTo(360), reason: 'not past the right edge');
            expect(c.dy, lessThanOrEqualTo(rail.bottom + 0.5), reason: 'not over LOG SET');
          }
          await release(t, thumb);
        });
      });
    }
  }

  group('EN, 360 x 780', () {
    testWidgets('DAY n names follow the spot, in the rail and on the held day (D536)', (t) async {
      final p = await open(t);
      final thumb = await longPress(t, k('day-edit'));
      expect(inHeld(find.text('DAY 1')), findsOneWidget);
      expect(inRail(1, find.text('DAY 2')), findsOneWidget);
      // The finger over the second slot: the spot is place 2 at once (D622).
      await thumb.moveTo(slotAt(t, 1));
      await t.pump(const Duration(milliseconds: 50));
      await t.pump();
      expect(inHeld(find.text('DAY 2')), findsOneWidget, reason: 'the held day is now place 2');
      expect(inRail(1, find.text('DAY 1')), findsOneWidget, reason: 'd2 is now the first day');
      expect(inRail(2, find.text('DAY 3')), findsOneWidget);
      await release(t, thumb);
      expect(order(p), ['d2', 'd1', 'd3', 'd4', 'd5', 'd6']);
    });

    testWidgets('a long name goes on two lines, then smaller, and is never cut (D536)', (t) async {
      const long = 'UPPER BODY HYPERTROPHY POWERBUILDING';
      await open(t, plan: days(6, named: 1, name: long));
      final thumb = await longPress(t, k('day-edit'));
      final text = inRail(1, find.text(long));
      expect(text, findsOneWidget);
      final para = t.renderObject<RenderParagraph>(text);
      expect(para.didExceedMaxLines, isFalse);
      expect(para.maxLines, 2);
      expect(para.size.width, lessThanOrEqualTo(para.constraints.maxWidth + 0.01));
      expect(t.takeException(), isNull);
      await release(t, thumb);
    });

    testWidgets("today's day keeps its lime outline in the rail (D536)", (t) async {
      final p = await open(t);
      expect(p.store.nextPlanDay?.id, 'd1');
      await tapKey(t, 'day-sq-d3');
      final thumb = await longPress(t, k('day-edit'));
      expect(inRail(0, k('rail-today')), findsOneWidget);
      expect(inRail(1, k('rail-today')), findsNothing);
      expect(inHeld(k('rail-today')), findsNothing);
      await release(t, thumb);
    });

    testWidgets('a light haptic on the lift, on each spot move and on the drop', (t) async {
      await open(t);
      final buzz = <Object?>[];
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'HapticFeedback.vibrate') buzz.add(call.arguments);
        return null;
      });
      addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
      final thumb = await longPress(t, k('day-edit'));
      expect(buzz, ['HapticFeedbackType.lightImpact']);
      await thumb.moveTo(slotAt(t, 1));
      await t.pump(const Duration(milliseconds: 50));
      await thumb.moveTo(slotAt(t, 2));
      await t.pump(const Duration(milliseconds: 50));
      expect(buzz, List.filled(3, 'HapticFeedbackType.lightImpact'), reason: 'two spot moves');
      await thumb.moveTo(slotAt(t, 2) + const Offset(4, 0));
      await release(t, thumb);
      expect(buzz, List.filled(4, 'HapticFeedbackType.lightImpact'), reason: 'the drop');
    });

    testWidgets('the drop: the held day slides into the spot (150 ms), then the rail slides down (150 ms)', (t) async {
      final p = await open(t);
      final thumb = await longPress(t, k('day-edit'));
      await thumb.moveTo(slotAt(t, 1));
      await t.pump(const Duration(milliseconds: 10));
      final rail = t.getRect(k('day-rail'));
      final spot = t.getRect(k('rail-spot'));
      await thumb.up();
      await t.pump(); // the slide starts
      await t.pump(const Duration(milliseconds: 150));
      expect(t.getRect(k('day-rail')).top, closeTo(rail.top, 0.5), reason: 'the rail waits for the slide into the spot');
      expect((t.getTopLeft(k('lifted-cut')) - spot.topLeft).distance, lessThan(1.5), reason: 'the day is in the spot, flat');
      await t.pump(const Duration(milliseconds: 16)); // the rail starts down, the day with it
      await t.pump(const Duration(milliseconds: 75));
      expect(t.getTopLeft(k('lifted-cut')).dy - spot.top, closeTo(t.getRect(k('day-rail')).top - rail.top, 1.5));
      expect(t.getRect(k('day-rail')).top, greaterThan(rail.top + 10), reason: 'then the rail slides down');
      await frames(t, 6);
      expect(k('day-rail'), findsNothing);
      expect(k('lift-float'), findsNothing);
      expect(order(p), ['d2', 'd1', 'd3', 'd4', 'd5', 'd6'], reason: 'the spot was place 1');
    });

    testWidgets('reduced motion: the rail is there at once, no tilt, no slide on the drop (D207)', (t) async {
      t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final p = await open(t);
      final thumb = await t.startGesture(t.getCenter(k('day-edit')));
      await t.pump(const Duration(milliseconds: 450));
      await t.pump();
      final part = t.getRect(k('exercise-part'));
      expect(t.getRect(k('day-rail')).bottom, closeTo(part.bottom, 1), reason: 'no slide up');
      expect(t.widget<Transform>(k('lift-float')).transform.getRotation().entry(0, 1), closeTo(0, 1e-9), reason: 'no tilt');
      final c = corners(t);
      expect(c[0].dy, closeTo(c[1].dy, 1e-6), reason: 'the top edge is level');
      await thumb.moveTo(slotAt(t, 1));
      await t.pump();
      await thumb.up();
      await t.pump();
      expect(k('day-rail'), findsNothing);
      expect(k('lift-float'), findsNothing);
      expect(order(p), ['d2', 'd1', 'd3', 'd4', 'd5', 'd6']);
    });
  });
}
