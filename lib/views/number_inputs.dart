// The open row's number inputs (D463, home list H5): W1 for the weight, R1
// for the reps. The number is big, with "LAST n" under it; a tap on it asks
// for the keypad. The step buttons repeat while held. No drag of their own,
// so a drag that starts on them scrolls the list.

import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../pumplex.dart';

/// The weight grid of the buttons and the keypad (D84), and the top weight.
const gridStepKg = 2.5, topKg = 999.0;

/// The weight one press of [step] kg gives from [kg], or null when it is
/// refused (below 0 or over the top). A value off the 2.5 kg grid (an old
/// 61.5) first goes to the grid in the press's way: 61.5 + 2.5 is 62.5.
double? stepKg(double kg, double step) {
  final q = kg / gridStepKg;
  final onGrid = (q - q.round()).abs() < 1e-9;
  final base = onGrid ? kg : (step > 0 ? q.floor() : q.ceil()) * gridStepKg;
  final next = base + step;
  if (next < -1e-9 || next > topKg + 1e-9) return null;
  return next;
}

/// A typed weight on the grid: the nearest 2.5 kg.
double gridKg(double kg) => (min(max(kg, 0), topKg - topKg % gridStepKg) / gridStepKg).round() * gridStepKg;

/// The height of a row (a number and its buttons), the gap, and the width of
/// a weight button. A reps button is as wide as two, so the numbers line up.
const inputHeight = 50.0, inputGap = 4.0, stepWidth = 48.0;

/// A number as a button: [value] big with [unit], [last] under it. A tap:
/// [onTap] (the keypad). [typed] false: the value is carried, so muted.
class NumberValue extends StatelessWidget {
  const NumberValue({
    super.key,
    required this.numberKey,
    required this.lastKey,
    required this.value,
    required this.unit,
    required this.last,
    required this.typed,
    required this.onTap,
  });

  final Key numberKey, lastKey;
  final String value, unit, last;
  final bool typed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final ink = typed ? p.ink : p.inkSoft;
    return Semantics(
      button: true,
      child: Pressable(
        shift: 2,
        haptic: false,
        onTap: onTap,
        child: Container(
          height: inputHeight,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(border: Border.all(color: p.ink, width: 2)),
          // Each line shrinks on its own: a long LAST keeps the number big.
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                flex: 2,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(value, key: numberKey, style: display(26, ink).copyWith(height: 1.05)),
                      const SizedBox(width: 2),
                      Text(unit, style: mono(9, ink).copyWith(height: 1)),
                    ],
                  ),
                ),
              ),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(last, key: lastKey, maxLines: 1, style: mono(9, p.inkSoft).copyWith(height: 1.2)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A step button: a tap is one [onStep]; a hold repeats after half a second,
/// faster and faster. It takes no drag: a moved finger stops it and scrolls.
/// [onEnd] comes when the finger lifts after a step (the owner saves then).
class StepButton extends StatefulWidget {
  const StepButton({super.key, required this.label, this.semantics, this.size = 18, required this.onStep, this.onEnd});

  final String label;

  /// What a screen reader says; null: [label].
  final String? semantics;
  final double size;

  /// One step; false: refused (at an end), no click.
  final bool Function() onStep;
  final VoidCallback? onEnd;

  @override
  State<StepButton> createState() => _StepButtonState();
}

/// The wait before a hold repeats, the first gap, the gain per repeat and the
/// shortest gap.
const _holdDelay = 500, _firstGap = 170, _faster = 9, _shortestGap = 45;

class _StepButtonState extends State<StepButton> {
  Timer? _timer;

  /// The hold has repeated: its release adds no step.
  bool _repeated = false;

  /// A step not yet given to [StepButton.onEnd].
  bool _dirty = false;
  bool _down = false;

  void _step() {
    if (!widget.onStep()) return;
    _dirty = true;
    HapticFeedback.selectionClick();
  }

  void _repeat(int n) {
    _repeated = true;
    _step();
    _timer = Timer(Duration(milliseconds: max(_shortestGap, _firstGap - n * _faster)), () => _repeat(n + 1));
  }

  void _press() {
    _repeated = false;
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: _holdDelay), () => _repeat(0));
    setState(() => _down = true);
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
    if (_dirty) widget.onEnd?.call();
    _dirty = false;
    if (mounted && _down) setState(() => _down = false);
  }

  @override
  void dispose() {
    _timer?.cancel();
    final end = widget.onEnd;
    // After the frame: a save tells its listeners, which may not rebuild now.
    if (_dirty && end != null) WidgetsBinding.instance.addPostFrameCallback((_) => end());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    void once() {
      _step();
      _stop();
    }

    return Semantics(
      button: true,
      label: widget.semantics ?? widget.label,
      excludeSemantics: true,
      onTap: once,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _press(),
        onTapUp: (_) {
          if (!_repeated) _step();
          _stop();
        },
        onTapCancel: _stop,
        child: Container(
          height: inputHeight,
          alignment: Alignment.center,
          transform: Matrix4.translationValues(_down ? 2 : 0, _down ? 2 : 0, 0),
          decoration: BoxDecoration(
            color: _down ? p.lime : p.panel,
            border: Border.all(color: p.ink, width: 2),
            boxShadow: _down ? null : [BoxShadow(color: p.ink, offset: const Offset(2, 2))],
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(widget.label, maxLines: 1, style: display(widget.size, _down ? p.on : p.ink)),
          ),
        ),
      ),
    );
  }
}
