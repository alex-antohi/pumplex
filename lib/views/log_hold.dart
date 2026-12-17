// LOG SET as a press and hold (owner, 17 Dec 2026): while the finger stays
// down, fire fills the button for [logHoldTime]; when that ends the set is
// logged at once (the finger need not lift). A release before that drains the
// fire and logs nothing; a short tap only shakes the button.
//
// The press is a raw [Listener]: it never joins the gesture arena, so a
// scroll that starts on the button is never blocked. A finger that moves more
// than [logHoldSlop] dp (a scroll) cancels the hold. A screen reader gets a
// plain button (a double tap logs), and so does a phone with animations off.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../i18n.dart';
import '../pumplex.dart';
import 'set_log.dart' show ActionButton, actionWidth;

/// How long the finger stays down before the set is logged.
const logHoldTime = Duration(seconds: 2);

/// The fire keeps burning this long after the commit, as a reward.
const _afterglow = Duration(milliseconds: 800);

/// A finger that moves further than this (dp) is a scroll: no hold.
const logHoldSlop = 12.0;

/// The drain when a hold is let go early.
const _drain = Duration(milliseconds: 350);

/// The pixel of the fire, in dp.
const _cell = 4.0;

/// LOG SET: [onLog] when the hold ends; null: the button is off.
class HoldLogButton extends StatefulWidget {
  const HoldLogButton({super.key, required this.onLog, this.height, this.width});

  final VoidCallback? onLog;
  final double? height;

  /// Null: the width of the open row's right column.
  final double? width;

  @override
  State<HoldLogButton> createState() => _HoldLogButtonState();
}

class _HoldLogButtonState extends State<HoldLogButton> with SingleTickerProviderStateMixin {
  // One controller for everything: 0..1 over the hold and the afterglow.
  static final _total = logHoldTime + _afterglow;
  static final _commitAt = logHoldTime.inMilliseconds / _total.inMilliseconds;

  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: _total)..addListener(_tick);
  }
  int? _pointer;
  Offset _from = Offset.zero;
  bool _committed = false;
  bool _draining = false;

  bool get _on => widget.onLog != null;

  void _tick() {
    if (_c.isAnimating && _c.status == AnimationStatus.forward && !_committed && _pointer != null && _c.value >= _commitAt) {
      _commit();
    } else if (_c.status == AnimationStatus.completed) {
      _c.value = 0; // the afterglow is over
      _committed = false;
    }
  }

  void _commit() {
    _committed = true;
    // The set has its own strong haptic (the hit of the workout).
    final log = widget.onLog;
    log?.call();
  }

  void _down(PointerDownEvent e) {
    // A new hold may start during the afterglow of the last one (quick sets).
    if (!_on || _pointer != null) return;
    _pointer = e.pointer;
    _from = e.position;
    _committed = false;
    _draining = false;
    HapticFeedback.lightImpact();
    _c.forward(from: 0);
  }

  void _move(PointerMoveEvent e) {
    if (e.pointer != _pointer || _committed) return;
    if ((e.position - _from).distance > logHoldSlop) _cancel();
  }

  void _up(PointerEvent e) {
    if (e.pointer != _pointer) return;
    _pointer = null;
    if (!_committed) _cancel();
  }

  /// The hold ends before the commit: the fire drains back.
  void _cancel() {
    _pointer = null;
    if (_committed || !mounted) return;
    _draining = true;
    _c.animateBack(0, duration: _drain * _c.value, curve: Curves.easeIn);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final label = t('log.logSet');
    final log = widget.onLog;
    final still = MediaQuery.disableAnimationsOf(context);
    Widget button(Widget? fire) => ActionButton(label: label, fill: p.lime, height: widget.height, width: widget.width ?? actionWidth, enabled: _on, behind: fire);
    if (still) {
      // No fire: a plain tap logs.
      return Semantics(
        button: true,
        enabled: _on,
        label: label,
        excludeSemantics: true,
        onTap: log,
        child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: log, child: button(null)),
      );
    }
    return Semantics(
      button: true,
      enabled: _on,
      label: label,
      excludeSemantics: true,
      onTap: log, // a double tap with a screen reader logs at once
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: _down,
        onPointerMove: _move,
        onPointerUp: _up,
        onPointerCancel: _up,
        child: AnimatedBuilder(
          animation: _c,
          // The shake of a hold let go: a little, and only while it drains.
          builder: (context, child) {
            final v = _c.value;
            final dx = _draining && _c.isAnimating ? math.sin(v * 60) * 2 * v : 0.0;
            return Transform.translate(offset: Offset(dx, 0), child: child);
          },
          child: button(RepaintBoundary(child: CustomPaint(painter: _FirePainter(_c, p), isComplex: true, willChange: true))),
        ),
      ),
    );
  }
}

/// Pixel fire: columns of [_cell] dp; each column's flame is a stack of three
/// bands (orange, pink, chalk) whose tops flicker. It repaints with the
/// controller, and allocates no list or paint per frame.
class _FirePainter extends CustomPainter {
  _FirePainter(this.c, Pal p)
      : _outer = Paint()..color = p.orange,
        _mid = Paint()..color = p.pink,
        _core = Paint()..color = Pal.chalkWhite,
        super(repaint: c);

  final AnimationController c;
  final Paint _outer, _mid, _core;

  static final _hold = logHoldTime.inMilliseconds / (logHoldTime + _afterglow).inMilliseconds;

  @override
  void paint(Canvas canvas, Size size) {
    final v = c.value;
    if (v <= 0) return;
    // Level 0..1 grows over the hold; during the afterglow it burns full, then
    // sinks.
    final level = v <= _hold ? v / _hold : 1 - (v - _hold) / (1 - _hold) * 0.6;
    final secs = v * (logHoldTime + _afterglow).inMilliseconds / 1000;
    final cols = (size.width / _cell).ceil(), rows = (size.height / _cell).ceil();
    for (var i = 0; i < cols; i++) {
      // A flicker of each column: two sines out of step.
      final f = 0.78 + 0.22 * math.sin(secs * 13 + i * 1.7) * math.cos(secs * 7 - i * 0.9);
      final h = ((level * 1.25 * f * rows).floor()).clamp(0, rows);
      if (h == 0) continue;
      final x = i * _cell, bottom = size.height;
      canvas.drawRect(Rect.fromLTWH(x, bottom - h * _cell, _cell, h * _cell), _outer);
      final m = (h * 0.7).floor();
      if (m > 0) canvas.drawRect(Rect.fromLTWH(x, bottom - m * _cell, _cell, m * _cell), _mid);
      final k = (h * 0.4).floor();
      if (k > 0) canvas.drawRect(Rect.fromLTWH(x, bottom - k * _cell, _cell, k * _cell), _core);
    }
  }

  @override
  bool shouldRepaint(_FirePainter old) => old.c != c;
}
