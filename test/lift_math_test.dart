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

  test('row: each page takes one step, and both ends hold', () {
    int at(double x) => rowTarget(x, pad: 20, step: 100, count: 3);
    expect(at(-500), 0);
    expect(at(20), 0);
    expect(at(119), 0);
    expect(at(121), 1);
    expect(at(221), 2);
    expect(at(999), 2);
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
