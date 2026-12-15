// The one lift-and-drag engine of the Home (D477, D478, D480, D486): exercise
// cards go up and down, plan days sideways. A long press lifts a view of the
// item into the overlay; the rest of the screen takes no taps until it is let
// go. The engine only reports what happened: the caller writes the new order.
//
// How to use it:
//  * [LiftLayer] goes once above the list, the day title and the trash place,
//    inside the Scaffold.
//  * [LiftHandle] goes on what is long pressed (a card title, the day name).
//  * [LiftSlot] goes around each card of the list, with its spacing inside.
//    Give it the card's key. Every card of the list must be built.
//  * [LiftViewport] goes around the area of the day pages.
//  * [LiftTrash] marks where the trash shows while something is held.

import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../i18n.dart';
import '../pumplex.dart';
import 'day_rail.dart';

// ---------- index maths ----------

/// The place of item [i] while item [from] is held over place [to].
int liftPlace(int i, int from, int to) {
  if (i == from) return to;
  if (i > from && i <= to) return i - 1;
  if (i < from && i >= to) return i + 1;
  return i;
}

/// The place in a list for the held item: the number of other items whose
/// middle lies above [at]. [middles] are those of the list without it.
int liftTarget(List<double> middles, double at) => middles.where((m) => m < at).length;

/// The place of the empty space in a row of [count] pages, [step] apart, whose
/// first page has its centre at [first], while the held page has its centre at
/// [centre] and the space lies at place [to] (D523). The space moves on only
/// when the centre is 0.75 step past the space's own place, and back the same
/// way, so a page held still, or moved back a little, changes nothing.
int rowHold(double centre, {required int to, required double first, required double step, required int count}) {
  var at = to.clamp(0, count - 1);
  while (at < count - 1 && centre >= first + at * step + step * 0.75) {
    at++;
  }
  while (at > 0 && centre <= first + at * step - step * 0.75) {
    at--;
  }
  return at;
}

/// How hard the edge scroll pulls with the finger at [at] in [start]..[end]:
/// -1 (back) to 1 (on), 0 away from the edges. Past [end] it pulls on; before
/// [start] only with [pastStart].
double edgePull(double at, double start, double end, {required double zone, bool pastStart = false}) {
  if (at > end - zone) return min(1.0, (at - (end - zone)) / zone);
  if (at < start + zone && (pastStart || at >= start)) return -min(1.0, (start + zone - at) / zone);
  return 0;
}

// ---------- the Day rail ----------

/// Where the places of a Day rail sit across a width (D528, D533). From 6
/// days on the rail slides: 5 slots of 64 dp. With 5 days or fewer all days
/// fit and the places widen to fill the rail.
class RailSlots {
  const RailSlots(this.placeWidth, this.xs);
  final double placeWidth;
  final List<double> xs;
}

const double railPad = 8, railGap = 6, railPlace = 64;
const int railSlotCount = 5;

RailSlots railSlots(int count, double width) {
  final n = count > railSlotCount || count < 1 ? railSlotCount : count;
  final w = count > railSlotCount ? railPlace : (width - 2 * railPad - (n - 1) * railGap) / n;
  return RailSlots(w, [for (var i = 0; i < n; i++) railPad + i * (w + railGap)]);
}

/// The slot (0..4) of a sliding rail under [x], measured from the rail's left
/// edge: each gap belongs half to each side, and the ends reach to the edge.
int railSlotAt(double x) => ((x - railPad + railGap / 2) / (railPlace + railGap)).floor().clamp(0, railSlotCount - 1);

/// How often the spot steps while the finger is over [slot] of a sliding
/// rail: never over the middle, 380 ms over an inner slot, 200 ms over an
/// outer one (D528, D534). The first step comes after one full period.
Duration? railPeriod(int slot) {
  if (slot == 2) return null;
  return Duration(milliseconds: (slot == 1 || slot == 3) ? 380 : 200);
}

/// The spot after one step with the finger over [slot]: one place toward the
/// side of the slot, stopping at the first and the last place.
int railStep(int slot, {required int spot, required int count}) {
  return (spot + (slot - 2).sign).clamp(0, count - 1);
}

/// The spot of a direct rail (5 days or fewer): the place under the finger at
/// [x], moving on only when the finger is 8 dp past the line between two
/// places (D533).
int railDirect(double x, {required int spot, required int count, required double width}) {
  final s = railSlots(count, width);
  double line(int i) => s.xs[i] + s.placeWidth + railGap / 2;
  var at = spot.clamp(0, count - 1);
  while (at < count - 1 && x >= line(at) + 8) {
    at++;
  }
  while (at > 0 && x <= line(at - 1) - 8) {
    at--;
  }
  return at;
}

/// The start of the day squares window (in squares) that keeps the page
/// position [fill] in view among [whole] squares (D532, 7 at most).
double railWindow(double start, double fill, {int whole = 7}) => start.clamp(fill - (whole - 1), fill).toDouble();

// ---------- the interface ----------

/// What can be lifted in one direction, and who hears of it. All indexes are
/// places in the order at the time of the lift.
class LiftList {
  const LiftList({
    required this.count,
    required this.view,
    this.inset = EdgeInsets.zero,
    this.cutAt,
    this.railView,
    this.canTrash,
    this.onLifted,
    this.onMoved,
    this.onDropped,
    this.onTrash,
    this.onCancelled,
  });

  final int count;

  /// What floats under the finger for item i. A card: its collapsed form, as
  /// wide as the slot less [inset]. A day: the whole page, built at the size
  /// of the viewport; the other days of the row are drawn with it too. Use no
  /// GlobalKey inside.
  final Widget Function(BuildContext context, int index) view;

  /// The spacing a [LiftSlot] holds around its card (cards only).
  final EdgeInsets inset;

  /// The most the held view shows of its full height: the rest is cut, and
  /// the last [_fadeLength] of what shows fade out (D518, D520). Null: whole.
  final double Function(double full)? cutAt;

  /// A day as one narrow place of the Day rail: it fills the size it is given
  /// (D528). A held day shows as this: with 6 days or more the rail slides,
  /// with 5 or fewer it is direct (D533) (days only).
  final Widget Function(BuildContext context, int index)? railView;

  /// False: no trash for that item (D486). Null: every item.
  final bool Function(int index)? canTrash;

  /// The long press took item `index`.
  final ValueChanged<int>? onLifted;

  /// The held item now stands over place `index`.
  final ValueChanged<int>? onMoved;

  /// Let go: the item goes from place `from` to place `to` (they may be equal).
  final void Function(int from, int to)? onDropped;

  /// Let go on the trash.
  final ValueChanged<int>? onTrash;

  /// The lift ended with no drop (the back button, the system took the touch).
  final ValueChanged<int>? onCancelled;
}

class LiftLayer extends StatefulWidget {
  const LiftLayer({super.key, this.cards, this.days, required this.child});

  /// The vertical list of cards.
  final LiftList? cards;

  /// The row of day pages.
  final LiftList? days;

  final Widget child;

  @override
  State<LiftLayer> createState() => _LiftLayerState();
}

/// A long press on [child] lifts item [index] of the cards
/// ([Axis.vertical]) or of the days ([Axis.horizontal]). A tap still works.
class LiftHandle extends StatelessWidget {
  const LiftHandle({super.key, required this.axis, required this.index, required this.child});

  final Axis axis;
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final layer = _LiftScope.of(context);
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: layer == null ? null : (e) => layer._press(e, axis, index, context),
      child: child,
    );
  }
}

/// The place of card [index] in the list. It closes up to the lifted card's
/// size, and slides aside to make room.
class LiftSlot extends StatefulWidget {
  const LiftSlot({super.key, required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  State<LiftSlot> createState() => _LiftSlotState();
}

/// The area the row of day pages covers while a day is held.
class LiftViewport extends StatefulWidget {
  const LiftViewport({super.key, required this.child});

  final Widget child;

  @override
  State<LiftViewport> createState() => _LiftViewportState();
}

/// Where the trash shows while something is held (D478). It draws nothing
/// itself: the engine draws the trash here, above the held view.
class LiftTrash extends StatefulWidget {
  const LiftTrash({super.key});

  static const size = 76.0;

  @override
  State<LiftTrash> createState() => _LiftTrashState();
}

// ---------- the engine ----------

const _cardScale = 1.03, _dayScale = 0.9, _rowScale = 0.8, _rowGap = 10.0;
const _tilt = 3 * pi / 180;

/// The held day of the Day rail is 64 dp wide and 140 dp high (D534).
const _railHeld = 140.0;
const _armSlop = 12.0;
const _holdTime = Duration(milliseconds: 400);
const _liftTime = Duration(milliseconds: 150);

/// How much of the bottom of a cut held view fades out (D518).
const _fadeLength = 56.0;
const _slideTime = Duration(milliseconds: 180);

/// A held day scrolls the row only at the very edge, and slowly (D523).
const _dayEdgeZone = 24.0, _dayEdgeSpeed = 300.0;

Rect? _rectOf(BuildContext context) {
  final box = context.findRenderObject();
  return box is RenderBox && box.hasSize ? box.localToGlobal(Offset.zero) & box.size : null;
}

/// The one thing held. All places are in global coordinates.
class _Held {
  _Held({required this.axis, required this.list, required this.from, required this.finger, required this.grab, required this.rest, required this.size})
      : to = from,
        start = finger,
        count = list.count;

  final Axis axis;
  LiftList list;
  final int from, count;
  int to;
  Offset finger;

  /// Where the finger lifted the item, and the edges that may scroll: an edge
  /// the finger was pressed in waits until the finger moves toward it.
  final Offset start;
  bool backArmed = false, onArmed = false;

  /// From the finger back to the top left of the held view.
  final Offset grab;

  /// Where the view comes from and, after the release, where it goes.
  Offset rest;
  double restScale = 1;

  /// The size of the held view. A card's is measured after its first frame.
  Size size;
  bool overTrash = false, dropping = false;

  // Cards: the list without the held one, in scroll content coordinates.
  List<double> tops = const [], heights = const [];

  /// The full height of the held card's slot, which it keeps during the hold
  /// (D519), and the screen top it had at the lift.
  double gap = 0, slotTop = 0;
  ScrollPosition? scroll;
  BuildContext? scrollArea;

  // Days: the viewport and how far the row is scrolled.
  Rect area = Rect.zero;
  double rowOffset = 0;

  /// A day lifted with a rail view: the Day rail's spot, and the
  /// day name that is dimmed while the day is held (D535).
  DayRail? rail;
  Rect? nameRect;

  bool get vertical => axis == Axis.vertical;
  double get pixels => scroll?.pixels ?? 0;

  double get pageWidth => area.width * _rowScale;
  double get pad => (area.width - pageWidth) / 2;
  double get step => pageWidth + _rowGap;

  Offset get held => finger - grab;
}

class _Signal extends ChangeNotifier {
  void fire() => notifyListeners();
}

class _LiftScope extends InheritedWidget {
  const _LiftScope({required this.layer, required super.child});

  final _LiftLayerState layer;

  static _LiftLayerState? of(BuildContext context) => context.getInheritedWidgetOfExactType<_LiftScope>()?.layer;

  @override
  bool updateShouldNotify(_LiftScope old) => false;
}

class _LiftDrag extends Drag {
  _LiftDrag(this.layer, this.held);

  final _LiftLayerState layer;
  final _Held held;

  bool get _live => layer._held == held && !held.dropping;

  @override
  void update(DragUpdateDetails details) {
    if (_live) layer._move(details.globalPosition);
  }

  @override
  void end(DragEndDetails details) {
    if (_live) layer._drop();
  }

  @override
  void cancel() {
    if (_live) layer._cancel();
  }
}

class _LiftLayerState extends State<LiftLayer> with TickerProviderStateMixin, WidgetsBindingObserver {
  final _portal = OverlayPortalController();
  final _viewKey = GlobalKey();

  /// Fires on a new order (slots, row) and on each move of the finger.
  final _order = _Signal(), _finger = _Signal();

  final _slots = <_LiftSlotState>{};
  _LiftViewportState? _viewport;
  _LiftTrashState? _trash;

  /// 0: the view lies in the list; 1: it is lifted.
  late final AnimationController _rise;
  late final Ticker _scroller;
  Duration _lastTick = Duration.zero;

  DelayedMultiDragGestureRecognizer? _recognizer;
  final _down = <int>{};
  _Held? _held;

  /// The overlay's top left on the screen.
  Offset _origin = Offset.zero;

  bool get _still => MediaQuery.disableAnimationsOf(context);

  @override
  void initState() {
    super.initState();
    _rise = AnimationController(vsync: this, duration: _liftTime);
    _scroller = createTicker(_scrollAtEdge);
    WidgetsBinding.instance.addObserver(this);
  }

  /// No step while the app is in the background; back, the spot goes on.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final rail = _held?.rail;
    if (rail == null) return;
    state == AppLifecycleState.resumed ? rail.resume() : rail.stop();
  }

  @override
  void didUpdateWidget(LiftLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    final held = _held;
    if (held == null) return;
    final list = held.vertical ? widget.cards : widget.days;
    if (list != null && list.count == held.count) {
      held.list = list;
    } else {
      // The list changed under the finger: the indexes mean nothing now.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _held == held) _cancel();
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _held?.rail?.dispose();
    _recognizer?.dispose();
    _scroller.dispose();
    _rise.dispose();
    _order.dispose();
    _finger.dispose();
    super.dispose();
  }

  void _press(PointerDownEvent event, Axis axis, int index, BuildContext handle) {
    if (_held != null) return;
    _recognizer?.dispose();
    _recognizer = DelayedMultiDragGestureRecognizer(delay: _holdTime, debugOwner: this)
      ..gestureSettings = MediaQuery.maybeGestureSettingsOf(context)
      ..onStart = (at) => _lift(axis, index, handle, event.pointer, at);
    _recognizer!.addPointer(event);
  }

  Drag? _lift(Axis axis, int index, BuildContext handle, int pointer, Offset at) {
    final list = axis == Axis.vertical ? widget.cards : widget.days;
    if (_held != null || list == null || index >= list.count) return null;
    final held = axis == Axis.vertical ? _liftCard(list, index, handle, at) : _liftDay(list, index, handle, at);
    if (held == null) return null;
    // A second finger already down must not tap or scroll behind the lift.
    for (final other in _down.where((p) => p != pointer).toList()) {
      GestureBinding.instance.cancelPointer(other);
    }
    final overlay = Overlay.of(context).context.findRenderObject()! as RenderBox;
    _origin = overlay.localToGlobal(Offset.zero);
    setState(() => _held = held);
    _portal.show();
    _still ? _rise.value = 1 : _rise.forward(from: 0);
    _order.fire();
    HapticFeedback.lightImpact();
    if (held.vertical) WidgetsBinding.instance.addPostFrameCallback((_) => _measure(held));
    list.onLifted?.call(index);
    return _LiftDrag(this, held);
  }

  _Held? _liftCard(LiftList list, int from, BuildContext handle, Offset at) {
    // Another page of the pager may hold slots too: only those that scroll
    // with the pressed card count.
    if (!handle.mounted) return null;
    final own = Scrollable.maybeOf(handle, axis: Axis.vertical);
    final slots = [
      for (final s in _slots)
        if (Scrollable.maybeOf(s.context, axis: Axis.vertical) == own) s,
    ]..sort((a, b) => a.widget.index.compareTo(b.widget.index));
    final rects = [for (final s in slots) _rectOf(s.context)];
    final i = slots.indexWhere((s) => s.widget.index == from);
    if (i < 0 || rects.contains(null)) return null;
    final card = list.inset.deflateRect(rects[i]!);
    final held = _Held(
      axis: Axis.vertical,
      list: list,
      from: from,
      finger: at,
      grab: Offset(at.dx - card.left, min(at.dy - card.top, 28)),
      rest: card.topLeft,
      size: card.size,
    )
      ..scroll = own?.position
      ..scrollArea = own?.context
      ..gap = rects[i]!.height
      ..slotTop = rects[i]!.top;
    final gone = rects[i]!.height;
    held.tops = [for (var k = 0; k < rects.length; k++) if (k != i) rects[k]!.top + held.pixels - (k > i ? gone : 0)];
    held.heights = [for (var k = 0; k < rects.length; k++) if (k != i) rects[k]!.height];
    return held;
  }

  _Held? _liftDay(LiftList list, int from, BuildContext handle, Offset at) {
    final viewport = _viewport;
    final area = viewport == null ? null : _rectOf(viewport.context);
    if (area == null) return null;
    if (list.railView != null) {
      // The Day rail (D528): the held day is a narrow cut page, held at its
      // top edge, centred, so that the name shows below the finger (D534).
      // The held day is one place wide: 64 dp, or wider with 4 days or fewer.
      final place = railSlots(list.count, area.width).placeWidth;
      final held = _Held(
        axis: Axis.horizontal,
        list: list,
        from: from,
        finger: at,
        grab: Offset(place / 2, 0),
        rest: at - Offset(place / 2, 0),
        size: Size(place, _railHeld),
      )..area = area;
      held.nameRect = handle.mounted ? _rectOf(handle) : null;
      held.rail = DayRail(
        count: list.count,
        from: from,
        rect: Rect.fromLTRB(area.left, area.top + area.height / 2, area.right, area.bottom),
        onStep: list.onMoved,
      );
      return held;
    }
    final held = _Held(
      axis: Axis.horizontal,
      list: list,
      from: from,
      finger: at,
      // The page keeps the grip: it lifts in place, nothing moves under a still
      // finger (D521).
      grab: at - area.topLeft,
      rest: area.topLeft,
      size: area.size,
    )
      ..area = area;
    held.rowOffset = from * held.step;
    return held;
  }

  void _measure(_Held held) {
    final box = _viewKey.currentContext?.findRenderObject() as RenderBox?;
    if (!mounted || _held != held || box == null) return;
    held.size = box.size;
    _order.fire();
  }

  void _move(Offset at) {
    final held = _held!;
    held.finger = at;
    final over = _onTrash(held);
    held.overTrash = over;
    held.rail?.finger(at);
    if (!over && held.rail == null) _retarget(held);
    _finger.fire();
    if (!_scroller.isActive && _pull(held) != 0) {
      _lastTick = Duration.zero;
      _scroller.start();
    }
  }

  /// Only the finger point counts (D486).
  bool _onTrash(_Held held) {
    final trash = _trash;
    if (trash == null || !(held.list.canTrash?.call(held.from) ?? true)) return false;
    return _rectOf(trash.context)?.inflate(10).contains(held.finger) ?? false;
  }

  void _retarget(_Held held) {
    final int to;
    if (held.vertical) {
      // The held card's top, as a slot top in the content: its slot's top at
      // the lift, moved with the finger (D519).
      final middles = [for (var i = 0; i < held.tops.length; i++) held.tops[i] + held.heights[i] / 2];
      to = liftTarget(middles, held.slotTop + held.finger.dy - held.start.dy + held.pixels);
    } else {
      final middle = held.held.dx + held.size.width / 2 - held.area.left;
      to = rowHold(middle + held.rowOffset, to: held.to, first: held.pad + held.pageWidth / 2, step: held.step, count: held.count);
    }
    if (to == held.to) return;
    held.to = to;
    _order.fire();
    held.list.onMoved?.call(to);
  }

  double _pull(_Held held) {
    // The trash lies at the right edge: the row rests while the finger is on it.
    // The rail has no edge scroll.
    if (held.rail != null || (!held.vertical && held.overTrash)) return 0;
    final scrollArea = held.scrollArea;
    final area = !held.vertical ? held.area : (scrollArea == null || !scrollArea.mounted ? null : _rectOf(scrollArea));
    if (area == null) return 0;
    final at = held.vertical ? held.finger.dy : held.finger.dx;
    final first = held.vertical ? held.start.dy : held.start.dx;
    final low = held.vertical ? area.top : area.left, high = held.vertical ? area.bottom : area.right;
    final zone = held.vertical ? 56.0 : _dayEdgeZone;
    held.backArmed |= at >= low + zone || at < first - _armSlop;
    held.onArmed |= at <= high - zone || at > first + _armSlop;
    final pull = edgePull(at, low, high, zone: zone, pastStart: !held.vertical);
    return (pull < 0 ? held.backArmed : held.onArmed) ? pull : 0;
  }

  void _scrollAtEdge(Duration elapsed) {
    final held = _held;
    final seconds = (elapsed - _lastTick).inMicroseconds / Duration.microsecondsPerSecond;
    _lastTick = elapsed;
    final pull = held == null || held.dropping ? 0.0 : _pull(held);
    if (pull == 0) return _scroller.stop();
    if (held!.vertical) {
      final at = held.scroll!;
      final next = (at.pixels + pull * 840 * seconds).clamp(at.minScrollExtent, at.maxScrollExtent);
      if (next == at.pixels) return;
      at.jumpTo(next);
    } else {
      final next = (held.rowOffset + pull * _dayEdgeSpeed * seconds).clamp(0.0, (held.count - 1) * held.step);
      if (next == held.rowOffset) return;
      held.rowOffset = next;
      _order.fire();
    }
    if (!held.overTrash) _retarget(held);
  }

  Future<void> _drop() async {
    final held = _held!..dropping = true;
    _scroller.stop();
    held.rail?.stop();
    HapticFeedback.lightImpact();
    if (held.overTrash) {
      _finish();
      held.list.onTrash?.call(held.from);
      return;
    }
    final rail = held.rail;
    if (rail != null) {
      // In the zone the spot is the place; above it the spot is the own place.
      held.to = rail.spot;
      if (!_still) {
        // The page slides into the spot, or back where it was lifted.
        if (rail.inZone) {
          held.rest = Offset(rail.rect.left + rail.spotX, rail.rect.top + DayRailView.border + DayRailView.margin);
        }
        held.restScale = 1;
        _finger.fire();
        await _rise.reverse().orCancel.catchError((_) {});
        if (!mounted || _held != held) return;
      }
    } else if (!_still) {
      // The view settles into its new place.
      if (held.vertical) {
        final top = held.to < held.tops.length
            ? held.tops[held.to]
            : held.tops.isEmpty
                ? held.rest.dy - held.list.inset.top + held.pixels
                : held.tops.last + held.heights.last;
        held.rest = Offset(held.rest.dx, top - held.pixels + held.list.inset.top);
      } else {
        final centre = held.area.left + held.pad + held.to * held.step - held.rowOffset + held.pageWidth / 2;
        held.rest = Offset(centre - held.size.width / 2, held.area.top);
        held.restScale = _rowScale;
      }
      _finger.fire();
      await _rise.reverse().orCancel.catchError((_) {});
      if (!mounted || _held != held) return;
    }
    _finish();
    held.list.onDropped?.call(held.from, held.to);
  }

  void _cancel() {
    final held = _held!;
    _finish();
    held.list.onCancelled?.call(held.from);
  }

  void _finish() {
    _held?.rail?.dispose();
    _scroller.stop();
    _rise.stop();
    _portal.hide();
    setState(() => _held = null);
    _order.fire();
  }

  @override
  Widget build(BuildContext context) => PopScope(
        // Back puts the held item down.
        canPop: _held == null,
        onPopInvokedWithResult: (didPop, _) {
          // Let go already: the drop stands.
          if (!didPop && _held?.dropping == false) _cancel();
        },
        child: OverlayPortal(
          controller: _portal,
          overlayChildBuilder: _overlay,
          // The scope is below the portal: a held view cannot register itself.
          child: _LiftScope(
            layer: this,
            child: Listener(
              onPointerDown: (e) => _down.add(e.pointer),
              onPointerUp: (e) => _down.remove(e.pointer),
              onPointerCancel: (e) => _down.remove(e.pointer),
              child: widget.child,
            ),
          ),
        ),
      );

  Widget _overlay(BuildContext context) {
    final held = _held;
    if (held == null) return const SizedBox.shrink();
    return Stack(
      children: [
        // Every other tap and swipe stops here.
        const Positioned.fill(child: AbsorbPointer(child: SizedBox.expand())),
        if (held.rail != null) ..._rail(held) else if (!held.vertical) _row(held),
        _floating(held),
        _trashBox(held),
      ],
    );
  }

  /// The Day rail (D528): the cards of the page fade out, the day name in the
  /// title row dims (D535), and the rail slides up under the held day.
  List<Widget> _rail(_Held held) {
    final rail = held.rail!;
    final bg = Pal.of(context).bg;
    // Under the day title row: 3 dp border and the row.
    const above = 3 + 44.0;
    final cards = Rect.fromLTRB(held.area.left, held.area.top + above, held.area.right, held.area.bottom);
    final name = held.nameRect;
    return [
      Positioned.fromRect(
        rect: cards.shift(-_origin),
        child: FadeTransition(opacity: _rise, child: ColoredBox(key: const ValueKey('rail-cover'), color: bg)),
      ),
      if (name != null)
        Positioned.fromRect(
          rect: name.shift(-_origin),
          child: IgnorePointer(
            child: FadeTransition(opacity: _rise, child: ColoredBox(key: const ValueKey('day-name-dim'), color: bg.withValues(alpha: 0.6))),
          ),
        ),
      Positioned.fromRect(
        rect: rail.rect.shift(-_origin),
        child: DayRailView(
          rail: rail,
          rise: _rise,
          still: _still,
          day: (context, i) => held.list.railView!(context, i),
        ),
      ),
    ];
  }

  Widget _row(_Held held) {
    // Built once: a scroll or a new order only moves them.
    final pages = [
      for (var i = 0; i < held.count; i++)
        FittedBox(child: SizedBox.fromSize(size: held.area.size, child: Builder(builder: (context) => held.list.view(context, i)))),
    ];
    return Positioned.fromRect(
        rect: held.area.shift(-_origin),
        child: ListenableBuilder(
          listenable: _order,
          builder: (context, _) => ClipRect(
            child: ColoredBox(
              key: const ValueKey('lift-row'),
              color: Pal.of(context).bg,
              child: Transform.translate(
                offset: Offset(-held.rowOffset, 0),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // The held day's own place stays empty (D523).
                    for (var i = 0; i < held.count; i++)
                      if (i != held.from)
                      AnimatedPositioned(
                        key: ValueKey('lift-page-$i'),
                        duration: _still ? Duration.zero : _slideTime,
                        left: held.pad + liftPlace(i, held.from, held.to) * held.step,
                        top: held.area.height * (1 - _rowScale) / 2,
                        width: held.pageWidth,
                        height: held.area.height * _rowScale,
                        child: DecoratedBox(
                          position: DecorationPosition.foreground,
                          decoration: BoxDecoration(border: Border.all(color: Pal.of(context).violet, width: 2)),
                          child: pages[i],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
  }

  Widget _floating(_Held held) {
    final p = Pal.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([_rise, _finger, _order]),
      child: KeyedSubtree(
        key: _viewKey,
        child: Builder(
          builder: (context) => SizedBox(
            width: held.size.width,
            height: held.vertical ? null : held.size.height,
            child: held.rail != null ? held.list.railView!(context, held.from) : held.list.view(context, held.from),
          ),
        ),
      ),
      builder: (context, view) {
        final t = _rise.value;
        final at = Offset.lerp(held.rest, held.held, t)! - _origin;
        final scale = held.restScale + ((held.vertical || held.rail != null ? _cardScale : _dayScale) - held.restScale) * t;
        return Positioned(
          left: at.dx,
          top: at.dy,
          child: Transform.rotate(
            key: const ValueKey('lift-float'),
            angle: _tilt * t,
            child: Transform.scale(
              scale: scale,
              child: Container(
                decoration: BoxDecoration(
                  color: held.vertical ? p.panel2 : p.bg,
                  boxShadow: [BoxShadow(color: const Color(0xAA000000), offset: Offset(10, 14) * t)],
                ),
                foregroundDecoration: BoxDecoration(border: Border.all(color: p.pink, width: 3)),
                child: _cut(held, t, view!),
              ),
            ),
          ),
        );
      },
    );
  }

  /// The held view with its lower part cut away as [t] goes to 1 (D518,
  /// D520): the view is as high as [LiftList.cutAt] allows.
  Widget _cut(_Held held, double t, Widget view) {
    final full = held.size.height;
    final cut = min(full, (held.rail != null ? null : held.list.cutAt?.call(full)) ?? full);
    final bg = Pal.of(context).bg;
    final height = full + (cut - full) * t;
    return SizedBox(
      key: const ValueKey('lifted-cut'),
      width: held.size.width,
      height: height,
      child: Stack(
        children: [
          ClipRect(child: OverflowBox(alignment: Alignment.topCenter, minHeight: 0, maxHeight: double.infinity, child: view)),
          // The lower part of a cut view fades into the list's colour as [t]
          // goes to 1; the view stays opaque, nothing shows through (D522).
          if (cut < full)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: min(_fadeLength, height),
              child: IgnorePointer(
                child: DecoratedBox(
                  key: const ValueKey('lifted-fade'),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [bg.withValues(alpha: 0), bg.withValues(alpha: t)],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _trashBox(_Held held) {
    final trash = _trash;
    final rect = trash == null || !(held.list.canTrash?.call(held.from) ?? true) ? null : _rectOf(trash.context);
    if (rect == null) return const SizedBox.shrink();
    return Positioned.fromRect(
      rect: rect.shift(-_origin),
      child: ListenableBuilder(
        listenable: _finger,
        builder: (context, _) {
          final p = Pal.of(context);
          final hot = held.overTrash;
          final ink = hot ? kNight : p.pink;
          return AnimatedScale(
            scale: hot ? 1.12 : 1,
            duration: _still ? Duration.zero : _liftTime,
            child: Container(
              key: ValueKey(hot ? 'lift-trash-hot' : 'lift-trash'),
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(color: hot ? p.pink : kNight, border: Border.all(color: hot ? p.chalk : p.pink, width: 3)),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  PxIcon('trash', size: 34, color: ink),
                  const SizedBox(height: 2),
                  FittedBox(fit: BoxFit.scaleDown, child: Text(t('today.removeYes'), maxLines: 1, style: display(12, ink))),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _LiftSlotState extends State<LiftSlot> {
  _LiftLayerState? _layer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _layer = _LiftScope.of(context)?.._slots.add(this);
  }

  @override
  void dispose() {
    _layer?._slots.remove(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final layer = _layer;
    if (layer == null) return widget.child;
    return ListenableBuilder(
      listenable: layer._order,
      child: widget.child,
      builder: (context, child) {
        final held = (layer._held?.vertical ?? false) ? layer._held : null;
        final mine = held != null && widget.index == held.from;
        final shift = held == null || mine ? 0.0 : (liftPlace(widget.index, held.from, held.to) - widget.index) * held.gap;
        final slide = held == null || layer._still ? Duration.zero : _slideTime;
        return AnimatedContainer(
          duration: slide,
          curve: Curves.easeOut,
          transform: Matrix4.translationValues(0, shift, 0),
          // The same tree held or not: the card keeps its state.
          child: Stack(
            fit: StackFit.passthrough,
            children: [
              Offstage(offstage: mine, child: child),
              // The slot keeps its full height: nothing moves (D519).
              if (mine) SizedBox(height: held.gap),
            ],
          ),
        );
      },
    );
  }
}

class _LiftViewportState extends State<LiftViewport> {
  _LiftLayerState? _layer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _layer = _LiftScope.of(context)?.._viewport = this;
  }

  @override
  void dispose() {
    if (_layer?._viewport == this) _layer!._viewport = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _LiftTrashState extends State<LiftTrash> {
  _LiftLayerState? _layer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _layer = _LiftScope.of(context)?.._trash = this;
  }

  @override
  void dispose() {
    if (_layer?._trash == this) _layer!._trash = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.square(dimension: LiftTrash.size);
}
