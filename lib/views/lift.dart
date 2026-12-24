// The one lift-and-drag engine of the Home (D477, D478, D486): exercise
// cards go up and down, and so do the plan days, from the day name. A long press lifts a view of the
// item into the overlay; the rest of the screen takes no taps until it is let
// go. The engine only reports what happened: the caller writes the new order.
//
// How to use it:
//  * [LiftLayer] goes once above the list, the day title and the trash place,
//    inside the Scaffold.
//  * [LiftHandle] goes on what is long pressed (a card title).
//  * [LiftSlot] goes around each card of the list, with its spacing inside.
//    Give it the card's key. Every card of the list must be built.
//  * [LiftTrash] marks where the trash shows while something is held.
//  * Two lists: the cards ([LiftKind.cards]) and the plan days
//    ([LiftKind.days]). The day list has an [LiftList.outside] handle (the day
//    name is not in the list) and its rows exist only while it is held.

import 'dart:async';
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

/// How hard the edge scroll pulls with the finger at [at] in [start]..[end]:
/// -1 (back) to 1 (on), 0 away from the edges. Past [end] it pulls on; before
/// [start] only with [pastStart].
double edgePull(double at, double start, double end, {required double zone, bool pastStart = false}) {
  if (at > end - zone) return min(1.0, (at - (end - zone)) / zone);
  if (at < start + zone && (pastStart || at >= start)) return -min(1.0, (start + zone - at) / zone);
  return 0;
}

/// The edge scroll of the card list: the zone at each edge where the held
/// finger scrolls, and the speed at its outer end.
const double edgeZone = 56, edgeSpeed = 840;

// ---------- the interface ----------

/// The two lists that can be lifted.
enum LiftKind { cards, days }

/// What can be lifted in one direction, and who hears of it. All indexes are
/// places in the order at the time of the lift.
class LiftList {
  const LiftList({
    required this.count,
    this.view,
    this.inset = EdgeInsets.zero,
    this.cutAt,
    this.canTrash,
    this.onLifted,
    this.onMoved,
    this.onDropped,
    this.onTrash,
    this.onCancelled,
    this.outside = false,
    this.immediate = false,
  });

  final int count;

  /// The handle is not in the list and the list's rows do not exist until
  /// [onLifted]: the engine measures them in the next frame. The place changes
  /// only while the finger is inside the list's area (the day list).
  final bool outside;

  /// No hold: a drag on a handle lifts it at once (the REORDER DAYS screen,
  /// owner, 16 Dec 2026). False: a hold of 400 ms first.
  final bool immediate;

  /// What floats under the finger for card i: its collapsed form, as wide as
  /// the slot less [inset]. Use no GlobalKey inside (cards only).
  final Widget Function(BuildContext context, int index)? view;

  /// The spacing a [LiftSlot] holds around its card (cards only).
  final EdgeInsets inset;

  /// The most the held view shows of its full height: the rest is cut, and
  /// the last [_fadeLength] of what shows fade out (D518, D520). Null: whole.
  final double Function(double full)? cutAt;

  /// False: no trash for that item (D486). Null: every item.
  final bool Function(int index)? canTrash;

  /// The long press took item `index`.
  final ValueChanged<int>? onLifted;

  /// The held item now stands over place `index`.
  final ValueChanged<int>? onMoved;

  /// Let go: the item goes from place `from` to place `to` (they may be equal).
  final void Function(int from, int to)? onDropped;

  /// Let go on the trash. A returned Future keeps the item hidden in its slot
  /// until it completes: false = kept, the item settles back at its old place
  /// ([onDropped] from = to follows); null or true = gone (owner, 20 Dec 2026).
  final FutureOr<bool?> Function(int index)? onTrash;

  /// The lift ended with no drop (the back button, the system took the touch).
  final ValueChanged<int>? onCancelled;
}

class LiftLayer extends StatefulWidget {
  const LiftLayer({super.key, this.cards, this.days, required this.child});

  /// The vertical list of cards.
  final LiftList? cards;

  /// The plan days, lifted from the day name.
  final LiftList? days;

  final Widget child;

  @override
  State<LiftLayer> createState() => _LiftLayerState();
}

/// A long press on [child] lifts card [index]. A tap still works. With
/// [immediate] a drag lifts it at once, with no hold (the [LiftGrip]).
class LiftHandle extends StatelessWidget {
  const LiftHandle({super.key, required this.index, required this.child, this.kind = LiftKind.cards, this.immediate = false});

  final int index;
  final Widget child;
  final LiftKind kind;
  final bool immediate;

  @override
  Widget build(BuildContext context) {
    final layer = _LiftScope.of(context);
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: layer == null
          ? null
          : (e) {
              // A grip inside a title: the lift starts from the title, as a hold does.
              var handle = context;
              if (immediate) {
                context.visitAncestorElements((el) {
                  if (el.widget is! LiftHandle) return true;
                  handle = el;
                  return false;
                });
              }
              layer._press(e, kind, index, handle, immediate: immediate);
            },
      child: child,
    );
  }
}

/// The grip: six dots that show that a card or a day can be moved (owner,
/// 24 Dec 2026). A drag on it lifts item [index] at once; a hold on it or on
/// the title around it lifts as before. It is not a button, and a screen reader has the Move actions of the title.
class LiftGrip extends StatelessWidget {
  const LiftGrip({super.key, required this.index, this.kind = LiftKind.cards, this.height = 44});

  final int index;
  final LiftKind kind;
  final double height;

  static const width = 36.0;

  @override
  Widget build(BuildContext context) => LiftHandle(
        index: index,
        kind: kind,
        immediate: true,
        child: SizedBox(
          width: width,
          height: height,
          child: Center(child: PxIcon('grip', size: 20, color: Pal.of(context).inkSoft)),
        ),
      );
}

/// The place of card [index] in the list. It closes up to the lifted card's
/// size, and slides aside to make room.
class LiftSlot extends StatefulWidget {
  const LiftSlot({super.key, required this.index, required this.child, this.kind = LiftKind.cards});

  final int index;
  final Widget child;
  final LiftKind kind;

  @override
  State<LiftSlot> createState() => _LiftSlotState();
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

const _holdTime = Duration(milliseconds: 400);
const _liftTime = Duration(milliseconds: 150);

/// How much of the bottom of a cut held view fades out (D518).
const _fadeLength = 56.0;
const _slideTime = Duration(milliseconds: 180);

Rect? _rectOf(BuildContext context) {
  final box = context.findRenderObject();
  return box is RenderBox && box.hasSize ? box.localToGlobal(Offset.zero) & box.size : null;
}

/// The one thing held. All places are in global coordinates.
class _Held {
  _Held({required this.kind, required this.list, required this.from, required this.finger, required this.grab, required this.rest, required this.size, this.measured = true})
      : to = from,
        start = finger,
        count = list.count;

  final LiftKind kind;
  LiftList list;
  final int from, count;

  /// False for an outside list until its rows are measured (the next frame).
  bool measured;

  /// Where the settled view ends, left to right, when it is not [rest]'s.
  double? settleX;
  int to;
  Offset finger;

  /// Where the finger lifted the item, and the edges that may scroll: an edge
  /// the finger was pressed in waits until the finger moves toward it.
  final Offset start;
  bool backArmed = false, onArmed = false;

  /// From the finger back to the top left of the held view.
  Offset grab;

  /// Where the view comes from and, after the release, where it goes.
  Offset rest;

  /// The size of the held view. A card's is measured after its first frame.
  Size size;
  bool overTrash = false, dropping = false;

  /// Dropped on the trash and waiting for the answer: not shown, slot kept.
  bool parked = false;

  // Cards: the list without the held one, in scroll content coordinates.
  List<double> tops = const [], heights = const [];

  /// The full height of the held card's slot, which it keeps during the hold
  /// (D519), and the screen top it had at the lift.
  double gap = 0, slotTop = 0;
  ScrollPosition? scroll;
  BuildContext? scrollArea;

  double get pixels => scroll?.pixels ?? 0;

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
  _LiftTrashState? _trash;

  /// 0: the view lies in the list; 1: it is lifted.
  late final AnimationController _rise;
  late final Ticker _scroller;
  Duration _lastTick = Duration.zero;

  MultiDragGestureRecognizer? _recognizer;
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
    final list = _listOf(held.kind);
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
    _gripRecognizer?.dispose();
    _scroller.dispose();
    _rise.dispose();
    _order.dispose();
    _finger.dispose();
    super.dispose();
  }

  /// A hold may drift: Android's touch slop is about 8 dp, and a thumb that
  /// holds for 400 ms moves more than that. Where nothing else claims the
  /// touch (the day name) a drift past the slop ended the hold and nothing
  /// happened (owner, build 2031). The hold takes Flutter's own 18 dp.
  static DeviceGestureSettings _holdSettings(DeviceGestureSettings? phone) =>
      DeviceGestureSettings(touchSlop: max(phone?.touchSlop ?? 0, kTouchSlop));

  LiftList? _listOf(LiftKind kind) => kind == LiftKind.cards ? widget.cards : widget.days;

  /// The slop of a grip: a drag on it must win over the list's scroll, which
  /// takes a touch after the phone's slop (about 8 dp).
  static const _gripSettings = DeviceGestureSettings(touchSlop: 1.5);

  /// A grip sits inside a title, and both hear the same touch: the grip's
  /// recognizer takes a drag at once, the title's takes a hold that stays
  /// still. The first to win lifts ([_lift] takes one).
  MultiDragGestureRecognizer? _gripRecognizer;

  void _press(PointerDownEvent event, LiftKind kind, int index, BuildContext handle, {bool immediate = false}) {
    if (_held != null) return;
    final settings = _holdSettings(MediaQuery.maybeGestureSettingsOf(context));
    Drag? start(Offset at) => _lift(kind, index, handle, event.pointer, at);
    if (immediate) {
      _gripRecognizer?.dispose();
      _gripRecognizer = ImmediateMultiDragGestureRecognizer(debugOwner: this)
        ..gestureSettings = _gripSettings
        ..onStart = start
        ..addPointer(event);
      return;
    }
    _recognizer?.dispose();
    if (_listOf(kind)?.immediate ?? false) {
      _recognizer = ImmediateMultiDragGestureRecognizer(debugOwner: this)
        ..gestureSettings = settings
        ..onStart = start;
    } else {
      _recognizer = DelayedMultiDragGestureRecognizer(delay: _holdTime, debugOwner: this)
        ..gestureSettings = settings
        ..onStart = start;
    }
    _recognizer!.addPointer(event);
  }

  Drag? _lift(LiftKind kind, int index, BuildContext handle, int pointer, Offset at) {
    final list = _listOf(kind);
    if (_held != null || list == null || index >= list.count) return null;
    final held = list.outside ? _liftOutside(kind, list, index, handle, at) : _liftCard(kind, list, index, handle, at);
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
    WidgetsBinding.instance.addPostFrameCallback((_) => held.measured ? _measure(held) : _measureOutside(held));
    list.onLifted?.call(index);
    return _LiftDrag(this, held);
  }

  /// The slots of [kind] that scroll with [own], in order.
  List<_LiftSlotState> _slotsOf(LiftKind kind, ScrollableState? own) => [
        for (final s in _slots)
          if (s.widget.kind == kind && Scrollable.maybeOf(s.context, axis: Axis.vertical) == own) s,
      ]..sort((a, b) => a.widget.index.compareTo(b.widget.index));

  /// An outside list (the days): the view comes from the handle's rect; the
  /// rows are built after [LiftList.onLifted] and measured in the next frame.
  _Held? _liftOutside(LiftKind kind, LiftList list, int from, BuildContext handle, Offset at) {
    final name = handle.mounted ? _rectOf(handle) : null;
    if (name == null) return null;
    return _Held(
      kind: kind,
      list: list,
      from: from,
      finger: at,
      grab: Offset(min(max(at.dx - name.left, 0), name.width), min(max(at.dy - name.top, 0), 28)),
      rest: name.topLeft,
      size: name.size,
      measured: false,
    );
  }

  void _measureOutside(_Held held) {
    if (!mounted || _held != held || held.measured) return;
    final any = _slots.where((s) => s.widget.kind == held.kind).firstOrNull;
    if (any == null) return _cancel();
    final own = Scrollable.maybeOf(any.context, axis: Axis.vertical);
    final slots = _slotsOf(held.kind, own);
    final rects = [for (final s in slots) _rectOf(s.context)];
    final i = slots.indexWhere((s) => s.widget.index == held.from);
    if (i < 0 || rects.contains(null)) return _cancel();
    final row = held.list.inset.deflateRect(rects[i]!);
    held
      ..scroll = own?.position
      ..scrollArea = own?.context
      ..gap = rects[i]!.height
      ..slotTop = rects[i]!.top
      ..size = row.size
      ..settleX = row.left
      ..grab = Offset(min(max(held.start.dx - row.left, 0), row.width), min(max(held.start.dy - held.rest.dy, 0), 28));
    _fillRects(held, rects, i);
    held.measured = true;
    _retarget(held);
    _order.fire();
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure(held));
  }

  void _fillRects(_Held held, List<Rect?> rects, int i) {
    final gone = rects[i]!.height;
    held.tops = [for (var k = 0; k < rects.length; k++) if (k != i) rects[k]!.top + held.pixels - (k > i ? gone : 0)];
    held.heights = [for (var k = 0; k < rects.length; k++) if (k != i) rects[k]!.height];
  }

  _Held? _liftCard(LiftKind kind, LiftList list, int from, BuildContext handle, Offset at) {
    // Another page of the pager may hold slots too: only those that scroll
    // with the pressed card count.
    if (!handle.mounted) return null;
    final own = Scrollable.maybeOf(handle, axis: Axis.vertical);
    final slots = _slotsOf(kind, own);
    final rects = [for (final s in slots) _rectOf(s.context)];
    final i = slots.indexWhere((s) => s.widget.index == from);
    if (i < 0 || rects.contains(null)) return null;
    final card = list.inset.deflateRect(rects[i]!);
    final held = _Held(
      kind: kind,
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
    _fillRects(held, rects, i);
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

  /// A card's place (D519): its top, as a slot top in the content, is its
  /// slot's top at the lift moved with the finger.
  void _retarget(_Held held) {
    if (!held.measured) return;
    // The day list: the place changes only while the finger is inside the list.
    if (held.list.outside) {
      final area = held.scrollArea;
      final box = area == null || !area.mounted ? null : _rectOf(area);
      if (box == null || !box.contains(held.finger)) return;
    }
    final middles = [for (var i = 0; i < held.tops.length; i++) held.tops[i] + held.heights[i] / 2];
    // The day view starts at the name, above the list: its place comes from
    // where the view's top is, not from how far the finger went.
    final top = held.list.outside ? held.held.dy + held.pixels : held.slotTop + held.finger.dy - held.start.dy + held.pixels;
    final to = liftTarget(middles, top);
    if (to == held.to) return;
    held.to = to;
    _order.fire();
    held.list.onMoved?.call(to);
  }

  /// The edge scroll of the card list.
  double _pull(_Held held) {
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
    final at = held!.scroll!;
    final next = (at.pixels + pull * edgeSpeed * seconds).clamp(at.minScrollExtent, at.maxScrollExtent);
    if (next == at.pixels) return;
    at.jumpTo(next);
    if (!held.overTrash) _retarget(held);
  }

  Future<void> _drop() async {
    final held = _held!..dropping = true;
    _scroller.stop();
    HapticFeedback.lightImpact();
    if (held.overTrash) {
      final ask = held.list.onTrash?.call(held.from);
      if (ask is! Future<bool?>) return _finish();
      setState(() => held
        ..parked = true
        ..to = held.from);
      _order.fire();
      _finger.fire();
      final kept = await ask == false;
      if (!mounted || _held != held) return;
      if (!kept) return _finish();
      setState(() => held.parked = false);
      await _settle(held);
      return;
    }
    if (!held.measured) {
      // Let go before the rows were measured: nothing moved.
      _finish();
      held.list.onCancelled?.call(held.from);
      return;
    }
    await _settle(held);
  }

  /// The item settles into place `held.to`, then the list hears of the drop.
  Future<void> _settle(_Held held) async {
    if (!_still) {
      // The card settles into its new place.
      final top = held.to < held.tops.length
          ? held.tops[held.to]
          : held.tops.isEmpty
              ? held.rest.dy - held.list.inset.top + held.pixels
              : held.tops.last + held.heights.last;
      held.rest = Offset(held.settleX ?? held.rest.dx, top - held.pixels + held.list.inset.top);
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
    if (held.parked) {
      // Waiting for the answer: the item is gone from the screen, the layer
      // still stops every other touch.
      return const Stack(children: [Positioned.fill(child: AbsorbPointer(child: SizedBox.expand()))]);
    }
    return Stack(
      children: [
        // Every other tap and swipe stops here.
        const Positioned.fill(child: AbsorbPointer(child: SizedBox.expand())),
        _floating(held),
        _trashBox(held),
      ],
    );
  }

  Widget _floating(_Held held) {
    final p = Pal.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([_rise, _finger, _order]),
      child: KeyedSubtree(
        key: _viewKey,
        child: SizedBox(
          width: held.size.width,
          child: Builder(builder: (context) => held.list.view!(context, held.from)),
        ),
      ),
      builder: (context, view) {
        final t = _rise.value;
        final at = Offset.lerp(held.rest, held.held, t)! - _origin;
        final scale = 1 + (_cardScale - 1) * t;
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
                  color: p.panel2,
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
    final cut = min(full, held.list.cutAt?.call(full) ?? full);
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
        final held = layer._held;
        final mine = held != null && held.measured && held.kind == widget.kind && widget.index == held.from;
        final shift = held == null || !held.measured || held.kind != widget.kind || mine ? 0.0 : (liftPlace(widget.index, held.from, held.to) - widget.index) * held.gap;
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
