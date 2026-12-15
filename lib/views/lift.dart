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

/// The place in a row of [count] pages, one each [step] from [pad] on, for a
/// finger at [x] of the row.
int rowTarget(double x, {required double pad, required double step, required int count}) =>
    ((x - pad) / step).floor().clamp(0, count - 1);

/// How hard the edge scroll pulls with the finger at [at] in [start]..[end]:
/// -1 (back) to 1 (on), 0 away from the edges. Past [end] it pulls on; before
/// [start] only with [pastStart].
double edgePull(double at, double start, double end, {required double zone, bool pastStart = false}) {
  if (at > end - zone) return min(1.0, (at - (end - zone)) / zone);
  if (at < start + zone && (pastStart || at >= start)) return -min(1.0, (start + zone - at) / zone);
  return 0;
}

// ---------- the interface ----------

/// What can be lifted in one direction, and who hears of it. All indexes are
/// places in the order at the time of the lift.
class LiftList {
  const LiftList({
    required this.count,
    required this.view,
    this.inset = EdgeInsets.zero,
    this.stripHeight,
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

  /// Days: the held page shrinks to a strip this high, its top (D499). Cards
  /// shrink themselves, with [LiftProgress] (D498).
  final double? stripHeight;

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

/// How far the held view is lifted: 0 as it lies in the list, 1 lifted. A
/// held view reads it to shrink to its strip and to grow back (D498, D499).
/// Null outside a lift.
class LiftProgress extends InheritedNotifier<Animation<double>> {
  const LiftProgress({super.key, required Animation<double> super.notifier, required super.child});

  static double? of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<LiftProgress>()?.notifier?.value;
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

const _cardScale = 1.03, _dayScale = 0.85, _rowScale = 0.6, _rowGap = 10.0;
const _tilt = 3 * pi / 180;
const _armSlop = 12.0;
const _holdTime = Duration(milliseconds: 400);
const _liftTime = Duration(milliseconds: 150);
const _slideTime = Duration(milliseconds: 180);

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
  bool measured = false, overTrash = false, dropping = false;

  // Cards: the list without the held one, in scroll content coordinates.
  List<double> tops = const [], heights = const [];
  ScrollPosition? scroll;
  BuildContext? scrollArea;

  // Days: the viewport and how far the row is scrolled.
  Rect area = Rect.zero;
  double rowOffset = 0;

  bool get vertical => axis == Axis.vertical;
  double get pixels => scroll?.pixels ?? 0;
  double get extent => size.height + list.inset.vertical;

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

class _LiftLayerState extends State<LiftLayer> with TickerProviderStateMixin {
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
    final held = axis == Axis.vertical ? _liftCard(list, index, handle, at) : _liftDay(list, index, at);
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
      ..scrollArea = own?.context;
    final gone = rects[i]!.height;
    held.tops = [for (var k = 0; k < rects.length; k++) if (k != i) rects[k]!.top + held.pixels - (k > i ? gone : 0)];
    held.heights = [for (var k = 0; k < rects.length; k++) if (k != i) rects[k]!.height];
    return held;
  }

  _Held? _liftDay(LiftList list, int from, Offset at) {
    final viewport = _viewport;
    final area = viewport == null ? null : _rectOf(viewport.context);
    if (area == null) return null;
    final held = _Held(
      axis: Axis.horizontal,
      list: list,
      from: from,
      finger: at,
      // Sideways the page keeps the grip, so nothing moves under a still
      // finger; it comes up so that the finger holds it near its top.
      grab: Offset(at.dx - area.left, 70),
      rest: area.topLeft,
      size: area.size,
    )
      ..area = area
      ..measured = true;
    held.rowOffset = from * held.step;
    return held;
  }

  void _measure(_Held held) {
    final box = _viewKey.currentContext?.findRenderObject() as RenderBox?;
    if (!mounted || _held != held || box == null) return;
    held
      ..size = box.size
      ..measured = true;
    _order.fire();
  }

  void _move(Offset at) {
    final held = _held!;
    held.finger = at;
    final over = _onTrash(held);
    held.overTrash = over;
    if (!over) _retarget(held);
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
      final middles = [for (var i = 0; i < held.tops.length; i++) held.tops[i] + held.heights[i] / 2];
      to = liftTarget(middles, held.held.dy + held.size.height / 2 + held.pixels);
    } else {
      final middle = held.held.dx + held.size.width / 2 - held.area.left;
      to = rowTarget(middle + held.rowOffset, pad: held.pad, step: held.step, count: held.count);
    }
    if (to == held.to) return;
    held.to = to;
    _order.fire();
    held.list.onMoved?.call(to);
  }

  double _pull(_Held held) {
    // The trash lies at the right edge: the row rests while the finger is on it.
    if (!held.vertical && held.overTrash) return 0;
    final scrollArea = held.scrollArea;
    final area = !held.vertical ? held.area : (scrollArea == null || !scrollArea.mounted ? null : _rectOf(scrollArea));
    if (area == null) return 0;
    final at = held.vertical ? held.finger.dy : held.finger.dx;
    final first = held.vertical ? held.start.dy : held.start.dx;
    final low = held.vertical ? area.top : area.left, high = held.vertical ? area.bottom : area.right;
    final zone = held.vertical ? 56.0 : 50.0;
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
      final next = (held.rowOffset + pull * 600 * seconds).clamp(0.0, (held.count - 1) * held.step);
      if (next == held.rowOffset) return;
      held.rowOffset = next;
      _order.fire();
    }
    if (!held.overTrash) _retarget(held);
  }

  Future<void> _drop() async {
    final held = _held!..dropping = true;
    _scroller.stop();
    HapticFeedback.lightImpact();
    if (held.overTrash) {
      _finish();
      held.list.onTrash?.call(held.from);
      return;
    }
    if (!_still) {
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
        if (!held.vertical) _row(held),
        _floating(held),
        _trashBox(held),
      ],
    );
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
                    for (var i = 0; i < held.count; i++)
                      AnimatedPositioned(
                        key: ValueKey('lift-page-$i'),
                        duration: _still ? Duration.zero : _slideTime,
                        left: held.pad + liftPlace(i, held.from, held.to) * held.step,
                        top: held.area.height * (1 - _rowScale) / 2,
                        width: held.pageWidth,
                        height: held.area.height * _rowScale,
                        // The held day leaves a faint page where it would land.
                        child: Opacity(
                          opacity: i == held.from ? 0.35 : 1,
                          child: DecoratedBox(
                            position: DecorationPosition.foreground,
                            decoration: BoxDecoration(border: Border.all(color: Pal.of(context).violet, width: 2)),
                            child: pages[i],
                          ),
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
          builder: (context) {
            final view = SizedBox(
              width: held.size.width,
              height: held.vertical ? null : held.size.height,
              child: held.list.view(context, held.from),
            );
            final strip = held.list.stripHeight;
            if (held.vertical || strip == null) return LiftProgress(notifier: _rise, child: view);
            // A day shrinks to its top strip (D499).
            return LiftProgress(
              notifier: _rise,
              child: AnimatedBuilder(
                animation: _rise,
                child: view,
                builder: (context, child) => SizedBox(
                  key: const ValueKey('lifted-strip'),
                  width: held.size.width,
                  height: held.size.height + (strip - held.size.height) * _rise.value,
                  child: ClipRect(child: OverflowBox(alignment: Alignment.topCenter, minHeight: held.size.height, maxHeight: held.size.height, child: child)),
                ),
              ),
            );
          },
        ),
      ),
      builder: (context, view) {
        final t = _rise.value;
        final at = Offset.lerp(held.rest, held.held, t)! - _origin;
        final scale = held.restScale + ((held.vertical ? _cardScale : _dayScale) - held.restScale) * t;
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
                child: view,
              ),
            ),
          ),
        );
      },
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
        final shift = held == null || mine ? 0.0 : (liftPlace(widget.index, held.from, held.to) - widget.index) * held.extent;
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
              if (mine)
                TweenAnimationBuilder<double>(
                  tween: Tween(end: held.measured ? held.extent : held.size.height + held.list.inset.vertical),
                  duration: slide,
                  builder: (_, height, _) => SizedBox(height: height),
                ),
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
