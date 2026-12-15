// The open row's number inputs (D463, home list H5): W1 for the weight, R1
// for the reps. The number is big, with "LAST n" under it; a tap on it asks
// for the keypad. The step buttons repeat while held. No drag of their own,
// so a drag that starts on them scrolls the list. Each input group has its
// own fill, with night ink on it (D469).

import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../pumplex.dart';

/// The small step of the weight buttons (D84), the top weight, and the most
/// reps (D465).
const stepSmallKg = 2.5, topKg = 999.0, topReps = 99;

/// The weight one press of [step] kg gives from [kg], or null when it is
/// refused (below 0 or over the top). It steps from the exact value (D472):
/// 22 + 10 is 32.
double? stepKg(double kg, double step) {
  final next = kg + step;
  if (next < -1e-9 || next > topKg + 1e-9) return null;
  return next;
}

/// A typed weight as it is kept: to 0.5 kg, 0 to the top (D465).
double typedKg(double kg) => (kg.clamp(0, topKg) * 2).round() / 2;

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
    required this.fill,
    required this.onTap,
  });

  final Key numberKey, lastKey;
  final String value, unit, last;
  final bool typed;

  /// The colour of the input group.
  final Color fill;

  /// Null: the number is off.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final ink = typed ? p.on : p.onSoft;
    return Semantics(
      button: true,
      enabled: onTap != null,
      child: Pressable(
        shift: 2,
        haptic: false,
        onTap: onTap,
        child: Container(
          height: inputHeight,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(color: fill, border: Border.all(color: p.ink, width: 2)),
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
                  child: Text(last, key: lastKey, maxLines: 1, style: mono(9, p.onSoft).copyWith(height: 1.2)),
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
  const StepButton({super.key, required this.label, this.semantics, this.size = 18, required this.fill, required this.onStep, this.onEnd});

  final String label;

  /// What a screen reader says; null: [label].
  final String? semantics;
  final double size;

  /// The colour of the input group; a held button is lime.
  final Color fill;

  /// One step; false: refused (at an end), no click. Null: the button is
  /// off.
  final bool Function()? onStep;
  final VoidCallback? onEnd;

  /// A button is held and repeats: the day pages do not drag then (D463).
  static final held = ValueNotifier<bool>(false);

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

  /// The save of a step not yet saved: the one of the set it changed (the row
  /// may show another set when the finger lifts).
  VoidCallback? _save;
  bool _down = false;

  void _step() {
    if (!(widget.onStep?.call() ?? false)) return;
    _save = widget.onEnd ?? _save;
    HapticFeedback.selectionClick();
  }

  void _repeat(int n) {
    _repeated = true;
    StepButton.held.value = true;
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
    StepButton.held.value = false;
    _timer?.cancel();
    _timer = null;
    _save?.call();
    _save = null;
    if (mounted && _down) setState(() => _down = false);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _save?.call();
    if (_repeated && _down) Future.microtask(() => StepButton.held.value = false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    void once() {
      _step();
      _stop();
    }

    final on = widget.onStep != null;
    return Semantics(
      button: true,
      enabled: on,
      label: widget.semantics ?? widget.label,
      excludeSemantics: true,
      onTap: on ? once : null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: on ? (_) => _press() : null,
        onTapUp: on
            ? (_) {
                if (!_repeated) _step();
                _stop();
              }
            : null,
        onTapCancel: on ? _stop : null,
        child: Container(
          height: inputHeight,
          alignment: Alignment.center,
          transform: Matrix4.translationValues(_down ? 2 : 0, _down ? 2 : 0, 0),
          decoration: BoxDecoration(
            color: _down ? p.lime : widget.fill,
            border: Border.all(color: p.ink, width: 2),
            boxShadow: _down ? null : [BoxShadow(color: p.ink, offset: const Offset(2, 2))],
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(widget.label, maxLines: 1, style: display(widget.size, p.on)),
          ),
        ),
      ),
    );
  }
}
