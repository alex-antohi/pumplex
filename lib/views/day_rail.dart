// The Day rail (D528, D534): the state of the spot while a day is held with 6
// or more plan days. The lift engine hands it only the finger point, the
// drop and the cancel ([DayRail.finger], [DayRail.stop], [DayRail.dispose]);
// the rail says where the spot is and when it steps.
//
// The spot steps one place each period while the finger point is in the zone
// (from [zoneAbove] over the rail's top) over a side slot: 380 ms over an
// inner slot, 200 ms over an outer one. The first step comes after one full
// period. A change of slot between inner and outer starts the period again.
// Out of the zone the spot is the day's own place again.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../pumplex.dart' show Pal;
import 'lift.dart' show railDirect, railGap, railPeriod, railSlotAt, railSlotCount, railSlots, railStep;

class DayRail extends ChangeNotifier {
  DayRail({required this.count, required this.from, required this.rect, this.onStep})
      : spot = from,
        _at = Offset.zero;

  /// How far above the rail the zone starts.
  static const zoneAbove = 30.0;

  final int count, from;

  /// The rail in global coordinates.
  final Rect rect;

  /// The spot stepped to this place.
  final ValueChanged<int>? onStep;

  /// The place the held day goes to if it is let go now (in the zone).
  int spot;

  Offset _at;
  Timer? _timer;

  /// The direction and period of the running timer: what a new finger point
  /// must differ in to start the period again.
  (int, int)? _running;

  bool _live = true;

  bool get inZone => _at.dy >= rect.top - zoneAbove;

  /// 5 days or fewer (D533): all days fit, the spot is the place under the
  /// finger and no step timer runs.
  bool get direct => count <= railSlotCount;

  /// Where the spot sits across the rail: its own place in a direct rail, the
  /// middle slot in a sliding one.
  double get spotX {
    final xs = railSlots(count, rect.width).xs;
    return direct ? xs[spot] : xs[2];
  }

  /// The finger point moved (or the app came back).
  void finger(Offset at) {
    if (!_live) return;
    _at = at;
    if (!inZone) {
      _halt();
      _set(from);
      return;
    }
    if (direct) {
      _set(railDirect(at.dx - rect.left, spot: spot, count: count, width: rect.width));
      return;
    }
    final slot = railSlotAt(at.dx - rect.left);
    final period = railPeriod(slot);
    if (period == null) return _halt();
    final key = ((slot - 2).sign, period.inMilliseconds);
    if (key == _running) return;
    _halt();
    _running = key;
    _timer = Timer.periodic(period, (_) => _step(key.$1));
  }

  void _step(int side) {
    // railStep reads the side from the slot: slot 1 or 3 is as good as 0 or 4.
    _set(railStep(2 + side, spot: spot, count: count));
  }

  void _set(int next) {
    if (next == spot) return;
    spot = next;
    HapticFeedback.selectionClick();
    notifyListeners();
    onStep?.call(next);
  }

  void _halt() {
    _timer?.cancel();
    _timer = null;
    _running = null;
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
/// filling its height with 6 dp margins, and the empty spot in slot 2. Place
/// `p` of the order shows at slot `2 + (p - spot)`; the held day's own place
/// is the spot. [rise] (0..1) slides the rail up from below.
class DayRailView extends StatelessWidget {
  const DayRailView({super.key, required this.rail, required this.rise, required this.still, required this.day});

  final DayRail rail;
  final Animation<double> rise;
  final bool still;

  /// The mini day at its place in the order at the lift.
  final Widget Function(BuildContext context, int index) day;

  static const margin = 6.0, border = 3.0;
  static const _slide = Duration(milliseconds: 150);

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final size = rail.rect.size;
    final slots = railSlots(rail.count, size.width);
    final step = slots.placeWidth + railGap;
    final height = size.height - border - 2 * margin;
    // Built once: a step only moves the days.
    final days = [
      for (var i = 0; i < rail.count; i++)
        if (i != rail.from) KeyedSubtree(key: ValueKey('rail-day-body-$i'), child: Builder(builder: (context) => day(context, i))),
    ];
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
                // A direct rail has a place for each day; a sliding rail puts
                // the spot in slot 2 (D528, D533).
                final slot = rail.direct ? place : 2 + place - rail.spot;
                // Only the slots on the screen and the one beside each end.
                if (slot >= -1 && slot <= railSlotCount) {
                  children.add(AnimatedPositioned(
                    key: ValueKey('rail-day-$i'),
                    duration: still ? Duration.zero : _slide,
                    curve: Curves.easeOut,
                    left: rail.direct ? slots.xs[place] : slots.xs[0] + slot * step,
                    top: border + margin,
                    width: slots.placeWidth,
                    height: height,
                    child: days[other],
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
