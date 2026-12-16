// The Day rail (D528, D622, D623, D624, D650): the state of the spot while a
// day is held. The lift engine hands it the finger point, the drop and the
// cancel ([DayRail.finger], [DayRail.stop], [DayRail.dispose]), asks it how
// hard the finger pulls at a screen edge ([DayRail.pull]) and scrolls it by
// pixels with the card list's edge scroll ([DayRail.scrollBy]).
//
// The spot is the place under the finger, with a dead zone at the line
// between two places ([railHold]): the days under a still finger stay still.
// With more than 3 days the rail scrolls while the finger is in the
// [edgeZone] at a screen edge, faster nearer the edge ([edgePull],
// [edgeSpeed]); an edge pulls only once the finger has been outside its zone.
// Once in the zone (from [zoneAbove] over the rail's top), the finger leaves
// it only at [zoneLeave] over the rail's top; out of the zone the spot is the
// day's own place again and the rail is back where it was at the lift.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../pumplex.dart' show Pal;
import 'lift.dart' show edgePull, edgeZone, railAim, railGap, railMaxOffset, railPad, railSlotCount, railSlots, railStart;

class DayRail extends ChangeNotifier {
  DayRail({required this.count, required this.from, required this.rect, this.onStep})
      : spot = from,
        _at = Offset.zero {
    offset = _home;
  }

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

  /// How far the rail is scrolled, in dp: place `p` stands at
  /// `railPad + p * step - offset` from the rail's left edge.
  late double offset;

  Offset _at;
  bool _in = false, _live = true, _stopped = false;

  /// Each edge pulls only once the finger has been outside its zone (as the
  /// card list's edges, D650).
  bool _leftArmed = false, _rightArmed = false;

  bool get inZone => _in;

  /// 3 days or fewer: all days fit, the rail never scrolls.
  bool get direct => count <= railSlotCount;

  double get _step => railSlots(count, rect.width).placeWidth + railGap;

  /// The scroll at the lift: the held day's spot in its real slot (D624).
  double get _home => railStart(from, count) * _step;

  /// The place in the first slot, with a fraction while the rail scrolls.
  double get start => offset / _step;

  /// Where the spot sits across the rail.
  double get spotX => railPad + spot * _step - offset;

  /// How hard the finger pulls the rail: -1 (to the first day) to 1 (to the
  /// last day), 0 when it does not scroll.
  double get pull {
    if (!_live || _stopped || !_in || direct) return 0;
    final x = _at.dx - rect.left;
    final p = edgePull(x, 0, rect.width, zone: edgeZone);
    if (p < 0 && (!_leftArmed || offset <= 0)) return 0;
    if (p > 0 && (!_rightArmed || offset >= railMaxOffset(count, rect.width))) return 0;
    return p;
  }

  /// The finger point moved (or the app came back).
  void finger(Offset at) {
    if (!_live) return;
    _at = at;
    _in = at.dy >= rect.top - (_in ? zoneLeave : zoneAbove);
    if (!_in) {
      _leftArmed = _rightArmed = false;
      _set(from, _home);
      return;
    }
    final x = at.dx - rect.left;
    _leftArmed |= x >= edgeZone;
    _rightArmed |= x <= rect.width - edgeZone;
    _aim(offset);
  }

  /// The edge scroll moved the rail by [dx] dp; the spot follows the finger.
  void scrollBy(double dx) {
    if (!_live || !_in) return;
    _aim((offset + dx).clamp(0.0, railMaxOffset(count, rect.width)));
  }

  void _aim(double nextOffset) =>
      _set(railAim(_at.dx - rect.left, spot: spot, count: count, width: rect.width, offset: nextOffset), nextOffset);

  void _set(int nextSpot, double nextOffset) {
    if (nextSpot == spot && nextOffset == offset) return;
    final moved = nextSpot != spot;
    spot = nextSpot;
    offset = nextOffset;
    if (moved) HapticFeedback.lightImpact();
    notifyListeners();
    if (moved) onStep?.call(nextSpot);
  }

  /// Let go, cancel, back, the app in the background: no more scroll.
  void stop() => _stopped = true;

  /// The app came back with the finger still down.
  void resume() {
    _stopped = false;
    finger(_at);
  }

  @override
  void dispose() {
    _live = false;
    super.dispose();
  }
}

/// The rail's look: the lower half of the free space, a top border, the days
/// filling its height with 6 dp margins, 3 slots and the empty spot at its
/// place (D623, D624). The days stand in a row scrolled by [DayRail.offset]:
/// a scroll moves them at once, a change of spot slides them (150 ms). [rise]
/// (0..1) slides the rail up from below. Only the days on the screen and the
/// one beside each end are built.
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
                  left: railPad + rail.spot * step,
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
                if (slot > -2 && slot < railSlotCount + 1) {
                  children.add(AnimatedPositioned(
                    key: ValueKey('rail-day-$i'),
                    duration: still ? Duration.zero : _slide,
                    curve: Curves.easeOut,
                    left: railPad + place * step,
                    top: border + margin,
                    width: slots.placeWidth,
                    height: height,
                    child: KeyedSubtree(key: ValueKey('rail-day-body-$i'), child: day(context, i, place)),
                  ));
                }
                other++;
              }
              return Transform.translate(
                offset: Offset(-rail.offset, 0),
                child: Stack(key: const ValueKey('rail-row'), clipBehavior: Clip.none, children: children),
              );
            },
          ),
        ),
      ),
    );
  }
}
