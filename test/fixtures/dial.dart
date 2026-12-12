// Turns a weight dial (lifting buddy 06, D237) the way a finger does: a
// drag along an arc round its centre, in short segments.

import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/views/weight_dials.dart' show dialSize;

/// The centre of dial [key] (the face is on top, its label under it).
Offset dialCentre(WidgetTester t, String key) => t.getRect(find.byKey(ValueKey(key))).topCenter + const Offset(0, dialSize / 2);

/// Drags round dial [key] by [degrees] (clockwise > 0), from [from] degrees
/// (0 = 3 o'clock, -90 = 12 o'clock), at 0.35 of the dial's size from the
/// centre, in steps of at most 3 degrees.
Future<void> turnDial(WidgetTester t, String key, double degrees, {double from = -90}) async {
  final c = dialCentre(t, key);
  const r = dialSize * 0.35;
  Offset at(double deg) => c + Offset(cos(deg * pi / 180), sin(deg * pi / 180)) * r;
  final g = await t.startGesture(at(from));
  final steps = max(1, (degrees.abs() / 3).ceil());
  for (var i = 1; i <= steps; i++) {
    await g.moveTo(at(from + degrees * i / steps));
    await t.pump(const Duration(milliseconds: 16));
  }
  await g.up();
  await t.pump();
}

/// [n] notches (n < 0: back): one twelfth of a turn each.
Future<void> notches(WidgetTester t, String key, int n) => turnDial(t, key, 30.0 * n);
