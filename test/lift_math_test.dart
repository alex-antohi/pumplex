// The index maths of the lift engine (lib/views/lift.dart).

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/views/day_title.dart' show squareWindow;
import 'package:gym_app/views/lift.dart';

void main() {
  edgeAndSquareTests();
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

// The edge scroll numbers and the day squares window (D532).
void edgeAndSquareTests() {
  test('the card list uses a 56 dp edge zone and 840 dp a second', () {
    expect(edgeZone, 56);
    expect(edgeSpeed, 840);
  });

  group('squareWindow (day squares)', () {
    test('the first day keeps the window at 0', () {
      expect(squareWindow(0, 0), 0);
    });
    test('a middle day inside the window changes nothing', () {
      expect(squareWindow(2, 5), 2);
    });
    test('moving past the right edge scrolls just enough', () {
      expect(squareWindow(0, 6), 0);
      expect(squareWindow(0, 7), 1);
      expect(squareWindow(0, 11), 5);
    });
    test('moving back past the left edge scrolls back', () {
      expect(squareWindow(5, 3), 3);
      expect(squareWindow(5, 0), 0);
    });
    test('follows a fraction during a swipe', () {
      expect(squareWindow(0, 6.5), 0.5);
    });
  });
}
