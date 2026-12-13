// The notch maths of a weight dial (lifting buddy ticket 09, D241): a pure
// accumulator of the angle a finger turns round a centre. No widgets, no
// time: one call per pointer event.

import 'dart:math';

import 'package:flutter/painting.dart' show Offset;

/// Turns a finger's path round [centre] into notches: 30° a notch
/// ([notchAngle]), clockwise is more. A notch comes at 0.7 of a notch past
/// the last one and goes back at 0.7 back (round to the nearest with a 0.2
/// band: the first notch at 21°, back at 9°). No notch before the finger
/// moved [slop] from where it went down; inside [deadZone] of the centre
/// the angle is ignored (it jumps there). No acceleration, no fling.
class NotchAccumulator {
  NotchAccumulator(this.centre, {this.notchAngle = 2 * pi / 12, this.slop = 8, this.deadZone = 12});

  final Offset centre;
  final double notchAngle, slop, deadZone;

  /// The band past the halfway point a notch needs (0.2 of a notch).
  static const band = 0.2;

  double _turned = 0;
  int _sent = 0;
  double? _last;
  Offset _down = Offset.zero;
  bool _live = false;

  /// The notches given so far in this drag.
  int get sent => _sent;

  /// Where the hand is, in notches from the drag's start: [sent] plus the
  /// fraction the finger is past it (for the live hand).
  double get position => _turned / notchAngle;

  double? _angle(Offset p) {
    final r = p - centre;
    return r.distance < deadZone ? null : atan2(r.dy, r.dx);
  }

  /// A finger went down at [p].
  void start(Offset p) {
    _turned = 0;
    _sent = 0;
    _down = p;
    _live = false;
    _last = _angle(p);
  }

  /// The finger moved to [p]: the notches it gives now (+ clockwise, − back,
  /// 0 for none).
  int update(Offset p) {
    final a = _angle(p);
    final last = _last;
    _last = a;
    if (a != null && last != null) {
      // Wrapped to (−π, π]: past 9 o'clock atan2 jumps from π to −π.
      var d = a - last;
      if (d > pi) d -= 2 * pi;
      if (d <= -pi) d += 2 * pi;
      _turned += d;
    }
    if (!_live && (p - _down).distance < slop) return 0;
    _live = true;
    final at = position;
    final before = _sent;
    while (at - _sent >= 1 - (0.5 - band)) {
      _sent++;
    }
    while (at - _sent <= -(1 - (0.5 - band))) {
      _sent--;
    }
    return _sent - before;
  }

  /// The owner refused the last [n] notches (a wall at 0 or the top): they
  /// do not count, and the hand stays at the wall.
  void refuse(int n) {
    _sent -= n;
    _turned = _sent * notchAngle;
  }
}
