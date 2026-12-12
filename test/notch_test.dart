// The dial's notch maths (ticket 09, D241): pure, no widgets.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/notch.dart';

void main() {
  const c = Offset(50, 50);
  const r = 30.0;
  Offset at(double deg) => c + Offset(cos(deg * pi / 180), sin(deg * pi / 180)) * r;

  /// Drags from [from] by [by] degrees in 3° steps; the notches it gives.
  int drag(NotchAccumulator n, double from, double by) {
    n.start(at(from));
    var sum = 0;
    final steps = max(1, (by.abs() / 3).ceil());
    for (var i = 1; i <= steps; i++) {
      sum += n.update(at(from + by * i / steps));
    }
    return sum;
  }

  test('30° a notch, clockwise is more; reverse is less', () {
    expect(drag(NotchAccumulator(c), -90, 30), 1);
    expect(drag(NotchAccumulator(c), -90, -30), -1);
    expect(drag(NotchAccumulator(c), 0, 90), 3);
  });

  test('the first notch at 21°, the way back at 9°', () {
    expect(drag(NotchAccumulator(c), -90, 20), 0);
    expect(drag(NotchAccumulator(c), -90, 22), 1);
    final n = NotchAccumulator(c);
    expect(drag(n, -90, 22), 1);
    // Back to 10° from the start: still 1; back to 8°: 0.
    expect(n.update(at(-80)), 0);
    expect(n.update(at(-82)), -1);
  });

  test('the wrap across ±180° (9 o\'clock)', () {
    expect(drag(NotchAccumulator(c), 165, 30), 1);
    expect(drag(NotchAccumulator(c), -165, -30), -1);
    expect(drag(NotchAccumulator(c), 150, 90), 3);
  });

  test('a wobble of ±0.6 notch gives 0', () {
    final n = NotchAccumulator(c);
    n.start(at(-90));
    var sum = 0;
    for (final d in <double>[6, 12, 18, 12, 0, -6, -12, -18, -12, 0, 18, 0]) {
      sum += n.update(at(-90 + d));
    }
    expect(sum, 0);
  });

  test('two full turns give 24', () {
    expect(drag(NotchAccumulator(c), -90, 720), 24);
    expect(drag(NotchAccumulator(c), 40, -720), -24);
  });

  test('no notch until the finger moved 8 dp; then the angle so far counts', () {
    final n = NotchAccumulator(c);
    // 30° at a 12.5 dp radius is a 6.5 dp chord: under the 8 dp slop.
    const near = 12.5;
    Offset at2(double deg) => c + Offset(cos(deg * pi / 180), sin(deg * pi / 180)) * near;
    n.start(at2(-90));
    var sum = 0;
    for (var d = 3.0; d <= 30; d += 3) {
      sum += n.update(at2(-90 + d));
    }
    expect(sum, 0, reason: 'under the slop');
    sum += n.update(at2(-90 + 45)); // the chord is now 9.6 dp
    expect(sum, 1);
  });

  test('inside 12 dp of the centre the angle is ignored', () {
    final n = NotchAccumulator(c);
    n.start(c + const Offset(-30, 0));
    var sum = 0;
    for (var x = -27.0; x <= 30; x += 3) {
      sum += n.update(c + Offset(x, 0));
    }
    expect(sum, 0);
  });

  test('position: the notches sent plus the fraction; refuse() holds it at the wall', () {
    final n = NotchAccumulator(c);
    n.start(at(-90));
    for (var d = 3.0; d <= 45; d += 3) {
      n.update(at(-90 + d));
    }
    expect(n.sent, 1);
    expect(n.position, closeTo(1.5, 0.01));
    // The owner refuses the last notch: the count and the hand go back.
    n.refuse(1);
    expect(n.sent, 0);
    expect(n.position, 0);
    // Turning on against the wall gives the notch again (the owner refuses it again).
    expect(n.update(at(-90 + 70)), 1);
  });
}
