// The Buddy tap in a workout (D452, story 30): tips, then last time and the
// best, then HISTORY (the last 3 workouts of the exercise, one line each),
// round and round. Home-list ticket H4.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

/// A finished workout of [day] (December 2026) with [sets] of [id].
void workoutOn(Phone p, int day, String id, List<(double, int)> sets) {
  p.now = DateTime(2026, 12, day, 10);
  final store = p.store;
  store.openCard('d1');
  if (!store.inToday(id)) store.addToToday(id);
  for (final (kg, reps) in sets) {
    store.setNextSetLog(id, kg: kg, reps: reps);
    store.addSet(id);
  }
  store.finishWorkout();
}

/// Four workouts of squats before today (20 Dec).
Future<Phone> squatter(WidgetTester t) async {
  final p = await phone(t, plan: threeDays());
  workoutOn(p, 8, squat, [(50, 8)]);
  workoutOn(p, 12, squat, [(60, 8), (60, 8), (60, 6)]);
  workoutOn(p, 14, squat, [(62.5, 5)]);
  workoutOn(p, 16, squat, [(65, 4), (60, 8)]);
  p.now = DateTime(2026, 12, 20, 10);
  return p;
}

/// Opens the app on day 1, the squat day.
Future<void> openSquats(Phone p) async {
  await p.open();
  await tapKey(p.t, 'day-sq-d1');
}

Future<List<String>> taps(WidgetTester t, int n) async {
  final said = <String>[];
  for (var i = 0; i < n; i++) {
    await tapKey(t, 'workout-character');
    said.add(bubble(t));
  }
  return said;
}

const _history = '16 Dec: 65 kg × 4; 60 kg × 8\n14 Dec: 62.5 kg × 5\n12 Dec: 60 kg × 8, 8, 6';

/// The real fonts: the test font is much wider than Space Mono.
Future<void> _loadFonts() async {
  Future<ByteData> font(String file) async => ByteData.sublistView(File('assets/fonts/$file').readAsBytesSync());
  await (FontLoader('Anton')..addFont(font('Anton-Regular.ttf'))).load();
  await (FontLoader('Space Mono')
        ..addFont(font('SpaceMono-Regular.ttf'))
        ..addFont(font('SpaceMono-Bold.ttf')))
      .load();
}

void main() {
  flowSetUp();
  setUpAll(_loadFonts);

  testWidgets('in a workout: tips, last time, the best, HISTORY, then round again (D452)', (t) async {
    final p = await squatter(t);
    await openSquats(p);
    await tapOn(t, inSection(squat, 'set-row-0'));
    await logSet(t);
    final said = await taps(t, 7);
    final tips = said.take(3).toList();
    expect(tips.toSet().length, 3, reason: '$said'); // 2 squat cues and the general one
    expect(said[3], 'Last time: 65 kg × 4; 60 kg × 8.');
    expect(said[4], 'Your best: 65 kilos for 4 reps.');
    expect(said[5], _history);
    expect(said[6], tips.first);
    expect(p.store.openSession!.totalSets, 1, reason: 'a Buddy tap logs nothing (D229)');
  });

  testWidgets('an exercise with no history shows its tips only', (t) async {
    final p = await phone(t, plan: threeDays());
    await p.open();
    await logSet(t);
    final said = await taps(t, 4);
    expect(said.take(3).toSet().length, 3, reason: '$said');
    expect(said[3], said[0]);
  });

  testWidgets('before the first set the tap says the day facts, not the exercise (D461)', (t) async {
    final p = await squatter(t);
    await openSquats(p);
    final said = await taps(t, 8);
    expect(said.where((s) => s.startsWith('DAY 1: 4 workouts.')), isNotEmpty, reason: 'the day facts of $said');
    expect(said, isNot(contains(_history)));
    expect(said.where((s) => s.startsWith('Last time: ') || s.startsWith('Your best')), isEmpty, reason: '$said');
  });

  testWidgets('the card has LAST under its numbers and no HISTORY button (D452, D464)', (t) async {
    final p = await squatter(t);
    await openSquats(p);
    await tapOn(t, inSection(squat, 'set-row-0'));
    await logSet(t);
    expect(find.textContaining('HISTORY'), findsNothing);
    expect(k('set-history'), findsNothing);
    expect(t.widget<Text>(k('log-kg-last')).data, 'LAST 60');
    expect(t.widget<Text>(k('log-reps-last')).data, 'LAST 8');
    expect(k('set-last'), findsNothing);
  });

  for (final height in [780.0, 791.0]) {
    for (final big in [false, true]) {
      testWidgets('the HISTORY bubble fits: 360 x ${height.round()} dp, ${big ? 'ro 1.6' : 'en 1.0'}', (t) async {
        final p = await squatter(t);
        t.view.physicalSize = Size(1080, height * 3);
        t.view.padding = const FakeViewPadding(top: 108, bottom: 144);
        if (big) bigRomanian(t);
        await openSquats(p);
        await tapOn(t, inSection(squat, 'set-row-0'));
        await logSet(t);
        await taps(t, 6);
        expect(bubble(t).split('\n'), hasLength(3));
        final box = t.getRect(k('coach-bubble'));
        expect(box.left, greaterThanOrEqualTo(0));
        expect(box.right, lessThanOrEqualTo(360));
        expect(box.top, greaterThanOrEqualTo(36));
        expect(box.bottom, lessThanOrEqualTo(t.getRect(k('exercise-list')).top));
        final words = t.getRect(k('coach-line'));
        expect(words.right, lessThanOrEqualTo(box.right - 2), reason: 'no word is cut');
        // No word behind the buddy, who is drawn over the world.
        final buddy = t.getRect(k('workout-character'));
        expect(box.left, greaterThanOrEqualTo(buddy.right - 14.5), reason: 'beside the buddy: $box, $buddy');
        // One entry for each workout at the full size: a wide entry wraps and
        // nothing shrinks it (D495).
        final each = find.descendant(of: k('coach-line'), matching: find.byType(Text));
        expect(each, findsNWidgets(3));
        for (var i = 0; i < 3; i++) {
          final line = t.renderObject<RenderBox>(each.at(i));
          expect(t.getRect(each.at(i)).width, closeTo(line.size.width, 0.1), reason: 'line $i is scaled down in "${bubble(t)}"');
          expect(line.size.width, lessThanOrEqualTo(box.width - 26 + 0.5), reason: 'line $i is wider than the bubble');
        }
        expect(t.takeException(), isNull);
      });
    }
  }
}
