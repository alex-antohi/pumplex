// The swipe row (swipe-log ticket 01, D506-D517): it wraps a set row and owns
// its sideways drag. The row follows the finger and a colour and a word show
// under it. Only the lift of the finger past half the row width acts (D513):
// speed never acts. A light tick marks the crossing of half. A side with no
// action does not move; a side that cannot act resists (D514). A step button
// that repeated during this pointer latches the row until the finger lifts.
// The nudge slides only the look right and back once (D512, D517).
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

import '../pumplex.dart';
import 'number_inputs.dart';

class SwipeRow extends StatefulWidget {
  const SwipeRow({
    required super.key,
    this.onRight,
    this.canRight,
    this.rightColor,
    this.rightLabel,
    this.onLeft,
    this.leftColor,
    this.leftLabel,
    this.rightAction,
    this.leftAction,
    this.nudge = false,
    this.onNudged,
    required this.child,
  });

  /// The key of the row of set [index] of exercise [id]: a drag or a nudge
  /// never passes to the next set.
  static Key keyOf(String id, int index) => ValueKey('swipe-row-$id-$index');

  /// False: no row nudges. Tests switch it off (flutter_test_config.dart);
  /// a test that needs the nudge switches it on.
  @visibleForTesting
  static bool nudges = true;

  /// How far a side that cannot act moves, in dp (D514).
  static const resist = 16.0;

  /// The action of a swipe to the right; null: the row does not move right.
  final VoidCallback? onRight;

  /// False: the right swipe resists (D514). Null: it can always act.
  final bool Function()? canRight;
  final Color? rightColor;

  /// The word under the row on a right swipe; null: only the colour.
  final String? rightLabel;

  /// The action of a swipe to the left; null: the row does not move left.
  final VoidCallback? onLeft;
  final Color? leftColor;
  final String? leftLabel;

  /// The screen-reader actions of the swipes (D516): they do what a swipe to
  /// that side does. Null: no action.
  final String? rightAction, leftAction;

  /// Slide the look right and back once, when the row first shows.
  final bool nudge;

  /// Called when the nudge starts: the caller remembers that this set nudged.
  final VoidCallback? onNudged;
  final Widget child;

  @override
  State<SwipeRow> createState() => _SwipeRowState();
}

/// The nudge: a wait, out, back.
const _nudgeWait = 400, _nudgeOut = 350, _nudgeBack = 350, _nudgeDx = 24.0;
const _springBack = Duration(milliseconds: 180);

class _SwipeRowState extends State<SwipeRow> with TickerProviderStateMixin {
  /// The drag offset (dx), animated back on a release that does not act.
  late final AnimationController _back = AnimationController(vsync: this, duration: _springBack, lowerBound: -1e4, upperBound: 1e4)
    ..addListener(() => setState(() => _dx = _back.value));
  late final AnimationController _nudge = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: _nudgeWait + _nudgeOut + _nudgeBack),
  )..addListener(() => setState(() {}));
  bool _nudged = false;

  double _dx = 0;

  /// The finger is down, and a step button repeated while it was.
  bool _down = false, _latched = false;

  /// The drag went past half the row width.
  bool _past = false;

  /// The drag started on a side that cannot act (D514).
  bool _resisting = false;

  @override
  void initState() {
    super.initState();
    StepButton.held.addListener(_held);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _startNudge();
  }

  @override
  void didUpdateWidget(SwipeRow old) {
    super.didUpdateWidget(old);
    _startNudge();
  }

  void _startNudge() {
    if (_nudged || !widget.nudge || !SwipeRow.nudges || widget.onRight == null) return;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return;
    _nudged = true;
    _nudge.forward(from: 0);
    widget.onNudged?.call();
  }

  double get _nudgeOffset {
    if (!_nudge.isAnimating) return 0;
    final ms = _nudge.value * (_nudgeWait + _nudgeOut + _nudgeBack);
    if (ms <= _nudgeWait) return 0;
    if (ms <= _nudgeWait + _nudgeOut) return _nudgeDx * Curves.easeOut.transform((ms - _nudgeWait) / _nudgeOut);
    return _nudgeDx * (1 - Curves.easeIn.transform(((ms - _nudgeWait - _nudgeOut) / _nudgeBack).clamp(0, 1)));
  }

  void _held() {
    if (_down && StepButton.held.value) _latched = true;
  }

  /// False while the row is out of the tree: a drag cancelled then (a held
  /// step button closes an edited set) acts on nothing and reads no size.
  bool _active = true;

  @override
  void deactivate() {
    _active = false;
    super.deactivate();
  }

  @override
  void activate() {
    super.activate();
    _active = true;
  }

  @override
  void dispose() {
    StepButton.held.removeListener(_held);
    _back.dispose();
    _nudge.dispose();
    super.dispose();
  }

  double get _width => context.size?.width ?? 1;

  bool get _canRight => widget.canRight?.call() ?? true;

  void _onStart(DragStartDetails d) {
    _back.stop();
    _past = false;
    _resisting = false;
  }

  void _onUpdate(DragUpdateDetails d) {
    if (_latched) return;
    var dx = _dx + d.delta.dx;
    if (widget.onRight == null) dx = dx.clamp(double.negativeInfinity, 0);
    if (widget.onLeft == null) dx = dx.clamp(0, double.infinity);
    _resisting = dx > 0 && !_canRight;
    // Pulled further than [resist]: it stays there.
    if (_resisting) dx = dx.clamp(0, SwipeRow.resist);
    final past = !_resisting && dx.abs() >= _width / 2;
    if (past != _past) HapticFeedback.lightImpact();
    _past = past;
    setState(() => _dx = dx);
  }

  void _onEnd() {
    if (!_active) {
      _dx = 0;
      _past = _resisting = false;
      return;
    }
    final dx = _dx;
    final act = !_latched && !_resisting && dx.abs() >= _width / 2;
    if (_resisting && !_latched) HapticFeedback.heavyImpact();
    _past = false;
    _resisting = false;
    if (act) {
      setState(() => _dx = 0);
      (dx > 0 ? widget.onRight : widget.onLeft)?.call();
      return;
    }
    if (dx == 0) return;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      setState(() => _dx = 0);
    } else {
      _back.value = dx;
      _back.animateTo(0, curve: Curves.easeOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    final moves = widget.onRight != null || widget.onLeft != null;
    final dx = _dx + _nudgeOffset;
    final right = dx > 0 && !_resisting;
    final left = dx < 0;
    final color = right ? widget.rightColor : (left ? widget.leftColor : null);
    final label = right ? widget.rightLabel : (left ? widget.leftLabel : null);
    final ink = Theme.of(context).extension<Pal>()?.on ?? kNight;
    Widget row = Transform.translate(
      offset: Offset(dx, 0),
      // Taps hit where the row stands, not where it looks to be (D517).
      transformHitTests: false,
      child: widget.child,
    );
    // One tree in every state: the row keeps its own state while it moves.
    row = Stack(children: [
      Positioned.fill(
        child: ColoredBox(
          color: color ?? Colors.transparent,
          child: label == null
              ? null
              : Align(
                  alignment: right ? Alignment.centerLeft : Alignment.centerRight,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: FittedBox(fit: BoxFit.scaleDown, child: Text(label, maxLines: 1, style: display(18, ink))),
                  ),
                ),
        ),
      ),
      row,
    ]);
    row = ClipRect(child: row);
    if (!moves) return row;
    // One node for the row, with its swipes as actions (D516). Its buttons
    // stay their own nodes inside it.
    final onRight = widget.onRight, onLeft = widget.onLeft;
    final rightSay = widget.rightAction, leftSay = widget.leftAction;
    row = Listener(
      onPointerDown: (_) {
        _down = true;
        _latched = false;
        if (_nudge.isAnimating) _nudge.stop();
        _nudge.value = 0;
      },
      onPointerUp: (_) => _down = false,
      onPointerCancel: (_) => _down = false,
      child: RawGestureDetector(
        // The swipes are the custom actions below, not scroll actions.
        excludeFromSemantics: true,
        gestures: {
          HorizontalDragGestureRecognizer: GestureRecognizerFactoryWithHandlers<HorizontalDragGestureRecognizer>(
            () => HorizontalDragGestureRecognizer(debugOwner: this),
            (r) => r
              // The phone's touch slop, as the day pages use it: Android's
              // (about 8 dp) is below Flutter's 18 dp. Without it the day
              // pages took a swipe on the row before the row did.
              ..gestureSettings = MediaQuery.maybeGestureSettingsOf(context)
              ..dragStartBehavior = DragStartBehavior.down
              ..onStart = _onStart
              ..onUpdate = _onUpdate
              ..onEnd = ((_) => _onEnd())
              ..onCancel = _onEnd,
          ),
        },
        child: row,
      ),
    );
    row = Semantics(
      container: true,
      customSemanticsActions: {
        if (onRight != null && rightSay != null && _canRight) CustomSemanticsAction(label: rightSay): onRight,
        if (onLeft != null && leftSay != null) CustomSemanticsAction(label: leftSay): onLeft,
      },
      child: row,
    );
    return row;
  }
}
