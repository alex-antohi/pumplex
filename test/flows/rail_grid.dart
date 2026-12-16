// Shared helpers for the Day grid tests (D655-D657): where a cell stands on
// the screen, how far the grid is scrolled, and the lines between cells.
// Expected values come from the geometry in lift.dart (railCell and friends),
// which the spec fixes: rows of 3, cells a third of the width less margins.

import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/views/lift.dart';

import 'support.dart';

/// The grid's rect on the screen.
Rect gridRect(WidgetTester t) => t.getRect(k('day-rail'));

/// How far the grid is scrolled down, in dp (the rows move up by this).
double scrolled(WidgetTester t) => gridRect(t).top - t.getRect(k('rail-row')).top;

/// The width of one cell.
double cellW(WidgetTester t) => railCellWidth(gridRect(t).width);

/// The top-left of place [place] on the screen, scroll counted.
Offset cellTopLeft(WidgetTester t, int place) {
  final g = gridRect(t);
  return g.topLeft + railCell(place, g.width) - Offset(0, scrolled(t));
}

/// The middle of place [place] on the screen, scroll counted, moved by [dx], [dy].
Offset cellAt(WidgetTester t, int place, {double dx = 0, double dy = 0}) =>
    cellTopLeft(t, place) + Offset(cellW(t) / 2 + dx, railCellHeight / 2 + dy);

/// The x of the line between column [col] and [col + 1] (from the grid's left).
double colLine(WidgetTester t, int col) {
  final w = cellW(t);
  return gridRect(t).left + railPad + col * (w + railGap) + w + railGap / 2;
}

/// The y on the screen of the line between row [row] and [row + 1], scroll counted.
double rowLine(WidgetTester t, int row) => gridRect(t).top + railTop + row * railRowStep + railCellHeight + railGap / 2 - scrolled(t);

/// The dead zone past a line between two columns / two rows (D622).
double holdX(WidgetTester t) => railHold(cellW(t));
double holdY() => railHold(railCellHeight);

/// How far the grid can scroll with [count] days, measured from its height.
double maxScroll(WidgetTester t, int count) => railMaxOffset(count, gridRect(t).height);

/// [ms] of frames, 16 ms each: the edge scroll moves on each frame.
Future<void> run(WidgetTester t, int ms) async {
  for (var i = 0; i < ms ~/ 16; i++) {
    await t.pump(const Duration(milliseconds: 16));
  }
}

/// The place of the spot: the cell whose rect the spot has (scroll counted).
int spotPlace(WidgetTester t, int count) {
  final s = t.getTopLeft(k('rail-spot'));
  for (var i = 0; i < count; i++) {
    if ((cellTopLeft(t, i) - s).distance < 1) return i;
  }
  return -1;
}
