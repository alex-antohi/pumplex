// The index maths of the lift engine (lib/views/lift.dart).

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/views/lift.dart';

void main() {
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

  group('row: the space moves at 0.75 step from its own place (D511)', () {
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
