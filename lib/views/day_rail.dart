// The day grid (D528, D621, D622, D655-D658): the state of the spot while a
// day is held. The lift engine hands it the finger point, the drop and the
// cancel ([DayRail.finger], [DayRail.stop], [DayRail.dispose]), asks it how
// hard the finger pulls at the grid's top or bottom edge ([DayRail.pull]) and
// scrolls it by pixels with the card list's edge scroll ([DayRail.scrollBy]).
//
// The plan days stand in rows of 3 (D655). The spot is the cell under the
// finger, with a dead zone at each line between two columns or two rows
// ([railHold]): the days under a still finger stay still (D622). A grid taller
// than its room scrolls while the finger is in the [edgeZone] at its top or
// bottom edge, faster nearer the edge ([edgePull], [edgeSpeed]); an edge pulls
// only once the finger has been outside its zone (D657). The finger enters the
// grid at its top edge and leaves it only [zoneLeave] over its top; out of the
// grid the spot is the day's own place again and the grid is back where it
// was at the lift.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../pumplex.dart' show Pal;
import 'lift.dart'
    show edgePull, edgeZone, railAim, railCell, railCellHeight, railCellWidth, railHome, railMaxOffset, railRowStep;

class DayRail extends ChangeNotifier {
  DayRail({required this.count, required this.from, required this.rect, this.onStep})
      : spot = from,
        _at = Offset.zero {
    offset = _home;
  }

  /// How far over the grid's top the finger enters it, and how far over its
  /// top a finger in the grid must go to leave it (D622, D655): up past the
  /// day title row.
  static const zoneAbove = 0.0, zoneLeave = 60.0;

  final int count, from;

  /// The grid in global coordinates.
  final Rect rect;

  /// The spot moved to this place.
  final ValueChanged<int>? onStep;

  /// The place the held day goes to if it is let go now (in the grid).
  int spot;

  /// How far the grid is scrolled down, in dp.
  late double offset;

  Offset _at;
  bool _in = false, _live = true, _stopped = false;

  /// Each edge pulls only once the finger has been outside its zone (as the
  /// card list's edges, D650).
  bool _topArmed = false, _bottomArmed = false;

  bool get inZone => _in;

  double get _max => railMaxOffset(count, rect.height);

  /// All rows fit: the grid never scrolls.
  bool get direct => _max <= 0;

  /// The scroll at the lift: the held day's own row in view (D624).
  double get _home => railHome(from, count, rect.height);

  /// Where the spot's cell sits in the grid, scrolled.
  Offset get spotAt => railCell(spot, rect.width) - Offset(0, offset);

  /// How hard the finger pulls the grid: -1 (up, to the first day) to 1
  /// (down, to the last day), 0 when it does not scroll.
  double get pull {
    if (!_live || _stopped || !_in || direct) return 0;
    final y = _at.dy - rect.top;
    final p = edgePull(y, 0, rect.height, zone: edgeZone);
    if (p < 0 && (!_topArmed || offset <= 0)) return 0;
    if (p > 0 && (!_bottomArmed || offset >= _max)) return 0;
    return p;
  }

  /// The finger point moved (or the app came back).
  void finger(Offset at) {
    if (!_live) return;
    _at = at;
    _in = at.dy >= rect.top - (_in ? zoneLeave : zoneAbove);
    if (!_in) {
      _topArmed = _bottomArmed = false;
      _set(from, _home);
      return;
    }
    final y = at.dy - rect.top;
    _topArmed |= y >= edgeZone;
    _bottomArmed |= y <= rect.height - edgeZone;
    _aim(offset);
  }

  /// The edge scroll moved the grid by [dy] dp; the spot follows the finger.
  void scrollBy(double dy) {
    if (!_live || !_in) return;
    _aim((offset + dy).clamp(0.0, _max));
  }

  void _aim(double nextOffset) => _set(railAim(_at - rect.topLeft, spot: spot, count: count, width: rect.width, offset: nextOffset), nextOffset);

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

/// The grid's look (D655): it takes the place of the cards, under a top
/// border; the days stand in rows of 3 cells with 6 dp margins and the empty
/// spot at its place. The rows are scrolled by [DayRail.offset]: a scroll
/// moves them at once, a change of spot slides the days (150 ms). [rise]
/// (0..1) slides the grid up from below. Only the rows in view and the one
/// beside each end are built.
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
    final w = railCellWidth(size.width);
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
              final spot = railCell(rail.spot, size.width);
              final children = <Widget>[
                Positioned(
                  key: const ValueKey('rail-spot'),
                  left: spot.dx,
                  top: spot.dy,
                  width: w,
                  height: railCellHeight,
                  child: DecoratedBox(decoration: BoxDecoration(border: Border.all(color: p.pink.withValues(alpha: 0.6), width: 2))),
                ),
              ];
              // Only the rows in view and the one beside each end.
              final first = (rail.offset / railRowStep).floor() - 1;
              final last = ((rail.offset + size.height) / railRowStep).ceil() + 1;
              var other = 0;
              for (var i = 0; i < rail.count; i++) {
                if (i == rail.from) continue;
                final place = other < rail.spot ? other : other + 1;
                final row = place ~/ 3;
                if (row >= first && row <= last) {
                  final at = railCell(place, size.width);
                  children.add(AnimatedPositioned(
                    key: ValueKey('rail-day-$i'),
                    duration: still ? Duration.zero : _slide,
                    curve: Curves.easeOut,
                    left: at.dx,
                    top: at.dy,
                    width: w,
                    height: railCellHeight,
                    child: KeyedSubtree(key: ValueKey('rail-day-body-$i'), child: day(context, i, place)),
                  ));
                }
                other++;
              }
              return Transform.translate(
                offset: Offset(0, -rail.offset),
                child: Stack(key: const ValueKey('rail-row'), clipBehavior: Clip.none, children: children),
              );
            },
          ),
        ),
      ),
    );
  }
}
