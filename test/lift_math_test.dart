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

  group('row: the space moves at 0.75 step from its own place (D523)', () {
    // Pages 100 apart, the first one's centre at 50: with the space at place
    // 0 the line on is at 125, and with it at place 1 the line back is at 75.
    int hold(double c, int to, {int count = 4}) => rowHold(c, to: to, first: 50, step: 100, count: count);

    test('held still, nothing changes', () {
      expect(hold(50, 0), 0);
      expect(hold(150, 1), 1);
    });

    test('just under the line to the next page: no change; just over: one place on', () {
      expect(hold(124, 0), 0);
      expect(hold(126, 0), 1);
    });

    test('moving back a little keeps the place; back past the other line moves it', () {
      expect(hold(126, 0), 1);
      expect(hold(110, 1), 1);
      expect(hold(76, 1), 1);
      expect(hold(74, 1), 0);
    });

    test('a fast move takes several places; the first and the last hold', () {
      expect(hold(226, 0), 2);
      expect(hold(9999, 0), 3);
      expect(hold(-9999, 3), 0);
      expect(hold(-9999, 0), 0);
      expect(hold(9999, 0, count: 1), 0);
    });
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

// The Day rail maths (D528, D532, D533, D534).
void railMathTests() {
  group('railSlots', () {
    test('6 or more days: 5 places of 64 dp, 6 dp gaps, 8 dp padding on 360 dp', () {
      for (final n in [6, 12]) {
        final s = railSlots(n, 360);
        expect(s.placeWidth, 64);
        expect(s.xs, [8, 78, 148, 218, 288]);
      }
    });
    test('5 days fit exactly', () {
      final s = railSlots(5, 360);
      expect(s.placeWidth, 64);
      expect(s.xs, [8, 78, 148, 218, 288]);
    });
    test('4, 2 and 1 days widen to fill the rail', () {
      final s4 = railSlots(4, 360);
      expect(s4.placeWidth, closeTo(81.5, 1e-9));
      expect(s4.xs.first, 8);
      expect(s4.xs.last + s4.placeWidth, closeTo(352, 1e-9));
      final s2 = railSlots(2, 360);
      expect(s2.placeWidth, 169);
      expect(s2.xs, [8, 183]);
      final s1 = railSlots(1, 360);
      expect(s1.placeWidth, 344);
      expect(s1.xs, [8]);
    });
  });

  group('railStep (sliding rail)', () {
    test('over the middle slot nothing moves and there is no period', () {
      expect(railStep(2, spot: 3, count: 12), 3);
      expect(railPeriod(2), isNull);
    });
    test('inner slots step every 380 ms, outer every 200 ms', () {
      expect(railPeriod(1), const Duration(milliseconds: 380));
      expect(railPeriod(3), const Duration(milliseconds: 380));
      expect(railPeriod(0), const Duration(milliseconds: 200));
      expect(railPeriod(4), const Duration(milliseconds: 200));
    });
    test('each side slot steps one place toward its side', () {
      expect(railStep(0, spot: 5, count: 12), 4);
      expect(railStep(1, spot: 5, count: 12), 4);
      expect(railStep(3, spot: 5, count: 12), 6);
      expect(railStep(4, spot: 5, count: 12), 6);
    });
    test('the spot stops at the first and the last place', () {
      expect(railStep(0, spot: 0, count: 6), 0);
      expect(railStep(1, spot: 0, count: 6), 0);
      expect(railStep(4, spot: 5, count: 6), 5);
      expect(railStep(3, spot: 5, count: 6), 5);
    });
  });

  group('railSlotAt (sliding rail)', () {
    test('the slot under the finger across 360 dp, cut in the middle of each gap', () {
      expect(railSlotAt(0), 0);
      expect(railSlotAt(74), 0);
      expect(railSlotAt(76), 1);
      expect(railSlotAt(180), 2);
      expect(railSlotAt(250), 3);
      expect(railSlotAt(290), 4);
      expect(railSlotAt(9999), 4);
      expect(railSlotAt(-50), 0);
    });
  });

  group('railDirect (5 days or fewer)', () {
    // 5 places on 360 dp: lines between places at 75, 145, 215, 285.
    int at(double x, int spot, {int count = 5}) => railDirect(x, spot: spot, count: count, width: 360);
    test('the place under the finger', () {
      expect(at(20, 0), 0);
      expect(at(110, 1), 1);
      expect(at(320, 4), 4);
    });
    test('hysteresis: 8 dp past the line moves on, forward', () {
      expect(at(75, 0), 0);
      expect(at(82.9, 0), 0);
      expect(at(83, 0), 1);
    });
    test('hysteresis: 8 dp past the line moves back', () {
      expect(at(75, 1), 1);
      expect(at(67.1, 1), 1);
      expect(at(67, 1), 0);
    });
    test('a long jump crosses several places', () {
      expect(at(340, 0), 4);
      expect(at(0, 4), 0);
    });
    test('1 and 2 days', () {
      expect(railDirect(300, spot: 0, count: 1, width: 360), 0);
      expect(railDirect(300, spot: 0, count: 2, width: 360), 1);
      expect(railDirect(10, spot: 1, count: 2, width: 360), 0);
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
