// The vertical reps slider (lifting buddy ticket 05, D236): it replaces the
// reps stepper (D196). A ruler of notches, 1 rep per notch (1 to 30), moves
// under a fixed marker: drag up for more reps, down for fewer; a tap over
// the marker adds one, under it takes one off. Each notch
// passed gives a selection click; on release the ruler snaps to the notch.
// A pink ghost mark shows last time's reps. A tap on the number opens the
// arcade keypad (D101), as on the weight.

import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../i18n.dart';
import '../pumplex.dart';

/// The ruler's range and the height of one notch: 14 dp, more than the
/// 12 dp a thumb needs (the mockup's 7 px was too small). The window shows
/// a few notches; the ruler scrolls under the marker.
const repsMin = 1, repsMax = 30;
const repsNotch = 14.0;

/// The slider's width in the strip (ticket 09): the number on top, the
/// ruler under it.
const repsSliderWidth = 52.0;

/// The number's height over the ruler.
const _valueHeight = 24.0;

class RepsSlider extends StatefulWidget {
  const RepsSlider({super.key, required this.value, this.ghost, required this.typed, required this.onChanged, required this.onType});

  /// The reps of the set the strip edits; null: not known yet.
  final int? value;

  /// Last time's reps for this set (the ghost mark); null: none.
  final int? ghost;

  /// The value was set by the lifter (full ink), else carried (muted).
  final bool typed;

  /// A new value, one call per notch passed.
  final ValueChanged<int> onChanged;

  /// A tap on the number: the keypad.
  final VoidCallback onType;

  @override
  State<RepsSlider> createState() => _RepsSliderState();
}

class _RepsSliderState extends State<RepsSlider> {
  /// While a drag runs: the ruler's place in notches (fractional), and the
  /// value it had at the start.
  double? _pos;
  int _from = 0;
  double _moved = 0;

  /// The value last sent: a new notch sends again.
  int? _sent;

  /// The value the ruler starts from: the set's, else last time's, else 8.
  int get _start => (widget.value ?? widget.ghost ?? 8).clamp(repsMin, repsMax);

  int _snap(double pos) => pos.round().clamp(repsMin, repsMax);

  void _begin(DragStartDetails _) => setState(() {
        _from = _start;
        _moved = 0;
        _pos = _from.toDouble();
        _sent = widget.value;
      });

  void _update(DragUpdateDetails d) {
    // Up (a negative dy) is more reps.
    _moved -= d.delta.dy / repsNotch;
    final pos = (_from + _moved).clamp(repsMin - 0.45, repsMax + 0.45).toDouble();
    final after = _snap(pos);
    setState(() => _pos = pos);
    if (after != _sent) {
      // One click per notch passed, also when a fast move skips one.
      final clicks = _sent == null ? 1 : (after - _sent!).abs();
      for (var i = 0; i < clicks; i++) {
        HapticFeedback.selectionClick();
      }
      _sent = after;
      widget.onChanged(after);
    }
  }

  void _end([DragEndDetails? _]) => setState(() => _pos = null); // snaps to the value

  void _step(int d) {
    final v = (_start + d).clamp(repsMin, repsMax);
    if (v == widget.value) return;
    HapticFeedback.selectionClick();
    widget.onChanged(v);
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final value = widget.value;
    final ink = widget.typed ? p.ink : p.inkSoft;
    // The ruler shows the drag's place, else the value (snapped).
    final pos = _pos ?? _start.toDouble();
    return Semantics(
      key: const ValueKey('log-reps'),
      slider: true,
      label: t('log.reps'),
      value: value == null ? '—' : '$value',
      increasedValue: '${(_start + 1).clamp(repsMin, repsMax)}',
      decreasedValue: '${(_start - 1).clamp(repsMin, repsMax)}',
      onIncrease: () => _step(1),
      onDecrease: () => _step(-1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The number: a tap opens the keypad (D101).
          SizedBox(
            height: _valueHeight,
            child: Pressable(
              shift: 2,
              haptic: false,
              key: const ValueKey('log-reps-value'),
              behavior: HitTestBehavior.opaque,
              onTap: widget.onType,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(_pos == null ? (value == null ? '—' : '$value') : '${_snap(pos)}', style: display(22, ink)),
                    const SizedBox(width: 2),
                    Text(t('log.reps'), style: mono(9, ink)),
                  ],
                ),
              ),
            ),
          ),
          // The ruler: the whole box takes the drag (a thumb needs room).
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) => GestureDetector(
                key: const ValueKey('log-reps-slider'),
                behavior: HitTestBehavior.opaque,
                dragStartBehavior: DragStartBehavior.down,
                onVerticalDragStart: _begin,
                onVerticalDragUpdate: _update,
                onVerticalDragEnd: _end,
                onVerticalDragCancel: _end,
                // A tap over the marker is one more rep, under it one fewer: a
                // drag needs 18 dp (the touch slop) before it moves at all.
                onTapUp: (d) => _step(d.localPosition.dy < box.maxHeight / 2 ? 1 : -1),
                child: CustomPaint(size: box.biggest, painter: _RulerPainter(pos: pos, ghost: widget.ghost, p: p)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The ruler: notches 1 to 30 at [repsNotch] apart, the one at [pos] under
/// the fixed sky marker in the middle; a long notch and its number every 5;
/// the pink ghost mark at [ghost].
class _RulerPainter extends CustomPainter {
  _RulerPainter({required this.pos, required this.ghost, required this.p});

  final double pos;
  final int? ghost;
  final Pal p;

  @override
  void paint(Canvas canvas, Size size) {
    final mid = size.height / 2;
    double y(num n) => mid - (n - pos) * repsNotch;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    // The rail.
    final rail = Rect.fromLTWH(6, 0, 12, size.height);
    canvas.drawRect(rail, Paint()..color = p.ink);
    final tick = Paint()..color = p.ink.withValues(alpha: 0.55);
    for (var n = repsMin; n <= repsMax; n++) {
      final yy = y(n);
      if (yy < -10 || yy > size.height + 10) continue;
      final long = n % 5 == 0 || n == repsMin;
      canvas.drawRect(Rect.fromLTWH(rail.right + 2, yy - 1, long ? 10 : 5, 2), tick);
      if (long) {
        final tp = TextPainter(text: TextSpan(text: '$n', style: mono(9, p.ink.withValues(alpha: 0.7)).copyWith(height: 1)), textDirection: TextDirection.ltr)..layout();
        tp.paint(canvas, Offset(rail.right + 14, yy - tp.height / 2));
      }
    }
    // The ghost mark: last time's reps, a pink dashed line and a pointer.
    final g = ghost;
    if (g != null) {
      final gy = y(g.clamp(repsMin, repsMax));
      final pink = Paint()..color = p.pink;
      for (var x = 2.0; x < size.width - 10; x += 7) {
        canvas.drawRect(Rect.fromLTWH(x, gy - 1.5, 4, 3), pink);
      }
      canvas.drawPath(
        ui.Path()
          ..moveTo(size.width - 2, gy - 6)
          ..lineTo(size.width - 9, gy)
          ..lineTo(size.width - 2, gy + 6)
          ..close(),
        pink,
      );
    }
    canvas.restore();
    // The marker: a sky block on the rail, fixed in the middle (drawn over the fades).
    final marker = Rect.fromCenter(center: Offset(rail.center.dx, mid), width: 24, height: 16);
    // Fades at the ends: the ruler goes on.
    final fade = Paint()
      ..shader = ui.Gradient.linear(Offset.zero, Offset(0, size.height), [p.panel, p.panel.withValues(alpha: 0), p.panel.withValues(alpha: 0), p.panel], [0, 0.18, 0.82, 1]);
    canvas.drawRect(Offset.zero & size, fade);
    canvas.drawRect(marker.shift(const Offset(2, 2)), Paint()..color = p.ink);
    canvas.drawRect(marker, Paint()..color = p.sky);
    canvas.drawRect(marker.deflate(1), Paint()
      ..color = p.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2);
  }

  @override
  bool shouldRepaint(_RulerPainter old) => old.pos != pos || old.ghost != ghost || old.p != p;
}
