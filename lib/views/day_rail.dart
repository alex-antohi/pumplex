// The Day rail (D528, D622, D623, D624): the state of the spot while a day is held.
// The lift engine hands it only the finger point, the drop and the cancel
// ([DayRail.finger], [DayRail.stop], [DayRail.dispose]); the rail says where
// the spot is and where its window of 3 places starts.
//
// The spot is the place of the slot under the finger, with a dead zone at the
// line between two slots ([railHold]): the days under a still finger stay
// still. With more than 3 days the window steps one place each
// [railStepPeriod] only while the finger stays in the strip at a screen edge
// ([railPush]); the first step comes after one full period. Once in the zone
// (from [zoneAbove] over the rail's top), the finger leaves it only at
// [zoneLeave] over the rail's top; out of the zone the spot is the day's own
// place again.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../pumplex.dart' show Pal;
import 'lift.dart' show railAim, railGap, railPush, railSlotCount, railSlots, railStart, railStepPeriod;

class DayRail extends ChangeNotifier {
  DayRail({required this.count, required this.from, required this.rect, this.onStep})
      : spot = from,
        start = railStart(from, count),
        _at = Offset.zero;

  /// How far above the rail the zone starts, and how far above the rail a
  /// finger in the zone must go to leave it (D622).
  static const zoneAbove = 30.0, zoneLeave = 90.0;

  final int count, from;

  /// The rail in global coordinates.
  final Rect rect;

  /// The spot moved to this place.
  final ValueChanged<int>? onStep;

  /// The place the held day goes to if it is let go now (in the zone).
  int spot;

  /// The place in the first slot of the rail (D624).
  int start;

  Offset _at;
  Timer? _timer;

  /// The side of the running step timer.
  int _pushing = 0;

  bool _in = false, _live = true;

  bool get inZone => _in;

  /// 3 days or fewer: all days fit, the window never steps.
  bool get direct => count <= railSlotCount;

  /// Where the spot sits across the rail: in the slot of its place.
  double get spotX => railSlots(count, rect.width).xs[spot - start];

  /// The finger point moved (or the app came back).
  void finger(Offset at) {
    if (!_live) return;
    _at = at;
    _in = at.dy >= rect.top - (_in ? zoneLeave : zoneAbove);
    if (!_in) {
      _halt();
      _set(from, railStart(from, count));
      return;
    }
    final x = at.dx - rect.left;
    _set(railAim(x, spot: spot, start: start, count: count, width: rect.width), start);
    final side = direct ? 0 : railPush(x, rect.width);
    if (side == _pushing) return;
    _halt();
    if (side == 0) return;
    _pushing = side;
    _timer = Timer.periodic(railStepPeriod, (_) => _step(side));
  }

  void _step(int side) {
    final next = (start + side).clamp(0, count - railSlotCount);
    if (next == start) return;
    // The finger stays at the edge: the spot is the place under it.
    _set(railAim(_at.dx - rect.left, spot: spot - start + next, start: next, count: count, width: rect.width), next);
  }

  void _set(int nextSpot, int nextStart) {
    if (nextSpot == spot && nextStart == start) return;
    final moved = nextSpot != spot;
    spot = nextSpot;
    start = nextStart;
    HapticFeedback.lightImpact();
    notifyListeners();
    if (moved) onStep?.call(nextSpot);
  }

  void _halt() {
    _timer?.cancel();
    _timer = null;
    _pushing = 0;
  }

  /// Let go, cancel, back, the app in the background: no more steps.
  void stop() => _halt();

  /// The app came back with the finger still down.
  void resume() => finger(_at);

  @override
  void dispose() {
    _live = false;
    _halt();
    super.dispose();
  }
}

/// The rail's look: the lower half of the free space, a top border, the days
/// filling its height with 6 dp margins, 3 slots and the empty spot in the
/// slot of its place (D623, D624). Place `p` of the order shows at slot
/// `p - start`; the held day's own place is the spot. [rise] (0..1) slides the
/// rail up from below. Only the days on the screen and the one beside each
/// end are built.
class DayRailView extends StatelessWidget {
  const DayRailView({super.key, required this.rail, required this.rise, required this.still, required this.day});

  final DayRail rail;
  final Animation<double> rise;
  final bool still;

  /// Day `index` of the order at the lift, standing at `place` of the order
  /// with the held day in the spot: its DAY n follows the spot (D536).
  final Widget Function(BuildContext context, int index, int place) day;

  static const margin = 6.0, border = 3.0;
  static const _slide = Duration(milliseconds: 150);

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final size = rail.rect.size;
    final slots = railSlots(rail.count, size.width);
    final step = slots.placeWidth + railGap;
    final height = size.height - border - 2 * margin;
    return ClipRect(
      child: AnimatedBuilder(
        animation: rise,
        builder: (context, child) => Transform.translate(offset: Offset(0, (1 - rise.value) * size.height), child: child),
        child: DecoratedBox(
          key: const ValueKey('day-rail'),
          decoration: BoxDecoration(color: p.bg, border: Border(top: BorderSide(color: p.ink, width: border))),
          child: ListenableBuilder(
            listenable: rail,
            builder: (context, _) {
              final children = <Widget>[
                Positioned(
                  key: const ValueKey('rail-spot'),
                  left: rail.spotX,
                  top: border + margin,
                  width: slots.placeWidth,
                  height: height,
                  child: DecoratedBox(decoration: BoxDecoration(border: Border.all(color: p.pink.withValues(alpha: 0.6), width: 2))),
                ),
              ];
              var other = 0;
              for (var i = 0; i < rail.count; i++) {
                if (i == rail.from) continue;
                final place = other < rail.spot ? other : other + 1;
                final slot = place - rail.start;
                // Only the slots on the screen and the one beside each end.
                if (slot >= -1 && slot <= railSlotCount) {
                  children.add(AnimatedPositioned(
                    key: ValueKey('rail-day-$i'),
                    duration: still ? Duration.zero : _slide,
                    curve: Curves.easeOut,
                    left: slots.xs[0] + slot * step,
                    top: border + margin,
                    width: slots.placeWidth,
                    height: height,
                    child: KeyedSubtree(key: ValueKey('rail-day-body-$i'), child: day(context, i, place)),
                  ));
                }
                other++;
              }
              return Stack(clipBehavior: Clip.none, children: children);
            },
          ),
        ),
      ),
    );
  }
}
