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

// The day grid maths (D622, D655-D657) and the day squares window (D532).
void railMathTests() {
  const w3 = (360 - 16 - 12) / 3;

  group('the day grid, 3 wide (D655)', () {
    test('3 cells fill 360 dp with 8 dp margins and 6 dp gaps; a cell is as high as the held day', () {
      expect(railCellWidth(360), closeTo(w3, 1e-9));
      expect(railCellHeight, 140);
      expect(railCell(0, 360), const Offset(8, 9));
      expect(railCell(2, 360).dx + w3, closeTo(352, 1e-9));
    });
    test('rows of 3: 1 2 3, then 4 5 6', () {
      expect([for (var i = 0; i < 7; i++) (railCell(i, 360).dy - 9) / 146], [0, 0, 0, 1, 1, 1, 2]);
      expect([for (var i = 0; i < 7; i++) ((railCell(i, 360).dx - 8) / (w3 + 6)).round()], [0, 1, 2, 0, 1, 2, 0]);
      expect([railRows(1), railRows(3), railRows(4), railRows(7), railRows(12)], [1, 1, 2, 3, 4]);
    });
  });

  group('railAim (D622, D655)', () {
    // Columns: lines at 121.67 and 238.33 dp, dead zone 22.13 dp. Rows: lines
    // at 9 + 140 + 3 = 152 and 298 dp, dead zone 28 dp.
    const col0 = 8 + w3 + 3, row0 = 9 + 140 + 3.0;
    int at(double x, double y, int spot, {int count = 12, double offset = 0}) =>
        railAim(Offset(x, y), spot: spot, count: count, width: 360, offset: offset);
    test('the dead zone is a fifth of a cell, at least 12 dp', () {
      expect(railHold(w3), closeTo(w3 / 5, 1e-9));
      expect(railHold(140), 28);
      expect(railHold(40), 12);
    });
    test('the cell under the finger', () {
      expect(at(60, 60, 0), 0);
      expect(at(180, 60, 1), 1);
      expect(at(300, 220, 5), 5);
      expect(at(60, 370, 6), 6);
    });
    test('a finger on a line or inside the dead zone keeps the spot, across and down', () {
      expect(at(col0 + w3 / 5 - 0.1, 60, 0), 0);
      expect(at(60, row0 + 28 - 0.1, 0), 0);
      expect(at(60, row0 - 28 + 0.1, 3), 3);
    });
    test('past the dead zone the spot moves on, both ways, both axes', () {
      expect(at(col0 + w3 / 5, 60, 0), 1);
      expect(at(60, row0 + 28, 0), 3);
      expect(at(60, row0 - 28, 3), 0);
      expect(at(300, 400, 0), 8, reason: 'a long jump crosses all lines');
    });
    test('a cell past the last day aims at the last day', () {
      expect(at(300, 370, 0, count: 7), 6);
      expect(at(300, 60, 0, count: 2), 1);
      expect(at(300, 300, 0, count: 1), 0);
    });
    test('a grid scrolled down by part of a row (D657)', () {
      expect(at(60, 60, 3, offset: 100), 3);
      expect(at(60, 30, 3, offset: 100), 3, reason: '130 dp in the content: inside the dead zone over row 1');
      expect(at(60, 20, 3, offset: 100), 0, reason: '120 dp in the content: past it, row 0');
    });
  });

  group('grid scroll (D624, D657)', () {
    test('the grid scrolls until its last row stands whole at the bottom', () {
      expect(railContentHeight(12), 9 + 4 * 146 - 6 + 6);
      expect(railMaxOffset(12, 300), railContentHeight(12) - 300);
      expect(railMaxOffset(5, 400), 0);
    });
    test('at the lift the own row of the held day shows whole, with no more scroll than that', () {
      expect(railHome(0, 12, 300), 0);
      expect(railHome(5, 12, 300), 1, reason: 'row 1 ends at 301 dp: 1 dp scroll');
      expect(railHome(5, 12, 400), 0);
      expect(railHome(11, 12, 300), railMaxOffset(12, 300));
    });
    test('the grid uses the edge zone and speed of the card list', () {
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
