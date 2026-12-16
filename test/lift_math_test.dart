// The index maths of the lift engine (lib/views/lift.dart).

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/views/lift.dart';

void main() {
  railMathTests();
  test('the places of five items while item 1 is held over place 3', () {
    expect([for (var i = 0; i < 5; i++) liftPlace(i, 1, 3)], [0, 3, 1, 2, 4]);
  });

  test('the places while item 3 is held over place 0', () {
    expect([for (var i = 0; i < 5; i++) liftPlace(i, 3, 0)], [1, 2, 3, 0, 4]);
  });

  test('held over its own place, nothing moves', () {
    expect([for (var i = 0; i < 3; i++) liftPlace(i, 1, 1)], [0, 1, 2]);
  });

  test('list: the target is the number of other middles above the held one', () {
    const mids = [50.0, 160.0, 290.0];
    expect(liftTarget(mids, 10), 0);
    expect(liftTarget(mids, 51), 1);
    expect(liftTarget(mids, 200), 2);
    expect(liftTarget(mids, 900), 3);
    expect(liftTarget(const [], 100), 0);
  });

  test('edge scroll: none in the middle, stronger nearer the edge', () {
    double at(double y) => edgePull(y, 100, 500, zone: 50);
    expect(at(300), 0);
    expect(at(150), 0);
    expect(at(125), -0.5);
    expect(at(475), 0.5);
    expect(at(500), 1);
    expect(at(560), 1, reason: 'past the end it still scrolls');
    expect(at(40), 0, reason: 'above a list lies the trash: no scroll there');
    expect(edgePull(40, 100, 500, zone: 50, pastStart: true), -1);
  });
}

// The Day rail maths (D532, D622, D623, D624).
void railMathTests() {
  const w3 = (360 - 16 - 12) / 3;
  group('railSlots (D623)', () {
    test('3 days or more: 3 slots that fill 360 dp, 6 dp gaps, 8 dp padding', () {
      for (final n in [3, 5, 6, 12]) {
        final s = railSlots(n, 360);
        expect(s.placeWidth, closeTo(w3, 1e-9));
        expect(s.xs.length, 3);
        expect(s.xs.first, 8);
        expect(s.xs.last + s.placeWidth, closeTo(352, 1e-9));
      }
    });
    test('2 and 1 days: fewer, wider slots', () {
      final s2 = railSlots(2, 360);
      expect(s2.placeWidth, 169);
      expect(s2.xs, [8, 183]);
      final s1 = railSlots(1, 360);
      expect(s1.placeWidth, 344);
      expect(s1.xs, [8]);
    });
  });

  group('railStart (D624)', () {
    test('the first day in the first slot, the last in the last, others in the middle', () {
      expect(railStart(0, 7), 0);
      expect(railStart(1, 7), 0);
      expect(railStart(3, 7), 2);
      expect(railStart(5, 7), 4);
      expect(railStart(6, 7), 4);
      expect(railStart(2, 3), 0);
      expect(railStart(1, 2), 0);
      expect(railStart(0, 1), 0);
    });
  });

  group('railAim (D622)', () {
    // 3 slots on 360 dp: the lines between slots at 121.67 and 238.33; the
    // dead zone is a fifth of a slot (22.13 dp).
    const line0 = 8 + w3 + 3, line1 = 8 + 2 * w3 + 6 + 3, hold = w3 / 5;
    int at(double x, int spot, {int start = 0, int count = 7}) =>
        railAim(x, spot: spot, count: count, width: 360, offset: start * (w3 + 6));
    test('the dead zone is a fifth of a slot, at least 12 dp', () {
      expect(railHold(w3), closeTo(hold, 1e-9));
      expect(railHold(40), 12);
    });
    test('the place under the finger, with the rail scrolled by whole places', () {
      expect(at(60, 0), 0);
      expect(at(180, 1), 1);
      expect(at(300, 2), 2);
      expect(at(180, 4, start: 3), 4);
      expect(at(300, 4, start: 3), 5);
    });
    test('a finger on the line or inside the dead zone keeps the spot', () {
      expect(at(line0, 0), 0);
      expect(at(line0 + hold - 0.1, 0), 0);
      expect(at(line0 - hold + 0.1, 1), 1);
    });
    test('past the dead zone the spot moves on, both ways', () {
      expect(at(line0 + hold, 0), 1);
      expect(at(line0 - hold, 1), 0);
      expect(at(line1 + hold, 1), 2);
    });
    test('a long jump crosses both lines', () {
      expect(at(340, 0), 2);
      expect(at(0, 2), 0);
    });
    test('1 and 2 days', () {
      expect(railAim(300, spot: 0, count: 1, width: 360), 0);
      expect(railAim(300, spot: 0, count: 2, width: 360), 1);
      expect(railAim(10, spot: 1, count: 2, width: 360), 0);
    });
    test('a rail scrolled by part of a place (D650)', () {
      // Scrolled by 60 dp: place 1 spans 64.67..175.33 on the screen.
      expect(railAim(70, spot: 1, count: 7, width: 360, offset: 60), 1);
      expect(railAim(120, spot: 0, count: 7, width: 360, offset: 60), 1);
    });
  });

  group('rail scroll (D650)', () {
    test('the rail scrolls until its last place stands in the last slot', () {
      expect(railMaxOffset(7, 360), closeTo(4 * (w3 + 6), 1e-9));
      expect(railMaxOffset(3, 360), 0);
      expect(railMaxOffset(2, 360), 0);
    });
    test('the rail uses the edge zone and speed of the card list', () {
      expect(edgeZone, 56);
      expect(edgeSpeed, 840);
    });
  });

  group('railWindow (day squares)', () {
    test('the first day keeps the window at 0', () {
      expect(railWindow(0, 0), 0);
    });
    test('a middle day inside the window changes nothing', () {
      expect(railWindow(2, 5), 2);
    });
    test('moving past the right edge scrolls just enough', () {
      expect(railWindow(0, 6), 0);
      expect(railWindow(0, 7), 1);
      expect(railWindow(0, 11), 5);
    });
    test('moving back past the left edge scrolls back', () {
      expect(railWindow(5, 3), 3);
      expect(railWindow(5, 0), 0);
    });
    test('follows a fraction during a swipe', () {
      expect(railWindow(0, 6.5), 0.5);
    });
  });
}
