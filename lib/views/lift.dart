// The one lift-and-drag engine of the Home (D477, D478, D480, D486): exercise
// cards go up and down, plan days into the Day rail (D528). A long press lifts a view of the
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

/// How hard the edge scroll pulls with the finger at [at] in [start]..[end]:
/// -1 (back) to 1 (on), 0 away from the edges. Past [end] it pulls on; before
/// [start] only with [pastStart].
double edgePull(double at, double start, double end, {required double zone, bool pastStart = false}) {
  if (at > end - zone) return min(1.0, (at - (end - zone)) / zone);
  if (at < start + zone && (pastStart || at >= start)) return -min(1.0, (start + zone - at) / zone);
  return 0;
}

// ---------- the Day grid ----------

// While a day is held, the plan days stand in a grid 3 wide (D655): place
// `i` is in row `i ~/ 3`, column `i % 3`. The cells fill the width with the
// app's margins; each is as high as the held day (D534). Coordinates are in
// the grid's content, from its top-left, before the vertical scroll.

const double railPad = 8, railGap = 6;
const int railCols = 3;

/// The height of a cell and of the held day (D534).
const double railCellHeight = 140;

/// The room over the first row and under the last: the grid's top border
/// and its margin.
const double railTop = 3 + 6, railBottom = 6;

/// The width of a cell: 3 fit [width] with the margins.
double railCellWidth(double width) => (width - 2 * railPad - (railCols - 1) * railGap) / railCols;

/// The step from one row to the next.
const double railRowStep = railCellHeight + railGap;

/// The top-left of place [i] in a grid [width] wide.
Offset railCell(int i, double width) =>
    Offset(railPad + (i % railCols) * (railCellWidth(width) + railGap), railTop + (i ~/ railCols) * railRowStep);

int railRows(int count) => max(1, (count + railCols - 1) ~/ railCols);

/// The height of the grid's content with [count] days.
double railContentHeight(int count) => railTop + railRows(count) * railRowStep - railGap + railBottom;

/// How far a grid [height] high can scroll down.
double railMaxOffset(int count, double height) => max(0, railContentHeight(count) - height);

/// The scroll at the lift (D624, D656): the least that shows the held day's
/// own row whole.
double railHome(int from, int count, double height) {
  final bottom = railTop + (from ~/ railCols) * railRowStep + railCellHeight + railBottom;
  return (bottom - height).clamp(0.0, railMaxOffset(count, height)).toDouble();
}

/// How far the finger must go past the line between two cells before the
/// spot moves (D622): a fifth of the cell, at least 12 dp.
double railHold(double size) => max(12, size / 5);

/// The spot under the finger at [at] (from the grid's top-left on the
/// screen), with the grid scrolled down by [offset]: the cell under the
/// finger, moving on across a line between two columns or two rows only when
/// the finger is [railHold] past it (D622). A cell past the last day aims at
/// the last day.
int railAim(Offset at, {required int spot, required int count, required double width, double offset = 0}) {
  final w = railCellWidth(width);
  final x = at.dx, y = at.dy + offset;
  int along(double pos, int from, int last, double start, double size, double step) {
    final hold = railHold(size);
    double line(int i) => start + i * step + size + railGap / 2;
    var i = from.clamp(0, last);
    while (i < last && pos >= line(i) + hold) {
      i++;
    }
    while (i > 0 && pos <= line(i - 1) - hold) {
      i--;
    }
    return i;
  }

  final last = count - 1;
  final s = spot.clamp(0, last);
  final col = along(x, s % railCols, railCols - 1, railPad, w, w + railGap);
  final row = along(y, s ~/ railCols, railRows(count) - 1, railTop, railCellHeight, railRowStep);
  return min(row * railCols + col, last);
}

/// The edge scroll of the card list and of the day grid (D650, D657): the
/// zone at each edge where the held finger scrolls, and the speed at its
/// outer end.
const double edgeZone = 56, edgeSpeed = 840;

/// The start of the day squares window (in squares) that keeps the page
/// position [fill] in view among [whole] squares (D532, 7 at most).
double railWindow(double start, double fill, {int whole = 7}) => start.clamp(fill - (whole - 1), fill).toDouble();

// ---------- the interface ----------

/// What can be lifted in one direction, and who hears of it. All indexes are
/// places in the order at the time of the lift.
class LiftList {
  const LiftList({
    required this.count,
    this.view,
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

  /// What floats under the finger for card i: its collapsed form, as wide as
  /// the slot less [inset]. Use no GlobalKey inside (cards only).
  final Widget Function(BuildContext context, int index)? view;

  /// The spacing a [LiftSlot] holds around its card (cards only).
  final EdgeInsets inset;

  /// The most the held view shows of its full height: the rest is cut, and
  /// the last [_fadeLength] of what shows fade out (D518, D520). Null: whole.
  final double Function(double full)? cutAt;

  /// Day `index` (its place in the order at the lift) as one narrow place of
  /// the Day rail, standing at `place` of the order with the held day in the
  /// spot: it fills the size it is given (D528, D621). The held day shows as
  /// this too. The days stand in a grid 3 wide (D655); a grid taller than its
  /// room scrolls when the finger nears its top or bottom edge (D657) (days
  /// only: a list of days needs it).
  final Widget Function(BuildContext context, int index, int place)? railView;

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

  /// The plan days, lifted into the Day rail.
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

/// The area of the day pages: the day grid takes its place under the day
/// title row while a day is held (D655).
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

const _cardScale = 1.03;
const _tilt = 3 * pi / 180;

const _armSlop = 12.0;

/// The top of the day pages' area that stays while a day is held: the panel's
/// 3 dp border and the 44 dp day title row.
const _titleBand = 3 + 44.0;
const _holdTime = Duration(milliseconds: 400);
const _liftTime = Duration(milliseconds: 150);

/// How much of the bottom of a cut held view fades out (D518).
const _fadeLength = 56.0;
const _slideTime = Duration(milliseconds: 180);

/// The drop of a day: it slides into the spot, then the rail goes down.
const _settleTime = Duration(milliseconds: 150);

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

  // Days: the viewport.
  Rect area = Rect.zero;

  /// A day lifted with a rail view: the Day rail's spot, and the
  /// day name that is dimmed while the day is held (D535).
  DayRail? rail;
  Rect? nameRect;

  /// The tilt of the held view: none for a day under reduced motion (D207).
  double tilt = _tilt;

  /// Where a held day must stay, in global coordinates: the screen, above
  /// LOG SET. Null: anywhere (cards).
  Rect? keep;

  /// A day dropped in the zone: where it was let go. It slides from there
  /// into the spot ([rest]) before the rail goes down.
  Offset? settleFrom;

  bool get vertical => axis == Axis.vertical;
  double get pixels => scroll?.pixels ?? 0;

  Offset get held => _kept(finger - grab);

  /// [at] (the view's top left) moved just enough that the view, with its
  /// tilt and size, stays inside [keep].
  Offset _kept(Offset at) {
    final box = keep?.deflate(2);
    if (box == null) return at;
    final w = size.width, h = size.height;
    final c = cos(tilt), s = sin(tilt);
    final dx = _cardScale * (w * c + h * s) / 2 - w / 2;
    final dy = _cardScale * (w * s + h * c) / 2 - h / 2;
    return Offset(
      at.dx.clamp(box.left + dx, max(box.left + dx, box.right - dx - w)),
      at.dy.clamp(box.top + dy, max(box.top + dy, box.bottom - dy - h)),
    );
  }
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

  /// A dropped day sliding into the spot (0 to 1).
  late final AnimationController _settle;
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
    _settle = AnimationController(vsync: this, duration: _settleTime);
    _scroller = createTicker(_scrollAtEdge);
    WidgetsBinding.instance.addObserver(this);
  }

  /// No scroll while the app is in the background; back, the rail goes on.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final held = _held, rail = held?.rail;
    if (held == null || rail == null) return;
    if (state != AppLifecycleState.resumed) {
      rail.stop();
      _scroller.stop();
      return;
    }
    rail.resume();
    if (!_scroller.isActive && !held.dropping && _pull(held) != 0) {
      _lastTick = Duration.zero;
      _scroller.start();
    }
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
    _settle.dispose();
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
    if (area == null || list.railView == null) return null;
    // The day grid (D528, D655): the held day is a narrow cut page, held at
    // its top edge, centred, so that the name shows below the finger (D534).
    // It is one cell big. It stays inside the screen and above LOG SET.
    final place = railCellWidth(area.width);
    final held = _Held(
      axis: Axis.horizontal,
      list: list,
      from: from,
      finger: at,
      grab: Offset(place / 2, 0),
      rest: at - Offset(place / 2, 0),
      size: Size(place, railCellHeight),
    )
      ..area = area
      ..tilt = _still ? 0 : _tilt
      ..keep = Rect.fromLTRB(0, 0, MediaQuery.sizeOf(context).width, area.bottom);
    held.rest = held.held;
    held.nameRect = handle.mounted ? _rectOf(handle) : null;
    held.rail = DayRail(
      count: list.count,
      from: from,
      // The grid takes the place of the cards, under the day title row (D655).
      rect: Rect.fromLTRB(area.left, area.top + _titleBand, area.right, area.bottom),
      onStep: list.onMoved,
    );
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
    if (!over && held.vertical) _retarget(held);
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

  /// A card's place (D519): its top, as a slot top in the content, is its
  /// slot's top at the lift moved with the finger.
  void _retarget(_Held held) {
    final middles = [for (var i = 0; i < held.tops.length; i++) held.tops[i] + held.heights[i] / 2];
    final to = liftTarget(middles, held.slotTop + held.finger.dy - held.start.dy + held.pixels);
    if (to == held.to) return;
    held.to = to;
    _order.fire();
    held.list.onMoved?.call(to);
  }

  /// The edge scroll of the card list, or of the Day rail (D650).
  double _pull(_Held held) {
    if (held.rail case final rail?) return rail.pull;
    if (!held.vertical) return 0;
    final scrollArea = held.scrollArea;
    final area = scrollArea == null || !scrollArea.mounted ? null : _rectOf(scrollArea);
    if (area == null) return 0;
    final at = held.finger.dy, first = held.start.dy;
    const zone = edgeZone;
    held.backArmed |= at >= area.top + zone || at < first - _armSlop;
    held.onArmed |= at <= area.bottom - zone || at > first + _armSlop;
    final pull = edgePull(at, area.top, area.bottom, zone: zone);
    return (pull < 0 ? held.backArmed : held.onArmed) ? pull : 0;
  }

  void _scrollAtEdge(Duration elapsed) {
    final held = _held;
    final seconds = (elapsed - _lastTick).inMicroseconds / Duration.microsecondsPerSecond;
    _lastTick = elapsed;
    final pull = held == null || held.dropping ? 0.0 : _pull(held);
    if (pull == 0) return _scroller.stop();
    if (held!.rail case final rail?) return rail.scrollBy(pull * edgeSpeed * seconds);
    final at = held.scroll!;
    final next = (at.pixels + pull * edgeSpeed * seconds).clamp(at.minScrollExtent, at.maxScrollExtent);
    if (next == at.pixels) return;
    at.jumpTo(next);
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
        if (rail.inZone) {
          // The day slides into the spot and lies flat (150 ms); then the
          // rail goes down with it and the cards come back (150 ms).
          held.settleFrom = held.held;
          held.rest = rail.rect.topLeft + rail.spotAt;
          await _settle.forward(from: 0).orCancel.catchError((_) {});
          if (!mounted || _held != held) return;
        }
        // Above the zone the page goes back where it was lifted.
        _finger.fire();
        await _rise.reverse().orCancel.catchError((_) {});
        if (!mounted || _held != held) return;
      }
    } else if (!_still) {
      // The card settles into its new place.
      final top = held.to < held.tops.length
          ? held.tops[held.to]
          : held.tops.isEmpty
              ? held.rest.dy - held.list.inset.top + held.pixels
              : held.tops.last + held.heights.last;
      held.rest = Offset(held.rest.dx, top - held.pixels + held.list.inset.top);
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
    _settle.stop();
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
        if (held.rail != null) ..._rail(held),
        _floating(held),
        _trashBox(held),
      ],
    );
  }

  /// The day grid (D528, D655): the cards of the page fade out, the day name
  /// in the title row dims (D535), and the grid slides up under the held day.
  List<Widget> _rail(_Held held) {
    final rail = held.rail!;
    final bg = Pal.of(context).bg;
    final cards = Rect.fromLTRB(held.area.left, held.area.top + _titleBand, held.area.right, held.area.bottom);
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
          day: held.list.railView!,
        ),
      ),
    ];
  }

  Widget _floating(_Held held) {
    final p = Pal.of(context);
    final rail = held.rail;
    return ListenableBuilder(
      listenable: Listenable.merge([_rise, _settle, _finger, _order]),
      child: KeyedSubtree(
        key: _viewKey,
        child: SizedBox(
          width: held.size.width,
          height: held.vertical ? null : held.size.height,
          // A held day's DAY n follows the spot (D536).
          child: rail == null
              ? Builder(builder: (context) => held.list.view!(context, held.from))
              : ListenableBuilder(listenable: rail, builder: (context, _) => held.list.railView!(context, held.from, rail.spot)),
        ),
      ),
      builder: (context, view) {
        final t = _rise.value;
        final from = held.settleFrom;
        final Offset at;
        // A dropped day: into the spot, flat, then down with the rail.
        final flat = from == null ? 0.0 : _settle.value;
        if (from != null && rail != null) {
          at = Offset.lerp(from, held.rest, flat)! + Offset(0, (1 - t) * rail.rect.height) - _origin;
        } else {
          at = Offset.lerp(held.rest, held.held, t)! - _origin;
        }
        final scale = 1 + (_cardScale - 1) * (from == null ? t : 1 - flat);
        return Positioned(
          left: at.dx,
          top: at.dy,
          child: Transform.rotate(
            key: const ValueKey('lift-float'),
            angle: held.tilt * (from == null ? t : 1 - flat),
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
